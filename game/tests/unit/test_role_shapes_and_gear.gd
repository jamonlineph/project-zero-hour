extends TestCase
# Models pass 3b (P4-20b): every kind of building has its own outline in every
# faction, dishes turn in place, smoke rises from the top of the stacks, and
# wheels and tracks run when a vehicle drives.

## The part that marks each role, by building.
const ROLE_PARTS: Dictionary = {
	"us_barracks": "tower_hut", "cn_barracks": "tower_hut", "ph_barracks": "tower_hut", "eu_barracks": "tower_hut",
	"us_vehicle_depot": "gantry_beam", "cn_vehicle_plant": "gantry_beam",
	"ph_vehicle_depot": "gantry_beam", "eu_vehicle_works": "gantry_beam",
	"cn_power_plant": "stack_cooling", "ph_power_plant": "stack_cooling", "eu_power_station": "stack_cooling",
	"us_microreactor": "transformer_0",
	"us_airbase": "tower_cab", "cn_airstrip": "tower_cab", "ph_airbase": "tower_cab", "eu_airbase": "tower_cab",
	"us_logistics_hub": "crane_jib", "cn_logistics_hub": "crane_jib",
	"ph_logistics_hub": "crane_jib", "eu_logistics_hub": "crane_jib",
	"us_drone_center": "launch_rail", "cn_drone_launch_site": "launch_rail",
	"ph_drone_complex": "launch_rail", "eu_drone_center": "launch_rail",
	"us_network_center": "radome", "cn_ew_station": "radome", "ph_intel_center": "radome", "eu_sat_station": "radome",
}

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
	return gv


## Moves `e` `meters` along its facing in one tick.
func _drive(e: SimEntity, meters: float) -> void:
	var a: float = float(e.facing) * TAU / float(Fx.ANGLE_FULL)
	e.prev_x = e.x
	e.prev_y = e.y
	e.x += Fx.from_float(cos(a) * meters)
	e.y += Fx.from_float(sin(a) * meters)


func test_every_kind_of_building_has_its_own_outline() -> void:
	for id: String in ROLE_PARTS:
		var def: BuildingDef = _content().get_building(id)
		assert_true(def != null, "no building %s" % id)
		if def == null:
			continue
		var model: Node3D = ModAssets.load_model(def.model_path)
		assert_true(model != null, "%s has no model" % id)
		if model == null:
			continue
		assert_true(model.find_child(str(ROLE_PARTS[id]) + "*", true, false) != null, "%s has no %s" % [id, ROLE_PARTS[id]])
		model.free()


func test_a_role_part_stands_above_the_roof() -> void:
	# The outline only changes if the part rises clear of the main block.
	for id: String in ["us_vehicle_depot", "cn_power_plant", "eu_airbase", "ph_barracks", "us_drone_center", "cn_ew_station"]:
		var model: Node3D = ModAssets.load_model(_content().get_building(id).model_path)
		var part := model.find_child(str(ROLE_PARTS[id]) + "*", true, false) as Node3D
		var main := model.find_child("main", true, false) as MeshInstance3D
		assert_true(part != null and main != null, "%s has no %s or main block" % [id, ROLE_PARTS[id]])
		if part != null and main != null:
			var roof: float = main.get_aabb().end.y
			var to_model := Transform3D.IDENTITY
			var n: Node = part
			while n != model:
				to_model = (n as Node3D).transform * to_model
				n = n.get_parent()
			var top: float = (to_model * PartPivot.bounds(part)).end.y
			assert_true(top > roof + 0.5, "%s's %s (%.1f m) doesn't clear the roof (%.1f m)" % [id, ROLE_PARTS[id], top, roof])
		model.free()


func test_a_dish_turns_where_it_stands() -> void:
	var w := _world()
	var gv := _view(w)
	var hq: int = w.spawn_building(_content().get_building("us_command_hq"), 1, 60, 40, true)
	gv.sync(0.0)
	var motion: BuildingMotion = gv.get_view(hq).building_motion
	motion.active = true
	var pivot: PartPivot = motion._pivots[0]
	var middle: Vector3 = pivot.middle()
	motion.update(1.5)
	assert_true(absf(pivot.angle - BuildingMotion.DISH_SPEED * 1.5) < 0.01, "the dish didn't turn")
	assert_true(pivot.middle().distance_to(middle) < 0.01, "the dish swings round the building instead of turning in place")
	gv.free()


func test_smoke_rises_from_the_top_of_the_stacks() -> void:
	var w := _world()
	var gv := _view(w)
	var id: int = w.spawn_building(_content().get_building("cn_power_plant"), 1, 40, 40, true)
	gv.sync(0.0)
	var motion: BuildingMotion = gv.get_view(id).building_motion
	assert_true(motion.stacks.size() >= 3, "the chimneys and the cooling tower aren't all stacks")
	var sizes: Dictionary = {}
	for s: Node3D in motion.stacks:
		var plume := s.get_node_or_null("StackSmoke") as GPUParticles3D
		if plume == null:
			continue   # battery saver: no plumes
		var box: AABB = PartPivot.bounds(s)
		assert_true(plume.position.y > box.end.y, "%s's smoke starts inside it" % s.name)
		assert_true(absf(plume.position.x - box.get_center().x) < 0.01 and absf(plume.position.z - box.get_center().z) < 0.01,
				"%s's smoke isn't over its middle" % s.name)
		sizes[str(s.name)] = plume.scale.x
	if sizes.has("stack_cooling") and sizes.has("stack_0"):
		assert_true(float(sizes["stack_cooling"]) > float(sizes["stack_0"]), "the cooling tower's steam is no bigger than a chimney's")
	gv.free()


func test_wheels_turn_on_their_axles_as_a_truck_drives() -> void:
	var w := _world()
	var gv := _view(w)
	var id: int = w.spawn_unit(_content().get_unit("us_logistics_truck"), 1, Fx.from_int(50), Fx.from_int(50))
	gv.sync(0.0)
	var motion: VehicleMotion = gv.get_view(id).vehicle_motion
	assert_true(motion != null and motion.wheels.size() >= 4, "the truck's wheels weren't found")
	var wheel: PartPivot = motion.wheels[0]
	var middle: Vector3 = wheel.middle()
	var e: SimEntity = w.get_entity(id)
	_drive(e, 0.5)
	motion.step(e, 1.0 / float(SimWorld.TICK_RATE))
	assert_true(absf(motion.travel - 0.5) < 0.02, "it didn't count the distance driven")
	var radius: float = wheel.size.y * 0.5
	assert_true(absf(motion.wheel_turn(0) - 0.5 / radius) < 0.05, "the wheel didn't roll the distance")
	var turned: Basis = wheel.rest.basis.inverse() * wheel.node.transform.basis   # what the node shows
	assert_true(absf(angle_difference(atan2(turned.y.z, turned.y.y), motion.wheel_turn(0))) < 0.01,
			"the wheel's node didn't turn about its axle")
	assert_true(wheel.middle().distance_to(middle) < 0.01, "the wheel left its axle")
	e.prev_x = e.x
	e.prev_y = e.y
	var still: Transform3D = wheel.node.transform
	motion.step(e, 0.1)
	assert_true(wheel.node.transform.is_equal_approx(still), "a parked truck's wheels turn")
	assert_true(absf(motion.wheel_turn(0) - 0.5 / radius) < 0.05, "a parked truck's wheels turn")
	gv.free()


## UnitView moves the gear only every few frames and not while the unit is
## hidden (P4-20d); the distance driven meanwhile isn't lost.
func test_skipped_and_hidden_frames_roll_on_later() -> void:
	var w := _world()
	var gv := _view(w)
	var id: int = w.spawn_unit(_content().get_unit("us_logistics_truck"), 1, Fx.from_int(50), Fx.from_int(50))
	gv.sync(0.0)
	var v: UnitView = gv.get_view(id)
	var motion: VehicleMotion = v.vehicle_motion
	var e: SimEntity = w.get_entity(id)
	var rest: Transform3D = motion.wheels[0].node.transform
	_drive(e, 0.3)
	motion.step(e, 1.0 / float(SimWorld.TICK_RATE), false)
	assert_eq(motion.travel, 0.0, "the gear moved on a skipped frame")
	assert_true(motion.wheels[0].node.transform.is_equal_approx(rest), "a wheel turned on a skipped frame")
	motion.step(e, 1.0 / float(SimWorld.TICK_RATE))
	assert_true(absf(motion.travel - 0.6) < 0.02, "the distance driven on the skipped frame was lost")
	v.visible = false
	for i: int in 4:
		v.update_from_sim(e, 1.0)
	assert_true(absf(motion.travel - 0.6) < 0.02, "a hidden truck's wheels turn")
	gv.free()


func test_tank_tracks_run_forward_and_back() -> void:
	var w := _world()
	var gv := _view(w)
	var id: int = w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(50), Fx.from_int(50))
	gv.sync(0.0)
	var v: UnitView = gv.get_view(id)
	var motion: VehicleMotion = v.vehicle_motion
	assert_true(motion.tread != null, "the tank's tracks have no tread")
	assert_true(motion.wheels.size() >= 10, "the road wheels, sprockets and idlers weren't found")
	var track := v._model.find_child("track_l", true, false) as MeshInstance3D
	assert_eq(track.get_surface_override_material(0), motion.tread, "the tread isn't on the track")
	var e: SimEntity = w.get_entity(id)
	_drive(e, 0.6)
	motion.step(e, 1.0 / float(SimWorld.TICK_RATE))
	assert_true(float(motion.tread.get_shader_parameter("travel")) > 0.5, "the tracks don't run forward")
	_drive(e, -1.2)   # backing up
	motion.step(e, 1.0 / float(SimWorld.TICK_RATE))
	assert_true(motion.travel < 0.0, "the tracks don't run back in reverse")
	gv.free()


func test_aircraft_have_no_running_gear() -> void:
	var w := _world()
	var gv := _view(w)
	var heli: int = w.spawn_unit(_content().get_unit("us_attack_heli"), 1, Fx.from_int(50), Fx.from_int(50))
	gv.sync(0.0)
	var motion: VehicleMotion = gv.get_view(heli).vehicle_motion
	assert_true(motion.wheels.is_empty() and motion.tread == null, "a helicopter has wheels that roll")
	gv.free()
