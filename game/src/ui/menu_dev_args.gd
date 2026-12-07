class_name MenuDevArgs
extends RefCounted
## The main menu's developer options (screenshots, test games), after `--`
## on the command line (docs/08-testing-and-qa.md):
##   --scenario=<id>   start that scenario
##   --open=load|lan|online|credits|gauntlet|operations|replays|options|editor|editor-saved|loading|factions
##   --mode=2v2        the menu in 2v2 mode; --mode=ffa in free-for-all (P4-09)
##   --command=<id>    your side plays that faction Command (P5-02)
##   --replay=<file>   watch that replay (P4-09)
##   --watch=<map> [--side=<faction>] [--enemy=<faction>]
##       [--command=<id>] [--enemy-command=<id>]
##                     computer vs computer on that map; --side is player 1
##                     (the HUD's point of view); Commands are optional (P5-02)


static func apply(menu: Control) -> void:
	var content: ContentDb = menu.get("content")
	var command: CommandDef = content.get_command(DevCapture.arg("command"))
	if command != null:   # --command=<id>: your side plays that Command
		menu.set("faction", command.faction)
		menu.set("command", command.id)
		menu.call_deferred("_refresh_labels")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--scenario="):
			var id: String = arg.trim_prefix("--scenario=")
			if content.scenarios.has(id):
				menu.call_deferred("_start", content.scenarios[id])
			else:
				push_error("Unknown scenario '%s'" % id)
		elif arg.begins_with("--open="):
			_open(menu, arg.trim_prefix("--open="))
		elif arg == "--mode=2v2":
			menu.call_deferred("_cycle_mode")
		elif arg == "--mode=ffa":
			menu.call_deferred("_cycle_mode")
			menu.call_deferred("_cycle_mode")
		elif arg.begins_with("--replay="):
			_replay(menu, content, arg.trim_prefix("--replay="))
		elif arg.begins_with("--watch="):
			_watch(menu, content, arg.trim_prefix("--watch="))


static func _open(menu: Control, what: String) -> void:
	match what:
		"load", "lan", "online", "credits", "gauntlet", "operations", "replays":
			menu.call_deferred("open_" + what)
		"factions":   # the faction cards (P4-21b)
			menu.call_deferred("open_faction_picker", false)
		"options":   # skirmish options (P4-10)
			menu.call_deferred("open_skirmish_options")
		"editor":
			menu.call_deferred("open_map_editor")
		"loading":   # the loading screen for the current choices, held (P4-21)
			(func() -> void:
				var screen := LoadingScreen.new()
				screen.build(menu.get("content"), menu.call("_scenario", false))
				menu.get_tree().root.add_child(screen)).call_deferred()
		"editor-saved":   # with the first saved map open
			(func() -> void: (menu.call("open_map_editor") as MapEditor).open_next()).call_deferred()


static func _watch(menu: Control, content: ContentDb, map: String) -> void:
	var side: String = DevCapture.arg("side", str(menu.get("faction")))
	var enemy: String = DevCapture.arg("enemy", MatchConfig.default_enemy(side))
	if not content.maps.has(map) or not MatchConfig.FACTIONS.has(side) or not MatchConfig.FACTIONS.has(enemy):
		push_error("Unknown map '%s'" % map)
		return
	menu.set("faction", side)
	menu.set("enemy", enemy)
	menu.set("command", DevCapture.arg("command"))
	menu.set("enemy_command", DevCapture.arg("enemy-command"))
	menu.set("map_id", map)
	menu.set("team_mode", content.maps[map].start_positions.size() >= 4 and DevCapture.arg("mode") != "ffa")
	menu.set("ffa_mode", content.maps[map].start_positions.size() >= 4 and DevCapture.arg("mode") == "ffa")
	menu.set("seats", content.maps[map].start_positions.size())
	menu.call_deferred("start_watch")


static func _replay(menu: Control, content: ContentDb, path: String) -> void:
	var data: Dictionary = ReplayViewer.read(path)
	if data.is_empty():
		push_error("Not a replay: '%s'" % path)
		return
	MatchConfig.watch_replay = data
	menu.call_deferred("_start", ReplayViewer.scenario_of(content, data))
