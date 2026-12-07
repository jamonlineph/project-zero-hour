extends SceneTree
## Six-person network games and online watchers (P4-24b), over ENet on
## localhost in one process:
## 1. A LAN host and five clients fill Long Valley's six seats; a seventh
##    device is told to watch. The host starts a 3v3 with six people; all six
##    and the watcher play 10 s and agree tick for tick.
## 2. Online: two players in a relay room, one watcher who joins before the
##    match and one who joins 10 s in. The late one gets a snapshot from a
##    player, catches up, and then all four agree. A watcher can't chat, and
##    hears the players. When the players leave, the watchers are told.
## Run by tools/run_tests.sh.

const TEST_PORT_LAN: int = 7354
const TEST_PORT_RELAY: int = 7355

var _db := ContentDb.new()
var _failures: PackedStringArray = []
var _finished: Array[String] = []   ## parts that reached their end (a script error would cut one short)


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _session(session_name: String) -> NetSession:
	var s := NetSession.new()
	s.name = session_name
	root.add_child(s)
	return s


func _pump_all(sessions: Array[NetSession], until: Callable, max_ms: int) -> bool:
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < max_ms:
		for s: NetSession in sessions:
			s.poll()
		if until.call():
			return true
		await process_frame
	return false


## One machine's runner: `me` is its seat (0 for a watcher).
func _machine(session: NetSession, sc: Dictionary, me: int, seed_value: int) -> SimRunner:
	var r := SimRunner.new()
	r.world = MatchSetup.build_from(_db, sc, seed_value)
	r.players = MatchConfig.human_ids(sc)
	var mine: Array[int] = []
	if me != 0:
		mine.append(me)
	r.local_players = mine
	r.local_player_id = me if me != 0 else r.players[0]
	if me != 0:
		var faction: String = str((sc["players"] as Array)[me - 1]["faction"])
		r.ai_players[me] = AiPlayer.from_preset(_db, faction + "_default", me)   # plays for the person
	r.add_ai_from_scenario(_db, sc)
	r.scenario_data = sc   # what a snapshot for a late watcher carries (main.gd does the same)
	r.seed_value = seed_value
	session.attach(r)
	r.start()
	return r


## Runs every runner up to `target`; false if one gets stuck.
func _play(sessions: Array[NetSession], runners: Array[SimRunner], target: int) -> bool:
	return await _pump_all(sessions, func() -> bool:
		var there: bool = true
		for r: SimRunner in runners:
			while r.world.tick < target and r.try_step():
				pass
			there = there and r.world.tick >= target
		return there, 180000)


func _run() -> void:
	_check(_db.load_all(), "content failed to load")
	await _run_lan_six()
	await _run_online_watchers()
	_check(_finished == ["lan6", "online"], "a part stopped early (a script error above): only %s finished" % str(_finished))
	if _failures.is_empty():
		print("smoke_watch: ok")
		quit(0)
	else:
		for f: String in _failures:
			printerr("smoke_watch FAIL: ", f)
		quit(1)


func _run_lan_six() -> void:
	var host: NetSession = _session("Host6")
	var clients: Array[NetSession] = []
	for i: int in 6:
		clients.append(_session("Client6_%d" % i))
	await process_frame
	var all: Array[NetSession] = [host]
	all.append_array(clients)
	_check(host.host(TEST_PORT_LAN) == OK, "lan6: could not host")
	for i: int in 6:
		_check(clients[i].join("127.0.0.1", TEST_PORT_LAN) == OK, "lan6: client %d could not join" % i)
		# One at a time, so the seats go in order.
		_check(await _pump_all(all, func() -> bool: return clients[i].local_player_id != 0 or clients[i].watching, 5000),
			"lan6: client %d got no answer" % i)
	var seats: Array[int] = []
	for c: NetSession in clients.slice(0, 5):
		seats.append(c.local_player_id)
	_check(seats == [2, 3, 4, 5, 6], "lan6: the clients got seats %s" % str(seats))
	_check(host.human_players() == [1, 2, 3, 4, 5, 6], "lan6: the host counts %s" % str(host.human_players()))
	var watcher: NetSession = clients[5]
	_check(watcher.watching, "lan6: a seventh device got a seat")
	var sc: Dictionary = MatchConfig.lan_2v2(_db, "long_valley", "us", "kp", 10000, host.human_players())
	_check(MatchConfig.human_ids(sc) == [1, 2, 3, 4, 5, 6], "lan6: the match has people in seats %s" % str(MatchConfig.human_ids(sc)))
	var got: Dictionary = {}
	for c: NetSession in clients:
		c.match_received.connect(func(cfg: Dictionary) -> void: got[c.name] = cfg)
	host.start_match({"scenario": sc, "seed": 606})
	_check(await _pump_all(all, func() -> bool: return got.size() == 6, 5000), "lan6: only %d devices got the match" % got.size())
	if not _failures.is_empty():
		for s: NetSession in all:
			s.close()
		return
	var desyncs: Array[int] = []
	for s: NetSession in all:
		s.desynced.connect(func(t: int, _m: int, _o: int) -> void: desyncs.append(t))
	var runners: Array[SimRunner] = [_machine(host, sc, 1, 606)]
	for c: NetSession in clients:
		runners.append(_machine(c, got[c.name]["scenario"], c.local_player_id, 606))
	var target: int = 10 * SimWorld.TICK_RATE
	_check(await _play(all, runners, target), "lan6: stuck at ticks %s" % str(runners.map(func(r: SimRunner) -> int: return r.world.tick)))
	for r: SimRunner in runners:
		_check(r.world.state_hash() == runners[0].world.state_hash(), "lan6: a machine sees a different match")
	_check(desyncs.is_empty(), "lan6: desync at %s" % str(desyncs))
	_check(runners[0].command_log.size() > 5, "lan6: the six players gave almost no orders")
	for s: NetSession in all:
		s.close()
	for r: SimRunner in runners:
		r.free()
	_finished.append("lan6")


func _run_online_watchers() -> void:
	var relay: NetSession = _session("RelayW")
	var a: NetSession = _session("PlayerA")
	var b: NetSession = _session("PlayerB")
	var early: NetSession = _session("EarlyWatcher")
	await process_frame
	var all: Array[NetSession] = [relay, a, b, early]
	_check(relay.serve_relay(TEST_PORT_RELAY) == OK, "relay: could not listen")
	for s: NetSession in [a, b, early]:
		_check(s.join_relay("127.0.0.1", TEST_PORT_RELAY) == OK, "relay: %s could not connect" % s.name)
	_check(await _pump_all(all, func() -> bool: return a.connected() and b.connected() and early.connected(), 5000), "relay: no connection")
	a.create_room()
	_check(await _pump_all(all, func() -> bool: return a.room_code != "", 5000), "relay: no room")
	b.join_room(a.room_code)
	early.watch.watch_room(a.room_code.to_lower())
	_check(await _pump_all(all, func() -> bool: return b.local_player_id == 2 and early.watching, 5000),
		"relay: seat %d for the player; the watcher %s" % [b.local_player_id, "watches" if early.watching else "doesn't watch"])
	_check(a.human_players() == [1, 2], "relay: the watcher took a seat (%s)" % str(a.human_players()))
	var sc: Dictionary = MatchConfig.lan(_db, "twin_ridge", "us", "kp", 10000)
	var got: Dictionary = {}
	for s: NetSession in [b, early]:
		s.match_received.connect(func(cfg: Dictionary) -> void: got[s.name] = cfg)
	a.start_match({"scenario": sc, "seed": 77})
	_check(await _pump_all(all, func() -> bool: return got.size() == 2, 5000), "relay: the match reached %s only" % str(got.keys()))
	if not _failures.is_empty():
		for s: NetSession in all:
			s.close()
		return
	var heard: Array[String] = []
	early.chat.received.connect(func(pid: int, text: String) -> void: heard.append("%d:%s" % [pid, text]))
	var players_heard: Array[String] = []
	a.chat.received.connect(func(pid: int, text: String) -> void: players_heard.append("%d:%s" % [pid, text]))
	_check(not early.chat.send("I can see your base"), "relay: a watcher could chat")
	b.chat.send("good luck")
	_check(await _pump_all(all, func() -> bool: return heard.has("2:good luck"), 5000), "relay: the watcher didn't hear the players (%s)" % str(heard))
	_check(not players_heard.has("0:I can see your base"), "relay: a player heard the watcher")
	var desyncs: Array[int] = []
	for s: NetSession in all:
		s.desynced.connect(func(t: int, _m: int, _o: int) -> void: desyncs.append(t))
	var ra: SimRunner = _machine(a, sc, 1, 77)
	var rb: SimRunner = _machine(b, got[b.name]["scenario"], 2, 77)
	var rw: SimRunner = _machine(early, got[early.name]["scenario"], 0, 77)
	var runners: Array[SimRunner] = [ra, rb, rw]
	var target: int = 10 * SimWorld.TICK_RATE
	_check(await _play(all, runners, target), "relay: stuck at ticks %s" % str(runners.map(func(r: SimRunner) -> int: return r.world.tick)))
	# A late watcher: gets the match so far from a player and catches up.
	var late: NetSession = _session("LateWatcher")
	await process_frame
	all.append(late)
	_check(late.join_relay("127.0.0.1", TEST_PORT_RELAY) == OK, "relay: the late watcher could not connect")
	_check(await _pump_all(all, func() -> bool: return late.connected(), 5000), "relay: the late watcher got no connection")
	var snaps: Array[Dictionary] = []
	late.rejoin.snapshot_received.connect(func(snap: Dictionary) -> void: snaps.append(snap))
	late.watch.watch_room(a.room_code)
	_check(await _pump_all(all, func() -> bool:
		for r: SimRunner in runners:
			r.try_step()
		return not snaps.is_empty(), 5000), "relay: no snapshot reached the late watcher")
	if snaps.is_empty():
		for s: NetSession in all:
			s.close()
		return
	_check(late.watching and late.local_player_id == 0, "relay: the late watcher has a seat")
	var rl: SimRunner = _machine(late, snaps[0]["scenario"], 0, int(snaps[0]["seed"]))
	var catching := MatchRejoin.new()
	catching.session = late
	catching.begin(rl, snaps[0])
	var caught: bool = await _pump_all(all, func() -> bool:
		for r: SimRunner in runners:
			r.try_step()
		catching.advance(900)
		return catching.done(), 60000)
	_check(caught, "relay: the late watcher never caught up (at %d, the match at %d)" % [rl.world.tick, ra.world.tick])
	catching.finish()   # a watcher asks for no seat back
	runners.append(rl)
	var end_tick: int = ra.world.tick + 8 * SimWorld.TICK_RATE
	_check(await _play(all, runners, end_tick), "relay: stuck at ticks %s with the late watcher" % str(runners.map(func(r: SimRunner) -> int: return r.world.tick)))
	var names: Array[String] = ["player 1", "player 2", "early watcher", "late watcher"]
	for i: int in runners.size():
		_check(runners[i].world.state_hash() == ra.world.state_hash(), "relay: the %s sees a different match" % names[i])
	_check(desyncs.is_empty(), "relay: desync at %s" % str(desyncs))
	_check(not ra.ai_from.has(0) and ra.ai_players.size() == rb.ai_players.size(), "relay: a watcher changed the players' seats")
	# The players leave: the watchers hear the room is closed.
	var closed: Array[String] = []
	for s: NetSession in [early, late]:
		s.watch.room_closed.connect(func() -> void: closed.append(s.name))
	b.close()
	await _pump_all(all, func() -> bool: return relay.relay_rooms().players(a.room_code) == [1], 3000)
	a.close()
	_check(await _pump_all(all, func() -> bool: return closed.size() == 2, 5000), "relay: the watchers weren't told the room closed (%s)" % str(closed))
	_check(relay.relay_rooms().room_count() == 0, "relay: the room stayed open with only watchers in it")
	for s: NetSession in all:
		s.close()
	for r: SimRunner in runners:
		r.free()
	_finished.append("online")
