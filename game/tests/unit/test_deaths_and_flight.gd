extends TestCase
# Deaths and wrecks (P4-12b): tanks burn or lose their turret, light vehicles
# roll over, aircraft fly at height and crash when shot down, buildings
# collapse into rubble.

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


func _view(w: SimWorld) -> GameView:
	var gv := GameView.new()
	gv.setup(w, _content())
	(Engine.get_main_loop() as SceneTree).root.add_child(gv)
	return gv


## Spawns units of `unit_id` until one has an id of the wanted parity.
func _spawn_with_parity(w: SimWorld, unit_id: String, odd: bool, x: int) -> SimEntity:
	for i: int in 4:
		var e: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit(unit_id), 1, Fx.from_int(x + i * 6), Fx.from_int(60)))
		if (e.id % 2 == 1) == odd:
			return e
	return null


func _kill(w: SimWorld, gv: GameView, e: SimEntity) -> void:
	w.apply_damage(e, 100000000, "anti_air" if e.armor_class == "aircraft" else "high_explosive", 0)
	w.step()
	gv.sync(0.0)


func test_each_kind_of_unit_has_its_way_to_go() -> void:
	assert_eq(Wreck.style_for(true, false, false, false, 3), Wreck.Style.COLLAPSE)
	assert_eq(Wreck.style_for(false, true, true, false, 3), Wreck.Style.CRASH)
	assert_eq(Wreck.style_for(false, false, true, false, 3), Wreck.Style.TURRET_POP)
	assert_eq(Wreck.style_for(false, false, true, false, 4), Wreck.Style.HULK)
	assert_eq(Wreck.style_for(false, false, false, true, 5), Wreck.Style.ROLL)
	assert_eq(Wreck.style_for(false, false, false, true, 6), Wreck.Style.HULK)
	assert_eq(Wreck.style_for(false, false, false, false, 7), Wreck.Style.HULK, "a heavy vehicle without a turret rolls or pops")


func test_helicopters_fly_and_park_on_the_pad() -> void:
	var w := _world()
	var gv := _view(w)
	var heli: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_attack_heli"), 1, Fx.from_int(50), Fx.from_int(50)))
	var tank: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(80), Fx.from_int(50)))
	gv.sync(0.0)
	var v: UnitView = gv.get_view(heli.id)
	assert_true(v.flight != null, "a helicopter doesn't fly")
	assert_true(gv.get_view(tank.id).flight == null, "a tank flies")
	assert_true(absf(v.lift() - FlightLook.HELI_M) < 0.01, "a helicopter isn't at its flying height")
	assert_true(v.status.position.y > v.lift(), "the health bar is below the helicopter")
	assert_true(v.get_node_or_null("FlightShadow") != null, "no shadow under it")
	assert_true(absf(gv.air_lift_at(50.0, 50.0) - FlightLook.HELI_M) < 0.01, "shots don't find it in the air")
	assert_eq(gv.air_lift_at(80.0, 50.0), 0.0, "a tank counts as flying")
	heli.aircraft.docked = true   # parked at its airbase
	for i: int in 40:
		v.flight.step(heli, 0.1)
	assert_true(absf(v.lift() - FlightLook.PARKED_AIRCRAFT_M) < 0.01, "it doesn't settle onto the pad")
	heli.aircraft.docked = false
	v.flight.step(heli, 0.5)
	assert_true(v.lift() > FlightLook.PARKED_AIRCRAFT_M + 1.0, "it doesn't take off again")
	gv.free()


func test_a_tank_can_lose_its_turret() -> void:
	var w := _world()
	var gv := _view(w)
	var tank: SimEntity = _spawn_with_parity(w, "us_mbt", true, 40)
	gv.sync(0.0)
	var v: UnitView = gv.get_view(tank.id)
	var turret: Node3D = v._turret
	var rest: Vector3 = turret.position
	_kill(w, gv, tank)
	assert_true(v.wreck != null and v.wreck.style == Wreck.Style.TURRET_POP, "the tank didn't lose its turret")
	v.wreck.step(Wreck.POP_SECONDS * 0.5)
	assert_true(turret.position.y > rest.y + 2.0, "the turret wasn't blown upward")
	v.wreck.step(Wreck.POP_SECONDS * 0.6)
	assert_true(turret.position.distance_to(rest) > 1.5, "the turret didn't land away from the hull")
	assert_true(turret.position.y < rest.y, "the turret is still in the air")
	gv.free()


func test_a_light_vehicle_rolls_over() -> void:
	var w := _world()
	var gv := _view(w)
	var car: SimEntity = _spawn_with_parity(w, "us_light_vehicle", true, 40)
	gv.sync(0.0)
	var v: UnitView = gv.get_view(car.id)
	_kill(w, gv, car)
	assert_eq(v.wreck.style, Wreck.Style.ROLL)
	v.wreck.step(Wreck.ROLL_SECONDS + 0.1)
	assert_true(absf(v._model.rotation.z) > 1.4, "it isn't on its side")
	gv.free()


func test_a_helicopter_is_shot_down_and_crashes() -> void:
	var w := _world()
	var gv := _view(w)
	var heli: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_attack_heli"), 1, Fx.from_int(50), Fx.from_int(50)))
	gv.sync(0.0)
	var v: UnitView = gv.get_view(heli.id)
	var scorches: int = gv.marks.scorches_made
	_kill(w, gv, heli)
	assert_eq(v.wreck.style, Wreck.Style.CRASH)
	assert_eq(gv.air_lift_at(50.0, 50.0), 0.0, "a dead helicopter still counts as flying")
	v.wreck.step(Wreck.FALL_SECONDS * 0.5)
	assert_true(v._model.position.y > 1.0 and v._model.position.y < FlightLook.HELI_M, "it doesn't fall")
	assert_false(v.wreck.landed)
	v.wreck.step(Wreck.FALL_SECONDS * 0.6)
	assert_true(v.wreck.landed, "it never hits the ground")
	assert_true(absf(v._model.position.y - 0.0) < 0.01)
	assert_true(gv.marks.scorches_made > scorches, "the crash leaves no scorch mark")
	gv.free()


func test_a_building_collapses_into_rubble_that_clears_later() -> void:
	var w := _world()
	var gv := _view(w)
	var id: int = w.spawn_building(_content().get_building("us_barracks"), 1, 40, 40, true)
	gv.sync(0.0)
	var v: UnitView = gv.get_view(id)
	_kill(w, gv, w.get_entity(id))
	assert_eq(v.wreck.style, Wreck.Style.COLLAPSE)
	v.wreck.step(Wreck.COLLAPSE_SECONDS * 0.5)
	assert_true(v._model.visible and v._model.scale.y < 0.95, "it doesn't sink into itself")
	v.wreck.step(Wreck.COLLAPSE_SECONDS)
	assert_false(v._model.visible, "the building still stands")
	assert_true(v.wreck.rubble != null and v.wreck.rubble.get_child_count() == 2, "no rubble")
	var concrete := v.wreck.rubble.get_child(0) as MeshInstance3D
	assert_true(concrete.mesh.get_aabb().size.y > 0.8, "the rubble is flat")
	v.wreck.step(Wreck.RUBBLE_SECONDS - Wreck.COLLAPSE_SECONDS)
	assert_false(v.is_queued_for_deletion(), "the rubble went too soon")
	v.wreck.step(Wreck.SINK_SECONDS + 0.1)
	assert_true(v.is_queued_for_deletion(), "the rubble never clears")
	gv.free()


func test_rubble_is_the_same_every_time() -> void:
	var a: Node3D = Wreck.make_rubble(Vector2(8.0, 6.0), 12)
	var b: Node3D = Wreck.make_rubble(Vector2(8.0, 6.0), 12)
	var ma: Mesh = (a.get_child(0) as MeshInstance3D).mesh
	var mb: Mesh = (b.get_child(0) as MeshInstance3D).mesh
	assert_eq(ma.get_aabb(), mb.get_aabb())
	a.free()
	b.free()
