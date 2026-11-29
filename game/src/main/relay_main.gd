extends SceneTree
## The online relay server (P3-15, docs/relay-server.md). Run it headless on a
## machine everyone can reach:
##   godot --headless --path game --script res://src/main/relay_main.gd -- [--port=7341]
## It holds rooms of up to 4 players and forwards their commands; it never
## runs a match itself, so it needs no game data and little CPU.

var _session: NetSession
var _last_report: int = 0


func _initialize() -> void:
	var port: int = NetSession.RELAY_PORT
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.trim_prefix("--port="))
	_session = NetSession.new()
	_session.name = "Relay"
	root.add_child(_session)
	_start.call_deferred(port)


func _start(port: int) -> void:
	var err: Error = _session.serve_relay(port)
	if err != OK:
		printerr("relay: could not listen on port %d (%s)" % [port, error_string(err)])
		quit(1)
		return
	print("relay: listening on UDP port %d" % port)


func _process(_delta: float) -> bool:
	# One line a minute, so whoever runs it can see it's alive.
	var now: int = Time.get_ticks_msec()
	if now - _last_report >= 60000 and _session != null and _session.relay_server:
		_last_report = now
		print("relay: %d rooms open" % _session._rooms.room_count())
	return false
