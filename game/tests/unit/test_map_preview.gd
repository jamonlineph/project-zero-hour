extends TestCase
# The skirmish menu's map preview (MapPreview, P4-09): drawn from the map
# data alone.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func test_a_river_map_shows_its_water() -> void:
	var m: MapDef = _content().get_map("riverside")
	var tex: ImageTexture = MapPreview.ground_texture(m)
	assert_eq(tex.get_width(), m.width_m / 2, "one pixel per 2 m height cell")
	var img: Image = tex.get_image()
	var water: Color = Biomes.palette(m.biome)["water"]
	var wet: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if absf(c.r - water.r) < 0.01 and absf(c.g - water.g) < 0.01 and absf(c.b - water.b) < 0.01:   # 8-bit pixels
				wet += 1
	assert_true(wet > 0, "Riverside's river isn't in the preview")


func test_every_skirmish_map_has_a_preview() -> void:
	for id: String in _content().maps:
		var m: MapDef = _content().get_map(id)
		if not m.skirmish:
			continue
		var p := MapPreview.new()
		p.size = MapPreview.SIZE
		p.show_map(m)
		assert_true(p.map == m and p._ground != null, "no preview for %s" % id)
		assert_true(m.start_positions.size() >= 2, "%s has no starts to show" % id)
		p.free()
