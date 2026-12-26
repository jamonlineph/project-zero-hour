extends TestCase
# The score screen's counts (MatchStats): units and buildings built and lost,
# enemies destroyed, credits earned and powers used, from the sim's events.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world() -> SimWorld:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "us", 10000, false, "normal", "cn")
	return MatchSetup.build_from(_content(), sc, 3)


func test_kills_count_for_both_sides() -> void:
	var w: SimWorld = _world()
	var stats := MatchStats.new()
	var tank: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(120), Fx.from_int(100)))
	var squad: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("cn_infantry_squad"), 2, Fx.from_int(126), Fx.from_int(100)))
	w.events.clear()
	w.apply_damage(squad, 1000000, "anti_tank", tank.id)
	stats.observe(w, w.events)
	assert_eq(stats.get_stat(2, "units_lost"), 1)
	assert_eq(stats.get_stat(1, "destroyed"), 1)
	assert_eq(stats.get_stat(1, "units_lost"), 0)


func test_production_income_and_powers_count() -> void:
	var w: SimWorld = _world()
	var stats := MatchStats.new()
	var events: Array[Dictionary] = [
		{"type": "produced", "player": 1, "def_id": "us_mbt"},
		{"type": "produced", "player": 1, "def_id": "us_mbt"},
		{"type": "built", "player": 2, "def_id": "cn_barracks"},
		{"type": "income", "player": 1, "amount": 300},
		{"type": "income", "player": 1, "amount": 200},
		{"type": "power_used", "player": 2, "power": "x"},
		{"type": "income", "player": 0, "amount": 999},
	]
	stats.observe(w, events)
	assert_eq(stats.get_stat(1, "units_built"), 2)
	assert_eq(stats.get_stat(2, "buildings_built"), 1)
	assert_eq(stats.get_stat(1, "credits"), 500)
	assert_eq(stats.get_stat(2, "powers"), 1)
	assert_true(not stats.per_player.has(0), "neutral events were counted")


func test_the_table_has_a_row_per_player() -> void:
	var w: SimWorld = _world()
	var stats := MatchStats.new()
	stats.add(1, "units_built", 4)
	var grid: GridContainer = stats.table(w, 1)
	assert_eq(grid.columns, MatchStats.KEYS.size() + 1)
	assert_eq(grid.get_child_count(), grid.columns * 3, "a header and two players")
	assert_eq((grid.get_child(grid.columns + 1) as Label).text, "4", "player 1's units built")
	grid.free()
