extends SceneTree
## Plays AI-vs-AI skirmishes headless and logs the results (P2-11).
## Usage: godot --headless --path game --script res://tests/tools/ai_matches.gd -- [runs] [p1_level] [p2_level] [swap] [map=<id>] [seed=<first>] [mirror=<faction>] [vs=<f1>,<f2>] [cmd=<c1>,<c2>] [flip] [stats]
## "swap" trades the two factions between the start positions (tells a
## faction imbalance apart from a map-side bias). Without map= it plays the
## ai_duel scenario (Twin Ridge); with map=<id> a skirmish on that map.
## "mirror=us" (needs map=) gives both players the same faction: then only the
## start positions differ, which isolates a side advantage (P2-12b).
## "flip" (with mirror=) puts player 1 in the east, to tell a side
## advantage apart from a player-order one.
## "vs=ph,cn" (with map=) sets player 1's and player 2's factions.
## "cmd=us_air_cavalry,cn_amphibious_assault" (with vs= and map=) gives them those Commands (P5-02b).
## Writes build/ai/results.json and prints a summary. Used for balance and
## map fairness checks (P2-12 needs neither side above 55% over 40 runs), and
## for pace (P4-23): each run's length and first contact (the first shot
## either side fires), with their averages.

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var runs: int = int(args[0]) if args.size() > 0 else 10
	var levels: Array = [args[1] if args.size() > 1 else "normal", args[2] if args.size() > 2 else "normal"]
	var swap: bool = args.has("swap")
	var map_id: String = ""
	var first_seed: int = 1000
	var mirror: String = ""
	var vs: PackedStringArray = []   ## vs=<p1 faction>,<p2 faction> (P3-02a)
	var cmds: PackedStringArray = ["", ""]   ## cmd=<p1 Command>,<p2 Command> (P5-02b; with vs= and map=)
	for a: String in args:
		if a.begins_with("map="):
			map_id = a.trim_prefix("map=")
		elif a.begins_with("seed="):
			first_seed = int(a.trim_prefix("seed="))
		elif a.begins_with("mirror="):
			mirror = a.trim_prefix("mirror=")
		elif a.begins_with("vs="):
			vs = a.trim_prefix("vs=").split(",")
		elif a.begins_with("cmd="):
			cmds = a.trim_prefix("cmd=").split(",")
	var db := ContentDb.new()
	if not db.load_all():
		printerr("ai_matches: content failed to load")
		quit(1)
		return
	var results: Array = []
	var wins: Dictionary = {0: 0, 1: 0, 2: 0}
	var produced: Dictionary = {}   ## player -> def_id -> count, over all runs
	var lost: Dictionary = {}
	var power_uses: Dictionary = {}   ## player -> power id -> uses
	for r: int in runs:
		var sc: Dictionary
		if map_id != "":
			# Any map: a computer-vs-computer skirmish from its start positions.
			if db.get_map(map_id).start_positions.size() >= 4:   # a 2v2 map (P3-23b): teams 1 and 2
				sc = MatchConfig.skirmish_2v2(db, map_id, vs[0] if vs.size() == 2 else "us", 10000, true, "normal",
					vs[1] if vs.size() == 2 else "cn")
			elif vs.size() == 2:
				sc = MatchConfig.skirmish(db, map_id, vs[0], 10000, true, "normal", vs[1], "balanced",
					cmds[0], cmds[1] if cmds.size() > 1 else "")
			else:
				sc = MatchConfig.skirmish(db, map_id, "cn" if swap else "us", 10000, true)
			if mirror != "":
				_make_mirror(sc, mirror)
			if args.has("flip"):
				for s: Variant in sc["spawns"]:
					s["player"] = 3 - int(s["player"])
		else:
			sc = (db.scenarios["ai_duel"] as Dictionary).duplicate(true)
			if swap:
				_swap_factions(sc)
		for i: int in 2:
			(sc["players"] as Array)[i]["difficulty"] = levels[i]
		var runner := SimRunner.new()
		runner.world = MatchSetup.build_from(db, sc, first_seed + r)
		runner.players = [1, 2]
		runner.local_players = []
		runner.local_player_id = 0
		runner.add_ai_from_scenario(db, sc)
		runner.start()
		var limit: int = SimWorld.TICK_RATE * 60 * 30
		var powers: int = 0
		var first_shot: int = -1
		while not runner.world.game_over and runner.world.tick < limit:
			runner.try_step()
			for ev: Dictionary in runner.world.events:
				match ev["type"]:
					"fired":
						if first_shot < 0:
							first_shot = runner.world.tick
					"power_used":
						powers += 1
						_count(power_uses, int(ev["player"]), str(ev["power"]))
					"produced":
						_count(produced, int(ev["player"]), str(ev["def_id"]))
					"died":
						_count(lost, int(ev["player"]), str(ev["def_id"]))
		var winner: int = runner.world.winner_team if runner.world.game_over else 0
		wins[winner] = int(wins[winner]) + 1
		var minutes: float = runner.world.tick / float(SimWorld.TICK_RATE * 60)
		var contact: float = first_shot / float(SimWorld.TICK_RATE * 60) if first_shot >= 0 else -1.0
		results.append({"seed": first_seed + r, "winner_team": winner, "minutes": snappedf(minutes, 0.1), "powers_used": powers,
			"first_contact_minutes": snappedf(contact, 0.1)})
		print("run %d: winner team %d after %.1f min, first contact %.1f min, %d powers used" % [r + 1, winner, minutes, contact, powers])
		runner.free()
	var out: String = ProjectSettings.globalize_path("res://").path_join("../build/ai/results.json").simplify_path()
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"levels": levels, "runs": results, "wins": wins,
			"produced": produced, "lost": lost, "powers": power_uses}, "  ") + "\n")
	f.close()
	if args.has("stats"):
		for pid: int in [1, 2]:
			print("player %d produced %s" % [pid, produced.get(pid, {})])
			print("player %d lost     %s" % [pid, lost.get(pid, {})])
			print("player %d powers   %s" % [pid, power_uses.get(pid, {})])
	var p: Array = (db.scenarios["ai_duel"] as Dictionary)["players"]
	var f1: String = str(p[1 if swap else 0]["faction"])
	var f2: String = str(p[0 if swap else 1]["faction"])
	if mirror != "":
		f1 = mirror
		f2 = mirror
	elif vs.size() == 2:
		f1 = vs[0]
		f2 = vs[1]
	var flipped: bool = args.has("flip")
	var total_min: float = 0.0
	var total_contact: float = 0.0
	for res: Dictionary in results:
		total_min += float(res["minutes"])
		total_contact += maxf(0.0, float(res["first_contact_minutes"]))
	print("ai_matches: average %.1f min, first contact at %.1f min" % [total_min / maxi(1, results.size()), total_contact / maxi(1, results.size())])
	print("ai_matches: team 1 (%s, %s, %s) %d, team 2 (%s, %s, %s) %d, no result %d; wrote %s" % [
		f1, levels[0], "east" if flipped else "west", wins[1], f2, levels[1], "west" if flipped else "east",
		wins[2], wins[0], out])
	quit(0)


func _count(table: Dictionary, pid: int, def_id: String) -> void:
	if not table.has(pid):
		table[pid] = {}
	table[pid][def_id] = int(table[pid].get(def_id, 0)) + 1


## Gives player 2 the same faction, AI preset and starting units as player 1.
func _make_mirror(sc: Dictionary, faction: String) -> void:
	for p: Variant in sc["players"]:
		p["faction"] = faction
		p["ai"] = faction + "_default"
	for s: Variant in sc["spawns"]:
		var def: String = str(s["def"])
		s["def"] = faction + def.substr(def.find("_"))


## Trades factions, AI presets and starting units between the two players.
func _swap_factions(sc: Dictionary) -> void:
	var players: Array = sc["players"]
	var f0: String = str(players[0]["faction"])
	var f1: String = str(players[1]["faction"])
	for i: int in 2:
		var f: String = f1 if i == 0 else f0
		players[i]["faction"] = f
		if players[i].has("ai"):
			players[i]["ai"] = f + "_default"
	for s: Variant in sc.get("spawns", []):
		var spawn: Dictionary = s
		var def: String = str(spawn.get("def", ""))
		if def.begins_with(f0 + "_"):
			spawn["def"] = f1 + def.substr(f0.length())
		elif def.begins_with(f1 + "_"):
			spawn["def"] = f0 + def.substr(f1.length())
