class_name NetSession
extends Node
## LAN and online multiplayer over ENet (P3-14, P3-15). Lockstep: nothing but
## commands crosses the network. Each machine runs the same deterministic sim; every tick
## needs every player's command batch (SimRunner), so each side sends the
## batches it seals and feeds the other side's into its runner.
##
## - The host listens; up to MAX_CLIENTS clients join by address (P3-14b).
##   The host is player 1 and gives each client its player number as it
##   joins: 2, then 3, then 4 (in a 2v2, players 1 and 3 are a team). The
##   host sends the match (scenario and seed) with start_match(); everyone
##   then builds the same world. Seats nobody took are played by computer
##   players, which every machine runs for itself (they are deterministic).
## - Clients' messages to each other go through the host (SceneMultiplayer's
##   server relay).
## - When a client leaves during a match, a computer takes over its seat
##   (P3-14b): the host picks the tick right after the last batch it got
##   from that player (everything clients get from each other comes through
##   the host, so nobody has more) and tells everyone; each machine's runner
##   switches the seat to its AI at that tick. If the host leaves, the
##   clients can't go on.
## - Everyone sends their state hash every second (SimRunner.hash_logged); a
##   mismatch with any other player is a desync (`desynced`), which means a
##   determinism bug. The first one saves this machine's replay (P3-14b) to
##   `replay_dir`, so it can be compared with the other machine's.
## - Online (P3-15), everyone connects to a relay server instead (a session
##   in relay mode, `serve_relay`, run by src/main/relay_main.gd). A player
##   creates a room and gets a short code; friends join with it. The relay
##   seats them (the creator is player 1 and starts the match), forwards
##   batches, hashes and the match within the room only, and announces the
##   computer takeover when someone leaves mid-match, as the LAN host does.
##   Clients and relay share this script: Godot checks that both ends of a
##   remote call have the same calls.
## - The session gets its own MultiplayerAPI rooted at itself, so two
##   sessions can live in one process (the loopback test) and it survives
##   scene changes when kept under the tree root.

signal peer_joined()
signal match_received(config: Dictionary)
signal desynced(tick: int, mine: int, theirs: int)
signal peer_left()
signal seat_assigned(player_id: int)   ## a client learned its player number
signal player_replaced(player_id: int)  ## a computer took over a player who left (P3-14b)
signal room_created(code: String)        ## online: this client is in a room (P3-15)
signal room_players(players: Array)      ## online: the players in this client's room changed
signal room_refused()                    ## online: no such room, it's full, or it's playing

const PORT: int = 7340
const RELAY_PORT: int = 7341
const RELAY_MAX_PEERS: int = 64
const INPUT_DELAY: int = 3   ## ticks (200 ms): room for the batch to cross a LAN
const MAX_CLIENTS: int = 3   ## a 2v2 (P3-14b)

var is_host: bool = false
var local_player_id: int = 1
var runner: SimRunner
var _api: SceneMultiplayer
var _their_hashes: Dictionary[int, Dictionary] = {}   ## tick -> {player: hash}
var _seats: Dictionary[int, int] = {}   ## host: peer id -> player number
var _last_batch: Dictionary[int, int] = {}   ## host: player -> latest tick it sent a batch for
var _early: Array[Array] = []   ## batches that arrived before attach(): [player, tick, cmds]
var relay_server: bool = false   ## this session is a relay server (P3-15)
var via_relay: bool = false      ## this client plays through a relay
var room_code: String = ""
var _room_players: Array[int] = []
var _rooms: RelayRooms = null
var replay_dir: String = "user://replays"
var last_desync_replay: String = ""   ## where the replay of the first desync went, or ""



func _enter_tree() -> void:
	_api = SceneMultiplayer.new()
	get_tree().set_multiplayer(_api, get_path())
	_api.peer_connected.connect(_on_peer_connected)
	_api.peer_disconnected.connect(_on_peer_disconnected)


func _process(_delta: float) -> void:
	poll()


## Lets ENet send and receive. _process does it every frame; tests call it.
func poll() -> void:
	if _api != null and _api.multiplayer_peer != null:
		_api.poll()


func host(port: int = PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_CLIENTS)
	if err == OK:
		_api.multiplayer_peer = peer
		is_host = true
		local_player_id = 1
	return err


func join(address: String, port: int = PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address, port)
	if err == OK:
		_api.multiplayer_peer = peer
		is_host = false
		local_player_id = 0   # the host assigns it (_assign_seat)
	return err


## Runs a relay server: rooms of up to 4 players, nobody playing here.
func serve_relay(port: int = RELAY_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, RELAY_MAX_PEERS)
	if err == OK:
		_api.multiplayer_peer = peer
		_api.server_relay = false   # rooms are kept apart; the relay forwards itself
		relay_server = true
		local_player_id = 0
		_rooms = RelayRooms.new()
	return err


## Connects to a relay server; then create_room() or join_room(code).
func join_relay(address: String, port: int = RELAY_PORT) -> Error:
	var err: Error = join(address, port)
	if err == OK:
		via_relay = true
	return err


func create_room() -> void:
	_relay_create.rpc_id(1)


func join_room(code: String) -> void:
	_relay_join.rpc_id(1, code)


func connected() -> bool:
	return _api != null and _api.multiplayer_peer != null and not _api.get_peers().is_empty()


## The players with a person at the controls: the host's view of who has
## joined (player 1 and every client's seat), in order.
func human_players() -> Array[int]:
	if via_relay:
		return _room_players.duplicate()
	var out: Array[int] = [1]
	for pid: int in _seats.values():
		out.append(pid)
	out.sort()
	return out


## A peer left. Host, mid-match: a computer takes over its seat everywhere.
func _on_peer_disconnected(peer_id: int) -> void:
	if relay_server:
		_relay_left(peer_id)
		return
	var pid: int = _seats.get(peer_id, 0)
	_seats.erase(peer_id)
	if is_host and runner != null and pid != 0:
		var from_tick: int = _last_batch.get(pid, runner.world.tick) + 1
		_take_over.rpc(pid, from_tick)
		_take_over(pid, from_tick)
	peer_left.emit()


@rpc("authority", "call_remote", "reliable")
func _take_over(player_id: int, from_tick: int) -> void:
	if runner == null or player_id == local_player_id:
		return
	var p: SimPlayer = runner.world.get_player(player_id)
	var ai: AiPlayer = AiPlayer.from_preset(runner.world.content, p.faction + "_default", player_id) \
			if runner.world.content != null else null
	runner.take_over(player_id, from_tick, ai)
	player_replaced.emit(player_id)


## Host: a client joined; give it the lowest free player number.
func _on_peer_connected(peer_id: int) -> void:
	if is_host:
		var taken: Array[int] = human_players()
		for pid: int in range(2, MAX_CLIENTS + 2):
			if not taken.has(pid):
				_seats[peer_id] = pid
				_assign_seat.rpc_id(peer_id, pid)
				break
	peer_joined.emit()


@rpc("authority", "call_remote", "reliable")
func _assign_seat(player_id: int) -> void:
	local_player_id = player_id
	seat_assigned.emit(player_id)


func close() -> void:
	if _api != null and _api.multiplayer_peer != null:
		_api.multiplayer_peer.close()
		_api.multiplayer_peer = null


## Host (or, online, player 1): sends the match to the others; the sender
## starts it too.
func start_match(config: Dictionary) -> void:
	if is_host:
		_recv_match.rpc(config)
	elif via_relay and local_player_id == 1:
		_relay_start.rpc_id(1, config)


## Hooks a runner up: its sealed batches and hashes go out; the other
## player's batches come in.
func attach(r: SimRunner) -> void:
	runner = r
	runner.input_delay = INPUT_DELAY
	runner.batch_sealed.connect(_on_batch_sealed)
	runner.hash_logged.connect(_on_hash_logged)
	for b: Array in _early:
		runner.receive_batch(b[0], b[1], b[2])
	_early.clear()


func _on_batch_sealed(player_id: int, tick: int, cmds: Array[SimCommand]) -> void:
	if player_id != local_player_id:
		return
	var dicts: Array = []
	for c: SimCommand in cmds:
		dicts.append(c.to_dict())
	if via_relay:
		_relay_batch.rpc_id(1, player_id, tick, dicts)
	else:
		_recv_batch.rpc(player_id, tick, dicts)


func _on_hash_logged(tick: int, hash_value: int) -> void:
	if via_relay:
		_relay_hash.rpc_id(1, local_player_id, tick, hash_value)
	else:
		_recv_hash.rpc(local_player_id, tick, hash_value)
	_check_hash(tick)


@rpc("authority", "call_remote", "reliable")
func _recv_match(config: Dictionary) -> void:
	match_received.emit(config)


@rpc("any_peer", "call_remote", "reliable")
func _recv_batch(player_id: int, tick: int, dicts: Array) -> void:
	var cmds: Array[SimCommand] = []
	for d: Variant in dicts:
		cmds.append(SimCommand.from_dict(d as Dictionary))
	if is_host:
		_last_batch[player_id] = maxi(_last_batch.get(player_id, -1), tick)
	if runner == null:
		_early.append([player_id, tick, cmds])   # the match is still being built here
		return
	if runner.ai_from.has(player_id) and tick >= runner.ai_from[player_id] - (runner.input_delay + 1):
		return   # from the takeover tick on, a computer has this seat (take_over)
	runner.receive_batch(player_id, tick, cmds)


@rpc("any_peer", "call_remote", "reliable")
func _recv_hash(player_id: int, tick: int, hash_value: int) -> void:
	if not _their_hashes.has(tick):
		_their_hashes[tick] = {}
	_their_hashes[tick][player_id] = hash_value
	_check_hash(tick)


## Compares this machine's hash for `tick` with every other player's that
## has arrived, each once.
func _check_hash(tick: int) -> void:
	if runner == null or not runner.hash_log.has(tick) or not _their_hashes.has(tick):
		return
	var mine: int = runner.hash_log[tick]
	var theirs_by_player: Dictionary = _their_hashes[tick]
	_their_hashes.erase(tick)
	for pid: int in theirs_by_player:
		var theirs: int = theirs_by_player[pid]
		if mine != theirs:
			_report_desync(tick, mine, theirs)
			return


func _report_desync(tick: int, mine: int, theirs: int) -> void:
	if last_desync_replay == "" and runner != null:
		DirAccess.make_dir_recursive_absolute(replay_dir)
		var path: String = replay_dir.path_join("desync_tick%d_p%d.json" % [tick, local_player_id])
		last_desync_replay = path if runner.make_replay().save(path) == OK else ""
	desynced.emit(tick, mine, theirs)


# --- Relay server (P3-15): runs only where serve_relay() was called. ---------

@rpc("any_peer", "call_remote", "reliable")
func _relay_create() -> void:
	if not relay_server:
		return
	var peer: int = _api.get_remote_sender_id()
	var code: String = _rooms.create(peer)
	_room_made.rpc_id(peer, code)
	_assign_seat.rpc_id(peer, 1)
	_send_players(code)


@rpc("any_peer", "call_remote", "reliable")
func _relay_join(code: String) -> void:
	if not relay_server:
		return
	var peer: int = _api.get_remote_sender_id()
	var pid: int = _rooms.join(code, peer)
	if pid == 0:
		_room_no.rpc_id(peer)
		return
	_room_made.rpc_id(peer, _rooms.room_of(peer))
	_assign_seat.rpc_id(peer, pid)
	_send_players(_rooms.room_of(peer))


## Player 1 starts the match: it goes to everyone else in the room.
@rpc("any_peer", "call_remote", "reliable")
func _relay_start(config: Dictionary) -> void:
	var peer: int = _api.get_remote_sender_id()
	if not relay_server or _rooms.player_of(peer) != 1:
		return
	_rooms.mark_started(_rooms.room_of(peer))
	for p: int in _rooms.others(peer):
		_recv_match.rpc_id(p, config)


## A batch for the room; only for the sender's own seat.
@rpc("any_peer", "call_remote", "reliable")
func _relay_batch(player_id: int, tick: int, dicts: Array) -> void:
	var peer: int = _api.get_remote_sender_id()
	if not relay_server or _rooms.player_of(peer) != player_id:
		return
	_rooms.note_batch(peer, player_id, tick)
	for p: int in _rooms.others(peer):
		_recv_batch.rpc_id(p, player_id, tick, dicts)


@rpc("any_peer", "call_remote", "reliable")
func _relay_hash(player_id: int, tick: int, hash_value: int) -> void:
	var peer: int = _api.get_remote_sender_id()
	if not relay_server or _rooms.player_of(peer) != player_id:
		return
	for p: int in _rooms.others(peer):
		_recv_hash.rpc_id(p, player_id, tick, hash_value)


## Someone left: before the match, the room's list changes; during it, a
## computer takes the seat from the tick after their last batch.
func _relay_left(peer: int) -> void:
	var left: Array = _rooms.leave(peer)
	if left.is_empty():
		return
	var code: String = left[0]
	if int(left[2]) >= 0:
		for p: int in _rooms.peers(code):
			_take_over.rpc_id(p, int(left[1]), int(left[2]))
	_send_players(code)


func _send_players(code: String) -> void:
	var players: Array[int] = _rooms.players(code)
	for p: int in _rooms.peers(code):
		_players_in_room.rpc_id(p, players)


# --- Online client side (P3-15). ------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _room_made(code: String) -> void:
	room_code = code
	room_created.emit(code)


@rpc("authority", "call_remote", "reliable")
func _room_no() -> void:
	room_refused.emit()


@rpc("authority", "call_remote", "reliable")
func _players_in_room(players: Array) -> void:
	_room_players.assign(players)
	room_players.emit(players)
