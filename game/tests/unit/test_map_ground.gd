extends TestCase
# The map editor's ground tools (P4-17b, MapGround): painted dirt, rock and
# mud, drawn roads and planned roads; mirrored, saved, loaded, erased, and
# shown by the terrain.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _doc() -> MapDoc:
	var doc := MapDoc.new()
	doc.id = "test_ground"
	doc.name = "Test Ground"
	doc.size_m = 128
	doc.add_start(Vector2i(20, 64))
	return doc


func test_paint_and_roads_mirror_save_and_load() -> void:
	var doc := _doc()
	doc.add_paint(Vector2i(10, 10), Vector2i(29, 29), "rock")
	doc.add_road(Vector2i(20, 64), Vector2i(50, 40))
	assert_eq(doc.ground.paints.size(), 2, "paint isn't mirrored")
	assert_eq(doc.ground.paints[1]["rect"], Rect2i(128 - 30, 10, 20, 20))
	assert_eq(doc.ground.roads.size(), 2, "the road isn't mirrored")
	assert_eq(doc.ground.roads[1], [MapGround.ROAD_WIDTH_M, 108, 64, 78, 40])
	var d: Dictionary = doc.to_json()
	assert_eq((d["ground_paint_m"] as Array).size(), 2)
	var back: MapDoc = MapDoc.from_json(d)
	assert_eq(back.ground.paints.size(), 2)
	assert_eq(back.ground.roads.size(), 2)
	var m: MapDef = back.to_map_def()
	assert_eq(m.ground_paint.size(), 2)
	assert_eq(m.roads.size(), 2)
	doc.add_paint(Vector2i(60, 90), Vector2i(70, 100), "lava")
	assert_eq(doc.ground.paints.size(), 2, "an unknown layer was painted")


func test_erasing_and_shrinking_remove_ground() -> void:
	var doc := _doc()
	doc.add_paint(Vector2i(10, 10), Vector2i(29, 29), "dirt")
	doc.add_road(Vector2i(20, 64), Vector2i(50, 40))
	assert_true(doc.erase_at(Vector2i(15, 15)))
	assert_eq(doc.ground.paints.size(), 0, "erasing paint doesn't take its mirror")
	assert_true(doc.erase_at(Vector2i(35, 52)))
	assert_eq(doc.ground.roads.size(), 0, "erasing a road doesn't take its mirror")
	doc.add_paint(Vector2i(100, 100), Vector2i(120, 120), "mud")
	doc.mirror = false
	doc.resize(96)
	assert_eq(doc.ground.paints.size(), 0, "paint off a smaller map stays")


func test_the_loader_reads_paint_and_refuses_bad_rows() -> void:
	var path: String = "user://test_ground_map.json"
	var src: Dictionary = {"id": "test_ground_map", "name": "T", "width_m": 64, "height_m": 64,
		"start_positions_m": [[10, 32], [54, 32]], "ground_paint_m": [[0, 0, 10, 10, "mud"], [0, 0, 10, 10, "lava"]]}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(src))
	f.close()
	var db := ContentDb.new()
	MapLoader.load_map(db, path)
	assert_eq(db.errors.size(), 1, "the bad layer wasn't refused: %s" % db.errors)
	var m: MapDef = db.get_map("test_ground_map")
	assert_true(m != null and m.ground_paint.size() == 1 and m.ground_paint[0]["layer"] == "mud")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_the_terrain_shows_painted_ground() -> void:
	var m := MapDef.new()
	m.id = "painted"
	m.width_m = 64
	m.height_m = 64
	m.ground_paint.append({"rect": Rect2i(0, 0, 20, 64), "layer": "rock"})
	m.ground_paint.append({"rect": Rect2i(40, 0, 24, 64), "layer": "mud"})
	var xs := PackedFloat32Array([0.0])
	for i: int in 32:
		xs.append(i * 2.0 + 1.0)
	xs.append(64.0)
	var layers: Dictionary = TerrainLayers.compute(m, xs, xs)
	var w: PackedColorArray = layers["weights"]
	var row: int = 17 * xs.size()
	assert_true(w[row + 5].g > 0.95, "painted rock doesn't show")
	assert_true(w[row + 26].a > 0.95, "painted mud doesn't show")
	assert_true(w[row + 15].g < 0.05 and w[row + 15].a < 0.05, "paint spreads into the middle")


func test_the_editor_plans_roads_between_the_starts() -> void:
	var doc := MapDoc.new()
	doc.id = "test_plan"
	doc.size_m = 128
	doc.add_start(Vector2i(16, 64))
	var roads: Array = RoadPlanner.plan_map(_content(), doc.to_map_def())
	assert_false(roads.is_empty(), "no road between the starts")
	var road: Dictionary = MapLoader.road_of(roads[0])
	var pts: PackedVector2Array = road["points"]
	assert_true(pts[0].distance_to(Vector2(16, 64)) < 4.0 and pts[pts.size() - 1].distance_to(Vector2(112, 64)) < 4.0)
