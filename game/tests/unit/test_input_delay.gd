extends TestCase
# Adaptive input delay (P3-14/15): DelayTuner picks a delay from round-trip
# times; a runner whose local player changes delay mid-match stays in step
# with the others (gaps filled with empty batches, nothing sealed twice).

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func test_the_needed_delay_grows_with_the_round_trip() -> void:
	assert_eq(DelayTuner.needed(1, 1), DelayTuner.MIN_DELAY, "a LAN needs only the minimum")
	assert_eq(DelayTuner.needed(150, 150), 4, "150 ms round trips: 180 ms one way is 3 ticks, plus 1")
	assert_true(DelayTuner.needed(400, 100) > DelayTuner.needed(150, 150))
	assert_eq(DelayTuner.needed(5000, 5000), DelayTuner.MAX_DELAY)


func test_the_delay_goes_up_at_once_and_down_slowly() -> void:
	var tuner := DelayTuner.new()
	assert_eq(tuner.delay, NetSession.INPUT_DELAY)
	assert_eq(tuner.update(300, 300), DelayTuner.needed(300, 300), "a slow link didn't raise it at once")
	var high: int = tuner.delay
	for i: int in DelayTuner.DOWN_AFTER - 1:
		assert_eq(tuner.update(2, 2), high, "it came down before %d calm updates" % DelayTuner.DOWN_AFTER)
	assert_eq(tuner.update(2, 2), high - 1, "one step down after the calm updates")
	# One slow sample in between starts the count again.
	tuner.update(2, 2)
	tuner.update(DelayTuner.MARGIN_MS * 0, 0)
	tuner.update(300, 300)
	assert_eq(tuner.delay, high, "a spike didn't push it back up")


func test_a_player_changing_delay_mid_match_stays_in_step() -> void:
	var a := _runner(1)
	var b := _runner(2)
	a.batch_sealed.connect(func(p: int, t: int, cmds: Array[SimCommand]) -> void: b.receive_batch(p, t, _copy(cmds)))
	b.batch_sealed.connect(func(p: int, t: int, cmds: Array[SimCommand]) -> void: a.receive_batch(p, t, _copy(cmds)))
	a.start()
	b.start()
	var blue: Array[int] = _armed(a.world, 1)
	var red: Array[int] = _armed(b.world, 2)
	var sent: int = 0
	var stalls: int = 0
	while a.world.tick < 150 or b.world.tick < 150:
		var tick: int = a.world.tick
		if tick == 20:
			a.local_delay = 7       # a slow link: 4 ticks of empty batches fill the gap
		elif tick == 70:
			a.local_delay = 2       # a fast one: commands wait until sealing catches up
		if tick % 9 == 0 and a.world.tick < 140 and a.world.tick == b.world.tick:
			a.submit(SimCommand.make_attack_move(blue, Fx.from_int(20 + tick % 30), Fx.from_int(60)))
			b.submit(SimCommand.make_attack_move(red, Fx.from_int(40 - tick % 20), Fx.from_int(60)))
			sent += 2
		var stepped: bool = false
		if a.world.tick < 150 and a.try_step():
			stepped = true
		if b.world.tick < 150 and b.try_step():
			stepped = true
		if not stepped:
			stalls += 1
			assert_true(stalls < 50, "the two machines are stuck at ticks %d and %d" % [a.world.tick, b.world.tick])
			if stalls >= 50:
				break
	assert_eq(a.world.state_hash(), b.world.state_hash(), "the machines disagree after the delay changes")
	assert_eq(a.command_log.size(), sent, "a command was lost or ran twice")
	assert_eq(b.command_log.size(), sent)
	a.free()
	b.free()


func test_computer_seats_keep_the_shared_delay() -> void:
	var r := _runner(1)
	r.players = [1, 2]
	r.local_players = [1, 2]
	r.ai_players[2] = AiPlayer.from_preset(_content(), "kp_default", 2)
	r.local_delay = 6
	r.start()
	var sealed: Dictionary[int, Array] = {1: [], 2: []}
	r.batch_sealed.connect(func(p: int, t: int, _c: Array[SimCommand]) -> void: sealed[p].append(t))
	r.try_step()
	assert_eq(sealed[2], [r.world.tick - 1 + r.input_delay], "the computer seat used this machine's delay")
	assert_true(sealed[1].has(r.world.tick - 1 + 6), "the local seat didn't use its own delay")
	r.free()


func _runner(me: int) -> SimRunner:
	var r := SimRunner.new()
	r.world = MatchSetup.build(_content(), "sandbox", 99)
	r.players = [1, 2]
	r.local_players = [me]
	r.local_player_id = me
	r.input_delay = 3
	return r


## What crosses the network: fresh copies, as the other machine would get.
func _copy(cmds: Array[SimCommand]) -> Array[SimCommand]:
	var out: Array[SimCommand] = []
	for c: SimCommand in cmds:
		out.append(SimCommand.from_dict(c.to_dict()))
	return out


func _armed(world: SimWorld, player: int) -> Array[int]:
	var ids: Array[int] = []
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.player_id == player and e.mover != null and not e.weapons.is_empty():
			ids.append(id)
	return ids
