extends TestCase
# Free-for-all skirmish (P4-09): on a four-start map every player is their
# own team, and the last one with buildings wins.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _scenario(watch: bool = false) -> Dictionary:
	return MatchConfig.skirmish_ffa(_content(), "pine_ridge", "us", 10000, watch, "hard", "cn", "balanced", "eu", "ph")


func test_every_player_is_their_own_team() -> void:
	var sc: Dictionary = _scenario()
	var players: Array = sc["players"]
	assert_eq(players.size(), 4)
	var teams: Dictionary = {}
	for p: Dictionary in players:
		teams[int(p["team"])] = true
	assert_eq(teams.size(), 4, "two players share a team")
	assert_false((players[0] as Dictionary).has("ai"), "you are a computer")
	assert_eq(str(players[1]["faction"]), "cn")
	assert_eq(str(players[2]["faction"]), "eu")
	assert_eq(str(players[3]["faction"]), "ph")
	assert_eq(str(players[3]["difficulty"]), "hard")
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 3)
	for a: int in [1, 2, 3, 4]:
		for b: int in [1, 2, 3, 4]:
			if a != b:
				assert_true(w.are_enemies(a, b), "players %d and %d aren't enemies" % [a, b])


func test_the_last_one_standing_wins() -> void:
	var w: SimWorld = MatchSetup.build_from(_content(), _scenario(), 3)
	for pid: int in [2, 3]:
		for id: int in w.entity_ids.duplicate():
			var e: SimEntity = w.entities[id]
			if e.player_id == pid:
				w.apply_damage(e, 1000000, "high_explosive", 0)
	for i: int in 3 * SimWorld.TICK_RATE:
		w.step()
	assert_false(w.game_over, "the match ended with two players left")
	for id: int in w.entity_ids.duplicate():
		var e: SimEntity = w.entities[id]
		if e.player_id == 4:
			w.apply_damage(e, 1000000, "high_explosive", 0)
	for i: int in 3 * SimWorld.TICK_RATE:
		w.step()
	assert_true(w.game_over and w.winner_team == 1, "the last player standing didn't win")


func test_computers_play_a_free_for_all() -> void:
	var sc: Dictionary = _scenario(true)
	var r := SimRunner.new()
	r.world = MatchSetup.build_from(_content(), sc, 11)
	r.players = [1, 2, 3, 4]
	r.local_players = []
	r.local_player_id = 0
	r.add_ai_from_scenario(_content(), sc)
	r.start()
	for i: int in 150 * SimWorld.TICK_RATE:
		r.try_step()
	var made: Dictionary = {}
	for c: Dictionary in r.command_log:
		if int(c["type"]) == SimCommand.Type.PRODUCE:
			made[int(c["player_id"])] = true
	assert_eq(made.size(), 4, "not every computer built units: %s" % str(made.keys()))
	r.free()
