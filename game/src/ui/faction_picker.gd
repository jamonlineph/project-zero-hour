class_name FactionPicker
extends Control
## The faction picker (P4-21b): four cards, one per faction, each in that
## faction's interface skin, with three of its units' pictures, how it plays,
## and a button for its standard forces and each of its Commands (P5-02).
## Picking one emits `picked` and closes; Cancel or Esc closes without a
## change. Our own layout. UI only.

signal picked(faction: String, command: String)

## Three units that show what each faction is about (their build icons).
const SIGNATURE: Dictionary = {
	"us": ["us_mbt", "us_recon_drone", "us_stealth_fighter"],
	"ph": ["ph_swarm_launcher", "ph_sf_team", "ph_dune_hunter"],
	"cn": ["cn_rocket_artillery", "cn_infantry_squad", "cn_ew_vehicle"],
	"eu": ["eu_heavy_mbt", "eu_medics", "eu_lr_sam"],
}
## How each plays (docs/design/factions.md), in two short lines.
const STYLE: Dictionary = {
	"us": ["Expensive and precise: see first, strike from far away.",
		"Sensors, precision fire, stealth aircraft. Costly units and a slow start."],
	"ph": ["Rich and fast: buys the best, strikes with drones and special forces.",
		"The strongest economy, drone swarms, air defense. Few units, costly losses."],
	"cn": ["Mass and firepower: artillery, jamming and fortifications.",
		"Cheap infantry, massed rockets, jamming. Slow vehicles, a weak air force."],
	"eu": ["A coalition: well-rounded, tough, adapts its doctrine.",
		"Tough tanks, the best repair, strong air defense. Slow to mass up."],
}
const CARD_WIDTH: float = 290.0

var content: ContentDb
var choices: Array[Array] = []   ## [faction, command] for every button (tests)
var _buttons: Array[Button] = []


## Builds the cards; `current` is the side's [faction, command] now.
func setup(db: ContentDb, title: String, current: Array) -> void:
	content = db
	name = "FactionPicker"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.02, 0.85)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	center.add_child(outer)
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 30)
	head.add_theme_font_override("font", UiTheme.bold_font())
	head.add_theme_color_override("font_color", UiTheme.ACCENT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	outer.add_child(row)
	for f: String in MatchConfig.FACTIONS:
		row.add_child(_card(f, current))
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = Loc.t("Cancel")
	cancel.custom_minimum_size = Vector2(200, 46)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(queue_free)
	outer.add_child(cancel)


func _card(faction: String, current: Array) -> Control:
	var card := PanelContainer.new()
	card.name = "Card_" + faction
	card.theme = UiTheme.for_faction(faction)   # each card in its faction's skin
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var title := Label.new()
	title.text = Loc.t(MatchConfig.FACTIONS[faction])
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_font_override("font", UiTheme.bold_font())
	title.add_theme_color_override("font_color", UiTheme.accent(faction))
	box.add_child(title)
	var pictures := HBoxContainer.new()
	pictures.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(pictures)
	for id: String in SIGNATURE.get(faction, []):
		var unit: UnitDef = content.get_unit(id) if content != null else null
		if unit == null or not ResourceLoader.exists(unit.icon_path):
			continue
		var pic := TextureRect.new()
		pic.texture = load(unit.icon_path)
		pic.custom_minimum_size = Vector2(84, 84)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.tooltip_text = Loc.t(unit.name)
		pictures.add_child(pic)
	for line: String in STYLE.get(faction, []):
		var text := Label.new()
		text.text = Loc.t(line)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = CARD_WIDTH - 24
		text.add_theme_font_size_override("font_size", 15)
		box.add_child(text)
	var push := Control.new()   # the buttons line up at the bottom of every card
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(push)
	var options: Array[String] = [""]
	options.append_array(content.commands_of(faction) if content != null else [] as Array[String])
	for command: String in options:
		var def: CommandDef = content.get_command(command) if content != null else null
		var b := Button.new()
		b.name = "Pick_%s_%s" % [faction, command if command != "" else "standard"]
		b.text = Loc.t(def.name) if def != null else Loc.t("Standard forces")
		b.tooltip_text = Loc.t(def.description) if def != null else ""
		b.custom_minimum_size = Vector2(0, 44)
		b.toggle_mode = true
		b.button_pressed = current.size() == 2 and current[0] == faction and current[1] == command
		b.pressed.connect(func() -> void: choose(faction, command))
		box.add_child(b)
		choices.append([faction, command])
		_buttons.append(b)
	return card


## Picks a side and closes.
func choose(faction: String, command: String) -> void:
	picked.emit(faction, command)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
