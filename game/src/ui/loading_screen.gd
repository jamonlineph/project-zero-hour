class_name LoadingScreen
extends CanvasLayer
## The loading screen (P4-21): while a match builds, the map from above, who
## plays whom, and a tip. It sits on the window's root, so it stays up while
## the game scene replaces the menu, then fades out once the battlefield has
## drawn. UI only.

const TIPS: Array[String] = [
	"Supply trucks are your income: guard them, and build more as the fields spread out.",
	"Low power slows production and switches off defenses. Build power before you expand.",
	"Jammers blind drones nearby; fiber-optic drones ignore them.",
	"Infantry can capture neutral buildings for their bonuses.",
	"Veteran units fire faster and take less damage. Keep them alive.",
	"Hold ground keeps a unit in place; hold fire keeps it hidden.",
	"Shift queues orders: set waypoints for a flanking route.",
	"Ctrl and a number saves a group; press the number twice to jump to it.",
	"Commander points come with rank. Spend them in the Commander panel.",
	"Garrisoned houses turn infantry into a fortress. Flush them out with fire.",
	"A superweapon's target shows for everyone as soon as it launches. Move out.",
	"Wrecks can drop salvage crates: drive over them for credits or upgrades.",
]
const SHOW_FRAMES: int = 2      ## frames drawn before the scene change blocks the window
const FADE_S: float = 0.35

var tip: String = ""
var _root: Control


## Shows the screen for `scenario`, then changes to `scene_path`.
static func open(tree: SceneTree, content: ContentDb, scenario: Dictionary, scene_path: String) -> LoadingScreen:
	var already: LoadingScreen = tree.root.get_node_or_null("LoadingScreen") as LoadingScreen
	if already != null:   # a second click while it's starting
		return already
	var screen := LoadingScreen.new()
	screen.build(content, scenario)
	tree.root.add_child(screen)
	screen._go(tree, scene_path)
	return screen


func build(content: ContentDb, scenario: Dictionary) -> void:
	name = "LoadingScreen"
	TeamColors.assign(scenario.get("players", []))   # the sides in their match colors (P4-24)
	layer = 100
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiTheme.get_theme()
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.06)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	panel.add_child(row)
	var map: MapDef = content.get_map(str(scenario.get("map", ""))) if content != null else null
	var preview := MapPreview.new()
	preview.show_map(map)
	row.add_child(preview)
	var info := VBoxContainer.new()
	info.custom_minimum_size.x = 440
	info.add_theme_constant_override("separation", 10)
	row.add_child(info)
	var title := Label.new()
	title.name = "MapName"
	title.text = Loc.t(map.name) if map != null and map.name != "" else Loc.t(str(scenario.get("name", "Skirmish")))
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_font_override("font", UiTheme.bold_font())
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	info.add_child(title)
	for line: Array in sides(scenario):
		var side := Label.new()
		side.text = line[0]
		side.add_theme_font_size_override("font_size", 20)
		side.add_theme_color_override("font_color", line[1])
		info.add_child(side)
	tip = TIPS[randi() % TIPS.size()]
	var tip_label := Label.new()
	tip_label.name = "Tip"
	tip_label.text = Loc.t("Tip: %s") % Loc.t(tip)
	tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_label.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	info.add_child(tip_label)
	var loading := Label.new()
	loading.text = Loc.t("Loading the battlefield...")
	info.add_child(loading)


## One line per player: "1  America (you)" in that player's color.
static func sides(scenario: Dictionary) -> Array[Array]:
	var out: Array[Array] = []
	var players: Array = scenario.get("players", [])
	for p: Variant in players:
		var d: Dictionary = p
		var id: int = int(d.get("id", 0))
		var who: String = Loc.t(MatchConfig.FACTIONS.get(str(d.get("faction", "")), "?"))
		var role: String = Loc.t("computer") if d.has("ai") else Loc.t("you")
		out.append(["%d   %s  (%s)" % [id, who, role], TeamColors.for_player(id)])
	return out


func _go(tree: SceneTree, scene_path: String) -> void:
	for i: int in SHOW_FRAMES:
		await tree.process_frame
	tree.change_scene_to_file(scene_path)
	for i: int in 3:   # the new scene is built during these; then the battlefield draws
		await tree.process_frame
	if not is_inside_tree():
		return
	var fade: Tween = _root.create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, FADE_S)
	fade.tween_callback(queue_free)
