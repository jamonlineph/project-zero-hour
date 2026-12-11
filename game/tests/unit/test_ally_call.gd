extends TestCase
# "Ally: attack here" (P3-23b): a player asks the computers on their team to
# attack near a point (SimCommand ALLY_CALL); the computer ally answers by
# attacking the enemy nearest it (AiArmy.answer_call), once per call.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


## A 2v2 where player 1 is a person and everyone else a computer.
func _runner() -> SimRunner:
	var sc: Dictionary = MatchConfig.skirmish_2v2(_content(), "pine_ridge", "us", 10000, false, "normal", "cn")
	var r := SimRunner.new()
	r.world = MatchSetup.build_from(_content(), sc, 21)
	r.players = [1, 2, 3, 4]
	r.local_players = [1]
	r.local_player_id = 1
	r.add_ai_from_scenario(_content(), sc)
	r.start()
	return r


func _hq(w: SimWorld, player: int) -> SimEntity:
	for id: int in w.entity_ids:
		if w.entities[id].player_id == player and w.entities[id].def_id.ends_with("_command_hq"):
			return w.entities[id]
	return null


func test_the_computer_ally_attacks_where_it_was_called() -> void:
	var r: SimRunner = _runner()
	for i: int in 90 * SimWorld.TICK_RATE:
		r.try_step()
	var ally: AiPlayer = r.ai_players[3]
	var enemy_hq: SimEntity = _hq(r.world, 4)
	r.submit(SimCommand.make_ally_call(enemy_hq.x, enemy_hq.y))
	var called_at: int = r.world.tick
	for i: int in 4 * SimWorld.TICK_RATE:
		r.try_step()
	var p1: SimPlayer = r.world.get_player(1)
	assert_true(p1.ally_call_tick > called_at, "the call wasn't recorded")
	assert_eq(ally.call_tick, p1.ally_call_tick, "the ally didn't answer the call")
	assert_eq(r.ai_players[2].call_tick, 0, "an enemy computer answered our call")
	var target: SimEntity = r.world.get_entity(ally.get("_target_id"))
	assert_true(target != null and r.world.are_enemies(3, target.player_id), "the ally has no enemy target")
	assert_true(Fx.length(target.x - enemy_hq.x, target.y - enemy_hq.y) < Fx.from_int(30),
		"the ally's target is far from where it was called")
	var moved: bool = false
	for c: Dictionary in r.command_log:
		if int(c["player_id"]) == 3 and int(c["type"]) == SimCommand.Type.ATTACK_MOVE and int(c["tick"]) > called_at:
			moved = moved or Fx.length(int(c["target_x"]) - target.x, int(c["target_y"]) - target.y) < Fx.from_int(2)
	assert_true(moved, "the ally's army wasn't sent at the target")
	r.free()


func test_a_call_is_answered_once() -> void:
	var r: SimRunner = _runner()
	for i: int in 60 * SimWorld.TICK_RATE:
		r.try_step()
	r.submit(SimCommand.make_ally_call(Fx.from_int(300), Fx.from_int(300)))
	for i: int in 3 * SimWorld.TICK_RATE:
		r.try_step()
	assert_true(AiArmy.answer_call(r.world, 3, r.ai_players[3]) == null, "an answered call came back again")
	r.free()


func _call_hash() -> int:
	var r: SimRunner = _runner()
	for i: int in 30 * SimWorld.TICK_RATE:
		r.try_step()
	r.submit(SimCommand.make_ally_call(Fx.from_int(300), Fx.from_int(100)))
	for i: int in 20 * SimWorld.TICK_RATE:
		r.try_step()
	var h: int = r.world.state_hash()
	r.free()
	return h


func test_ally_calls_are_deterministic() -> void:
	assert_eq(_call_hash(), _call_hash())
