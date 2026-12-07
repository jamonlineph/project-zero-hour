extends TestCase
# 2v2 skirmish (P3-23b): you and a computer ally against two computers on a
# four-start map; player n starts at start n, allies share a team.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func test_the_config_has_two_teams_of_two() -> void:
	var sc: Dictionary = MatchConfig.skirmish_2v2(_content(), "pine_ridge", "eu", 10000, false, "hard", "kp", "rusher")
	var players: Array = sc["players"]
	assert_eq(players.size(), 4)
	var teams: Dictionary = {}
	for p: Dictionary in players:
		teams[int(p["id"])] = int(p["team"])
	assert_eq(teams, {1: 1, 2: 2, 3: 1, 4: 2})
	assert_false(players[0].has("ai"), "you were given an AI")
	assert_eq(players[2]["ai"], "eu_default", "the ally isn't of your faction")
	assert_eq(players[1]["ai"], "kp_default")
	assert_eq(players[3]["difficulty"], "hard")
	assert_eq(players[3]["personality"], "rusher")
	assert_true(MatchConfig.skirmish_2v2(_content(), "pine_ridge", "eu", 10000, true)["players"][0].has("ai"))


func test_every_player_starts_at_its_own_start() -> void:
	for map_id: String in ["pine_ridge", "salt_flats", "frozen_bay", "mill_river"]:   # every 2v2 map (P3-23b/c)
		_check_starts(map_id)


func _check_starts(map_id: String) -> void:
	var sc: Dictionary = MatchConfig.skirmish_2v2(_content(), map_id, "us", 10000)
	var world: SimWorld = MatchSetup.build_from(_content(), sc, 3)
	var map: MapDef = _content().get_map(map_id)
	for pid: int in [1, 2, 3, 4]:
		var hq: SimEntity = null
		for id: int in world.entity_ids:
			var e: SimEntity = world.entities[id]
			if e.player_id == pid and e.def_id.ends_with("_command_hq"):
				hq = e
		assert_true(hq != null, "%s: player %d has no HQ" % [map_id, pid])
		var start: Vector2i = map.start_positions[pid - 1]
		assert_true(Fx.length(hq.x - Fx.from_int(start.x), hq.y - Fx.from_int(start.y)) < Fx.from_int(10),
			"player %d's HQ is far from its start" % pid)
	assert_false(world.are_enemies(1, 3), "allies are enemies")
	assert_true(world.are_enemies(1, 2) and world.are_enemies(3, 4))


func test_four_computers_play_a_2v2() -> void:
	var sc: Dictionary = MatchConfig.skirmish_2v2(_content(), "pine_ridge", "us", 10000, true, "normal", "kp")
	var runner := SimRunner.new()
	runner.world = MatchSetup.build_from(_content(), sc, 11)
	runner.players = [1, 2, 3, 4]
	runner.local_players = []
	runner.local_player_id = 0
	runner.add_ai_from_scenario(_content(), sc)
	runner.start()
	assert_eq(runner.ai_players.size(), 4)
	for i: int in 150 * SimWorld.TICK_RATE:
		runner.try_step()
	var built: Dictionary[int, int] = {}
	for id: int in runner.world.entity_ids:
		var e: SimEntity = runner.world.entities[id]
		if e.building != null and e.building.built and e.player_id != 0:
			built[e.player_id] = built.get(e.player_id, 0) + 1
	for pid: int in [1, 2, 3, 4]:
		assert_true(built.get(pid, 0) >= 3, "player %d built only %d buildings" % [pid, built.get(pid, 0)])
	runner.free()


func test_the_ally_and_the_second_enemy_can_be_other_factions() -> void:
	var sc: Dictionary = MatchConfig.skirmish_2v2(_content(), "pine_ridge", "us", 10000, false, "normal", "kp",
		"balanced", "eu", "ae")
	var factions: Array = (sc["players"] as Array).map(func(p: Dictionary) -> String: return p["faction"])
	assert_eq(factions, ["us", "kp", "eu", "ae"], "seats 1-4 should be you, the enemy, your ally, the second enemy")
	assert_eq(sc["players"][2]["ai"], "eu_default", "the ally plays its own faction's preset")
	assert_eq(sc["players"][3]["ai"], "ae_default")
	assert_false(sc["players"][0].has("ai"), "your seat got a computer")
	# Each seat's base is its own faction's.
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 5)
	var hqs: Dictionary[int, String] = {}
	for id: int in w.entity_ids:
		var e: SimEntity = w.entities[id]
		if e.def_id.ends_with("_command_hq"):
			hqs[e.player_id] = e.def_id
	assert_eq(hqs, {1: "us_command_hq", 2: "kp_command_hq", 3: "eu_command_hq", 4: "ae_command_hq"} as Dictionary[int, String])
	# Left out, they follow your faction and the first enemy's, as before.
	var plain: Dictionary = MatchConfig.skirmish_2v2(_content(), "pine_ridge", "us", 10000, false, "normal", "kp")
	assert_eq((plain["players"] as Array).map(func(p: Dictionary) -> String: return p["faction"]), ["us", "kp", "us", "kp"])


## LAN 2v2 (P3-14b): the seats with a person have no computer preset; the
## rest are filled by normal computers. Team 1 plays the host's faction.
func test_lan_2v2_fills_empty_seats_with_computers() -> void:
	var humans: Array[int] = [1, 2]
	var sc: Dictionary = MatchConfig.lan_2v2(_content(), "salt_flats", "eu", "ae", 10000, humans)
	assert_eq(MatchConfig.human_ids(sc), [1, 2])
	for p: Dictionary in sc["players"]:
		var pid: int = int(p["id"])
		assert_eq(str(p["faction"]), "eu" if pid % 2 == 1 else "ae", "player %d has the wrong faction" % pid)
		if pid > 2:
			assert_eq(str(p.get("ai", "")), str(p["faction"]) + "_default", "seat %d wasn't filled" % pid)
			assert_eq(str(p.get("difficulty", "")), "normal")
	var all_humans: Array[int] = [1, 2, 3, 4]
	assert_eq(MatchConfig.human_ids(MatchConfig.lan_2v2(_content(), "pine_ridge", "us", "kp", 10000, all_humans)), [1, 2, 3, 4])
