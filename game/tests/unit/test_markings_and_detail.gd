extends TestCase
# Models pass 3c (P4-20c): every vehicle and aircraft wears its faction's
# insignia and its own number, each kind of truck has its own outline, and
# surface detail (normal maps) follows the quality preset.

## Every model with marking plates (the tracked, wheeled, helicopter and jet
## generators in blender/specs/placeholders.json).
const MARKED: Array[String] = [
	"us_mbt", "cn_mbt", "us_engineer", "us_ifv", "cn_howitzer", "ph_mbt", "eu_heavy_mbt", "us_shorad", "eu_mortar_carrier",
	"us_logistics_truck", "us_rocket_artillery", "cn_ew_vehicle", "ph_ifv", "cn_light_truck", "ph_hero", "eu_apc",
	"eu_howitzer", "eu_cuas_truck", "ph_shorad", "eu_lr_sam", "us_strike_launcher", "cn_long_range_rockets", "eu_wheeled_gun",
	"us_attack_heli", "cn_transport_heli", "us_heavy_gunship", "us_tiltrotor",
	"us_stealth_fighter", "ph_fighter", "cn_strike_jet", "eu_patrol_fighter",
]

## The part that marks each kind of truck (blender/sf_cargo.py).
const TRUCK_PARTS: Dictionary = {
	"ph_shorad": "rack_0", "cn_shorad": "rack_0", "eu_shorad": "radar_panel",
	"us_strike_launcher": "tube_cap", "ph_howitzer": "spade_0", "eu_howitzer": "muzzle_brake",
	"cn_long_range_rockets": "spade_arm_0", "eu_lr_sam": "canister_3", "eu_cuas_truck": "gun_1",
	"eu_apc": "troop_glacis", "us_laser_cuas": "laser_mast", "cn_ew_vehicle": "ew_array_bar",
	"us_rocket_artillery": "pod_1", "cn_swarm_launcher": "launcher_face", "us_logistics_truck": "crate_top_1",
}

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _model(unit_id: String) -> Node3D:
	var def: UnitDef = _content().get_unit(unit_id)
	assert_true(def != null, "no unit %s" % unit_id)
	return ModAssets.load_model(def.model_path) if def != null else null


## `node`'s transform in `model`'s space.
func _to_model(model: Node3D, node: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while node != model and node != null:
		t = (node as Node3D).transform * t
		node = node.get_parent()
	return t


## A part's own mesh box (not its children) in model space.
func _box(model: Node3D, name: String) -> AABB:
	var mi := model.find_child(name, true, false) as MeshInstance3D
	assert_true(mi != null, "%s has no %s" % [model.name, name])
	return _to_model(model, mi) * mi.get_aabb() if mi != null else AABB()


func _plates(model: Node, prefix: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: Node in model.find_children(prefix + "*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	return out


func test_every_vehicle_and_aircraft_wears_markings() -> void:
	for id: String in MARKED:
		var model: Node3D = _model(id)
		if model == null:
			continue
		var insignia: int = _plates(model, "insignia").size()
		var numbers: int = _plates(model, "number_").size()
		assert_true(insignia >= 2, "%s has %d insignia plates" % [id, insignia])
		assert_true(numbers >= 2, "%s has %d number plates (one each side)" % [id, numbers])
		assert_eq(Markings.apply(model, "us", 7), insignia + numbers, "%s: not every plate was painted" % id)
		model.free()


func test_drones_and_infantry_carry_no_plates() -> void:
	for id: String in ["us_rifle_squad", "us_recon_drone"]:
		var model: Node3D = _model(id)
		if model == null:
			continue
		assert_eq(Markings.apply(model, "us", 7), 0, "%s is too small to wear markings" % id)
		model.free()


func test_plates_get_the_faction_insignia_and_the_unit_number() -> void:
	var model: Node3D = _model("us_mbt")
	Markings.apply(model, "cn", 37)
	var insignia: MeshInstance3D = _plates(model, "insignia")[0]
	var mat := insignia.get_surface_override_material(0) as StandardMaterial3D
	assert_true(mat != null and mat.albedo_texture != null, "the insignia plate wasn't painted")
	assert_true(mat.albedo_texture.resource_path.ends_with("insignia_cn.png"), "it isn't the owner's insignia")
	assert_true(mat == Markings.insignia_material("cn"), "insignia materials aren't shared per faction")
	var number := _plates(model, "number_")[0].get_surface_override_material(0) as StandardMaterial3D
	assert_true(number.uv1_offset.is_equal_approx(Vector3(0.7, 0.3, 0.0)), "37 reads from the wrong cell: %s" % number.uv1_offset)
	assert_true(number.uv1_scale.is_equal_approx(Vector3(0.1, 0.1, 1.0)), "a number shows more than one cell")
	assert_true(number == Markings.number_material(37), "number materials aren't shared")
	assert_true(number != Markings.number_material(38), "two numbers share a material")
	assert_true(mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, "plates should cut out, not blend")
	model.free()


func test_every_faction_has_an_insignia() -> void:
	var seen: Dictionary = {}
	for faction: String in ["us", "ph", "cn", "eu"]:
		var mat: StandardMaterial3D = Markings.insignia_material(faction)
		assert_true(mat != null, "no insignia for %s" % faction)
		if mat != null:
			seen[mat.albedo_texture.resource_path] = true
	assert_eq(seen.size(), 4, "two factions share an insignia")


func test_unit_numbers_stay_two_digits_and_neighbors_differ() -> void:
	for id: int in range(-3, 400):
		var n: int = Markings.number_of(id)
		assert_true(n >= 1 and n <= 99, "unit %d got number %d" % [id, n])
		assert_true(Markings.number_of(id + 1) != n, "units %d and %d wear the same number" % [id, id + 1])
	assert_eq(Markings.number_of(12), Markings.number_of(12), "a unit's number changes")


func test_a_unit_in_the_game_wears_its_markings() -> void:
	var w := SimWorld.new(9, 200, 200)
	w.content = _content()
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	var gv := GameView.new()
	gv.setup(w, _content())
	var id: int = w.spawn_unit(_content().get_unit("eu_mbt"), 1, Fx.from_int(50), Fx.from_int(50))
	gv.sync(0.0)
	var view: Node = gv.get_view(id)
	var number := view.find_child("number_*", true, false) as MeshInstance3D
	assert_true(number != null and number.get_surface_override_material(0) == Markings.number_material(Markings.number_of(id)),
			"the tank doesn't wear its own number")
	var insignia := view.find_child("insignia*", true, false) as MeshInstance3D
	assert_true(insignia != null and insignia.get_surface_override_material(0) == Markings.insignia_material("eu"),
			"the tank doesn't wear its faction's insignia")
	# A wreck burns its markings with the rest (one material per surface,
	# no material_override left behind: P1-30b).
	var charred: StandardMaterial3D = GameView.charred_material()
	(view as UnitView).become_wreck(charred)
	assert_true(number.get_surface_override_material(0) == charred, "the wreck still shows its number")
	assert_true(number.material_override == null, "a plate uses material_override")
	gv.free()


func test_each_kind_of_truck_has_its_own_outline() -> void:
	for id: String in TRUCK_PARTS:
		var model: Node3D = _model(id)
		if model == null:
			continue
		assert_true(model.find_child(str(TRUCK_PARTS[id]), true, false) != null, "%s has no %s" % [id, TRUCK_PARTS[id]])
		model.free()


func test_role_mounts_break_the_truck_outline() -> void:
	# Air defense: the missile racks stand out past the sides.
	var sam: Node3D = _model("ph_shorad")
	assert_true(_box(sam, "rack_1").end.x > _box(sam, "body").end.x + 0.3, "the SAM racks sit inside the body")
	sam.free()
	# Howitzers: the barrel reaches past the cab (the model faces +Z).
	for id: String in ["ph_howitzer", "eu_howitzer", "cn_long_range_rockets"]:
		var gun: Node3D = _model(id)
		var muzzle: Vector3 = _to_model(gun, gun.find_child("muzzle_0", true, false)).origin
		assert_true(muzzle.z > _box(gun, "cab").end.z, "%s's barrel doesn't reach past the cab" % id)
		gun.free()
	# Strike launcher: the tube rises over the cab.
	var tube: Node3D = _model("us_strike_launcher")
	var tip: Vector3 = _to_model(tube, tube.find_child("muzzle_0", true, false)).origin
	assert_true(tip.y > _box(tube, "cab").end.y + 1.0, "the launch tube doesn't rise over the cab")
	tube.free()
	# Long-range SAM: the canisters stand upright.
	var vls: Node3D = _model("eu_lr_sam")
	var can: AABB = _box(vls, "canister_0")
	assert_true(can.size.y > can.size.z, "the canisters lie flat")
	vls.free()
	# Tracked air defense: the radar drum stands high over the turret.
	var shorad: Node3D = _model("us_shorad")
	assert_true(_box(shorad, "radar_drum").position.y > _box(shorad, "turret").end.y + 1.0, "the radar drum sits on the turret")
	shorad.free()


func test_surface_detail_follows_the_preset_and_battery_saver() -> void:
	var s := GameSettings.new()
	s.apply_preset("low")
	assert_false(s.surface_detail)
	s.apply_preset("medium")
	assert_false(s.surface_detail)
	s.apply_preset("high")
	assert_true(s.surface_detail)
	assert_true(s.effective_surface_detail())
	s.battery_saver = true
	assert_false(s.effective_surface_detail(), "battery saver should turn surface detail off")
	s.battery_saver = false
	s.surface_detail = false
	assert_eq(s.preset_name(), "custom")


func test_surface_detail_is_saved() -> void:
	var path: String = "user://test_surface_detail.cfg"
	var s := GameSettings.new()
	s.surface_detail = false
	assert_eq(s.save_to(path), OK)
	var back := GameSettings.new()
	back.surface_detail = true
	back.load_from(path)
	assert_false(back.surface_detail, "surface detail didn't survive a save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_surface_detail_puts_normal_maps_on_the_shared_materials() -> void:
	var was: bool = ModelLook.detail
	var hull := StandardMaterial3D.new()
	hull.resource_name = "us_body"
	var wall := StandardMaterial3D.new()
	wall.resource_name = "us_body"
	wall.albedo_color = Color(0.5, 0.5, 0.45)
	var tyre := StandardMaterial3D.new()
	tyre.resource_name = "dark"
	ModelLook.set_detail(true)
	var armor: StandardMaterial3D = ModelLook.material_for(hull, false)
	var concrete: StandardMaterial3D = ModelLook.material_for(wall, true)
	var rubber: StandardMaterial3D = ModelLook.material_for(tyre, false)
	assert_true(armor.normal_enabled and armor.normal_texture.resource_path.ends_with("panels_n.png"), "vehicles have no armor panels")
	assert_true(concrete.normal_enabled and concrete.normal_texture.resource_path.ends_with("blocks_n.png"), "buildings have no blocks")
	assert_false(rubber.normal_enabled, "tyres don't need panels")
	ModelLook.set_detail(false)
	assert_false(armor.normal_enabled, "turning detail off left the normal map on")
	assert_true(armor.normal_texture == null)
	ModelLook.set_detail(true)
	assert_true(armor.normal_enabled, "turning detail back on didn't reach a material made earlier")
	ModelLook.set_detail(was)
