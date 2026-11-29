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
	if not session.relay_server:
		return
	var peer: int = multiplayer.get_remote_sender_id()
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
	if not session.relay_server:
		return
	var peer: int = multiplayer.get_remote_sender_id()
	var rooms: RelayRooms = session.relay_rooms()
	var code: String = rooms.room_of(peer)
	if code == "":
		return
	var tick: int = rooms.latest_tick(code) + DelayTuner.MAX_DELAY + NetSession.INPUT_DELAY + HANDBACK_MARGIN
	for p: int in rooms.peers(code):
		_hand_back.rpc_id(p, rooms.player_of(peer), tick)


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
