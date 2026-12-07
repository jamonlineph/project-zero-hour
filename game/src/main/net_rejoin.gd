class_name NetRejoin
extends Node
## The messages for rejoining a running online match (P3-15; the whole flow
## is in MatchRejoin). A child of NetSession named "Rejoin", so its remote
## calls reach the same node on the relay and every client.
##
## Returning player -> relay: rejoin(code, player). The relay gives them the
## seat back in the room (RelayRooms.rejoin) and asks the lowest-numbered
## other player there (the keeper) for a snapshot of the match, which it
## passes on. Caught up, the returning player says so (ready_to_play); the
## relay picks the handback tick: the latest batch anyone in the room has
## sent, plus the longest input delay and HANDBACK_MARGIN, so no machine has
## run it yet when the news arrives. Everyone hands the seat back at that
## tick (SimRunner.hand_back).
##
## On a LAN (P3-14) the host plays the relay's part and is the keeper too:
## the returning client joins the host again, asks for its seat (no room
## code), and the host sends its own snapshot. This is a helper of
## NetSession and uses its seats and remote calls directly.

signal snapshot_received(snapshot: Dictionary)
signal player_returned(player_id: int)

const HANDBACK_MARGIN: int = 3 * SimWorld.TICK_RATE   ## room for the news to reach everyone

var session: NetSession


## Client: asks the relay for our old seat in room `code`.
func rejoin(code: String, player_id: int) -> void:
	_relay_rejoin.rpc_id(1, code.strip_edges().to_upper(), player_id)


## Client: the rebuilt match has caught up; the seat can come back.
func ready_to_play() -> void:
	_relay_ready.rpc_id(1)


# --- Relay side. -------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _relay_rejoin(code: String, player_id: int) -> void:
	var peer: int = multiplayer.get_remote_sender_id()
	if session.is_host:
		_host_rejoin(peer, player_id)
		return
	if not session.relay_server:
		return
	var rooms: RelayRooms = session.relay_rooms()
	if not rooms.rejoin(code, player_id, peer):
		session._room_no.rpc_id(peer)
		return
	session._room_made.rpc_id(peer, code)
	session._assign_seat.rpc_id(peer, player_id)
	var keeper: int = rooms.keeper(code, peer)
	if keeper != 0:
		_snapshot_wanted.rpc_id(keeper, player_id)


@rpc("any_peer", "call_remote", "reliable")
func _relay_snapshot(player_id: int, snapshot: Dictionary) -> void:
	if not session.relay_server:
		return
	var rooms: RelayRooms = session.relay_rooms()
	var to: int = rooms.peer_of(rooms.room_of(multiplayer.get_remote_sender_id()), player_id)
	if to != 0:
		_recv_snapshot.rpc_id(to, snapshot)


@rpc("any_peer", "call_remote", "reliable")
func _relay_ready() -> void:
	var peer: int = multiplayer.get_remote_sender_id()
	if session.is_host:
		_host_ready(peer)
		return
	if not session.relay_server:
		return
	var rooms: RelayRooms = session.relay_rooms()
	var code: String = rooms.room_of(peer)
	if code == "" or rooms.player_of(peer) == 0:
		return   # a watcher that caught up has no seat to take back (P4-24b)
	var tick: int = rooms.latest_tick(code) + DelayTuner.MAX_DELAY + NetSession.INPUT_DELAY + HANDBACK_MARGIN
	for p: int in rooms.everyone(code):
		_hand_back.rpc_id(p, rooms.player_of(peer), tick)


# --- LAN host side (P3-14). -------------------------------------------------

## Gives `peer` the seat of `player_id` back if a computer holds it (its
## player left) and nobody else has it, and sends the match so far.
func _host_rejoin(peer: int, player_id: int) -> void:
	var runner: SimRunner = session.runner
	var taken: bool = false
	for p: int in session._seats:
		taken = taken or (p != peer and session._seats[p] == player_id)
	if runner == null or taken or not runner.ai_from.has(player_id):
		session._room_no.rpc_id(peer)
		return
	session._seats[peer] = player_id
	session._assign_seat.rpc_id(peer, player_id)
	_recv_snapshot.rpc_id(peer, MatchRejoin.snapshot_of(runner))


## The returning client has caught up: pick the handback tick past every
## batch the host has seen or sealed, and tell everyone (here too).
func _host_ready(peer: int) -> void:
	var pid: int = session._seats.get(peer, 0)
	if pid == 0 or session.runner == null:
		return
	var latest: int = session.runner.world.tick + DelayTuner.MAX_DELAY
	for t: Variant in session._last_batch.values():
		latest = maxi(latest, int(t))
	var tick: int = latest + DelayTuner.MAX_DELAY + NetSession.INPUT_DELAY + HANDBACK_MARGIN
	_hand_back.rpc(pid, tick)
	_hand_back(pid, tick)


# --- Client side. ------------------------------------------------------------

## The keeper: send the returning player the match so far.
@rpc("authority", "call_remote", "reliable")
func _snapshot_wanted(player_id: int) -> void:
	if session.runner != null:
		_relay_snapshot.rpc_id(1, player_id, MatchRejoin.snapshot_of(session.runner))


@rpc("authority", "call_remote", "reliable")
func _recv_snapshot(snapshot: Dictionary) -> void:
	snapshot_received.emit(snapshot)


@rpc("authority", "call_remote", "reliable")
func _hand_back(player_id: int, tick: int) -> void:
	if session.runner != null and not session.runner.hand_back(player_id, tick):
		push_warning("Rejoin: this machine had already run tick %d; it may fall out of sync." % tick)
	player_returned.emit(player_id)
