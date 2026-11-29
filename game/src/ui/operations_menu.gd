class_name OperationsMenu
extends Control
## The Operations screen (P4-04b): each operation's missions, which are won,
## and a button to play the next one.

var menu: Control   ## the main menu (content, _start)
var _list: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.08, 0.07, 1.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	var title := Label.new()
	title.text = "Operations"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	var back := Button.new()
	back.name = "Back"
	back.text = "Back"
	back.custom_minimum_size = Vector2(220, 50)
	back.add_theme_font_size_override("font_size", 20)
	back.pressed.connect(queue_free)
	box.add_child(back)
	refresh()


func refresh() -> void:
	for c: Node in _list.get_children():
		c.queue_free()
	var content: ContentDb = menu.get("content") if menu != null else null
	for op: Dictionary in Operations.all():
		var head := Label.new()
		head.text = "%s   (%s)\n%s" % [Loc.t(str(op["name"])), Loc.t(MatchConfig.FACTIONS.get(str(op["faction"]), op["faction"])),
			Loc.t(str(op.get("summary", "")))]
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.add_theme_font_size_override("font_size", 20)
		head.add_theme_color_override("font_color", UiTheme.ACCENT)
		_list.add_child(head)
		var done: int = Operations.won(str(op["id"]))
		var missions: Array = op["missions"]
		for i: int in missions.size():
			var sc: Dictionary = content.scenarios.get(str(missions[i]), {}) if content != null else {}
			var m: Dictionary = sc.get("mission", {})
			var line := HBoxContainer.new()
			_list.add_child(line)
			var text := Label.new()
			text.text = "%d. %s" % [i + 1, Loc.t(str(m.get("title", missions[i])))]
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			text.modulate = Color(1, 1, 1, 1) if i <= done else Color(1, 1, 1, 0.45)
			line.add_child(text)
			var b := Button.new()
			b.name = "Play_%s_%d" % [op["id"], i]
			b.custom_minimum_size = Vector2(150, 46)
			b.focus_mode = Control.FOCUS_NONE
			if i < done:
				b.text = "Won"
				var again: int = i
				b.pressed.connect(func() -> void: play(op, again))   # replay a won mission
			elif i == done:
				b.text = "Play"
				var step: int = i
				b.pressed.connect(func() -> void: play(op, step))
			else:
				b.text = "Locked"
				b.disabled = true
			line.add_child(b)
		if done >= missions.size():
			var won := Label.new()
			won.text = "Operation complete."
			won.add_theme_color_override("font_color", UiTheme.ACCENT)
			_list.add_child(won)


func play(op: Dictionary, step: int) -> void:
	menu.call("_start", Operations.scenario(menu.get("content"), op, step))
