extends TestCase
# Radar alerts (RadarAlerts): damage to our units or buildings marks the spot
# for the minimap and the jump key; nearby hits join one alert.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world() -> SimWorld:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "us", 10000, false, "normal", "kp")
	return MatchSetup.build_from(_content(), sc, 3)


func test_damage_to_our_units_raises_an_alert_there() -> void:
	var w: SimWorld = _world()
	var radar := RadarAlerts.new()
	var tank: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(120), Fx.from_int(80)))
	assert_false(radar.observe(w, 1, 0), "an alert before any damage")
	tank.hp -= 50
	assert_false(radar.observe(w, 1, 100), "scanned again before SCAN_MS")
	assert_true(radar.observe(w, 1, 300), "no alert after damage")
	var at: Variant = radar.next_jump()
	assert_true(at is Vector3 and (at as Vector3).distance_to(Vector3(120, 0, 80)) < 1.0, "the jump doesn't go to the tank")
	assert_eq(radar.pings(300).size(), 1)
	assert_eq(radar.pings(300 + RadarAlerts.PING_MS).size(), 0, "the ping should fade")
	assert_true(radar.has_fresh(300))


func test_the_enemy_taking_damage_raises_nothing() -> void:
	var w: SimWorld = _world()
	var radar := RadarAlerts.new()
	var enemy: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("kp_mbt"), 2, Fx.from_int(120), Fx.from_int(80)))
	radar.observe(w, 1, 0)
	enemy.hp -= 50
	assert_false(radar.observe(w, 1, 300))


func test_nearby_hits_join_one_alert_and_far_ones_add_another() -> void:
	var w: SimWorld = _world()
	var radar := RadarAlerts.new()
	var a: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(120), Fx.from_int(80)))
	var b: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(130), Fx.from_int(80)))
	var far: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(200), Fx.from_int(200)))
	radar.observe(w, 1, 0)
	a.hp -= 10
	b.hp -= 10
	radar.observe(w, 1, 300)
	assert_eq(radar.alerts.size(), 1, "two tanks 10 m apart made two alerts")
	far.hp -= 10
	radar.observe(w, 1, 600)
	assert_eq(radar.alerts.size(), 2)
	# The jump key goes to the newest first, then back through older ones.
	assert_true((radar.next_jump() as Vector3).distance_to(Vector3(200, 0, 200)) < 1.0)
	assert_true((radar.next_jump() as Vector3).x < 140.0)


func test_deaths_from_events_raise_alerts() -> void:
	var radar := RadarAlerts.new()
	var events: Array[Dictionary] = [{"type": "died", "player": 1, "x": Fx.from_int(50), "y": Fx.from_int(60), "def_id": "us_mbt"},
		{"type": "died", "player": 2, "x": Fx.from_int(10), "y": Fx.from_int(10), "def_id": "kp_mbt"}]
	assert_true(radar.observe_deaths(events, 1, 0))
	assert_eq(radar.alerts.size(), 1, "an enemy's death raised our alert")
