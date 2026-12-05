class_name NetWatch
extends Node
## Watching a LAN match (P4-24): a child of NetSession named "Watch", so its
## remote calls reach the same node on every machine. A client that joins
## with "Watch" (or finds every seat taken) gets no seat: it's told it watches
## (`NetSession.watching`, player 0 on the network), receives the match and
## every player's batches like anyone else, and runs the same sim, but sends
## nothing, so the players never wait for it. Its screen shows player 1's side
## with the fog lifted and takes no orders (main.gd).

const MAX: int = 4   ## watchers a LAN host lets in

var session: NetSession


## Client: asks the host to watch instead of play.
func watch() -> void:
	if not session.is_host and session.connected():
		_watch_me.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _watch_me() -> void:
	if not session.is_host:
		return
	var peer: int = multiplayer.get_remote_sender_id()
	session.release_seat(peer)
	_watching.rpc_id(peer)


@rpc("authority", "call_remote", "reliable")
func _watching() -> void:
	session.become_watcher()
