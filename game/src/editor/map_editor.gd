class_name MapEditor
extends Control
## The map editor (P3-16): a top-down view of a MapDoc with tools to place
## rocks (drag a rectangle), start positions, supply sites, neutral buildings
## and houses, and to erase (or right-click). Everything placed is mirrored
## across the middle while "Mirror" is on, so the map is fair for 1v1 and
## 2v2. "Check" lists problems, "Save" writes the map as a mod
## (user://mods/map_<id>), "Play" saves and starts a skirmish on it. Undo and
## Redo (also Ctrl+Z, Ctrl+Y or Ctrl+Shift+Z) step through the edits
## (MapHistory). Paint lays dirt, rock or mud on the ground (tap the tool
## again for the next one), Road drags a road, and "Plan roads" lays roads
## between the starts and the towns along vehicle paths (P4-17b). Works with a
## mouse and with touch.

## The tools, by the name on their buttons (translated in _refresh).
const TOOLS: Array[String] = ["Rock", "Start", "Supply", "Building", "House", "Hill", "Water", "Bridge", "Paint", "Road", "Erase"]
## Tools placed by dragging a rectangle (a tap makes a small one); Road drags a line.
const DRAG_TOOLS: Array[String] = ["Rock", "Water", "Bridge", "Paint", "Road"]

var menu: Control   ## the main menu (content, and starting a skirmish)
var doc := MapDoc.new()
var history := MapHistory.new()
var tool: String = "Rock"
var neutral_index: int = 0
var paint_index: int = 0   ## which ground Paint lays: MapGround.LAYERS (P4-17b)
var saved: bool = false
var _canvas: MapCanvas
var _status: Label
var _name: LineEdit
var _tool_buttons: Dictionary[String, Button] = {}
var _mirror_button: Button
var _size_button: Button
var _biome_button: Button
var _open_index: int = -1
var _undo_button: Button
var _redo_button: Button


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
	var scroll := ScrollContainer.new()   # the panel scrolls on short screens
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(312, 0)
	margin.add_child(scroll)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(300, 0)
	panel.add_theme_constant_override("separation", 6)
	scroll.add_child(panel)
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
	if TOOLS.size() % 2 == 1:
		tools.add_child(Control.new())   # Undo and Redo start a row of their own
	_undo_button = _button(tools, "Undo", undo)   # in the tools' grid, so the sizes match
	_undo_button.name = "Undo"
	_undo_button.custom_minimum_size = Vector2(143, 42)
	_redo_button = _button(tools, "Redo", redo)
	_redo_button.name = "Redo"
	_redo_button.custom_minimum_size = Vector2(143, 42)
	_mirror_button = _button(panel, "", func() -> void:
		doc.mirror = not doc.mirror
		_refresh())
	_mirror_button.name = "Mirror"
	_size_button = _button(panel, "", _cycle_size)
	_size_button.name = "Size"
	_biome_button = _button(panel, "", _cycle_biome)
	_biome_button.name = "Look"
	_button(panel, "Plan roads", plan_roads).name = "PlanRoads"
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
	_canvas = MapCanvas.new()
	_canvas.editor = self
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_canvas)
	select_tool("Rock")
	_status.text = "Place two or four starts, then rocks, supply sites and buildings; hills, water and bridges shape the ground. Right-click (or the Erase tool) removes."


func select_tool(t: String) -> void:
	if t == "Building" and tool == "Building":
		neutral_index = (neutral_index + 1) % MapDoc.NEUTRALS.size()   # tap again: the next kind
	if t == "Paint" and tool == "Paint":
		paint_index = (paint_index + 1) % MapGround.LAYERS.size()
	tool = t
	_refresh()


## Applies the current tool at a map point (meters). A rock needs a second
## corner: `to` (the end of the drag).
func apply_tool(at: Vector2i, to: Vector2i = Vector2i(-1, -1)) -> void:
	var before: String = MapHistory.snapshot(doc)
	match tool:
		"Rock":
			doc.add_obstacle(at, to if to.x >= 0 else at + Vector2i(6, 6))
		"Hill":
			doc.add_hill(at)
		"Water":
			doc.add_water(at, to if to.x >= 0 else at + Vector2i(12, 12))
		"Bridge":
			doc.add_bridge(at, to if to.x >= 0 else at + Vector2i(16, 8))
		"Start":
			if not doc.add_start(at):
				_status.text = "A map has at most 4 starts. Erase one first."
		"Supply":
			doc.add_supply(at)
		"Building":
			doc.add_neutral(MapDoc.NEUTRALS[neutral_index], at)
		"House":
			doc.add_house(at)
		"Paint":
			doc.add_paint(at, to if to.x >= 0 else at + Vector2i(8, 8), MapGround.LAYERS[paint_index])
		"Road":
			if to.x >= 0 and to != at:
				doc.add_road(at, to)
		"Erase":
			doc.erase_at(at)
	_edited(before)


## Erases what is at a map point, whatever the tool (right-click).
func erase(at: Vector2i) -> void:
	var before: String = MapHistory.snapshot(doc)
	doc.erase_at(at)
	_edited(before)


## Takes back the last edit. Returns false if there was none.
func undo() -> bool:
	var back: MapDoc = history.undo(doc)
	if back == null:
		_status.text = "Nothing to undo."
		return false
	_replace(back)
	return true


## Puts back the last edit undone. Returns false if there was none.
func redo() -> bool:
	var again: MapDoc = history.redo(doc)
	if again == null:
		_status.text = "Nothing to redo."
		return false
	_replace(again)
	return true


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or not key.is_command_or_control_pressed():
		return
	if key.keycode == KEY_Z and not key.shift_pressed:
		undo()
		accept_event()
	elif key.keycode == KEY_Y or (key.keycode == KEY_Z and key.shift_pressed):
		redo()
		accept_event()


## After an edit: remember the map as it was, for undo.
func _edited(before: String) -> void:
	history.record(before, doc)
	saved = false
	_refresh()


func _replace(new_doc: MapDoc) -> void:
	doc = new_doc
	_name.text = doc.name
	saved = false
	_refresh()


## Lays roads between the starts and from the towns, along the paths a
## vehicle would drive (RoadPlanner), in place of the map's roads (P4-17b).
func plan_roads() -> bool:
	var content: ContentDb = menu.get("content") if menu != null else null
	if content == null or doc.starts.size() < 2:
		_status.text = Loc.t("Place at least two starts first.")
		return false
	var before: String = MapHistory.snapshot(doc)
	doc.ground.roads = RoadPlanner.plan_map(content, doc.to_map_def())
	_edited(before)
	_status.text = Loc.t("Planned %d roads.") % doc.ground.roads.size()
	return true


## Lists what would spoil a match on this map, or says it's ready.
func check() -> bool:
	var content: ContentDb = menu.get("content") if menu != null else null
	var problems: PackedStringArray = doc.problems(content)
	if problems.is_empty():
		_status.text = Loc.t("Ready to play: %d players.") % doc.starts.size()
		return true
	_status.text = "\n".join(problems)   # already in the player's language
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
	menu.set("team_mode", doc.starts.size() >= 4)   # 2v2, or 3v3 with six starts (P4-24)
	menu.set("seats", doc.starts.size())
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
		history.clear()
		_name.text = doc.name
		saved = true
		_status.text = Loc.t("Opened %s.") % doc.name
		_refresh()


func close() -> void:
	queue_free()


func _cycle_size() -> void:
	var before: String = MapHistory.snapshot(doc)
	var i: int = MapDoc.SIZES.find(doc.size_m)
	doc.resize(MapDoc.SIZES[(i + 1) % MapDoc.SIZES.size()])
	_edited(before)


func _cycle_biome() -> void:
	var before: String = MapHistory.snapshot(doc)
	var i: int = MapDef.BIOMES.find(doc.biome)
	doc.biome = MapDef.BIOMES[(i + 1) % MapDef.BIOMES.size()]
	_edited(before)


func _refresh() -> void:
	for t: String in _tool_buttons:
		_tool_buttons[t].button_pressed = t == tool
		if t != "Building" and t != "Paint":
			_tool_buttons[t].text = _tool_label(t)
	_tool_buttons["Building"].text = Loc.t("Building: %s") % _neutral_name()
	_tool_buttons["Paint"].text = Loc.t("Paint: %s") % _paint_name()
	_mirror_button.text = Loc.t("Mirror: %s") % (Loc.t("On") if doc.mirror else Loc.t("Off"))
	_size_button.text = Loc.t("Size: %d m") % doc.size_m
	_biome_button.text = Loc.t("Look: %s") % Loc.t(doc.biome.capitalize())
	_undo_button.disabled = not history.can_undo()
	_redo_button.disabled = not history.can_redo()
	if _canvas != null:
		_canvas.queue_redraw()


func _neutral_name() -> String:
	var content: ContentDb = menu.get("content") if menu != null else null
	var def: BuildingDef = content.get_building(MapDoc.NEUTRALS[neutral_index]) if content != null else null
	return Loc.t(def.name) if def != null else MapDoc.NEUTRALS[neutral_index]


func _paint_name() -> String:
	match MapGround.LAYERS[paint_index]:
		"dirt":
			return Loc.t("dirt")
		"rock":
			return Loc.t("rock")
	return Loc.t("mud")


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
		"Hill":
			return Loc.t("Hill")
		"Water":
			return Loc.t("Water")
		"Bridge":
			return Loc.t("Bridge")
		"Road":
			return Loc.t("Road")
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
