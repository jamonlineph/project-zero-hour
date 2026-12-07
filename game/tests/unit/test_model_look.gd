extends TestCase
# The generated models' surfaces (ModelLook, art pass): shared textures by
# material name, times the baked shading in the vertex colors.


func _model(path: String) -> Node3D:
	var scene: PackedScene = load(path)
	assert_true(scene != null, "no model at %s" % path)
	return scene.instantiate() as Node3D


## Every surface override under `model`, by its material's name.
func _overrides(model: Node3D) -> Dictionary:
	var out: Dictionary = {}
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		for i: int in mi.mesh.get_surface_count():
			var o: Material = mi.get_surface_override_material(i)
			if o != null:
				out[o.resource_name] = o
	return out


func test_vehicles_get_their_factions_camouflage() -> void:
	var tank: Node3D = _model("res://assets/models/units/us_mbt.glb")
	ModelLook.apply(tank, false)
	var looks: Dictionary = _overrides(tank)
	assert_true(looks.has("us_body"), "the hull wasn't textured: %s" % str(looks.keys()))
	var body: StandardMaterial3D = looks["us_body"]
	assert_true(body.albedo_texture != null and body.albedo_texture.resource_path.ends_with("camo_us.png"))
	assert_true(body.vertex_color_use_as_albedo, "the baked shading isn't used")
	assert_true(body.uv1_triplanar)
	assert_true(looks.has("dark") and looks.has("metal"), "tracks and gun weren't textured")
	tank.free()


func test_buildings_get_painted_concrete_not_camouflage() -> void:
	var hq: Node3D = _model("res://assets/models/buildings/us_command_hq.glb")
	ModelLook.apply(hq, true)
	var body: StandardMaterial3D = _overrides(hq)["us_body"]
	assert_true(body.albedo_texture.resource_path.ends_with("concrete.png"))
	assert_true(body.albedo_color.get_luminance() > 0.5, "walls came out dark: %s" % str(body.albedo_color))
	hq.free()


func test_team_color_stays_for_teamcolors() -> void:
	var tank: Node3D = _model("res://assets/models/units/us_mbt.glb")
	ModelLook.apply(tank, false)
	assert_false(_overrides(tank).has(TeamColors.TEAM_MATERIAL_NAME), "team_color was replaced")
	TeamColors.apply(tank, Color.RED)   # still tints it afterwards
	var tinted: bool = false
	for node: Node in tank.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		for i: int in mi.mesh.get_surface_count():
			var o: Material = mi.get_surface_override_material(i)
			if o is BaseMaterial3D and (o as BaseMaterial3D).albedo_color == Color.RED:
				tinted = true
	assert_true(tinted, "TeamColors no longer tints after ModelLook")
	tank.free()


func test_models_without_baked_shading_are_left_alone() -> void:
	var holder := Node3D.new()
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.resource_name = "us_body"
	box.material = mat
	mi.mesh = box
	holder.add_child(mi)
	ModelLook.apply(holder, false)
	assert_true(mi.get_surface_override_material(0) == null, "a mod's model was restyled")
	holder.free()
