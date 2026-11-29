class_name NetPing
extends Node
## Round-trip times for adaptive input delay (P3-14/15). A child of
## NetSession named "Ping", so its remote calls reach the same node on every
## machine (the session's multiplayer API is rooted at the session).
##
## The server (the LAN host, or the relay) pings every client each
## INTERVAL_MS and keeps its last SAMPLES round trips; a peer's round trip is
## the worst of those, so a jittery link counts as slow. After each round it
## sends every game (the LAN match, or each relay room) a table of player
## number -> round trip in ms; the LAN host's own player is 0. Each machine
## gets its game's table (`table`, `latencies`) and, once its match runs, sets
## its player's input delay from it (DelayTuner, SimRunner.local_delay).

signal latencies(table: Dictionary)

const INTERVAL_MS: int = 1000
const SAMPLES: int = 5

## Server only: returns the games to measure, each a Dictionary of peer id ->
## player number (peer 1 is this machine, as the LAN host's player).
var groups: Callable
var session: NetSession          ## the parent: its runner and player number
var tuner := DelayTuner.new()
var table: Dictionary = {}       ## the latest round trips: player -> ms
var _rtts: Dictionary[int, Array] = {}   ## peer -> its last SAMPLES round trips (ms)
var _last: int = -INTERVAL_MS


func _process(_delta: float) -> void:
	if not groups.is_valid() or multiplayer == null or multiplayer.multiplayer_peer == null:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last < INTERVAL_MS:
		return
	_last = now
	measure(now)


## One round: pings everyone, then sends each game its table (with what has
## been measured so far).
func measure(now: int) -> void:
	var connected: PackedInt32Array = multiplayer.get_peers()
	for group: Dictionary in groups.call():
		var rtts: Dictionary = {}
		for peer: int in group:
			if peer == 1:
				rtts[group[peer]] = 0
			elif connected.has(peer):
				_ping.rpc_id(peer, now)
				rtts[group[peer]] = rtt(peer)
		for peer: int in group:
			if peer == 1:
				use(rtts)
			elif connected.has(peer):
				_table.rpc_id(peer, rtts)
	for peer: int in _rtts.keys():
		if not connected.has(peer):
			_rtts.erase(peer)


## A new table of round trips: tunes this player's input delay. Returns the
## delay now in use.
func use(new_table: Dictionary) -> int:
	table = new_table
	latencies.emit(table)
	var me: int = session.local_player_id if session != null else 1
	var worst: int = 0
	for p: Variant in table:
		if int(p) != me:
			worst = maxi(worst, int(table[p]))
	var delay: int = tuner.update(int(table.get(me, 0)), worst)
	if session != null and session.runner != null:
		session.runner.local_delay = delay
	return delay


## A client's round trip in ms: the worst of its last few (0 until measured).
func rtt(peer: int) -> int:
	var worst: int = 0
	for v: Variant in _rtts.get(peer, []):
		worst = maxi(worst, int(v))
	return worst


func _record(peer: int, ms: int) -> void:
	if not _rtts.has(peer):
		_rtts[peer] = []
	var samples: Array = _rtts[peer]
	samples.append(ms)
	if samples.size() > SAMPLES:
		samples.pop_front()


@rpc("authority", "call_remote", "unreliable")
func _ping(stamp: int) -> void:
	_pong.rpc_id(1, stamp)


@rpc("any_peer", "call_remote", "unreliable")
func _pong(stamp: int) -> void:
	_record(multiplayer.get_remote_sender_id(), maxi(0, Time.get_ticks_msec() - stamp))


@rpc("authority", "call_remote", "reliable")
func _table(new_table: Dictionary) -> void:
	use(new_table)
