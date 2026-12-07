class_name ReplayMenu
extends Control
## Lists saved replays, newest first (P4-09). Picking one emits `chosen` with
## its data (ReplayViewer.read); Back closes the list.

signal chosen(data: Dictionary)

var _list: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.08, 0.07, 1.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)
	var title := Label.new()
	title.text = "Replays"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 420)
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(560, 50)
	back.pressed.connect(queue_free)
	box.add_child(back)
	refresh()


func refresh() -> void:
	for c: Node in _list.get_children():
		c.queue_free()
	var replays: Array[Dictionary] = ReplayViewer.list()
	if replays.is_empty():
		var none := Label.new()
		none.text = "No replays yet. Save one from the pause menu (or F9) during a match."
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size.x = 540
		_list.add_child(none)
		return
	for r: Dictionary in replays:
		var b := Button.new()
		var seconds: int = int(r["seconds"])
		var map: String = str(r["map"]).capitalize() if str(r["map"]) != "" else Loc.t("Unknown map")
		b.text = Loc.t("%s   ·   %s   ·   %d:%02d long") % [str(r["saved_at"]).replace("T", " "),
			map, seconds / 60, seconds % 60]
		b.custom_minimum_size = Vector2(540, 50)
		b.pressed.connect(func() -> void: chosen.emit(ReplayViewer.read(str(r["path"]))))
		_list.add_child(b)
