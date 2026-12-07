class_name NetRelay
extends Node
## The relay server's side of online play (P3-15, split out of NetSession): a
## child of NetSession named "Relay", so its remote calls reach the same node
## on every machine. Clients call these on peer 1, the relay; they do nothing
## anywhere else. The relay seats players in rooms by code (RelayRooms),
## forwards the match, batches and hashes within a room only, and announces
## takeovers when a player leaves mid-match, as a LAN host does. The client
## side of rooms (`room_created`, `room_players`, `room_refused`) stays on
## NetSession.

var session: NetSession


@rpc("any_peer", "call_remote", "reliable")
func _create() -> void:
	if not session.relay_server:
		return
	var peer: int = multiplayer.get_remote_sender_id()
	var code: String = session.relay_rooms().create(peer)
	session._room_made.rpc_id(peer, code)
	session._assign_seat.rpc_id(peer, 1)
	send_players(code)


@rpc("any_peer", "call_remote", "reliable")
func _join(code: String) -> void:
	if not session.relay_server:
		return
	var rooms: RelayRooms = session.relay_rooms()
	var peer: int = multiplayer.get_remote_sender_id()
	var pid: int = rooms.join(code, peer)
	if pid == 0:
		session._room_no.rpc_id(peer)
		return
	session._room_made.rpc_id(peer, rooms.room_of(peer))
	session._assign_seat.rpc_id(peer, pid)
	send_players(rooms.room_of(peer))


## Player 1 starts the match: it goes to everyone else in the room.
@rpc("any_peer", "call_remote", "reliable")
func _start(config: Dictionary) -> void:
	if not session.relay_server:
		return
	var rooms: RelayRooms = session.relay_rooms()
	var peer: int = multiplayer.get_remote_sender_id()
	if rooms.player_of(peer) != 1:
		return
	rooms.mark_started(rooms.room_of(peer))
	for p: int in rooms.others(peer):
		session._recv_match.rpc_id(p, config)


## A batch for the room; only for the sender's own seat.
@rpc("any_peer", "call_remote", "reliable")
func _batch(player_id: int, tick: int, dicts: Array) -> void:
	if not session.relay_server:
		return
	var rooms: RelayRooms = session.relay_rooms()
	var peer: int = multiplayer.get_remote_sender_id()
	if rooms.player_of(peer) != player_id:
		return
	rooms.note_batch(peer, player_id, tick)
	for p: int in rooms.others(peer):
		session._recv_batch.rpc_id(p, player_id, tick, dicts)


@rpc("any_peer", "call_remote", "reliable")
func _hash(player_id: int, tick: int, hash_value: int) -> void:
	if not session.relay_server:
		return
	var rooms: RelayRooms = session.relay_rooms()
	var peer: int = multiplayer.get_remote_sender_id()
	if rooms.player_of(peer) != player_id:
		return
	for p: int in rooms.others(peer):
		session._recv_hash.rpc_id(p, player_id, tick, hash_value)


## Someone left: the room's list changes; mid-match a computer takes the
## seat (from the tick after their last batch).
func left(peer: int) -> void:
	var gone: Array = session.relay_rooms().leave(peer)
	if gone.is_empty():
		return
	var code: String = gone[0]
	if int(gone[2]) >= 0:
		for p: int in session.relay_rooms().everyone(code):   # watchers run the computer too
			session._take_over.rpc_id(p, int(gone[1]), int(gone[2]))
	for w: Variant in gone[3]:
		session.watch.room_closed_for(int(w))   # the last player left: nothing more to watch
	send_players(code)


## Tells everyone in room `code` (watchers too) who plays in it.
func send_players(code: String) -> void:
	var rooms: RelayRooms = session.relay_rooms()
	var players: Array[int] = rooms.players(code)
	for p: int in rooms.everyone(code):
		session._players_in_room.rpc_id(p, players)
