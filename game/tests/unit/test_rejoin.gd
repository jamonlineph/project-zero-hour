extends TestCase
# Rejoining a running match (P3-15), without the network: player 2's machine
# drops out, a computer takes the seat on player 1's machine, then player 2
# comes back on a fresh machine, catches up from player 1's snapshot
# (MatchRejoin) and gets the seat back at an agreed tick (hand_back). The
# two machines must end up in the same state. smoke_lan does the same
# through a real relay.

const SEED: int = 4242

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func test_a_returning_player_catches_up_and_takes_the_seat_back() -> void:
	var sc: Dictionary = MatchConfig.lan(_content(), "twin_ridge", "us", "cn", 10000)
	var a: SimRunner = _machine(sc, 1, true)
	var b: SimRunner = _machine(sc, 2, true)
	var links: Array = [_link(a, b), _link(b, a)]
	_run([a, b], 150)
	# Player 2's connection drops: a computer takes seat 2 from the tick after
	# the last batch player 1 got from them.
	_unlink(links)
	var from_tick: int = int(a.get_meta("last_from_2", -1)) + 1
	var faction: String = a.world.get_player(2).faction
	a.take_over(2, from_tick, AiPlayer.from_preset(_content(), faction + "_default", 2))
	_run([a], 320)
	# Back on a fresh machine: it catches up from player 1's snapshot while
	# player 1 plays on.
	var snapshot: Dictionary = MatchRejoin.snapshot_of(a)
	var c: SimRunner = _machine(snapshot["scenario"], 2, false)
	links = [_link(a, c), _link(c, a)]
	var catching := MatchRejoin.new()
	catching.begin(c, snapshot)
	var guard: int = 0
	while not catching.done():
		a.try_step()
		catching.advance(200)
		guard += 1
		assert_true(guard < 2000, "never caught up (at %d, player 1 at %d)" % [c.world.tick, a.world.tick])
		if guard >= 2000:
			return
	assert_true(c.ai_from.has(2), "the computer isn't in the returning player's seat yet")
	# The relay's handback tick: past everything player 1 has sealed.
	var back: int = a.world.tick + DelayTuner.MAX_DELAY + a.input_delay + 10
	assert_true(a.hand_back(2, back), "player 1's machine had already run the handback tick")
	assert_true(c.hand_back(2, back), "the returning machine had already run the handback tick")
	_run([a, c], back + 3 * SimWorld.TICK_RATE)
	assert_eq(c.world.tick, a.world.tick)
	assert_eq(c.world.state_hash(), a.world.state_hash(), "the returning player's match differs")
	assert_false(a.ai_players.has(2) or a.local_players.has(2), "player 1's machine still plays seat 2")
	assert_false(c.ai_players.has(2), "a computer still plays the returning player's seat")
	for t: int in c.hash_log:
		if a.hash_log.has(t):
			assert_eq(c.hash_log[t], a.hash_log[t], "the machines disagreed at tick %d" % t)
	assert_eq(a.seat_events.size(), 2, "one takeover and one handback")
	_unlink(links)
	for r: SimRunner in [a, b, c]:
		r.free()


func test_the_seat_comes_back_only_from_the_agreed_tick() -> void:
	var r: SimRunner = _machine(MatchConfig.lan(_content(), "twin_ridge", "us", "cn", 10000), 1, true)
	r.local_players = [1, 2]
	r.take_over(2, 0, AiPlayer.from_preset(_content(), "cn_default", 2))
	_run([r], 40)
	assert_true(r.ai_holds(2, 40))
	assert_true(r.hand_back(2, 60))
	assert_true(r.ai_holds(2, 59), "a computer seals the ticks before the handback")
	assert_false(r.ai_holds(2, 60), "from the handback tick the seat is the player's")
	assert_false(r.hand_back(1, 70), "a seat no computer holds can't be handed back")
	for i: int in 30:
		r.try_step()
	assert_eq(r.world.tick, 60, "the runner should run up to the handback tick, then wait for player 2")
	r.free()


## One machine: `me` is the local seat. Like smoke_lan, an AI plays the local
## seat when `ai_seat` (so the match has orders in it).
func _machine(sc: Dictionary, me: int, ai_seat: bool) -> SimRunner:
	var r := SimRunner.new()
	r.world = MatchSetup.build_from(_content(), sc, SEED)
	r.scenario_data = sc
	r.seed_value = SEED
	r.players = MatchConfig.human_ids(sc)
	r.local_players = [me]
	r.local_player_id = me
	r.input_delay = 3
	if ai_seat:
		r.ai_players[me] = AiPlayer.from_preset(_content(), str((sc["players"] as Array)[me - 1]["faction"]) + "_default", me)
	r.add_ai_from_scenario(_content(), sc)
	r.start()
	return r


## Sends `from`'s own batches to `to`, as NetSession does: only the local
## seat's, never while a computer holds it, and ignored when a computer
## holds that seat at the other end.
func _link(from: SimRunner, to: SimRunner) -> Callable:
	var send := func(p: int, t: int, cmds: Array[SimCommand]) -> void:
		if p != from.local_player_id or from.ai_holds(p, t) or to.ai_holds(p, t):
			return
		var copies: Array[SimCommand] = []
		for c: SimCommand in cmds:
			copies.append(SimCommand.from_dict(c.to_dict()))
		to.set_meta("last_from_%d" % p, maxi(int(to.get_meta("last_from_%d" % p, -1)), t))
		to.receive_batch(p, t, copies)
	from.batch_sealed.connect(send)
	return func() -> void: from.batch_sealed.disconnect(send)


func _unlink(links: Array) -> void:
	for l: Callable in links:
		l.call()
	links.clear()


## Steps every runner (taking turns) until all reach `tick`.
func _run(runners: Array, tick: int) -> void:
	var stalls: int = 0
	while runners.any(func(r: SimRunner) -> bool: return r.world.tick < tick):
		var moved: bool = false
		for r: SimRunner in runners:
			if r.world.tick < tick and r.try_step():
				moved = true
		stalls = 0 if moved else stalls + 1
		if stalls > 10:
			assert_true(false, "stuck at %s" % str(runners.map(func(r: SimRunner) -> int: return r.world.tick)))
			return
