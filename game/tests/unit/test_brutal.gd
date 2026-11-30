extends TestCase
# The Brutal difficulty (P4-09): the computer plays tighter than Hard and
# its player earns a quarter more from trucks and income buildings.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world(level: String) -> SimWorld:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "us", 10000, false, level, "kp")
	return MatchSetup.build_from(_content(), sc, 5)


func test_only_brutal_computers_earn_more() -> void:
	var w: SimWorld = _world("brutal")
	assert_eq(w.get_player(2).income_percent, MatchSetup.BRUTAL_INCOME_PERCENT)
	assert_eq(w.get_player(1).income_percent, 100, "the human got the computer's bonus")
	assert_eq(_world("hard").get_player(2).income_percent, 100)


func test_income_buildings_pay_the_bonus() -> void:
	var def: BuildingDef = null
	for id: String in _content().buildings:
		if _content().buildings[id].income > 0:
			def = _content().buildings[id]
			break
	assert_true(def != null, "no building with income to test with")
	var paid: Dictionary = {}
	for level: String in ["hard", "brutal"]:
		var w: SimWorld = _world(level)
		var site: int = w.spawn_building(def, 2, 6, 6, true)
		assert_true(w.get_entity(site) != null, "the income building wasn't placed")
		var before: int = w.get_player(2).credits
		var got: int = 0
		for i: int in 70 * SimWorld.TICK_RATE:
			w.step()
			for ev: Dictionary in w.events:
				if ev["type"] == "income" and int(ev["player"]) == 2 and ev.has("id"):
					got += int(ev["amount"])
		paid[level] = got
		assert_true(w.get_player(2).credits >= before, "credits went down")
	assert_true(paid["hard"] > 0, "the income building paid nothing")
	assert_eq(paid["brutal"], (paid["hard"] * MatchSetup.BRUTAL_INCOME_PERCENT) / 100)


func test_brutal_plays_tighter_than_hard() -> void:
	var hard: AiPlayer = AiPlayer.from_preset(_content(), "kp_default", 2, "hard")
	var brutal: AiPlayer = AiPlayer.from_preset(_content(), "kp_default", 2, "brutal")
	assert_eq(brutal.difficulty, "brutal")
	assert_true(brutal.think_interval <= hard.think_interval)
	assert_true(brutal.max_gatherers > hard.max_gatherers)
	assert_true(brutal.first_attack_tick <= hard.first_attack_tick)


func test_old_scenarios_hash_as_before() -> void:
	# A player at 100% adds nothing to the hash, so golden replays stay valid.
	var w: SimWorld = _world("normal")
	var h: int = w.state_hash()
	w.get_player(2).income_percent = 125
	assert_true(w.state_hash() != h)
	w.get_player(2).income_percent = 100
	assert_eq(w.state_hash(), h)
