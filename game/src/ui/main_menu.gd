extends Control
## Main menu and skirmish setup (P1-32). Built in code; big touch-friendly
## buttons. Starting a match stores a scenario in MatchConfig.pending and
## switches to the game scene.

const GAME_SCENE: String = "res://scenes/main.tscn"
## The first skirmish map in id order is the default (P2-12: Riverside).
const DEFAULT_MAP: String = "riverside"

var content: ContentDb
var faction: String = "us"
var enemy: String = "kp"   ## the computer's faction (P3-02a)
var command: String = ""         ## your faction's Command (P5-02); "" = standard
var enemy_command: String = ""   ## the computer's
var credits_index: int = 1
var difficulty: String = "normal"   ## the computer opponent (P2-11)
var personality: String = "random"   ## its style (P3-13b, AiPersonality)
var team_mode: bool = false   ## 2v2 with a computer ally (P3-23b)
var ffa_mode: bool = false    ## free-for-all on a four-start map (P4-09)
var seats: int = 2            ## the mode's player count: 2, 4 or 6 (P4-24)
var ally: String = ""     ## 2v2: the computer ally's faction; "" = the same as yours
var enemy2: String = ""   ## 2v2: the second enemy's faction; "" = the same as the first
var map_id: String = DEFAULT_MAP
var preview := MapPreview.new()   ## the chosen map from above (P4-09)
var _map_button: Button
var _difficulty_button: Button
var _style_button: Button
var _faction_button: Button
var _enemy_button: Button
var _credits_button: Button
var _mode_button: Button
var _team_row: HBoxContainer   ## Ally and Enemy 2: shown in 2v2 only
var _ally_button: Button
var _enemy2_button: Button


func _ready() -> void:
	# Back from a LAN match: that session is over (P3-14a).
	if MatchConfig.net != null:
		MatchConfig.net.close()
		MatchConfig.net.queue_free()
		MatchConfig.net = null
	GameSettings.current().apply(get_tree())
	UiTheme.apply(get_tree())
	add_child(MusicPlayer.new())
	content = ContentDb.new()
	if not content.load_all(ContentDb.INDEX_PATH, ModLoader.mod_dirs()):   # mods (P3-17)
		for e: String in content.errors:
			push_error(e)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.13, 0.11)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	MenuBattle.add_behind(self, bg, content)   # a live battle behind the menu (P4-21)
	# The menu scrolls when the window is too short for it (the 2v2 row).
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var plate := PanelContainer.new()   # a riveted plate over the backdrop battle (P4-21)
	center.add_child(plate)
	var row := HBoxContainer.new()   # the menu, and the chosen map's preview beside it (P4-09)
	row.add_theme_constant_override("separation", 16)
	plate.add_child(row)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)   # fits 720p with the map and LAN rows
	row.add_child(box)
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(preview)

	var title := Label.new()
	title.text = "PROJECT ZERO HOUR"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_font_override("font", UiTheme.bold_font())
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := Label.new()
	sub.text = "early development build" + ("   ·   mods: %s" % ", ".join(content.mods) if not content.mods.is_empty() else "")
	sub.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	_map_button = _button(box, "", _cycle_map)
	_map_button.name = "Map"
	# Both sides on one row, so the menu still fits 720p.
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 8)
	box.add_child(sides)
	_faction_button = _button(sides, "", func() -> void: open_faction_picker(false))   # cards (P4-21b)
	_faction_button.name = "Faction"
	_enemy_button = _button(sides, "", func() -> void: open_faction_picker(true))
	_enemy_button.name = "Enemy"
	_share_row([_faction_button, _enemy_button], 206)
	# In 2v2, the ally's and the second enemy's factions (P3-23b).
	_team_row = HBoxContainer.new()
	_team_row.add_theme_constant_override("separation", 8)
	box.add_child(_team_row)
	_ally_button = _button(_team_row, "", _cycle_ally)
	_ally_button.name = "Ally"
	_enemy2_button = _button(_team_row, "", _cycle_enemy2)
	_enemy2_button.name = "Enemy2"
	_share_row([_ally_button, _enemy2_button], 206)
	# Credits and 1v1/2v2 share a row.
	var setup := HBoxContainer.new()
	setup.add_theme_constant_override("separation", 8)
	box.add_child(setup)
	_credits_button = _button(setup, "", _cycle_credits)
	_mode_button = _button(setup, "", _cycle_mode)
	_mode_button.name = "Mode"
	_share_row([_credits_button, _mode_button], 206)
	# Difficulty and style share a row, like the two sides.
	var computer := HBoxContainer.new()
	computer.add_theme_constant_override("separation", 8)
	box.add_child(computer)
	_difficulty_button = _button(computer, "", _cycle_difficulty)
	_difficulty_button.name = "Difficulty"
	_style_button = _button(computer, "", _cycle_style)
	_style_button.name = "Style"
	_share_row([_difficulty_button, _style_button], 206)
	_button(box, "Start skirmish vs computer", start_skirmish).name = "StartSkirmish"
	var watch_row := HBoxContainer.new()   # watching and the options share a row (P4-10)
	watch_row.add_theme_constant_override("separation", 8)
	box.add_child(watch_row)
	_button(watch_row, "Watch computers", start_watch).name = "Watch"
	_button(watch_row, "Options", open_skirmish_options).name = "Options"
	_share_row(watch_row.get_children(), 206)
	# LAN (P3-14) and online through a relay (P3-15) share a row.
	var net := HBoxContainer.new()
	net.add_theme_constant_override("separation", 8)
	box.add_child(net)
	_button(net, "LAN game", open_lan).name = "Lan"
	_button(net, "Online game", open_online).name = "Online"
	_share_row(net.get_children(), 206)
	# Operations (P4-04b) and the Gauntlet (P4-03) share a row.
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 8)
	box.add_child(modes)
	_button(modes, "Operations", open_operations).name = "Operations"
	_button(modes, "Gauntlet", open_gauntlet).name = "Gauntlet"
	_share_row(modes.get_children(), 206)
	# Load and the sandbox share a row (P4-03 made room for the Gauntlet).
	var extra := HBoxContainer.new()
	extra.add_theme_constant_override("separation", 8)
	box.add_child(extra)
	_button(extra, "Load game", open_load).name = "LoadGame"
	_button(extra, "Sandbox", start_sandbox).name = "Sandbox"
	_button(extra, "Map editor", open_map_editor).name = "MapEditor"   # P3-16
	_share_row(extra.get_children(), 134)
	# Settings and credits share a row (P4-06).
	var more := HBoxContainer.new()
	more.add_theme_constant_override("separation", 8)
	box.add_child(more)
	_button(more, "Settings", open_settings).name = "Settings"
	_button(more, "Replays", open_replays).name = "Replays"   # P4-09
	_button(more, "Credits", open_credits).name = "Credits"
	_share_row(more.get_children(), 134)
	_button(box, "Quit", func() -> void: get_tree().quit())
	_refresh_labels()
	DevCapture.attach_if_requested(self)
	# `godot --path game -- --scenario=<id>` skips the menu and starts that match.
	MenuDevArgs.apply(self)   # developer options (screenshots, test games)


func start_skirmish() -> void:
	_start(_scenario(false))


func start_watch() -> void:
	_start(_scenario(true))


## The skirmish the menu describes (watching: computer vs computer), with
## the Options screen's choices (P4-10).
func _scenario(watch: bool) -> Dictionary:
	var credits: int = content.skirmish_credits[credits_index]
	var level: String = "normal" if watch else difficulty
	var style: String = "balanced" if watch else personality
	var sc: Dictionary
	if ffa_mode:   # the two extra opponents use the 2v2 row's buttons (P4-09)
		sc = MatchConfig.skirmish_ffa(content, map_id, faction, credits, watch, level, enemy, style, ally, enemy2,
			command, enemy_command)
	elif team_mode:
		sc = MatchConfig.skirmish_2v2(content, map_id, faction, credits, watch, level, enemy, style, ally, enemy2,
			command, enemy_command)
	else:
		sc = MatchConfig.skirmish(content, map_id, faction, credits, watch, level, enemy, style, command, enemy_command)
	return SkirmishOptions.apply(content, sc)


func open_skirmish_options() -> SkirmishOptionsMenu:
	return _open(SkirmishOptionsMenu.new(), "SkirmishOptionsMenu") as SkirmishOptionsMenu


func start_sandbox() -> void:
	_start(content.scenarios.get("sandbox", {}))


func open_lan() -> LanMenu:
	return _open(LanMenu.new(), "LanMenu", true) as LanMenu


func open_online() -> OnlineMenu:
	return _open(OnlineMenu.new(), "OnlineMenu", true) as OnlineMenu


func open_load() -> LoadMenu:
	var menu := LoadMenu.new()
	menu.name = "LoadMenu"
	menu.chosen.connect(load_game)
	add_child(menu)
	return menu


## Starts a saved game (SaveGame.read data).
func load_game(data: Dictionary) -> void:
	MatchConfig.load_save = data
	_start(data.get("scenario_data", {}))


func open_replays() -> ReplayMenu:
	var menu := ReplayMenu.new()
	menu.name = "ReplayMenu"
	menu.chosen.connect(func(data: Dictionary) -> void:
		MatchConfig.watch_replay = data
		_start(ReplayViewer.scenario_of(content, data)))
	add_child(menu)
	return menu


func open_operations() -> OperationsMenu:
	return _open(OperationsMenu.new(), "OperationsMenu", true) as OperationsMenu


func open_gauntlet() -> GauntletMenu:
	return _open(GauntletMenu.new(), "GauntletMenu", true) as GauntletMenu


func open_map_editor() -> MapEditor:
	return _open(MapEditor.new(), "MapEditor", true) as MapEditor


## Loads the game's data and mods again (the map editor saved a map, P3-16)
## and keeps the current choices where they still exist.
func reload_content() -> void:
	var fresh := ContentDb.new()
	if not fresh.load_all(ContentDb.INDEX_PATH, ModLoader.mod_dirs()):
		for e: String in fresh.errors:
			push_error(e)
		return
	content = fresh
	if not content.maps.has(map_id):
		map_id = DEFAULT_MAP
	_refresh_labels()


func open_credits() -> CreditsMenu:
	return _open(CreditsMenu.new(), "CreditsMenu") as CreditsMenu


func open_settings() -> SettingsMenu:
	return _open(SettingsMenu.new(), "SettingsMenu") as SettingsMenu


## Opens a screen over the menu; `with_menu` screens get `menu` set to this one.
func _open(screen: Control, screen_name: String, with_menu: bool = false) -> Control:
	screen.name = screen_name
	if with_menu:
		screen.set("menu", self)
	add_child(screen)
	return screen


func _start(scenario: Dictionary) -> void:
	MatchConfig.pending = scenario
	LoadingScreen.open(get_tree(), content, scenario, GAME_SCENE)   # map, sides and a tip (P4-21)


## The faction cards (P4-21b) for your side or the enemy's: a faction and
## its standard forces or one of its Commands (P5-02).
func open_faction_picker(for_enemy: bool) -> FactionPicker:
	var picker := FactionPicker.new()
	picker.setup(content, Loc.t("Choose the enemy") if for_enemy else Loc.t("Choose your side"),
		[enemy, enemy_command] if for_enemy else [faction, command])
	picker.picked.connect(func(f: String, c: String) -> void:
		if for_enemy:
			enemy = f
			enemy_command = c
		else:
			faction = f
			command = c
		_refresh_labels())
	add_child(picker)
	return picker


func _cycle_ally() -> void:
	var ids: Array = MatchConfig.FACTIONS.keys()
	ally = ids[(ids.find(ally if ally != "" else faction) + 1) % ids.size()]
	_refresh_labels()


func _cycle_enemy2() -> void:
	var ids: Array = MatchConfig.FACTIONS.keys()
	enemy2 = ids[(ids.find(enemy2 if enemy2 != "" else enemy) + 1) % ids.size()]
	_refresh_labels()


## Maps offered for skirmish (MapDef.skirmish) in the current mode, in id
## order: 1v1 maps have two start positions, 2v2 maps four (P3-23b).
func skirmish_maps() -> Array[String]:
	return MenuSides.maps_for(content, seats)


## 1v1, 2v2 with an ally, free-for-all (P4-09), 3v3 and six-player
## free-for-all (P4-24), then 1v1 again; modes with no map are skipped.
func _cycle_mode() -> void:
	var modes: Array[Array] = MenuSides.MODES
	var at: int = modes.find([seats, team_mode, ffa_mode])
	for step: int in range(1, modes.size() + 1):
		var next: Array = modes[(at + step) % modes.size()]
		seats = next[0]
		team_mode = next[1]
		ffa_mode = next[2]
		if not skirmish_maps().is_empty():
			break
	var ids: Array[String] = skirmish_maps()
	map_id = DEFAULT_MAP if not team_mode and not ffa_mode and ids.has(DEFAULT_MAP) else ids[0]
	_refresh_labels()


func _cycle_map() -> void:
	var ids: Array[String] = skirmish_maps()
	if not ids.is_empty():
		map_id = ids[(ids.find(map_id) + 1) % ids.size()]
	_refresh_labels()


func _cycle_difficulty() -> void:
	var levels: Array[String] = ["easy", "normal", "hard", "brutal"]
	difficulty = levels[(levels.find(difficulty) + 1) % levels.size()]
	_refresh_labels()


func _cycle_style() -> void:
	var styles: Array[String] = ["random"]
	styles.append_array(AiPersonality.NAMES)
	personality = styles[(styles.find(personality) + 1) % styles.size()]
	_refresh_labels()


func _cycle_credits() -> void:
	credits_index = (credits_index + 1) % content.skirmish_credits.size()
	_refresh_labels()


func _refresh_labels() -> void:
	var map: MapDef = content.get_map(map_id)
	_map_button.text = Loc.t("Map: %s   (tap to change)") % (Loc.t(map.name) if map != null else map_id)
	preview.show_map(map)
	_faction_button.text = Loc.t("You: %s") % MenuSides.label(content, faction, command)
	_enemy_button.text = Loc.t("Enemy: %s") % MenuSides.label(content, enemy, enemy_command)
	var mine: CommandDef = content.get_command(command)
	_faction_button.tooltip_text = Loc.t(mine.description) if mine != null else ""
	var theirs: CommandDef = content.get_command(enemy_command)
	_enemy_button.tooltip_text = Loc.t(theirs.description) if theirs != null else ""
	_credits_button.text = Loc.t("Credits: %d") % content.skirmish_credits[credits_index]
	_mode_button.text = Loc.t("Mode: %s") % MenuSides.mode_label(seats, team_mode, ffa_mode)
	_team_row.visible = team_mode or ffa_mode
	var team: Array[String] = MenuSides.team_row(ffa_mode, faction, enemy, ally, enemy2)
	_ally_button.text = team[0]
	_enemy2_button.text = team[1]
	_difficulty_button.text = Loc.t("Computer: %s") % (Loc.t("Brutal (cheats: +20% income)") if difficulty == "brutal" \
		else Loc.t(difficulty.capitalize()))
	_style_button.text = Loc.t("Style: %s") % Loc.t(personality.capitalize())


## Buttons sharing a row: each at least `width` wide, all stretched alike.
func _share_row(buttons: Array, width: int) -> void:
	for b: Variant in buttons:
		(b as Button).custom_minimum_size = Vector2(width, 46)
		(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 46)   # 46: eleven rows fit 720p (P3-14a)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
