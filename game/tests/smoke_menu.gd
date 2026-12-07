extends SceneTree
## Smoke test for the menus (P1-32): open the main menu, start a skirmish
## against the computer, check the match loaded with an AI opponent, pause
## and resume, and that no errors were logged. Run by tools/run_tests.sh.

class ErrorCounter extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_rationale: String, _editor_notify: bool, error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_ERROR or error_type == Logger.ERROR_TYPE_SCRIPT:
			count += 1


var _errors := ErrorCounter.new()


func _initialize() -> void:
	# Never read or write the player's real settings from a test.
	GameSettings.file_path = "user://test_settings_smoke_menu.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.file_path))
	GameSettings.reset_current()
	OS.add_logger(_errors)
	_run.call_deferred()


func _run() -> void:
	var failures: PackedStringArray = []
	change_scene_to_file("res://scenes/menu.tscn")
	for i: int in 5:
		await process_frame
	var menu: Node = current_scene
	if menu == null or not menu.has_method("start_skirmish"):
		failures.append("the main menu did not load")
	else:
		failures.append_array(await _check_settings(menu))
		# P2-12: Riverside is the default skirmish map, and the map button cycles.
		if menu.get("map_id") != "riverside":
			failures.append("the default skirmish map is not Riverside")
		var map_button: Button = menu.find_child("Map", true, false)
		map_button.pressed.emit()
		if menu.get("map_id") == "riverside":
			failures.append("the map button did not change the map")
		var preview: MapPreview = menu.get("preview")
		if preview == null or preview.map == null or preview.map.id != str(menu.get("map_id")) or not preview.is_visible_in_tree():
			failures.append("the map preview doesn't show the chosen map")   # P4-09
		# Credits (P4-06): the screen opens, lists the assets and shows the
		# engine's licenses.
		var credits: Control = menu.call("open_credits")
		await process_frame
		var credits_text: RichTextLabel = credits.find_child("Text", true, false)
		if credits_text == null or not credits_text.text.contains("Inter"):
			failures.append("the credits don't list the asset authors")
		(credits.find_child("EngineLicenses", true, false) as Button).pressed.emit()
		if not credits_text.text.contains("Godot Engine"):
			failures.append("the credits don't show the engine's license")
		credits.queue_free()
		await process_frame
		# Skirmish options (P4-10): the screen opens and a press changes a choice.
		var options: Control = menu.call("open_skirmish_options")
		await process_frame
		var weapons_row: Button = options.find_child("Superweapons", true, false)
		if weapons_row == null or not weapons_row.text.contains("On"):
			failures.append("the Options screen has no Superweapons row")
		else:
			weapons_row.pressed.emit()
			if bool(SkirmishOptions.get_value("superweapons")) or not weapons_row.text.contains("Off"):
				failures.append("the Superweapons option didn't change")
			weapons_row.pressed.emit()   # back to the default for the rest of the test
		options.queue_free()
		await process_frame
		# Operations (P4-04b): the screen lists the first mission, ready to play.
		var ops: Control = menu.call("open_operations")
		await process_frame
		var play: Button = ops.find_child("Play_clear_sky_0", true, false)
		if play == null or play.disabled:
			failures.append("the Operations screen has no playable first mission")
		var train: Button = ops.find_child("Play_training_0", true, false)
		if train == null or train.disabled:
			failures.append("the Operations screen has no playable Training mission")   # P4-09
		ops.queue_free()
		await process_frame
		# Online (P3-15): the screen opens with its relay, create and join controls.
		var online: Control = menu.call("open_online")
		await process_frame
		for n: String in ["Relay", "Create", "Code", "Join", "Start", "Rejoin"]:
			if online.find_child(n, true, false) == null:
				failures.append("the Online screen has no %s control" % n)
		(online.find_child("Back", true, false) as Button).pressed.emit()
		await process_frame
		# LAN (P3-14): host, join by address, start, and rejoin a dropped game.
		var lan: Control = menu.call("open_lan")
		await process_frame
		for n: String in ["Host", "Address", "Join", "Start", "Rejoin"]:
			if lan.find_child(n, true, false) == null:
				failures.append("the LAN screen has no %s control" % n)
		(lan.find_child("Back", true, false) as Button).pressed.emit()
		await process_frame
		# Map editor (P3-16): it opens, places a mirrored pair of starts and a
		# supply site with its tools, the check passes, and undo and redo work.
		# Nothing is saved.
		var editor: MapEditor = menu.call("open_map_editor")
		await process_frame
		(editor.find_child("ToolStart", true, false) as Button).pressed.emit()
		editor.apply_tool(Vector2i(40, 128))
		(editor.find_child("ToolSupply", true, false) as Button).pressed.emit()
		editor.apply_tool(Vector2i(64, 110))
		if editor.doc.starts.size() != 2 or editor.doc.supply.size() != 2:
			failures.append("the map editor didn't place and mirror (%d starts, %d supply sites)" % [editor.doc.starts.size(), editor.doc.supply.size()])
		if not editor.check():
			failures.append("the map editor's check failed a simple map: %s" % (editor.find_child("Status", true, false) as Label).text)
		# Undo takes the supply sites back; redo puts them back.
		(editor.find_child("Undo", true, false) as Button).pressed.emit()
		if editor.doc.supply.size() != 0 or editor.doc.starts.size() != 2:
			failures.append("the map editor's Undo didn't take back the last placement")
		(editor.find_child("Redo", true, false) as Button).pressed.emit()
		if editor.doc.supply.size() != 2:
			failures.append("the map editor's Redo didn't put it back")
		(editor.find_child("Back", true, false) as Button).pressed.emit()
		await process_frame
		# Gauntlet (P4-03): the screen lists seven commanders; the next one can be fought.
		var gauntlet: Control = menu.call("open_gauntlet")
		await process_frame
		var fight: Button = gauntlet.find_child("Fight_%d" % mini(Gauntlet.beaten(), 6), true, false)
		if fight == null or (Gauntlet.beaten() < 7 and fight.disabled):
			failures.append("the Gauntlet screen has no fight button for the next commander")
		gauntlet.queue_free()
		await process_frame
		# Commands (P5-02) through the faction cards (P4-21b): the faction
		# button opens them, every faction's standard forces and each of its
		# Commands can be picked, and Cancel changes nothing.
		var faction_button: Button = menu.find_child("Faction", true, false)
		faction_button.pressed.emit()
		var picker: FactionPicker = menu.find_child("FactionPicker", true, false)
		if picker == null:
			failures.append("the faction button didn't open the faction cards")
		else:
			var expected: int = MatchConfig.FACTIONS.size() + (menu.get("content") as ContentDb).commands.size()
			if picker.choices.size() != expected:
				failures.append("the cards offer %d choices, not %d" % [picker.choices.size(), expected])
			var kp_command: String = (menu.get("content") as ContentDb).commands_of("kp")[0]
			var pick: Button = picker.find_child("Pick_kp_" + kp_command, true, false)
			if pick == null:
				failures.append("North Korea's card has no button for %s" % kp_command)
			else:
				pick.pressed.emit()
				if str(menu.get("faction")) != "kp" or str(menu.get("command")) != kp_command or not faction_button.text.contains("·"):
					failures.append("picking a Command didn't set it (%s)" % faction_button.text)
			await process_frame
		faction_button.pressed.emit()
		var again: FactionPicker = menu.find_child("FactionPicker", true, false)
		if again != null:
			(again.find_child("Pick_us_standard", true, false) as Button).pressed.emit()
		if str(menu.get("faction")) != "us" or str(menu.get("command")) != "":
			failures.append("picking America's standard forces didn't come back to them")
		await process_frame
		var enemy_before: String = str(menu.get("enemy"))
		(menu.find_child("Enemy", true, false) as Button).pressed.emit()
		var enemy_picker: FactionPicker = menu.find_child("FactionPicker", true, false)
		if enemy_picker != null:
			(enemy_picker.find_child("Cancel", true, false) as Button).pressed.emit()
		await process_frame
		if str(menu.get("enemy")) != enemy_before or menu.find_child("FactionPicker", true, false) != null:
			failures.append("cancelling the enemy's cards changed something or left them open")
		# 2v2 (P3-23b): the mode button switches to a four-start map and back.
		var mode_button: Button = menu.find_child("Mode", true, false)
		mode_button.pressed.emit()
		var map4: MapDef = menu.get("content").get_map(str(menu.get("map_id")))
		if not menu.get("team_mode") or map4 == null or map4.start_positions.size() != 4:
			failures.append("the mode button didn't switch to a 2v2 map")
		# In 2v2 the ally's and the second enemy's factions can be picked.
		var ally_button: Button = menu.find_child("Ally", true, false)
		if ally_button == null or not ally_button.is_visible_in_tree():
			failures.append("2v2 shows no Ally button")
		else:
			var before: String = ally_button.text
			ally_button.pressed.emit()
			if ally_button.text == before or str(menu.get("ally")) == "":
				failures.append("the Ally button didn't change the ally's faction")
		# Then free-for-all (P4-09): the same row names the other two enemies.
		mode_button.pressed.emit()
		if not menu.get("ffa_mode") or menu.get("team_mode") or not mode_button.text.contains("Free-for-all"):
			failures.append("the mode button didn't go on to free-for-all")
		elif ally_button == null or not ally_button.text.begins_with("Enemy 2"):
			failures.append("free-for-all doesn't let you pick the second enemy")
		# P4-24: then 3v3 and six-player free-for-all on a six-start map, then 1v1.
		mode_button.pressed.emit()
		var map6: MapDef = menu.get("content").get_map(str(menu.get("map_id")))
		if not menu.get("team_mode") or int(menu.get("seats")) != 6 or map6 == null or map6.start_positions.size() != 6 \
				or not mode_button.text.contains("3v3"):
			failures.append("the mode button didn't go on to 3v3 on a six-start map (%s)" % mode_button.text)
		mode_button.pressed.emit()
		if not menu.get("ffa_mode") or int(menu.get("seats")) != 6:
			failures.append("the mode button didn't go on to the six-player free-for-all (%s)" % mode_button.text)
		mode_button.pressed.emit()
		if menu.get("ffa_mode") or menu.get("team_mode") or int(menu.get("seats")) != 2:
			failures.append("the mode button didn't come back to 1v1")
		if ally_button != null and ally_button.is_visible_in_tree():
			failures.append("1v1 still shows the Ally button")
		# Cycle on round to Riverside, however many maps there are.
		for i: int in 20:
			if menu.get("map_id") == "riverside":
				break
			map_button.pressed.emit()
		menu.call("start_skirmish")
		for i: int in 20:
			await process_frame
		var game: Node = current_scene
		var runner: SimRunner = game.get("runner") if game != null else null
		if runner == null:
			failures.append("starting a skirmish did not open the game scene")
		else:
			if not runner.ai_players.has(2):
				failures.append("the skirmish has no computer opponent")
			var hqs: int = 0
			for id: int in runner.world.entity_ids:
				if runner.world.entities[id].def_id.ends_with("_command_hq"):
					hqs += 1
			if hqs != 2:
				failures.append("expected 2 HQs, found %d" % hqs)
			if runner.world.map_width != Fx.from_int(256) or game.get_node_or_null("MapFeatures/Water") == null:
				failures.append("the skirmish did not start on Riverside with its river drawn")
			var pause: PauseMenu = game.get("pause_menu")
			pause.toggle()
			await process_frame
			# The overlay must cover the screen (it once kept a zero size, so
			# the end screen sat in a corner).
			if pause.size.x < 640.0 or pause.size.y < 360.0:
				failures.append("the pause menu is %s, not full screen" % str(pause.size))
			var tick: int = runner.world.tick
			for i: int in 30:
				await process_frame
			if runner.world.tick != tick:
				failures.append("the game kept running while paused")
			var pause_settings: SettingsMenu = pause.open_settings()
			await process_frame
			if pause_settings.size.x < 640.0:
				failures.append("the settings screen is %s, not full screen" % str(pause_settings.size))
			pause_settings.close()
			await process_frame
			pause.toggle()
			for i: int in 30:
				await process_frame
			if runner.world.tick == tick:
				failures.append("the game did not resume")
			failures.append_array(await _check_save_and_load(game))
			failures.append_array(await _check_replay_viewer())
	if _errors.count > 0:
		failures.append("%d error(s) were logged" % _errors.count)
	OS.remove_logger(_errors)
	if failures.is_empty():
		print("smoke_menu: ok")
		quit(0)
	else:
		for f: String in failures:
			printerr("smoke_menu FAIL: ", f)
		quit(1)


## P3-22: save from the pause menu, then load it through the real game scene
## and arrive at the same tick and state.
func _check_save_and_load(game: Node) -> PackedStringArray:
	var problems: PackedStringArray = []
	SaveGame.dir = "user://test_saves_smoke/"
	var pause: PauseMenu = game.get("pause_menu")
	pause.toggle()
	await process_frame
	var runner: SimRunner = game.get("runner")
	var saved_tick: int = runner.world.tick
	var saved_hash: int = runner.world.state_hash()
	var path: String = pause.save_game()
	if path == "":
		problems.append("the pause menu could not save the game")
		return problems
	MatchConfig.load_save = SaveGame.read(path)
	change_scene_to_file("res://scenes/main.tscn")
	for i: int in 600:
		await process_frame
		var g: Node = current_scene
		if g != null and g.get("runner") != null and g.get("loader") == null:
			break
	var loaded: SimRunner = current_scene.get("runner")
	if loaded == null:
		problems.append("loading did not open the game scene")
	elif current_scene.get("loader") != null:
		problems.append("loading never finished")
	elif loaded.world.tick < saved_tick:
		problems.append("the loaded game stopped at tick %d, before %d" % [loaded.world.tick, saved_tick])
	elif loaded.world.tick == saved_tick and loaded.world.state_hash() != saved_hash:
		problems.append("the loaded game differs from the saved one")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	SaveGame.dir = "user://saves/"
	return problems


## P4-09: save a replay from the pause menu, find it under Replays in the
## main menu, and watch it: a spectator with the replay bar, the match
## playing, no fog.
func _check_replay_viewer() -> PackedStringArray:
	var problems: PackedStringArray = []
	ReplayViewer.dir = "user://test_replays_smoke/"
	var pause: PauseMenu = current_scene.get("pause_menu")
	pause.save_replay()
	var saved: Array[Dictionary] = ReplayViewer.list()
	if saved.size() != 1:
		problems.append("the pause menu's replay wasn't saved (%d listed)" % saved.size())
		return problems
	change_scene_to_file("res://scenes/menu.tscn")
	for i: int in 5:
		await process_frame
	var screen: ReplayMenu = current_scene.call("open_replays")
	await process_frame
	var pick: Button = null
	for b: Node in screen.find_children("*", "Button", true, false):
		if (b as Button).text.contains("long"):
			pick = b
	if pick == null:
		problems.append("the Replays screen doesn't list the saved replay")
		return problems
	pick.pressed.emit()
	for i: int in 20:
		await process_frame
	var runner: SimRunner = current_scene.get("runner")
	var viewer: ReplayViewer = current_scene.get("viewer")
	if runner == null or viewer == null or not runner.spectator:
		problems.append("picking a replay didn't start watching it")
	else:
		var tick: int = runner.world.tick
		for i: int in 30:
			await process_frame
		if runner.world.tick == tick:
			problems.append("the replay doesn't play")
		var bar: Node = current_scene.find_child("ReplayBar", true, false)
		if bar == null:
			problems.append("no replay bar while watching")
		else:   # +1:00 jumps ahead (P4-10)
			var before_skip: int = runner.world.tick
			(bar.find_child("Skip", true, false) as Button).pressed.emit()
			for i: int in 20:
				await process_frame
			if runner.world.tick < mini(before_skip + 60 * SimWorld.TICK_RATE, viewer.replay.end_tick):
				problems.append("+1:00 didn't jump ahead (tick %d -> %d)" % [before_skip, runner.world.tick])
		var hud: Hud = current_scene.get("hud")
		if not (current_scene.get("fog") as FogOfWar).reveal_all or not hud.minimap.reveal_all:
			problems.append("a replay is watched under fog of war")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(str(saved[0]["path"])))
	ReplayViewer.dir = "user://replays/"
	return problems


## P1-35: the settings screen opens from the main menu, battery saver applies
## at once and is saved, and Back closes it.
func _check_settings(menu: Node) -> PackedStringArray:
	var problems: PackedStringArray = []
	var screen: SettingsMenu = menu.call("open_settings")
	await process_frame
	var saver: Button = screen.find_child("BatterySaver", true, false)
	if saver == null:
		problems.append("the settings screen has no battery saver row")
		return problems
	saver.pressed.emit()
	await process_frame
	if Engine.max_fps != GameSettings.SAVER_FPS:
		problems.append("battery saver did not cap the frame rate (max_fps %d)" % Engine.max_fps)
	var saved := GameSettings.new()
	saved.load_from(GameSettings.file_path)
	if not saved.battery_saver:
		problems.append("battery saver was not saved to the settings file")
	# Turn it back off so the rest of the test runs at normal speed.
	saver = screen.find_child("BatterySaver", true, false)
	saver.pressed.emit()
	await process_frame
	# P1-37: the in-game determinism check runs and matches the stored hash.
	(screen.find_child("DeterminismCheck", true, false) as Button).pressed.emit()
	for i: int in 400:
		await process_frame
		if screen.determinism_result() != "":
			break
	if not screen.determinism_result().begins_with("Match"):
		problems.append("the determinism check did not match: '%s'" % screen.determinism_result())
	screen.close()
	await process_frame
	if is_instance_valid(screen) and screen.is_inside_tree():
		problems.append("Back did not close the settings screen")
	return problems
