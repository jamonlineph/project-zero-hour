class_name ResourceBar
extends PanelContainer
## The HUD's top bar (P4-21): credits, power, commander rank and match time,
## each behind its own icon in the faction's accent color. A fund payment
## shows next to the credits for a few seconds; low power turns the power
## reading red. Icons come from tools/gen_ui_art.py.

const ICON_DIR: String = "res://assets/ui/icons/"
const LOW_POWER := Color(1.0, 0.35, 0.28)

var credits: Label
var power: Label
var rank: Label
var clock: Label
var _icons: Array[TextureRect] = []


func _init() -> void:
	name = "TopBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	credits = _item(row, "credits")
	power = _item(row, "power")
	rank = _item(row, "rank")
	clock = _item(row, "clock")


## Tints the icons with the faction's accent.
func set_accent(color: Color) -> void:
	for icon: TextureRect in _icons:
		icon.modulate = color


func refresh(p: SimPlayer, seconds: int, fund_gain: int) -> void:
	credits.text = "%d%s" % [p.credits, Loc.t("  (+%d fund)") % fund_gain if fund_gain > 0 else ""]
	power.text = Loc.t("%d / %d%s") % [p.power_used, p.power_produced, Loc.t("  LOW POWER") if p.low_power() else ""]
	if p.low_power():
		power.add_theme_color_override("font_color", LOW_POWER)
	else:
		power.remove_theme_color_override("font_color")
	rank.text = Loc.t("Rank %d") % p.rank
	clock.text = "%d:%02d" % [seconds / 60, seconds % 60]


func _item(row: HBoxContainer, icon_name: String) -> Label:
	var icon := TextureRect.new()
	icon.name = icon_name.capitalize() + "Icon"
	var path: String = ICON_DIR + icon_name + ".png"
	icon.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	_icons.append(icon)
	var label := Label.new()
	label.name = icon_name.capitalize()
	label.add_theme_font_size_override("font_size", 18)
	label.custom_minimum_size.x = 64
	row.add_child(label)
	var gap := Control.new()
	gap.custom_minimum_size.x = 14
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	return label
