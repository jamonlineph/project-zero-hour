class_name NetChat
extends Node
## Chat between the players of a LAN or online match (P4-24). A child of
## NetSession named "Chat", so its remote calls reach the same node on every
## machine. A line goes to everyone in the match and shows on the sender's
## screen too; it's cut to MAX characters with control characters dropped.
## On a LAN a client sends its line to the host, which checks the seat and
## passes it to the others; online the relay forwards a line within its room.
## Nobody can speak for another seat, and watchers (P4-24b) only read: they
## see the whole map, so a line from them could give a side away.
## Chat never touches the sim, so it can't desync anything.

signal received(player_id: int, text: String)

const MAX: int = 120

var session: NetSession


## Sends a line; false if it was empty or there's no connection.
func send(text: String) -> bool:
	var line: String = clean(text)
	if line == "" or session == null or not session.connected() or session.watching:
		return false
	if session.via_relay:
		_relay_line.rpc_id(1, session.local_player_id, line)
	elif session.is_host:
		_line.rpc(session.local_player_id, line)
	else:
		_line.rpc_id(1, session.local_player_id, line)   # the host checks it and passes it on
	received.emit(session.local_player_id, line)
	return true


static func clean(text: String) -> String:
	var out: String = ""
	for c: String in text.strip_edges():
		if c.unicode_at(0) >= 32:
			out += c
	return out.left(MAX)


@rpc("any_peer", "call_remote", "reliable")
func _line(player_id: int, text: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	var line: String = clean(text)
	if line == "":
		return
	if session.is_host:
		if player_id == 0 or session.seat_of(sender) != player_id:
			return   # a client speaks only for its own seat; a watcher not at all
		for peer: int in multiplayer.get_peers():
			if peer != sender:
				_line.rpc_id(peer, player_id, line)
	elif sender != 1:
		return   # on a LAN, lines come through the host
	received.emit(player_id, line)


## Relay: a line for the sender's room, only in its own name.
@rpc("any_peer", "call_remote", "reliable")
func _relay_line(player_id: int, text: String) -> void:
	var peer: int = multiplayer.get_remote_sender_id()
	if not session.relay_server or player_id == 0 or session.seat_of(peer) != player_id:
		return
	for p: Variant in session.room_others(peer):
		_line.rpc_id(int(p), player_id, clean(text))
