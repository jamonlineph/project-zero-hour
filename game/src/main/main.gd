extends Node3D
## The match scene: loads content, builds the SimWorld from the scenario the
## menu chose (MatchConfig.pending), or from --scenario=<id> on the command
## line, or the sandbox, and wires the runner, view, camera, input and HUD.

## Default scenario; override with: godot --path game -- --scenario=skirmish_vs_ai
const DEFAULT_SCENARIO: String = "sandbox"
## The player on this machine: 1, or 2 when this machine joined a LAN game
## (P3-14a).
var local_player: int = 1
var watching: bool = false   ## a LAN watcher: player 1's side, no fog, no orders (P4-24)
const ENEMY_PLAYER: int = 2
const SEED: int = 20261125   ## match seed; developer videos can pass --seed=<n>

var content: ContentDb
var map_def: MapDef
var scenario_id: String = DEFAULT_SCENARIO
var _gauntlet_step: int = -1   ## a Gauntlet match's step (P4-03), or -1
var world: SimWorld
var runner: SimRunner
var game_view: GameView
var rts_camera: RtsCamera
var hud: Hud
var selection: SelectionController
var placement: PlacementController
var pause_menu: PauseMenu
var fog: FogOfWar
var terrain: TerrainView
var pointer: PointerFeedback
var _game_over_shown: bool = false
var director: CameraDirector
var mission_ui: MissionUi   ## briefing and objectives of a scripted mission (P4-04b)
## Loading a saved game (P3-22): fast-forwarding until done.
var loader: SaveLoader
var music: MusicPlayer   ## calm or battle music by the fighting, stings at the end (P4-16)
var viewer: ReplayViewer   ## watching a replay (P4-09), or null
var stats := MatchStats.new()   ## for the score screen at the end
var radar := RadarAlerts.new()   ## where we're under attack (P4-09)
var _loading_label: Label


func _ready() -> void:
	InputActions.register()
	UiTheme.apply(get_tree())
	music = MusicPlayer.new()
	add_child(music)
	content = ContentDb.new()
	if not content.load_all(ContentDb.INDEX_PATH, ModLoader.mod_dirs()):   # mods (P3-17)
		for message: String in content.errors:
			push_error(message)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--scenario="):
			scenario_id = arg.trim_prefix("--scenario=")
	var scenario: Dictionary = MatchConfig.pending if not MatchConfig.pending.is_empty() \
		else content.scenarios.get(scenario_id, {})
	MatchConfig.pending = {}
	var save_data: Dictionary = MatchConfig.load_save
	MatchConfig.load_save = {}
	var rejoin_data: Dictionary = MatchConfig.rejoin   # rejoining an online match (P3-15)
	MatchConfig.rejoin = {}
	var replay_data: Dictionary = MatchConfig.watch_replay
	MatchConfig.watch_replay = {}
	if not replay_data.is_empty():
		viewer = ReplayViewer.new()
		save_data = {}
	var from_file: Dictionary = replay_data if viewer != null else save_data
	if not from_file.is_empty():
		scenario = ReplayViewer.scenario_of(content, from_file)
	scenario_id = str(scenario.get("id", scenario_id))
	_gauntlet_step = -1 if viewer != null else int(scenario.get("gauntlet_step", -1))
	var seed_value: int = int(scenario.get("seed", DevCapture.arg("seed", str(SEED))))   # a rematch's (P4-24)
	var net: NetSession = MatchConfig.net
	MatchConfig.last_match = scenario.duplicate(true) if net == null and viewer == null and from_file.is_empty() else {}
	if not MatchConfig.last_match.is_empty():
		MatchConfig.last_match["seed"] = seed_value
	TeamColors.assign(scenario.get("players", []))   # the players' chosen colors (P4-24)
	if net != null:
		local_player = net.local_player_id
		watching = net.watching
		if watching:
			local_player = MatchConfig.human_ids(scenario)[0]
		seed_value = MatchConfig.net_seed
	if not from_file.is_empty():
		seed_value = int(from_file.get("seed", seed_value))
	world = MatchSetup.build_from(content, scenario, seed_value) if not scenario.is_empty() else null
	if world == null:
		push_error("Sandbox: scenario '%s' failed to load; using an empty map" % scenario_id)
		world = SimWorld.new(SEED, 128, 128)
	map_def = content.get_map(str(scenario.get("map", "")))
	if map_def == null:
		map_def = MapDef.new()
		map_def.width_m = 128
		map_def.height_m = 128
	_build_environment()

	runner = SimRunner.new()
	runner.name = "SimRunner"
	runner.world = world
	runner.local_player_id = local_player
	runner.scenario_id = scenario_id
	runner.seed_value = seed_value
	runner.process_priority = -10   # step the sim before the view reads it
	add_child(runner)
	if net != null:
		# LAN (P3-14a/b): every human must deliver every tick's batch; the
		# computer seats are added below and run on every machine.
		runner.players = MatchConfig.human_ids(scenario)
		runner.local_players = [] if watching else [local_player]
		net.attach(runner)
		net.desynced.connect(func(t: int, _m: int, _o: int) -> void:
			# NetSession kept the evidence (P3-14b): this machine's replay.
			hud.show_notice(Loc.t("Out of sync with the other player at tick %d. A replay was saved to %s: please send it with a bug report.") \
				% [t, ProjectSettings.globalize_path(net.last_desync_replay)], 15.0))
		net.player_replaced.connect(func(pid: int) -> void:
			hud.show_notice(Loc.t("Player %d left the game. A computer took over.") % pid, 12.0))
		net.rejoin.player_returned.connect(func(pid: int) -> void:
			if pid != local_player:
				hud.show_notice(Loc.t("Player %d is back.") % pid, 8.0))
		net.watch.room_closed.connect(func() -> void:   # online watchers (P4-24b)
			hud.show_notice(Loc.t("The players have left. There's nothing more to watch."), 15.0))
		net.peer_left.connect(func() -> void:
			if not net.is_host and not net.connected():
				hud.show_notice(Loc.t("Lost the connection to the relay. The match can't go on.") if net.via_relay \
					else Loc.t("The host left the game. The match can't go on."), 15.0))
	if viewer != null:
		viewer.begin(runner, replay_data, content)   # every recorded order, the computers' too
	else:
		runner.add_ai_from_scenario(content, scenario)
	runner.scenario_data = scenario
	if net == null and viewer == null:   # skirmish option (P4-10): single player only
		runner.speed = clampi(int(scenario.get("game_speed", 100)), 50, 200) / 100.0
	runner.start()
	if not save_data.is_empty():
		loader = SaveLoader.new()
		loader.begin(runner, save_data)
		runner.paused = true
	elif not rejoin_data.is_empty() and net != null:
		var rejoining := MatchRejoin.new()
		rejoining.session = net
		rejoining.begin(runner, rejoin_data)
		loader = rejoining
		runner.paused = true
	game_view = GameView.new()
	game_view.name = "GameView"
	game_view.setup(world, content)
	game_view.ground_height = terrain.height_at
	if map_def.has_water():
		game_view.water_level_m = map_def.water_level_cm / 100.0
	game_view.reveal_all = DevCapture.reveal_requested() or viewer != null or watching
	game_view.local_player_id = local_player
	add_child(game_view)
	game_view.sync(0.0)

	rts_camera = RtsCamera.new()
	rts_camera.name = "RtsCamera"
	add_child(rts_camera)
	rts_camera.set_bounds(Rect2(0, 0, map_def.width_m, map_def.height_m))
	rts_camera.ground_height = terrain.height_at
	rts_camera.focus_on(_start_focus())
	# Developer screenshots: --select=<def_id> selects the local player's units
	# or buildings of that type, so the command grid shows their buttons.
	var select_def: String = DevCapture.arg("select")
	if select_def != "":
		_select_on_start.call_deferred(select_def)
	# --open=pause|settings|commander opens that screen (UI screenshots).
	match DevCapture.arg("open"):
		"pause":
			(func() -> void: pause_menu.open_paused()).call_deferred()   # pause_menu is made later in _ready
		"settings":
			(func() -> void: pause_menu.open_paused(); pause_menu.open_settings()).call_deferred()
		"commander":
			(func() -> void: if hud.power_bar != null: hud.power_bar.open_commander()).call_deferred()
	var cam: Variant = DevCapture.camera_override()
	if cam != null:
		rts_camera.focus_on(Vector3(cam.x, 0.0, cam.y))
		rts_camera.distance = cam.z
		rts_camera.zoom_by(1.0)

	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.setup(runner)
	if MatchConfig.net != null:
		ChatBox.wire(hud, MatchConfig.net)   # chat with the other players (P4-24)

	selection = SelectionController.new()
	selection.name = "SelectionController"
	selection.setup(runner, game_view, rts_camera, hud.selection_box, local_player)
	selection.selection_changed.connect(hud.on_selection_changed)
	if watching:   # a watcher selects and orders nothing (P4-24)
		selection.set_process_unhandled_input(false)
		hud.show_notice(Loc.t("Watching: the whole map is shown; the players can't see you."), 8.0)
	VoiceCues.wire(game_view.sounds, selection, hud, world.get_player(local_player).faction)   # P4-15
	selection.selection_changed.connect(func(ids: Array[int]) -> void:
		if not ids.is_empty():
			game_view.sounds.play_ack())
	hud.command_grid.activated.connect(func(_slot: int) -> void: game_view.sounds.play_ui("ui_click"))
	add_child(selection)

	placement = PlacementController.new()
	placement.name = "Placement"
	add_child(placement)
	placement.setup(runner, rts_camera, selection)
	VoiceCues.wire_sounds(game_view.sounds, placement, map_def.biome)   # P4-14
	selection.placement = placement
	selection.hotkey_handler = hud.command_grid.handle_key
	hud.bind_controls(selection, rts_camera, placement)
	hud.minimap.radar = radar   # radar alerts (P4-09)
	hud.minimap.reveal_all = game_view.reveal_all
	hud.touch_bar.alert_button.pressed.connect(jump_to_alert)

	pointer = PointerFeedback.new()
	pointer.setup(selection)
	add_child(pointer)

	GameSettings.current().apply(get_tree())
	DevCapture.attach_if_requested(self)
	_attach_director()

	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	pause_menu.setup(runner)
	hud.add_child(pause_menu)
	hud.menu_requested.connect(pause_menu.toggle)
	if viewer != null:
		var bar := ReplayBar.new()
		bar.setup(viewer)
		hud.add_child(bar)
	elif world.mission != null:   # not when watching: a replay mustn't unlock the next mission
		mission_ui = MissionUi.new()   # briefing and objectives (P4-04b)
		hud.add_child(mission_ui)
		mission_ui.setup(runner, runner.scenario_data, loader == null)   # no briefing when loading a save


## F9 saves the match so far as a replay in user://replays/.
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		hud.toggle_help()
		return
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE and not placement.active:
		pause_menu.toggle()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_BACKSPACE:
		jump_to_alert()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F9:
		var path: String = ReplayViewer.dir.path_join("replay_%d.json" % Time.get_unix_time_from_system())
		var err: Error = runner.make_replay().save(path)
		print("Replay saved to %s (%s)" % [ProjectSettings.globalize_path(path), error_string(err)])


## The camera goes to the newest radar alert, then older ones on each press
## (Backspace or the touch bar's Alert button, P4-09).
func jump_to_alert() -> void:
	var at: Variant = radar.next_jump()
	if at != null:
		rts_camera.focus_on(at as Vector3)


func _process(_delta: float) -> void:
	if loader != null:
		_continue_loading()
		return
	game_view.sync(runner.alpha)
	stats.observe(world, runner.pending_events)   # before the end screen reads it
	var now: int = Time.get_ticks_msec()
	if radar.observe_deaths(runner.pending_events, local_player, now) or radar.observe(world, local_player, now):
		VoiceCues.under_attack(game_view.sounds, radar)   # the alarm and the announcer (P4-15)
	VoiceCues.check_power(game_view.sounds, world.get_player(local_player))
	hud.touch_bar.alert_button.visible = radar.has_fresh(now)
	if world.game_over and not _game_over_shown:
		_game_over_shown = true
		var my_team: int = world.team_of(local_player)
		var won: bool = world.winner_team != 0 and world.winner_team == my_team
		VoiceCues.game_over(game_view.sounds, won, world.winner_team == 0)
		music.play_sting(won)
		pause_menu.open_game_over("Draw" if world.winner_team == 0 else ("Victory" if won else "Defeat"),
			stats.table(world, local_player))
		if won and _gauntlet_step >= 0:
			Gauntlet.record_win(_gauntlet_step)   # the next commander unlocks (P4-03)
		if mission_ui != null:
			mission_ui.finished(won)   # the next mission of the operation unlocks (P4-04b)
	game_view.play_events(runner.pending_events)
	music.note_combat(MusicPlayer.combat_in(runner.pending_events, world, local_player))
	_shake_for(runner.pending_events)
	for ev: Dictionary in runner.pending_events:   # "Ally: attack here" was sent (P3-23b)
		if ev["type"] == "ally_call" and int(ev["player"]) == local_player:
			hud.show_notice(Loc.t("Your ally is on the way."), 4.0)
	if director != null:
		director.observe(runner.pending_events)
	if mission_ui != null:
		mission_ui.observe(runner.pending_events, hud)
	runner.pending_events.clear()


## Big blasts near the view shake the camera (P3-20 setting): a building
## destroyed, or a hit with a wide splash (strikes, superweapons).
func _shake_for(events: Array[Dictionary]) -> void:
	var focus := Vector2(rts_camera.position.x, rts_camera.position.z)
	for ev: Dictionary in events:
		var strength: float = 0.0
		if ev["type"] == "died" and content.get_building(str(ev.get("def_id", ""))) != null:
			strength = 0.5
		elif ev["type"] == "hit" and int(ev.get("radius", 0)) >= Fx.from_int(8):
			strength = 0.35
		if strength > 0.0 and focus.distance_to(Vector2(Fx.to_float(ev["x"]), Fx.to_float(ev["y"]))) < 70.0:
			rts_camera.shake(strength)


func _select_on_start(def_id: String) -> void:
	var ids: Array[int] = []
	for id: int in world.entity_ids:
		if world.entities[id].player_id == local_player and world.entities[id].def_id == def_id:
			ids.append(id)
	selection.select_ids(ids)


## Gameplay-video tools (--director, --speed=, --shot-dir=, --shot-every=).
func _attach_director() -> void:
	if not OS.get_cmdline_user_args().has("--director"):
		return
	Engine.time_scale = clampf(float(DevCapture.arg("speed", "1")), 0.25, 8.0)
	hud.toggle_help()
	director = CameraDirector.new()
	director.shot_dir = DevCapture.arg("shot-dir")
	director.shot_every_s = float(DevCapture.arg("shot-every", "10"))
	director.setup(world, content, rts_camera)
	add_child(director)


## Fast-forwards a loaded save a chunk per frame behind a progress label.
func _continue_loading() -> void:
	if _loading_label == null:
		_loading_label = Label.new()
		_loading_label.name = "Loading"
		_loading_label.add_theme_font_size_override("font_size", 32)
		_loading_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		hud.add_child(_loading_label)
	if not loader.advance(450):
		_loading_label.text = loader.label_text()
		return
	var ok: bool = loader.matches()
	loader.finish()
	loader = null
	_loading_label.queue_free()
	runner.pending_events.clear()   # don't replay the whole match's sounds
	runner.paused = false
	game_view.sync(0.0)
	rts_camera.focus_on(_start_focus())
	if not ok:
		push_warning("Loaded save differs from when it was saved (the game's data changed since).")
		hud.show_notice("This save was made with a different game version; it may play out differently.")


## Where the camera starts: the local player's HQ (or first building or
## unit), else the map's first start position, else left of center.
func _start_focus() -> Vector3:
	var fallback: SimEntity = null
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.player_id != local_player:
			continue
		if e.def_id.ends_with("_command_hq"):
			return Vector3(Fx.to_float(e.x), 0.0, Fx.to_float(e.y))
		if fallback == null or (e.building != null and fallback.building == null):
			fallback = e
	if fallback != null:
		return Vector3(Fx.to_float(fallback.x), 0.0, Fx.to_float(fallback.y))
	if not map_def.start_positions.is_empty():
		var p: Vector2i = map_def.start_positions[0]
		return Vector3(p.x, 0.0, p.y)
	return Vector3(map_def.width_m * 0.35, 0.0, map_def.height_m * 0.5)


func _build_environment() -> void:
	Lighting.build(self, map_def.biome)   # sun, sky and exposure per biome (P4-18)

	# Terrain materials darken under the local player's fog of war (P1-27).
	fog = FogOfWar.new()
	fog.reveal_all = DevCapture.reveal_requested() or viewer != null or watching   # replays and watchers see everything
	fog.setup(world, local_player)
	add_child(fog)

	terrain = TerrainView.new()
	terrain.build(map_def, fog)
	add_child(terrain)
	HouseModel.biome = map_def.biome
	var features := MapFeaturesView.new()
	features.build(map_def, fog, terrain.height_at)
	add_child(features)
	var props := PropsView.new()   # scattered scenery (P3-23d)
	props.build(map_def, fog)
	add_child(props)
	var dressing := DressingView.new()   # poles, cars and fences in towns (P4-19)
	dressing.build(map_def, fog, terrain.height_at)
	add_child(dressing)

