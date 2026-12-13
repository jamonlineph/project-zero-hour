extends SceneTree
## LAN multiplayer smoke test (P3-14a): two NetSessions in one process,
## connected over ENet on localhost. The host sends the match; each side's
## player is an AI; after 40 s of play both machines must agree tick for
## tick, with no desync reported. Then (P3-14b) a 2v2 over three machines:
## the host and two clients, the fourth seat a computer player every machine
## runs; all three must agree. Then one client drops out and a computer
## takes its seat on the other two, which must stay in step. Last (P3-15),
## two clients meet through a relay server by room code, play in step, and
## a computer takes over when one leaves. Chat lines (P4-24) cross the LAN
## and the relay, and a forged one is refused; a watcher (P4-24) joins the
## first match without a seat and stays in step. Run by tools/run_tests.sh.

const TEST_PORT: int = 7351
const TEST_PORT_2V2: int = 7352
const TEST_PORT_RELAY: int = 7353

var _db := ContentDb.new()
var _failures: PackedStringArray = []
var _rejoins_finished: int = 0   ## _rejoin runs that reached their end (a script error would cut one short)


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _side(session: NetSession, sc: Dictionary, me: int) -> SimRunner:
	var r := SimRunner.new()
	r.world = MatchSetup.build_from(_db, sc, 4242)
	r.players = [1, 2]
	r.local_players = [me]
	r.local_player_id = me
	var faction: String = str((sc["players"] as Array)[me - 1]["faction"])
	r.ai_players[me] = AiPlayer.from_preset(_db, faction + "_default", me)
	session.attach(r)
	r.start()
	return r


## Polls both sessions until `until` is true or `max_ms` passes.
func _pump(a: NetSession, b: NetSession, until: Callable, max_ms: int) -> bool:
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < max_ms:
		a.poll()
		b.poll()
		if until.call():
			return true
		await process_frame
	return false


func _run() -> void:
	_check(_db.load_all(), "content failed to load")
	var host := NetSession.new()
	host.name = "HostSession"
	var client := NetSession.new()
	client.name = "ClientSession"
	root.add_child(host)
	root.add_child(client)
	await process_frame
	_check(host.host(TEST_PORT) == OK, "could not host")
	_check(client.join("127.0.0.1", TEST_PORT) == OK, "could not join")
	_check(await _pump(host, client, func() -> bool: return host.connected() and client.connected(), 5000), "no connection")
	var received: Array[Dictionary] = []
	client.match_received.connect(func(cfg: Dictionary) -> void: received.append(cfg))
	# Watching (P4-24): a third device joins, gives up its seat to watch, and
	# gets the match like the players.
	var watcher := NetSession.new()
	watcher.name = "WatcherSession"
	root.add_child(watcher)
	await process_frame
	var three: Array[NetSession] = [host, client, watcher]
	_check(watcher.join("127.0.0.1", TEST_PORT) == OK, "the watcher could not join")
	_check(await _pump_all(three, func() -> bool: return watcher.local_player_id == 3, 5000), "the watcher got no seat first")
	watcher.watch.watch()
	_check(await _pump_all(three, func() -> bool: return watcher.watching and host.human_players() == [1, 2], 5000),
		"the watcher still has a seat (%s)" % str(host.human_players()))
	var watched: Array[Dictionary] = []
	watcher.match_received.connect(func(cfg: Dictionary) -> void: watched.append(cfg))
	var sc: Dictionary = MatchConfig.skirmish(_db, "twin_ridge", "us", 10000, false, "normal", "cn")
	(sc["players"] as Array)[1].erase("ai")
	host.start_match({"scenario": sc, "seed": 4242})
	_check(await _pump_all(three, func() -> bool: return not watched.is_empty(), 5000), "the watcher never got the match")
	_check(await _pump(host, client, func() -> bool: return not received.is_empty(), 5000), "the client never got the match")
	if not _failures.is_empty():
		_finish()
		return
	# Chat (P4-24): each side hears the other, in the right name, and not a forged one.
	var heard: Array[String] = []
	client.chat.received.connect(func(pid: int, text: String) -> void: heard.append("c%d:%s" % [pid, text]))
	host.chat.received.connect(func(pid: int, text: String) -> void: heard.append("h%d:%s" % [pid, text]))
	_check(host.chat.send("hello\nthere"), "the host couldn't send a chat line")
	_check(client.chat.send("gg"), "the client couldn't send a chat line")
	client.chat._line.rpc(1, "forged")   # the client pretending to be player 1
	_check(await _pump(host, client, func() -> bool: return heard.has("c1:hellothere") and heard.has("h2:gg"), 5000),
		"chat lines didn't arrive: %s" % str(heard))
	await _pump(host, client, func() -> bool: return false, 300)
	_check(not heard.has("h1:forged"), "the host accepted a line in another player's name")
	var desyncs: Array[int] = []
	host.desynced.connect(func(t: int, _m: int, _o: int) -> void: desyncs.append(t))
	client.desynced.connect(func(t: int, _m: int, _o: int) -> void: desyncs.append(t))
	var ra: SimRunner = _side(host, sc, 1)
	var rb: SimRunner = _side(client, received[0]["scenario"], 2)
	var rw := SimRunner.new()   # the watcher: every batch comes in, none goes out
	rw.world = MatchSetup.build_from(_db, watched[0]["scenario"] if not watched.is_empty() else sc, 4242)
	rw.players = [1, 2]
	rw.local_players = []
	rw.local_player_id = 1
	watcher.attach(rw)
	rw.start()
	var target: int = 40 * SimWorld.TICK_RATE
	var done: bool = await _pump_all(three, func() -> bool:
		while ra.world.tick < target and ra.try_step():
			pass
		while rb.world.tick < target and rb.try_step():
			pass
		while rw.world.tick < target and rw.try_step():
			pass
		return ra.world.tick >= target and rb.world.tick >= target and rw.world.tick >= target, 120000)
	_check(done, "stuck at ticks %d, %d and %d (watcher)" % [ra.world.tick, rb.world.tick, rw.world.tick])
	_check(ra.world.state_hash() == rb.world.state_hash(), "the two machines disagree")
	_check(rw.world.state_hash() == ra.world.state_hash(), "the watcher sees a different match")
	_check(rw.command_log.size() == ra.command_log.size(), "the watcher's command log differs")
	watcher.close()
	watcher.queue_free()
	_check(desyncs.is_empty(), "desync reported at %s" % str(desyncs))
	_check(ra.command_log.size() > 5, "the AIs gave almost no orders")
	# P3-14/15: the host measures round trips (once a second) and both sides
	# tune their delay.
	var tables: bool = await _pump(host, client, func() -> bool:
		return host.ping.table.has(2) and client.ping.table.has(1) and client.ping.table.has(2), 3000)
	_check(tables, "no round-trip table reached the players (%s, %s)" % [str(host.ping.table), str(client.ping.table)])
	for r: SimRunner in [ra, rb]:
		_check(r.local_delay >= DelayTuner.MIN_DELAY and r.local_delay <= DelayTuner.MAX_DELAY,
			"input delay %d is out of range" % r.local_delay)
	# P3-14b: a desync (forced here) is reported and saves a replay.
	host.replay_dir = "user://test_desync_replays"
	ra.world.get_player(1).credits += 1
	var forced: bool = await _pump(host, client, func() -> bool:
		while ra.world.tick < target + 3 * SimWorld.TICK_RATE and ra.try_step():
			pass
		while rb.world.tick < target + 3 * SimWorld.TICK_RATE and rb.try_step():
			pass
		return not desyncs.is_empty(), 60000)
	_check(forced, "a forced desync wasn't reported")
	_check(host.last_desync_replay != "" and FileAccess.file_exists(host.last_desync_replay), "no replay was saved on the desync")
	if host.last_desync_replay != "":
		DirAccess.remove_absolute(host.last_desync_replay)
	host.close()
	client.close()
	ra.free()
	rb.free()
	await _run_2v2()
	await _run_relay()
	_finish()


## P3-15: a relay and two clients; one creates a room, the other joins by
## its code; they play 20 s of a 1v1, then the joiner leaves.
func _run_relay() -> void:
	var relay := NetSession.new()
	relay.name = "Relay"
	var a := NetSession.new()
	a.name = "OnlineA"
	var b := NetSession.new()
	b.name = "OnlineB"
	for s: NetSession in [relay, a, b]:
		root.add_child(s)
	await process_frame
	var all: Array[NetSession] = [relay, a, b]
	_check(relay.serve_relay(TEST_PORT_RELAY) == OK, "relay: could not listen")
	_check(a.join_relay("127.0.0.1", TEST_PORT_RELAY) == OK and b.join_relay("127.0.0.1", TEST_PORT_RELAY) == OK, "relay: could not connect")
	_check(await _pump_all(all, func() -> bool: return a.connected() and b.connected(), 5000), "relay: no connection")
	a.create_room()
	_check(await _pump_all(all, func() -> bool: return a.room_code != "" and a.local_player_id == 1, 5000), "relay: no room was made")
	var refused: Array[bool] = []
	b.room_refused.connect(func() -> void: refused.append(true))
	b.join_room("ZZZZ" if a.room_code != "ZZZZ" else "YYYY")
	_check(await _pump_all(all, func() -> bool: return not refused.is_empty(), 5000), "relay: a wrong code wasn't refused")
	b.join_room(a.room_code.to_lower())
	_check(await _pump_all(all, func() -> bool: return b.local_player_id == 2 and a.human_players() == [1, 2], 5000),
		"relay: the joiner got seat %d; the room has %s" % [b.local_player_id, str(a.human_players())])
	var sc: Dictionary = MatchConfig.lan(_db, "twin_ridge", "us", "cn", 10000)
	var received: Array[Dictionary] = []
	b.match_received.connect(func(cfg: Dictionary) -> void: received.append(cfg))
	a.start_match({"scenario": sc, "seed": 99})
	_check(await _pump_all(all, func() -> bool: return not received.is_empty(), 5000), "relay: the match never arrived")
	if not _failures.is_empty():
		return
	var heard: Array[String] = []   # chat through the relay (P4-24)
	b.chat.received.connect(func(pid: int, text: String) -> void: heard.append("%d:%s" % [pid, text]))
	a.chat.send("over the relay")
	_check(await _pump_all(all, func() -> bool: return heard.has("1:over the relay"), 5000), "relay: chat didn't arrive (%s)" % str(heard))
	var desyncs: Array[int] = []
	var replaced: Array[int] = []
	a.desynced.connect(func(t: int, _m: int, _o: int) -> void: desyncs.append(t))
	b.desynced.connect(func(t: int, _m: int, _o: int) -> void: desyncs.append(t))
	a.player_replaced.connect(func(pid: int) -> void: replaced.append(pid))
	var ra: SimRunner = _side_2v2(a, sc, 1)
	var rb: SimRunner = _side_2v2(b, received[0]["scenario"], 2)
	var target: int = 20 * SimWorld.TICK_RATE
	var both: bool = await _pump_all(all, func() -> bool:
		for r: SimRunner in [ra, rb]:
			while r.world.tick < target and r.try_step():
				pass
		return ra.world.tick >= target and rb.world.tick >= target, 120000)
	_check(both, "relay: stuck at ticks %d and %d" % [ra.world.tick, rb.world.tick])
	_check(ra.world.state_hash() == rb.world.state_hash(), "relay: the two players disagree")
	_check(desyncs.is_empty(), "relay: desync at %s" % str(desyncs))
	var tables: bool = await _pump_all(all, func() -> bool:
		return a.ping.table.has(1) and a.ping.table.has(2) and b.ping.table.has(1), 3000)
	_check(tables, "relay: no round-trip table reached the room (%s, %s)" % [str(a.ping.table), str(b.ping.table)])
	b.close()
	var on: bool = await _pump_all([relay, a] as Array[NetSession], func() -> bool:
		while ra.world.tick < target * 2 and ra.try_step():
			pass
		return ra.world.tick >= target * 2, 120000)
	_check(on and replaced == [2], "relay: no computer took over the player who left (tick %d, %s)" % [ra.world.tick, str(replaced)])
	if _failures.is_empty():
		await _rejoin("relay", [relay, a] as Array[NetSession], [ra] as Array[SimRunner], 2, a.room_code,
			func(s: NetSession) -> Error: return s.join_relay("127.0.0.1", TEST_PORT_RELAY))
		_check(_rejoins_finished == 2, "relay rejoin: the check stopped early (a script error above)")
	for s: NetSession in all:
		s.close()
	ra.free()
	rb.free()


## P3-14/15: the player in `seat` comes back on a new connection (made by
## `connect`), catches up from a snapshot while the others play on (a tick a
## frame, about real time here), gets the seat back from the computer, and
## every machine agrees afterwards. `servers`: every session to keep polling.
func _rejoin(what: String, servers: Array[NetSession], runners: Array[SimRunner], seat: int, code: String,
		connect: Callable) -> void:
	var c := NetSession.new()
	c.name = "Rejoin_" + what
	root.add_child(c)
	await process_frame
	var all: Array[NetSession] = servers.duplicate()
	all.append(c)
	_check(connect.call(c) == OK, "%s rejoin: could not connect" % what)
	_check(await _pump_all(all, func() -> bool: return c.connected() and (code != "" or c.local_player_id != 0), 5000),
		"%s rejoin: no connection" % what)
	var snaps: Array[Dictionary] = []
	c.rejoin.snapshot_received.connect(func(snap: Dictionary) -> void: snaps.append(snap))
	c.rejoin.rejoin(code.to_lower(), seat)
	var step_all := func() -> void:
		for r: SimRunner in runners:
			r.try_step()
	_check(await _pump_all(all, func() -> bool:
		step_all.call()
		return not snaps.is_empty(), 5000), "%s rejoin: no snapshot of the match arrived" % what)
	if not _failures.is_empty():
		c.close()
		return
	var sc: Dictionary = snaps[0]["scenario"]
	var rc := SimRunner.new()
	rc.world = MatchSetup.build_from(_db, sc, int(snaps[0]["seed"]))
	rc.players = MatchConfig.human_ids(sc)
	rc.local_players = [seat]
	rc.local_player_id = seat
	rc.add_ai_from_scenario(_db, sc)
	c.attach(rc)
	rc.start()
	var catching := MatchRejoin.new()
	catching.session = c
	catching.begin(rc, snaps[0])
	var caught: bool = await _pump_all(all, func() -> bool:
		step_all.call()
		catching.advance(900)
		return catching.done(), 60000)
	_check(caught, "%s rejoin: never caught up (at tick %d, the match at %d)" % [what, rc.world.tick, runners[0].world.tick])
	var returned: Array[int] = []
	c.rejoin.player_returned.connect(func(pid: int) -> void: returned.append(pid))
	catching.finish()
	_check(await _pump_all(all, func() -> bool:
		step_all.call()
		rc.try_step()
		return returned == [seat], 10000), "%s rejoin: the seat wasn't handed back" % what)
	var everyone: Array[SimRunner] = runners.duplicate()
	everyone.append(rc)
	var end_tick: int = runners[0].world.tick + 6 * SimWorld.TICK_RATE
	var desyncs: Array[int] = []
	for s: NetSession in all:
		s.desynced.connect(func(t: int, _m: int, _o: int) -> void: desyncs.append(t))
	var on: bool = await _pump_all(all, func() -> bool:
		var there: bool = true
		for r: SimRunner in everyone:
			while r.world.tick < end_tick and r.try_step():
				pass
			there = there and r.world.tick >= end_tick
		return there, 60000)
	_check(on, "%s rejoin: stuck at ticks %s after the handback" % [what, str(everyone.map(func(r: SimRunner) -> int: return r.world.tick))])
	for r: SimRunner in runners:
		_check(r.world.state_hash() == rc.world.state_hash(), "%s rejoin: the returning player's match differs" % what)
		_check(not r.ai_players.has(seat) and not r.local_players.has(seat), "%s rejoin: a computer still plays seat %d" % [what, seat])
	_check(desyncs.is_empty(), "%s rejoin: desync at %s" % [what, str(desyncs)])
	_check(not rc.ai_players.has(seat), "%s rejoin: the returning player's machine still runs a computer in their seat" % what)
	c.close()
	rc.free()
	_rejoins_finished += 1


## P3-14b: host + two clients on a four-start map, the last seat AI-filled.
func _run_2v2() -> void:
	var sessions: Array[NetSession] = []
	for i: int in 3:
		var s := NetSession.new()
		s.name = "Session2v2_%d" % i
		root.add_child(s)
		sessions.append(s)
	await process_frame
	_check(sessions[0].host(TEST_PORT_2V2) == OK, "2v2: could not host")
	var seats: Array[int] = []
	for i: int in [1, 2]:
		sessions[i].seat_assigned.connect(func(pid: int) -> void: seats.append(pid))
		_check(sessions[i].join("127.0.0.1", TEST_PORT_2V2) == OK, "2v2: could not join")
		# One at a time, so the seats go in join order.
		_check(await _pump_all(sessions, func() -> bool: return seats.size() == i, 5000), "2v2: client %d got no seat" % i)
	_check(seats == [2, 3], "2v2: seats %s, not [2, 3]" % str(seats))
	_check(sessions[0].human_players() == [1, 2, 3], "2v2: the host sees players %s" % str(sessions[0].human_players()))
	var sc: Dictionary = MatchConfig.lan_2v2(_db, "pine_ridge", "us", "cn", 10000, sessions[0].human_players())
	_check(MatchConfig.human_ids(sc) == [1, 2, 3], "2v2: humans %s in the config" % str(MatchConfig.human_ids(sc)))
	var received: Array[Dictionary] = []
	for i: int in [1, 2]:
		sessions[i].match_received.connect(func(cfg: Dictionary) -> void: received.append(cfg))
	sessions[0].start_match({"scenario": sc, "seed": 777})
	_check(await _pump_all(sessions, func() -> bool: return received.size() == 2, 5000), "2v2: a client never got the match")
	if not _failures.is_empty():
		return
	var desyncs: Array[int] = []
	var runners: Array[SimRunner] = []
	for i: int in 3:
		sessions[i].desynced.connect(func(t: int, _m: int, _o: int) -> void: desyncs.append(t))
		var me: int = sessions[i].local_player_id
		runners.append(_side_2v2(sessions[i], sc if i == 0 else received[i - 1]["scenario"], me))
	var target: int = 20 * SimWorld.TICK_RATE
	var done: bool = await _pump_all(sessions, func() -> bool:
		var all_there: bool = true
		for r: SimRunner in runners:
			while r.world.tick < target and r.try_step():
				pass
			all_there = all_there and r.world.tick >= target
		return all_there, 180000)
	_check(done, "2v2: stuck at ticks %s" % str(runners.map(func(r: SimRunner) -> int: return r.world.tick)))
	var h: int = runners[0].world.state_hash()
	_check(runners[1].world.state_hash() == h and runners[2].world.state_hash() == h, "2v2: the three machines disagree")
	_check(desyncs.is_empty(), "2v2: desync reported at %s" % str(desyncs))
	var filled: bool = false
	for c: Dictionary in runners[0].command_log:
		filled = filled or int(c.get("player_id", 0)) == 4
	_check(filled, "2v2: the computer in seat 4 gave no orders")
	# P3-14b: the second client (seat 3) drops out; a computer takes the seat
	# on both remaining machines from the same tick, and they play on in step.
	var replaced: Array[int] = []
	sessions[1].player_replaced.connect(func(pid: int) -> void: replaced.append(pid))
	sessions[2].close()
	var left: Array[NetSession] = [sessions[0], sessions[1]]
	var target2: int = target + 20 * SimWorld.TICK_RATE
	var resumed: bool = await _pump_all(left, func() -> bool:
		for r: SimRunner in [runners[0], runners[1]]:
			while r.world.tick < target2 and r.try_step():
				pass
		return runners[0].world.tick >= target2 and runners[1].world.tick >= target2, 180000)
	_check(resumed, "2v2: stuck after a player left, at ticks %d and %d" % [runners[0].world.tick, runners[1].world.tick])
	_check(replaced == [3], "2v2: the client wasn't told seat 3 was taken over (%s)" % str(replaced))
	_check(runners[0].world.state_hash() == runners[1].world.state_hash(), "2v2: out of step after the takeover")
	_check(desyncs.is_empty(), "2v2: desync after the takeover at %s" % str(desyncs))
	var ai_orders: bool = false
	for c: Dictionary in runners[0].command_log:
		ai_orders = ai_orders or (int(c.get("player_id", 0)) == 3 and int(c.get("tick", 0)) > runners[0].ai_from.get(3, 1 << 30))
	_check(ai_orders, "2v2: the computer in seat 3 gave no orders after the takeover")
	# P3-14: the player in seat 3 joins the host again and gets the seat back.
	if _failures.is_empty():
		await _rejoin("LAN", [sessions[0], sessions[1]] as Array[NetSession], [runners[0], runners[1]] as Array[SimRunner], 3, "",
			func(s: NetSession) -> Error: return s.join("127.0.0.1", TEST_PORT_2V2))
		_check(_rejoins_finished == 1, "LAN rejoin: the check stopped early (a script error above)")
	for s: NetSession in sessions:
		s.close()
	for r: SimRunner in runners:
		r.free()


## A machine in the 2v2: an AI plays its human seat; seat 4 is a computer
## player that every machine runs (add_ai_from_scenario).
func _side_2v2(session: NetSession, sc: Dictionary, me: int) -> SimRunner:
	var r := SimRunner.new()
	r.world = MatchSetup.build_from(_db, sc, 777)
	r.scenario_data = sc   # as main.gd does: a rejoining player's snapshot needs it
	r.seed_value = 777
	r.players = MatchConfig.human_ids(sc)
	r.local_players = [me]
	r.local_player_id = me
	var faction: String = str((sc["players"] as Array)[me - 1]["faction"])
	r.ai_players[me] = AiPlayer.from_preset(_db, faction + "_default", me)
	r.add_ai_from_scenario(_db, sc)
	session.attach(r)
	r.start()
	return r


func _pump_all(sessions: Array[NetSession], until: Callable, max_ms: int) -> bool:
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < max_ms:
		for s: NetSession in sessions:
			s.poll()
		if until.call():
			return true
		await process_frame
	return false


func _finish() -> void:
	if _failures.is_empty():
		print("smoke_lan: ok")
		quit(0)
	else:
		for f: String in _failures:
			printerr("smoke_lan FAIL: ", f)
		quit(1)
