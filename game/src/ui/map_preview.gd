class_name MapPreview
extends Control
## A small top-down picture of a map for the skirmish menu (P4-09, a genre
## staple): ground shaded by height in the map's biome colors, water,
## roads (P4-17), obstacles, bridges, houses, supply sites (gold), capturable buildings
## (white) and the numbered start positions in their players' colors.
## Drawn from the MapDef alone; no match is built. UI only.

const SIZE := Vector2(220, 220)

var map: MapDef
var _ground: ImageTexture
var _for_map: String = ""


func _init() -> void:
	name = "MapPreview"
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `m` (null clears the picture).
func show_map(m: MapDef) -> void:
	map = m
	if m != null and m.id != _for_map:
		_ground = ground_texture(m)
		_for_map = m.id
	queue_redraw()


## One pixel per 2 m height cell (or per 4 m on a flat map): the biome's
## ground color, lighter on high ground; water below the water level.
static func ground_texture(m: MapDef) -> ImageTexture:
	var pal: Dictionary = Biomes.palette(m.biome)
	var cols: int = maxi(1, m.width_m / 2)
	var rows: int = maxi(1, m.height_m / 2)
	var flat: bool = m.heights_cm.size() != cols * rows
	if flat:
		cols = maxi(1, m.width_m / 4)
		rows = maxi(1, m.height_m / 4)
	var img := Image.create(cols, rows, false, Image.FORMAT_RGB8)
	var grass: Color = pal["grass"]
	var water: Color = pal["water"]
	var low: int = 0
	var high: int = 1
	if not flat:
		low = m.heights_cm[0]
		high = m.heights_cm[0] + 1
		for h: int in m.heights_cm:
			low = mini(low, h)
			high = maxi(high, h)
	for y: int in rows:
		for x: int in cols:
			if flat:
				img.set_pixel(x, y, grass)
				continue
			var h: int = m.heights_cm[y * cols + x]
			if h < m.water_level_cm:
				img.set_pixel(x, y, water)
			else:
				img.set_pixel(x, y, grass.lightened(0.35 * float(h - low) / float(high - low)))
	for patch: Dictionary in m.ground_patches:
		var r: Rect2i = patch["rect"]
		var c := Color(str(patch.get("color", "#808080")))
		img.fill_rect(Rect2i(r.position * cols / m.width_m, Vector2i(maxi(1, r.size.x * cols / m.width_m),
			maxi(1, r.size.y * rows / m.height_m))), c)
	return ImageTexture.create_from_image(img)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.05, 0.06, 0.05))
	if map == null or map.width_m <= 0 or map.height_m <= 0:
		return
	var s: float = minf(size.x / map.width_m, size.y / map.height_m)
	var origin := Vector2((size.x - map.width_m * s) * 0.5, (size.y - map.height_m * s) * 0.5)
	var area := Rect2(origin, Vector2(map.width_m, map.height_m) * s)
	if _ground != null:
		draw_texture_rect(_ground, area, false)
	var pal: Dictionary = Biomes.palette(map.biome)
	for road: Dictionary in map.roads:   # P4-17
		var pts := PackedVector2Array()
		for q: Vector2 in road["points"]:
			pts.append(origin + q * s)
		draw_polyline(pts, Color(0.62, 0.57, 0.48, 0.85), maxf(1.5, float(road["width"]) * s * 0.6))
	for o: PackedInt32Array in map.obstacles_m:
		draw_rect(Rect2(origin + Vector2(o[0], o[1]) * s, Vector2(o[2], o[3]) * s), pal["obstacle_color"])
	for b: PackedInt32Array in map.bridges_m:
		draw_rect(Rect2(origin + Vector2(b[0], b[1]) * s, Vector2(b[2], b[3]) * s), Color(0.55, 0.45, 0.32))
	for h: PackedInt32Array in map.civilian_buildings_m:
		draw_rect(Rect2(origin + Vector2(h[0], h[1]) * s, Vector2(h[2], h[3]) * s), Color(0.75, 0.72, 0.66))
	for site: PackedInt32Array in map.supply_sites:
		draw_circle(origin + Vector2(site[0], site[1]) * s, 2.5, Color(0.95, 0.78, 0.25))
	for nb: Dictionary in map.neutral_buildings:
		var p: Vector2 = origin + Vector2(float(nb.get("x", 0)), float(nb.get("y", 0))) * s
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(0.95, 0.95, 0.95))
	var font: Font = ThemeDB.fallback_font
	for i: int in map.start_positions.size():
		var p: Vector2 = origin + Vector2(map.start_positions[i]) * s
		draw_circle(p, 7.0, TeamColors.for_player(i + 1))
		draw_string(font, p + Vector2(-4, 5), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	draw_rect(area, Color(1, 1, 1, 0.5), false, 1.0)
