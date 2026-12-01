extends TestCase
# The replay viewer (P4-09): a saved replay is listed, plays back exactly as
# recorded (computers included, without them thinking again), stops at its
# end, takes no orders, and says when it stops matching.

const TEST_DIR: String = "user://test_replays/"

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _clean() -> void:
	var d := DirAccess.open(TEST_DIR)
	if d != null:
		for f: String in d.get_files():
			d.remove(f)


## Records `ticks` of a human-vs-computer match where the human gives orders.
func _record(ticks: int) -> SimRunner:
	var scenario: Dictionary = MatchConfig.skirmish(_content(), "twin_ridge", "us", 10000)
	var r := SimRunner.new()
	r.world = MatchSetup.build_from(_content(), scenario, 777)
	r.local_player_id = 1
	r.players = [1, 2]
	r.local_players = [1, 2]
	r.scenario_data = scenario
	r.seed_value = 777
	r.add_ai_from_scenario(_content(), scenario)
	r.start()
	for i: int in ticks:
		if i == 20:   # the human sends the engineer somewhere
			for id: int in r.world.entity_ids:
				var e: SimEntity = r.world.entities[id]
				if e.player_id == 1 and e.def_id.ends_with("_engineer"):
					r.submit(SimCommand.make_move([id], Fx.from_int(40), Fx.from_int(40)))
		r.try_step()
	return r


## A spectator runner set up to watch `data` (what main.gd does).
func _watch(data: Dictionary) -> Array:
	var viewer := ReplayViewer.new()
	var r := SimRunner.new()
	r.world = MatchSetup.build_from(_content(), ReplayViewer.scenario_of(_content(), data), int(data["seed"]))
	viewer.begin(r, data, _content())
	r.start()
	return [r, viewer]


func test_a_replay_plays_back_exactly_and_stops_at_its_end() -> void:
	var rec: SimRunner = _record(12 * SimWorld.TICK_RATE)
	var data: Dictionary = rec.make_replay().to_dict()
	var w: Array = _watch(data)
	var r: SimRunner = w[0]
	var viewer: ReplayViewer = w[1]
	assert_true(r.ai_players.is_empty(), "the computers think again instead of replaying")
	for i: int in 13 * SimWorld.TICK_RATE:   # a second past the end
		r.try_step()
	assert_eq(r.world.tick, rec.world.tick, "playback didn't stop at the replay's end")
	assert_true(viewer.finished())
	assert_eq(r.world.state_hash(), rec.world.state_hash(), "the replay played out differently")
	assert_eq(viewer.desync_tick, -1)
	assert_false(viewer.content_differs)
	rec.free()
	r.free()


func test_a_spectator_gives_no_orders() -> void:
	var rec: SimRunner = _record(3 * SimWorld.TICK_RATE)
	var w: Array = _watch(rec.make_replay().to_dict())
	var r: SimRunner = w[0]
	var before: int = r.command_log.size()
	r.submit(SimCommand.make_stop([1]))
	assert_eq(r._outbox.size(), 0, "a spectator's order was queued")
	assert_eq(r.command_log.size(), before)
	rec.free()
	r.free()


func test_it_says_when_the_replay_stops_matching() -> void:
	var rec: SimRunner = _record(4 * SimWorld.TICK_RATE)
	var data: Dictionary = rec.make_replay().to_dict()
	var checkpoints: Dictionary = data["checkpoints"]
	checkpoints[str(2 * SimWorld.TICK_RATE)] = 12345   # as if recorded by another version
	data["content_hash"] = 1
	var w: Array = _watch(data)
	var r: SimRunner = w[0]
	var viewer: ReplayViewer = w[1]
	assert_true(viewer.content_differs)
	for i: int in 4 * SimWorld.TICK_RATE:
		r.try_step()
	assert_eq(viewer.desync_tick, 2 * SimWorld.TICK_RATE)
	rec.free()
	r.free()


func test_speed_cycles_and_the_clock_reads_minutes() -> void:
	var rec: SimRunner = _record(2 * SimWorld.TICK_RATE)
	var w: Array = _watch(rec.make_replay().to_dict())
	var viewer: ReplayViewer = w[1]
	var seen: Array[float] = []
	for i: int in 4:
		seen.append(viewer.next_speed())
	assert_eq(seen, [2.0, 4.0, 8.0, 1.0] as Array[float])
	assert_eq(viewer.position_text(), "0:00 / 0:02")
	rec.free()
	(w[0] as SimRunner).free()


func test_jumping_ahead_lands_on_the_same_state_quietly() -> void:
	var rec: SimRunner = _record(6 * SimWorld.TICK_RATE)
	var data: Dictionary = rec.make_replay().to_dict()
	var w: Array = _watch(data)
	var r: SimRunner = w[0]
	var viewer: ReplayViewer = w[1]
	var steady: SimRunner = _watch(data)[0]
	for i: int in 2 * SimWorld.TICK_RATE + 3:
		steady.try_step()
	r.paused = false
	viewer.skip(2)
	assert_true(viewer.skipping() and r.paused, "playback didn't hold still for the jump")
	var frames: int = 0
	while not viewer.advance_skip(10) and frames < 100:
		frames += 1
	assert_true(frames >= 2, "the jump didn't spread over frames")
	assert_false(viewer.skipping())
	assert_false(r.paused, "playback didn't carry on after the jump")
	assert_eq(r.world.tick, 2 * SimWorld.TICK_RATE)
	assert_true(r.pending_events.is_empty(), "the skipped ticks' events would all play at once")
	for i: int in 3:
		r.try_step()
	assert_eq(r.world.state_hash(), steady.world.state_hash(), "the jump changed the match")
	viewer.skip(600)   # past the end: stops there
	while not viewer.advance_skip():
		pass
	assert_true(viewer.finished())
	rec.free()
	r.free()
	steady.free()


func test_saved_replays_are_listed_newest_first() -> void:
	ReplayViewer.dir = TEST_DIR
	_clean()
	var rec: SimRunner = _record(2 * SimWorld.TICK_RATE)
	assert_eq(rec.make_replay().save(TEST_DIR + "replay_100.json"), OK)
	assert_eq(rec.make_replay().save(TEST_DIR + "replay_200.json"), OK)
	var junk := FileAccess.open(TEST_DIR + "notes.json", FileAccess.WRITE)
	junk.store_string("[1, 2]")
	junk.close()
	var listed: Array[Dictionary] = ReplayViewer.list()
	assert_eq(listed.size(), 2, "a file that isn't a replay was listed")
	assert_true(str(listed[0]["path"]).ends_with("replay_200.json"))
	assert_eq(str(listed[0]["map"]), "twin_ridge")
	assert_eq(int(listed[0]["seconds"]), 2)
	assert_false(ReplayViewer.read(str(listed[1]["path"])).is_empty())
	_clean()
	ReplayViewer.dir = "user://replays/"
	rec.free()
