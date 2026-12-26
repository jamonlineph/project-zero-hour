extends TestCase
# Models pass 3 (P4-20): each faction's buildings in its own architecture,
# gun recoil, aircraft banking, scaffolding while a building goes up, and
# dishes and smoke stacks on finished ones.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world() -> SimWorld:
	var w := SimWorld.new(9, 200, 200)
	w.content = _content()
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	return w


func test_each_faction_builds_in_its_own_style() -> void:
	var signature: Dictionary = {"us": "curtain_wall", "cn": "camo_net", "ph": "canopy", "eu": "solar_0"}
	for f: String in signature:
		var def: BuildingDef = _content().get_building(f + "_command_hq")
		var model: Node3D = ModAssets.load_model(def.model_path)
		assert_true(model != null, "%s has no headquarters model" % f)
		if model == null:
			continue
		for other: String in signature:
			var found: bool = model.find_child(str(signature[other]) + "*", true, false) != null
			assert_eq(found, other == f, "%s's headquarters %s %s's %s" % [f, "lacks" if other == f else "has", other, signature[other]])
		model.free()


func test_a_gun_kicks_back_and_returns() -> void:
	var w := _world()
	var gv := GameView.new()
	gv.setup(w, _content())
	var id: int = w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(50), Fx.from_int(50))
	gv.sync(0.0)
	var v: UnitView = gv.get_view(id)
	assert_true(v.vehicle_motion != null and v.vehicle_motion.barrel != null, "a tank has no barrel to move")
	var rest: Vector3 = v.vehicle_motion.barrel.position
	v.recoil()
	v.vehicle_motion.step(w.get_entity(id), 0.05)
	assert_true(v.vehicle_motion.barrel.position.distance_to(rest) > 0.1, "the barrel didn't kick back")
	for i: int in 10:
		v.vehicle_motion.step(w.get_entity(id), 0.05)
	assert_true(v.vehicle_motion.barrel.position.distance_to(rest) < 0.001, "the barrel didn't come back")
	gv.free()


func test_aircraft_bank_into_turns() -> void:
	var w := _world()
	var gv := GameView.new()
	gv.setup(w, _content())
	var id: int = w.spawn_unit(_content().get_unit("us_attack_heli"), 1, Fx.from_int(50), Fx.from_int(50))
	gv.sync(0.0)
	var v: UnitView = gv.get_view(id)
	assert_true(v.vehicle_motion != null and v.vehicle_motion.max_bank > 0.0)
	var e: SimEntity = w.get_entity(id)
	e.prev_facing = 0
	e.facing = Fx.ANGLE_FULL / 64   # turning
	for i: int in 20:
		v.vehicle_motion.step(e, 0.05)
	assert_true(absf(v.vehicle_motion.bank) > 0.2, "it doesn't lean into the turn")
	e.prev_facing = e.facing
	for i: int in 40:
		v.vehicle_motion.step(e, 0.05)
	assert_true(absf(v.vehicle_motion.bank) < 0.05, "it doesn't level out")
	var tank: int = w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(80), Fx.from_int(50))
	gv.sync(0.0)
	assert_eq(gv.get_view(tank).vehicle_motion.max_bank, 0.0, "tanks lean")
	gv.free()


func test_a_building_goes_up_in_scaffolding_then_comes_alive() -> void:
	var w := _world()
	var gv := GameView.new()
	gv.setup(w, _content())
	var def: BuildingDef = _content().get_building("cn_power_plant")
	var id: int = w.spawn_building(def, 1, 40, 40, false)
	gv.sync(0.0)
	var v: UnitView = gv.get_view(id)
	var motion: BuildingMotion = v.building_motion
	assert_true(motion != null, "a building has no motion")
	motion.update(0.1)
	assert_true(motion.scaffold.visible, "no scaffold while it's built")
	assert_false(motion.stacks.is_empty(), "the power plant's stacks weren't found")
	w.get_entity(id).building.built = true
	gv.sync(0.0)
	motion.update(0.1)
	assert_false(motion.scaffold.visible, "the scaffold stayed up")
	var hq: int = w.spawn_building(_content().get_building("us_command_hq"), 1, 70, 40, true)
	gv.sync(0.0)
	var dish_motion: BuildingMotion = gv.get_view(hq).building_motion
	assert_false(dish_motion.dishes.is_empty(), "the headquarters' dish wasn't found")
	var before: float = dish_motion.dishes[0].rotation.y
	dish_motion.update(0.5)
	assert_true(absf(dish_motion.dishes[0].rotation.y - before) > 0.2, "the dish doesn't turn")
	gv.free()
