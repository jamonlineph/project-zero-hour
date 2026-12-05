extends TestCase
# Bigger matches and multiplayer staples (P4-24): eight player colors with a
# choice for yours, 3v3 and six-player free-for-all on Long Valley, and a
# rematch at the end.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


## Puts back the shared state these tests change.
func _reset() -> void:
	TeamColors.slots.clear()
	TeamColors.colorblind = false
	SkirmishOptions.current = SkirmishOptions.DEFAULTS.duplicate()


func test_a_chosen_color_is_kept_and_the_others_share_the_rest() -> void:
	TeamColors.assign([{"id": 1, "color": 2}, {"id": 2}, {"id": 3}, {"id": 4}, {"id": 5}, {"id": 6}])
	assert_eq(TeamColors.slots[1], 2, "your color wasn't kept")
	var seen: Dictionary = {}
	for id: int in TeamColors.slots:
		assert_false(seen.has(TeamColors.slots[id]), "two players share a color")
		seen[TeamColors.slots[id]] = true
	assert_eq(TeamColors.slots[3], 3, "player 3 lost its own color for no reason")
	assert_eq(TeamColors.for_player(1), TeamColors.DEFAULTS[2])
	assert_eq(TeamColors.for_player(0), TeamColors.DEFAULTS[0], "neutral took a player color")
	TeamColors.colorblind = true
	assert_eq(TeamColors.for_player(1), TeamColors.COLORBLIND[2])
	TeamColors.colorblind = false
	TeamColors.assign([{"id": 1}, {"id": 2}])
	assert_eq(TeamColors.for_player(2), TeamColors.DEFAULTS[2], "without a choice, colors changed")
	_reset()


func test_your_color_is_a_skirmish_option() -> void:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "us", 10000)
	assert_false((SkirmishOptions.apply(_content(), sc)["players"] as Array)[0].has("color"), "the default color was written")
	for i: int in 4:
		SkirmishOptions.cycle("color")
	assert_eq(SkirmishOptions.get_value("color"), 5)
	var players: Array = SkirmishOptions.apply(_content(), sc)["players"]
	assert_eq(int(players[0]["color"]), 5)
	assert_false((players[1] as Dictionary).has("color"), "the computer's color was set")
	for i: int in 4:
		SkirmishOptions.cycle("color")
	assert_eq(SkirmishOptions.get_value("color"), 1, "the colors don't come round")
	_reset()


func test_long_valley_hosts_3v3_and_six_player_free_for_all() -> void:
	var m: MapDef = _content().get_map("long_valley")
	assert_eq(m.start_positions.size(), 6)
	assert_true(MenuSides.maps_for(_content(), 6).has("long_valley"))
	var teams: Dictionary = MatchConfig.skirmish_2v2(_content(), "long_valley", "us", 10000)
	var players: Array = teams["players"]
	assert_eq(players.size(), 6)
	assert_eq(str(teams["name"]), "Skirmish 3v3")
	for p: Dictionary in players:
		assert_eq(int(p["team"]), 1 if int(p["id"]) % 2 == 1 else 2)
		assert_eq(p.has("ai"), int(p["id"]) != 1, "player %d is the wrong kind of player" % int(p["id"]))
	var ffa: Dictionary = MatchConfig.skirmish_ffa(_content(), "long_valley", "eu", 10000)
	var teams_seen: Dictionary = {}
	for p: Dictionary in ffa["players"]:
		teams_seen[int(p["team"])] = true
	assert_eq(teams_seen.size(), 6, "a free-for-all has shared teams")
	var two: Dictionary = MatchConfig.skirmish_2v2(_content(), "salt_flats", "us", 10000)
	assert_eq((two["players"] as Array).size(), 4, "a four-start map became a 3v3")


func test_six_computers_play_long_valley() -> void:
	var sc: Dictionary = MatchConfig.skirmish_ffa(_content(), "long_valley", "us", 10000, true)
	var runner := SimRunner.new()
	runner.world = MatchSetup.build_from(_content(), sc, 11)
	runner.players = [1, 2, 3, 4, 5, 6]
	runner.local_players = []
	runner.local_player_id = 0
	runner.add_ai_from_scenario(_content(), sc)
	runner.start()
	var started: int = Time.get_ticks_msec()
	for i: int in SimWorld.TICK_RATE * 90:
		runner.try_step()
	var ms_per_tick: float = float(Time.get_ticks_msec() - started) / (SimWorld.TICK_RATE * 90)
	print("        six-player free-for-all: %.2f ms a tick over 90 s" % ms_per_tick)
	for pid: int in range(1, 7):
		var built: int = 0
		for id: int in runner.world.entity_ids:
			var e: SimEntity = runner.world.entities[id]
			if e.player_id == pid and e.building != null and e.building.built:
				built += 1
		assert_true(built >= 3, "player %d has only %d buildings after 90 s" % [pid, built])
	runner.free()


func test_a_rematch_is_the_same_match_with_the_next_seed() -> void:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "kp", 10000)
	sc["seed"] = 41
	var again: Dictionary = PauseMenu.rematch_of(sc)
	assert_eq(int(again["seed"]), 42)
	assert_eq(again["map"], sc["map"])
	assert_eq(again["players"], sc["players"])
	assert_eq(int(sc["seed"]), 41, "the last match was changed")
