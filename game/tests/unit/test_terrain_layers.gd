extends TestCase
# Terrain pass 2 (P4-17): textured ground layers (rock on slopes, worn dirt,
# wet banks, roads, ground patches), roads in the map format and planned on
# every skirmish map, rippling water, and props kept off the roads.

var _content: ContentDb


func _db() -> ContentDb:
	if _content == null:
		_content = ContentDb.new()
		assert_true(_content.load_all(), ", ".join(_content.errors))
	return _content


## 64 x 64 m: flat and low in the west, a cliff at x 30-34 m up to a 4 m
## plateau, a start at (10, 10) and a road east along z = 50.
func _map() -> MapDef:
	var m := MapDef.new()
	m.id = "layers_test"
	m.width_m = 64
	m.height_m = 64
	var heights := PackedInt32Array()
	for cz: int in 32:
		for cx: int in 32:
			var x: float = cx * 2.0 + 1.0
			heights.append(0 if x < 30.0 else (400 if x > 34.0 else int((x - 30.0) * 100.0)))
	m.heights_cm = heights
	m.start_positions.append(Vector2i(10, 10))
	m.roads.append(MapLoader.road_of([8, 0, 50, 60, 50]))
	return m


func _grid(m: MapDef) -> Array[PackedFloat32Array]:
	var xs := PackedFloat32Array([0.0])
	for i: int in m.cells_x():
		xs.append(i * 2.0 + 1.0)
	xs.append(m.width_m)
	var zs := PackedFloat32Array([0.0])
	for j: int in m.cells_y():
		zs.append(j * 2.0 + 1.0)
	zs.append(m.height_m)
	return [xs, zs]


## Index of the vertex at a cell center (x, z odd meters).
func _at(m: MapDef, x: int, z: int) -> int:
	return ((z + 1) / 2) * (m.cells_x() + 2) + (x + 1) / 2


func test_every_layer_texture_exists() -> void:
	for layer: String in ["grass", "dirt", "rock", "sand", "snow", "road"]:
		assert_true(ResourceLoader.exists(TerrainLayers.TEXTURE_DIR + layer + ".png"), "missing layer " + layer)


func test_the_layers_follow_the_ground() -> void:
	var m: MapDef = _map()
	var g: Array[PackedFloat32Array] = _grid(m)
	var layers: Dictionary = TerrainLayers.compute(m, g[0], g[1])
	var w: PackedColorArray = layers["weights"]
	var road: PackedVector2Array = layers["road"]
	assert_true(w[_at(m, 11, 11)].r > 0.95, "the base pad isn't worn to dirt")
	assert_true(w[_at(m, 31, 21)].g > 0.5, "the cliff isn't rock")
	assert_true(w[_at(m, 51, 21)].g < 0.05, "the flat plateau is rock")
	assert_true(w[_at(m, 21, 49)].b > 0.95, "the road's middle isn't road")
	assert_true(absf(road[_at(m, 21, 49)].x - 0.625) < 0.05, "the road's across coordinate is off")
	assert_true(w[_at(m, 21, 61)].b == 0.0, "the road spreads 11 m to the side")
	assert_true(road[_at(m, 21, 53)].y > road[_at(m, 11, 53)].y, "the road's along coordinate doesn't grow along it")
	assert_eq(w[_at(m, 21, 21)].a, 0.0, "dry ground is wet")


func test_banks_are_wet_and_patches_show() -> void:
	var m: MapDef = _map()
	m.water_level_cm = 50   # the low west is under 0.5 m of water
	m.ground_patches.append({"rect": Rect2i(40, 0, 20, 20), "color": "#e8e4dc"})
	var g: Array[PackedFloat32Array] = _grid(m)
	var layers: Dictionary = TerrainLayers.compute(m, g[0], g[1])
	assert_true((layers["weights"] as PackedColorArray)[_at(m, 21, 21)].a > 0.95, "ground under the water isn't wet")
	assert_eq((layers["weights"] as PackedColorArray)[_at(m, 51, 41)].a, 0.0, "the plateau is wet")
	assert_true((layers["patch"] as PackedVector2Array)[_at(m, 51, 11)].x > 0.95)
	assert_eq((layers["patch"] as PackedVector2Array)[_at(m, 11, 51)].x, 0.0)


func test_each_biome_has_its_base_layer() -> void:
	var world := SimWorld.new(1, 64, 64)
	var fog := FogOfWar.new()
	fog.setup(world, 1)
	for biome: String in ["temperate", "desert", "winter"]:
		var m: MapDef = _map()
		m.biome = biome
		var mat: ShaderMaterial = TerrainLayers.material(m, fog)
		var base: Texture2D = mat.get_shader_parameter("base_layer")
		assert_true(base != null and base.resource_path.ends_with(str(Biomes.palette(biome)["base_layer"]) + ".png"))
		assert_true(mat.get_shader_parameter("road_layer") != null)
	fog.free()


func test_roads_load_and_reject_bad_rows() -> void:
	var road: Dictionary = MapLoader.road_of([6, 0, 0, 10, 0, 10, 10])
	assert_eq(road["width"], 6.0)
	assert_eq((road["points"] as PackedVector2Array).size(), 3)
	assert_true(MapLoader.road_of([6, 0, 0]).is_empty(), "a road needs two points")
	assert_true(MapLoader.road_of([6, 0, 0, 10]).is_empty(), "a road needs whole points")
	assert_true(MapLoader.road_of([0, 0, 0, 10, 0]).is_empty(), "a road needs a width")


func test_every_skirmish_map_has_roads_between_its_bases() -> void:
	for id: Variant in _db().maps:
		var m: MapDef = _db().maps[id]
		if not m.skirmish:
			continue
		assert_false(m.roads.is_empty(), "%s has no roads (tools/gen_roads.sh)" % id)
		var main: PackedVector2Array = m.roads[0]["points"]
		assert_true(main[0].distance_to(Vector2(m.start_positions[0])) < 12.0, "%s: the main road doesn't start at a base" % id)
		assert_true(main[main.size() - 1].distance_to(Vector2(m.start_positions[1])) < 12.0, "%s: it doesn't reach the other base" % id)
		for r: Dictionary in m.roads:
			for p: Vector2 in r["points"]:
				assert_true(p.x >= 0.0 and p.y >= 0.0 and p.x <= m.width_m and p.y <= m.height_m, "%s: a road leaves the map" % id)


func test_the_planner_crosses_rivers_on_bridges() -> void:
	var m: MapDef = _db().get_map("riverside")
	var roads: Array = RoadPlanner.plan(_db(), m)
	assert_false(roads.is_empty())
	var main: Dictionary = MapLoader.road_of(roads[0])
	var on_bridge: bool = false
	var pts: PackedVector2Array = main["points"]
	for i: int in pts.size() - 1:
		for b: PackedInt32Array in m.bridges_m:
			var rect := Rect2(b[0], b[1], b[2], b[3])
			for k: int in 11:
				on_bridge = on_bridge or rect.has_point(pts[i].lerp(pts[i + 1], k / 10.0))
	assert_true(on_bridge, "the road between the bases doesn't use a bridge")


func test_props_keep_off_roads_and_the_editor_keeps_roads() -> void:
	var m: MapDef = _map()
	assert_true(PropsView.on_road(m, Vector2(30, 52), 1.5))
	assert_false(PropsView.on_road(m, Vector2(30, 60), 1.5))
	var doc: MapDoc = MapDoc.from_json({"id": "r", "width_m": 128, "height_m": 128, "roads_m": [[8, 0, 50, 60, 50]]})
	assert_eq((doc.to_json()["roads_m"] as Array).size(), 1, "saving in the editor drops the roads")
	assert_eq(doc.to_map_def().roads.size(), 1)


func test_water_ripples_but_winter_ice_is_still() -> void:
	for id: String in ["riverside", "frozen_bay"]:
		var m: MapDef = _db().get_map(id)
		if not m.has_water():
			continue
		var world := SimWorld.from_map(1, m)
		var fog := FogOfWar.new()
		fog.setup(world, 1)
		var features := MapFeaturesView.new()
		features.build(m, fog, func(_x: float, _z: float) -> float: return 0.0)
		var water: MeshInstance3D = features.get_node_or_null("Water")
		assert_true(water != null, "%s has no water surface" % id)
		var mat: ShaderMaterial = water.material_override
		assert_true(mat.shader == MapFeaturesView.WATER_SHADER)
		var ripples: float = mat.get_shader_parameter("ripple_strength")
		assert_true(ripples == 0.0 if m.biome == "winter" else ripples > 0.0, "%s: wrong water" % id)
		features.free()
		fog.free()
