class_name MapEditor
extends Control
## The map editor (P3-16): a top-down view of a MapDoc with tools to place
## rocks (drag a rectangle), start positions, supply sites, neutral buildings
## and houses, and to erase (or right-click). Everything placed is mirrored
## across the middle while "Mirror" is on, so the map is fair for 1v1 and
## 2v2. "Check" lists problems, "Save" writes the map as a mod
## (user://mods/map_<id>), "Play" saves and starts a skirmish on it. Works
## with a mouse and with touch.

## The tools, by the name on their buttons (translated in _refresh).
const TOOLS: Array[String] = ["Rock", "Start", "Supply", "Building", "House", "Erase"]

var menu: Control   ## the main menu (content, and starting a skirmish)
var doc := MapDoc.new()
var tool: String = "Rock"
var neutral_index: int = 0
var saved: bool = false
var _canvas: _Canvas
var _status: Label
var _name: LineEdit
var _tool_buttons: Dictionary[String, Button] = {}
var _mirror_button: Button
var _size_button: Button
var _biome_button: Button
var _open_index: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.07, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	var margin := MarginContainer.new()
	for side: String in ["margin_left", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	row.add_child(margin)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(300, 0)
	panel.add_theme_constant_override("separation", 6)
	margin.add_child(panel)
	var title := Label.new()
	title.text = "Map editor"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	panel.add_child(title)
	_name = LineEdit.new()
	_name.name = "MapName"
	_name.text = doc.name
	_name.placeholder_text = "Map name"
	_name.custom_minimum_size = Vector2(290, 42)
	_name.text_changed.connect(func(t: String) -> void:
		doc.name = t.strip_edges() if t.strip_edges() != "" else "My Map"
		doc.id = MapDoc.id_from_name(doc.name))
	panel.add_child(_name)
	var tools := GridContainer.new()
	tools.columns = 2
	panel.add_child(tools)
	for t: String in TOOLS:
		_tool(tools, t)
	_mirror_button = _button(panel, "", func() -> void:
		doc.mirror = not doc.mirror
		_refresh())
	_mirror_button.name = "Mirror"
	_size_button = _button(panel, "", _cycle_size)
	_size_button.name = "Size"
	_biome_button = _button(panel, "", _cycle_biome)
	_biome_button.name = "Look"
	_button(panel, "Open a saved map", open_next).name = "Open"
	_button(panel, "Check", check).name = "Check"
	_button(panel, "Save", save).name = "Save"
	_button(panel, "Play", play).name = "Play"
	_button(panel, "Back", close).name = "Back"
	_status = Label.new()
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(290, 80)
	panel.add_child(_status)
	_canvas = _Canvas.new()
	_canvas.editor = self
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_canvas)
	select_tool("Rock")
	_status.text = "Place two or four starts, then rocks, supply sites and buildings. Right-click (or the Erase tool) removes."


func select_tool(t: String) -> void:
	if t == "Building" and tool == "Building":
		neutral_index = (neutral_index + 1) % MapDoc.NEUTRALS.size()   # tap again: the next kind
	tool = t
	_refresh()


## Applies the current tool at a map point (meters). A rock needs a second
## corner: `to` (the end of the drag).
func apply_tool(at: Vector2i, to: Vector2i = Vector2i(-1, -1)) -> void:
	match tool:
		"Rock":
			doc.add_obstacle(at, to if to.x >= 0 else at + Vector2i(6, 6))
		"Start":
			if not doc.add_start(at):
				_status.text = "A map has at most 4 starts. Erase one first."
		"Supply":
			doc.add_supply(at)
		"Building":
			doc.add_neutral(MapDoc.NEUTRALS[neutral_index], at)
		"House":
			doc.add_house(at)
		"Erase":
			doc.erase_at(at)
	saved = false
	_canvas.queue_redraw()


## Lists what would spoil a match on this map, or says it's ready.
func check() -> bool:
	var content: ContentDb = menu.get("content") if menu != null else null
	var problems: PackedStringArray = doc.problems(content)
	if problems.is_empty():
		_status.text = Loc.t("Ready to play: %d players.") % doc.starts.size()
		return true
	_status.text = "\n".join(Array(problems).map(func(p: String) -> String: return Loc.t(p)))
	return false


## Saves the map as a mod. Returns true if it worked.
func save() -> bool:
	var dir: String = doc.save()
	if dir == "":
		_status.text = "Couldn't save the map."
		return false
	saved = true
	if menu != null and menu.has_method("reload_content"):
		menu.call("reload_content")
	_status.text = Loc.t("Saved as %s. It's in the skirmish map list.") % ProjectSettings.globalize_path(dir)
	return true


## Checks, saves and starts a skirmish (or a 2v2 with four starts) on the map.
func play() -> void:
	if not check() or not save() or menu == null:
		return
	menu.set("team_mode", doc.starts.size() == 4)
	menu.set("map_id", doc.id)
	menu.call("start_skirmish")


## Opens the next saved editor map (user://mods/map_*), in name order.
func open_next() -> void:
	var dirs: Array[String] = []
	for d: String in ModLoader.mod_dirs():
		if d.get_file().begins_with("map_"):
			dirs.append(d)
	if dirs.is_empty():
		_status.text = "No saved maps yet."
		return
	_open_index = (_open_index + 1) % dirs.size()
	var index: Variant = JSON.parse_string(FileAccess.get_file_as_string(dirs[_open_index].path_join("index.json")))
	var maps: Array = (index as Dictionary).get("maps", []) if index is Dictionary else []
	if maps.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dirs[_open_index].path_join(str(maps[0]))))
	if parsed is Dictionary:
		doc = MapDoc.from_json(parsed)
		_name.text = doc.name
		saved = true
		_status.text = Loc.t("Opened %s.") % doc.name
		_refresh()


func close() -> void:
	queue_free()


func _cycle_size() -> void:
	var i: int = MapDoc.SIZES.find(doc.size_m)
	doc.resize(MapDoc.SIZES[(i + 1) % MapDoc.SIZES.size()])
	_refresh()


func _cycle_biome() -> void:
	var i: int = MapDef.BIOMES.find(doc.biome)
	doc.biome = MapDef.BIOMES[(i + 1) % MapDef.BIOMES.size()]
	_refresh()


func _refresh() -> void:
	for t: String in _tool_buttons:
		_tool_buttons[t].button_pressed = t == tool
		if t != "Building":
			_tool_buttons[t].text = _tool_label(t)
	_tool_buttons["Building"].text = Loc.t("Building: %s") % _neutral_name()
	_mirror_button.text = Loc.t("Mirror: %s") % (Loc.t("On") if doc.mirror else Loc.t("Off"))
	_size_button.text = Loc.t("Size: %d m") % doc.size_m
	_biome_button.text = Loc.t("Look: %s") % Loc.t(doc.biome.capitalize())
	if _canvas != null:
		_canvas.queue_redraw()


func _neutral_name() -> String:
	var content: ContentDb = menu.get("content") if menu != null else null
	var def: BuildingDef = content.get_building(MapDoc.NEUTRALS[neutral_index]) if content != null else null
	return Loc.t(def.name) if def != null else MapDoc.NEUTRALS[neutral_index]


## A tool's button label in the player's language (written out so
## tools/extract_strings.py finds the texts).
func _tool_label(t: String) -> String:
	match t:
		"Rock":
			return Loc.t("Rock")
		"Start":
			return Loc.t("Start")
		"Supply":
			return Loc.t("Supply")
		"House":
			return Loc.t("House")
		"Erase":
			return Loc.t("Erase")
	return t


## A tool button; its label is the tool's name (TOOLS), in the player's language.
func _tool(parent: Control, t: String) -> void:
	var b := _button(parent, t, func() -> void: select_tool(t))
	b.name = "Tool" + t
	b.custom_minimum_size = Vector2(143, 42)
	b.toggle_mode = true
	_tool_buttons[t] = b


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(290, 42)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## The top-down map: draws the MapDoc and turns clicks and touches into tool
## uses (a press and release for rocks, a press for everything else).
class _Canvas extends Control:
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
				editor.doc.erase_at(to_map(pos))
				queue_redraw()
			return
		if editor.tool == "Rock":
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
		if _drag_from.x >= 0:
			var r := Rect2(Vector2(mini(_drag_from.x, _drag_to.x), mini(_drag_from.y, _drag_to.y)),
				(Vector2(_drag_to - _drag_from)).abs())
			draw_rect(Rect2(o + r.position * s, r.size * s), Color(1, 1, 1, 0.4), false, 2.0)
