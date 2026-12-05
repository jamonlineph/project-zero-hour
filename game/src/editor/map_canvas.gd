class_name MapCanvas
extends Control
## The top-down map: draws the MapDoc and turns clicks and touches into tool
## uses (a press and release for rocks, a press for everything else).

var editor: MapEditor
var _drag_from: Vector2i = Vector2i(-1, -1)
var _drag_to: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)


func _scale() -> float:
	return minf(size.x, size.y) / float(editor.doc.size_m)


func _origin() -> Vector2:
	var side: float = editor.doc.size_m * _scale()
	return (size - Vector2(side, side)) * 0.5


func to_map(p: Vector2) -> Vector2i:
	var m: Vector2 = (p - _origin()) / _scale()
	return Vector2i(clampi(roundi(m.x), 0, editor.doc.size_m), clampi(roundi(m.y), 0, editor.doc.size_m))


func _gui_input(event: InputEvent) -> void:
	var pos: Vector2
	var pressed: bool
	var right: bool = false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
			return
		pos = mb.position
		pressed = mb.pressed
		right = mb.button_index == MOUSE_BUTTON_RIGHT
	elif event is InputEventScreenTouch:
		pos = (event as InputEventScreenTouch).position
		pressed = (event as InputEventScreenTouch).pressed
	elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and _drag_from.x >= 0:
		_drag_to = to_map(event.position)
		queue_redraw()
		return
	else:
		return
	accept_event()
	if right:
		if pressed:
			editor.erase(to_map(pos))
		return
	if MapEditor.DRAG_TOOLS.has(editor.tool):
		if pressed:
			_drag_from = to_map(pos)
			_drag_to = _drag_from
		elif _drag_from.x >= 0:
			editor.apply_tool(_drag_from, to_map(pos))
			_drag_from = Vector2i(-1, -1)
	elif pressed:
		editor.apply_tool(to_map(pos))


func _draw() -> void:
	var doc: MapDoc = editor.doc
	var s: float = _scale()
	var o: Vector2 = _origin()
	var pal: Dictionary = Biomes.palette(doc.biome)
	draw_rect(Rect2(o, Vector2(doc.size_m, doc.size_m) * s), pal["grass"])
	for g: int in range(32, doc.size_m, 32):
		draw_line(o + Vector2(g, 0) * s, o + Vector2(g, doc.size_m) * s, Color(0, 0, 0, 0.12))
		draw_line(o + Vector2(0, g) * s, o + Vector2(doc.size_m, g) * s, Color(0, 0, 0, 0.12))
	if doc.mirror:
		draw_dashed_line(o + Vector2(doc.size_m / 2.0, 0) * s, o + Vector2(doc.size_m / 2.0, doc.size_m) * s,
			Color(1, 1, 1, 0.35), 2.0, 8.0)
	for h: Vector2i in doc.terrain.hills:   # a darker green, fading out
		for ring: int in 3:
			draw_circle(o + Vector2(h) * s, MapTerrain.HILL_RADIUS_M * s * (1.0 - ring * 0.3), Color(0.0, 0.12, 0.0, 0.12))
	for r: Rect2i in doc.terrain.water:
		draw_rect(Rect2(o + Vector2(r.position) * s, Vector2(r.size) * s), Color(0.2, 0.42, 0.62))
	for r: Rect2i in doc.terrain.bridges:
		draw_rect(Rect2(o + Vector2(r.position) * s, Vector2(r.size) * s), Color(0.55, 0.45, 0.32))
		draw_rect(Rect2(o + Vector2(r.position) * s, Vector2(r.size) * s), Color(0.25, 0.2, 0.15), false, 2.0)
	for p: Dictionary in doc.ground.paints:   # painted ground (P4-17b)
		var pr: Rect2i = p["rect"]
		var tint: Color = {"dirt": pal["earth"], "rock": pal["rock"], "mud": pal["mud"]}.get(str(p["layer"]), pal["earth"])
		draw_rect(Rect2(o + Vector2(pr.position) * s, Vector2(pr.size) * s), Color(tint, 0.75))
	for road: Variant in doc.ground.roads:
		var pts := PackedVector2Array()
		for i: int in range(1, (road as Array).size() - 1, 2):
			pts.append(o + Vector2(float(road[i]), float(road[i + 1])) * s)
		if pts.size() >= 2:
			draw_polyline(pts, Color(0.62, 0.57, 0.48), maxf(2.0, float(road[0]) * s))
	for r: Rect2i in doc.obstacles:
		draw_rect(Rect2(o + Vector2(r.position) * s, Vector2(r.size) * s), pal["rock"])
	for r: Rect2i in doc.houses:
		draw_rect(Rect2(o + Vector2(r.position) * s, Vector2(r.size) * s), Color(0.62, 0.32, 0.24))
	for sp: Vector3i in doc.supply:
		draw_rect(Rect2(o + (Vector2(sp.x, sp.y) - Vector2(2, 2)) * s, Vector2(4, 4) * s), Color(0.95, 0.8, 0.25))
	var font: Font = get_theme_default_font()
	for n: Dictionary in doc.neutrals:
		var c: Vector2 = o + Vector2(n["x"], n["y"]) * s
		draw_circle(c, maxf(4.0 * s, 5.0), Color(0.4, 0.8, 0.9))
		draw_string(font, c + Vector2(-4, 5), str(n["def"]).substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.BLACK)
	for i: int in doc.starts.size():
		var c: Vector2 = o + Vector2(doc.starts[i]) * s
		draw_circle(c, maxf(8.0 * s, 9.0), TeamColors.for_player(i + 1))
		draw_string(font, c + Vector2(-5, 6), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	if _drag_from.x >= 0 and editor.tool == "Road":
		draw_line(o + Vector2(_drag_from) * s, o + Vector2(_drag_to) * s, Color(1, 1, 1, 0.6), maxf(2.0, MapGround.ROAD_WIDTH_M * s))
	elif _drag_from.x >= 0:
		var r := Rect2(Vector2(mini(_drag_from.x, _drag_to.x), mini(_drag_from.y, _drag_to.y)),
			(Vector2(_drag_to - _drag_from)).abs())
		draw_rect(Rect2(o + r.position * s, r.size * s), Color(1, 1, 1, 0.4), false, 2.0)
