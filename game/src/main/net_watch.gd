class_name NetWatch
extends Node
## Watching a network match without a seat (P4-24, online P4-24b): a child of
## NetSession named "Watch", so its remote calls reach the same node on every
## machine. A watcher is told it watches (`NetSession.watching`, player 0 on
## the network), receives the match and every player's batches like anyone
## else, and runs the same sim, but sends nothing, so the players never wait
## for it. Its screen shows player 1's side with the fog lifted and takes no
## orders or chat lines (main.gd, NetChat).
##
## - LAN: a client that joins with "Watch" (or finds every seat taken) gives
##   up its seat; the host lets in up to MAX.
## - Online: "Watch" with a room code takes one of the room's watch seats
##   (RelayRooms.MAX_WATCHERS), before or during its match.
## - Joining a match that is already running, the watcher gets a snapshot of
##   it (from the LAN host, or online from a player the relay asks) and
##   catches up like a returning player (MatchRejoin), without asking for a
##   seat at the end.
## - When the last player leaves an online room, the relay tells its watchers
##   (`room_closed`).

signal room_closed()

const MAX: int = 4   ## watchers a LAN host lets in

var session: NetSession


## LAN client: asks the host to watch instead of play.
func watch() -> void:
	if not session.is_host and session.connected():
		_watch_me.rpc_id(1)


## Online client: asks the relay for a watch seat in room `code`.
func watch_room(code: String) -> void:
	if session.via_relay and session.connected():
		_relay_watch.rpc_id(1, code.strip_edges().to_upper())


@rpc("any_peer", "call_remote", "reliable")
func _watch_me() -> void:
	if not session.is_host:
		return
	var peer: int = multiplayer.get_remote_sender_id()
	session.release_seat(peer)
	_watching.rpc_id(peer)
	if session.runner != null:   # the match is on: send it so far
		session.rejoin._recv_snapshot.rpc_id(peer, MatchRejoin.snapshot_of(session.runner))


@rpc("authority", "call_remote", "reliable")
func _watching() -> void:
	session.become_watcher()


# --- Relay side (P4-24b). -----------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _relay_watch(code: String) -> void:
	if not session.relay_server:
		return
	var peer: int = multiplayer.get_remote_sender_id()
	var rooms: RelayRooms = session.relay_rooms()
	if not rooms.watch(code, peer):
		session._room_no.rpc_id(peer)
		return
	code = rooms.room_of(peer)
	session._room_made.rpc_id(peer, code)
	session._assign_seat.rpc_id(peer, 0)
	session._players_in_room.rpc_id(peer, rooms.players(code))
	if rooms.started(code):
		var keeper: int = rooms.keeper(code, peer)
		if keeper != 0:
			_snapshot_for.rpc_id(keeper, peer)


## A player's snapshot for a watcher in the same room.
@rpc("any_peer", "call_remote", "reliable")
func _relay_snapshot(watcher: int, snapshot: Dictionary) -> void:
	if not session.relay_server:
		return
	var rooms: RelayRooms = session.relay_rooms()
	var from: int = multiplayer.get_remote_sender_id()
	if rooms.is_watcher(watcher) and rooms.room_of(watcher) == rooms.room_of(from) and rooms.player_of(from) != 0:
		session.rejoin._recv_snapshot.rpc_id(watcher, snapshot)


## Relay: the room `peer` watched has closed.
func room_closed_for(peer: int) -> void:
	_room_closed.rpc_id(peer)


# --- Client side. -------------------------------------------------------------

## A player: the relay wants the match so far for a new watcher.
@rpc("authority", "call_remote", "reliable")
func _snapshot_for(watcher: int) -> void:
	if session.runner != null:
		_relay_snapshot.rpc_id(1, watcher, MatchRejoin.snapshot_of(session.runner))


@rpc("authority", "call_remote", "reliable")
func _room_closed() -> void:
	room_closed.emit()
