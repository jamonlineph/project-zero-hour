class_name SkirmishOptionsMenu
extends Control
## The skirmish menu's Options screen (P4-10): one button per option
## (SkirmishOptions), each press moves it to its next choice; Back closes it.

var _buttons: Dictionary[String, Button] = {}


func _ready() -> void:
	name = "SkirmishOptionsMenu"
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
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var title := Label.new()
	title.text = "Skirmish options"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for row: Array in labels():
		var key: String = row[0]
		var b := _button(box, "", func() -> void:
			SkirmishOptions.cycle(key)
			refresh())
		b.name = key.capitalize()
		_buttons[key] = b
	var note := Label.new()
	note.text = "Game speed applies to games against the computer only."
	note.add_theme_font_size_override("font_size", 16)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	_button(box, "Back", queue_free).name = "Back"
	refresh()


func refresh() -> void:
	for row: Array in labels():
		_buttons[row[0]].text = row[1]


## Each option's button text, in order: [key, text].
static func labels() -> Array[Array]:
	var on: String = Loc.t("On")
	var off: String = Loc.t("Off")
	return [
		["superweapons", Loc.t("Superweapons: %s") % (on if bool(SkirmishOptions.get_value("superweapons")) else off)],
		["start", Loc.t("Starting force: %s") % (Loc.t("Small army") if str(SkirmishOptions.get_value("start")) == "army" \
			else Loc.t("Base only"))],
		["salvage", Loc.t("Salvage crates: %s") % (on if bool(SkirmishOptions.get_value("salvage")) else off)],
		["speed", Loc.t("Game speed: %d%%") % int(SkirmishOptions.get_value("speed"))],
		["color", Loc.t("Your color: %s") % Loc.t(TeamColors.NAMES[int(SkirmishOptions.get_value("color")) - 1])],
	]


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(440, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
