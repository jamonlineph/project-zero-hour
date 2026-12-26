extends TestCase
# Queued orders (waypoints, P4-09): with Shift, a move, attack-move or attack
# joins the end of each unit's route instead of replacing its order.

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world(size_m: int = 200) -> SimWorld:
	var w := SimWorld.new(9, size_m, size_m)
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	return w


func _spawn(world: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> int:
	return world.spawn_unit(_content().get_unit(def_id), player, Fx.from_int(x_m), Fx.from_int(y_m))


func _command(world: SimWorld, c: SimCommand, queued: bool = false, player: int = 1) -> void:
	c.player_id = player
	c.queued = queued
	_seq += 1
	c.seq = _seq
	c.tick = world.tick
	world.queue_command(c)


func _move(world: SimWorld, ids: Array[int], x_m: int, y_m: int, queued: bool = false) -> void:
	_command(world, SimCommand.make_move(ids, Fx.from_int(x_m), Fx.from_int(y_m)), queued)


func _dist_m(world: SimWorld, id: int, x_m: int, y_m: int) -> float:
	var e: SimEntity = world.get_entity(id)
	return Fx.to_float(Fx.length(e.x - Fx.from_int(x_m), e.y - Fx.from_int(y_m)))


func test_a_queued_move_waits_for_the_current_one() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 40, 40)
	_move(w, [tank], 100, 40)
	_move(w, [tank], 100, 100, true)
	w.step()
	var e: SimEntity = w.get_entity(tank)
	assert_eq(e.waypoints.size(), Waypoints.STRIDE, "the queued move should wait its turn")
	assert_eq(e.mover.target_x, Fx.from_int(100))
	assert_eq(e.mover.target_y, Fx.from_int(40), "the queued move replaced the current one")
	var reached_first: bool = false
	var reached_second: bool = false
	for i: int in 1200:
		w.step()
		if _dist_m(w, tank, 100, 40) < 2.0:
			reached_first = true
		if reached_first and _dist_m(w, tank, 100, 100) < 2.0:
			reached_second = true
			break
	assert_true(reached_first, "the tank never reached its first point")
	assert_true(reached_second, "the tank never went on to the queued point")
	assert_true(e.waypoints.is_empty())


func test_an_idle_unit_starts_a_queued_order_at_once() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 40, 40)
	_move(w, [tank], 90, 60, true)
	w.step()
	var e: SimEntity = w.get_entity(tank)
	assert_eq(e.order, SimEntity.Order.MOVE)
	assert_true(e.waypoints.is_empty())
	assert_eq(e.mover.target_x, Fx.from_int(90))


func test_an_order_given_without_shift_drops_the_route() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 40, 40)
	_move(w, [tank], 100, 40)
	_move(w, [tank], 100, 100, true)
	_move(w, [tank], 40, 100, true)
	w.step()
	assert_eq(w.get_entity(tank).waypoints.size(), 2 * Waypoints.STRIDE)
	_command(w, SimCommand.make_stop([tank]))
	w.step()
	assert_true(w.get_entity(tank).waypoints.is_empty(), "stop kept the queued steps")
	_move(w, [tank], 100, 40)
	_move(w, [tank], 100, 100, true)
	w.step()
	_move(w, [tank], 60, 60)
	w.step()
	assert_true(w.get_entity(tank).waypoints.is_empty(), "a new move kept the queued steps")
	assert_eq(w.get_entity(tank).mover.target_x, Fx.from_int(60))


func test_a_queued_attack_follows_the_move() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 20, 100)
	var enemy: int = _spawn(w, "cn_infantry_squad", 2, 75, 100)
	_spawn(w, "us_logistics_truck", 1, 62, 112)   # spots the enemy: queued attacks need a visible target too
	_move(w, [tank], 40, 100)
	w.step()
	_command(w, SimCommand.make_attack([tank], enemy), true)
	w.step()
	var e: SimEntity = w.get_entity(tank)
	assert_eq(e.order, SimEntity.Order.MOVE, "the queued attack started before the move ended")
	assert_eq(e.waypoints[0], SimEntity.Order.ATTACK)
	var attacked: bool = false
	for i: int in 900:
		w.step()
		if e.order == SimEntity.Order.ATTACK:
			attacked = true
		var t: SimEntity = w.get_entity(enemy)
		if t == null or t.dead:
			break
	assert_true(attacked, "the tank never started the queued attack")
	var t2: SimEntity = w.get_entity(enemy)
	assert_true(t2 == null or t2.dead, "the queued attack didn't destroy the target")


func test_a_queued_attack_on_a_dead_target_is_skipped() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 20, 100)
	var enemy: int = _spawn(w, "cn_infantry_squad", 2, 75, 140)
	_spawn(w, "us_logistics_truck", 1, 64, 132)   # spots the enemy
	_move(w, [tank], 40, 100)
	w.step()
	_command(w, SimCommand.make_attack([tank], enemy), true)
	_move(w, [tank], 40, 60, true)
	w.step()
	assert_eq(w.get_entity(tank).waypoints.size(), 2 * Waypoints.STRIDE)
	var t: SimEntity = w.get_entity(enemy)
	w.apply_damage(t, 1000000, "anti_tank", 0)
	var reached: bool = false
	for i: int in 900:
		w.step()
		if _dist_m(w, tank, 40, 60) < 2.0:
			reached = true
			break
	assert_true(reached, "the route stopped at the attack on a dead target")


func test_a_group_keeps_its_layout_along_the_route() -> void:
	var w := _world()
	var a: int = _spawn(w, "us_mbt", 1, 40, 40)
	var b: int = _spawn(w, "us_mbt", 1, 40, 48)
	_move(w, [a, b], 100, 44)
	_move(w, [a, b], 100, 120, true)
	w.step()
	var ea: SimEntity = w.get_entity(a)
	var eb: SimEntity = w.get_entity(b)
	assert_eq(eb.waypoints[2] - ea.waypoints[2], eb.mover.target_y - ea.mover.target_y,
		"the queued slots lost the group's layout")
	assert_true(ea.waypoints[1] != eb.waypoints[1] or ea.waypoints[2] != eb.waypoints[2],
		"both units were sent to the same spot")


func test_queued_attack_moves_carry_on_after_a_move() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 40, 40)
	_move(w, [tank], 60, 40)
	_command(w, SimCommand.make_attack_move([tank], Fx.from_int(60), Fx.from_int(90)), true)
	var attack_moving: bool = false
	for i: int in 900:
		w.step()
		var order: int = w.get_entity(tank).order
		if order == SimEntity.Order.ATTACK_MOVE:
			attack_moving = true
		elif attack_moving and order == SimEntity.Order.IDLE:
			break
	assert_true(attack_moving, "the queued attack-move never started")
	assert_eq(w.get_entity(tank).order, SimEntity.Order.IDLE, "the attack-move never ended")
	assert_true(_dist_m(w, tank, 60, 90) < 2.0, "the attack-move ended somewhere else")


func test_a_route_has_a_limit() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 40, 40)
	_move(w, [tank], 150, 40)
	for i: int in Waypoints.MAX_STEPS + 5:
		_move(w, [tank], 40 + i, 100, true)
	w.step()
	assert_eq(w.get_entity(tank).waypoints.size(), Waypoints.MAX_STEPS * Waypoints.STRIDE)


func test_other_players_cannot_queue_for_my_units() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 40, 40)
	_move(w, [tank], 150, 40)
	_command(w, SimCommand.make_move([tank], Fx.from_int(40), Fx.from_int(100)), true, 2)
	w.step()
	assert_true(w.get_entity(tank).waypoints.is_empty())


func test_queued_commands_round_trip() -> void:
	var c := SimCommand.make_move([3, 4], Fx.from_int(10), Fx.from_int(20))
	assert_false(c.to_dict().has("queued"), "unqueued orders should serialize as before")
	c.queued = true
	var back: SimCommand = SimCommand.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_true(back.queued)
	assert_false(SimCommand.from_dict(SimCommand.make_stop([3]).to_dict()).queued)


func _route_hash() -> int:
	var w := _world()
	var a: int = _spawn(w, "us_mbt", 1, 40, 40)
	var b: int = _spawn(w, "us_ifv", 1, 46, 44)
	_spawn(w, "cn_infantry_squad", 2, 120, 120)
	_move(w, [a, b], 100, 40)
	_command(w, SimCommand.make_attack_move([a, b], Fx.from_int(120), Fx.from_int(110)), true)
	_move(w, [a, b], 60, 140, true)
	for i: int in 600:
		w.step()
	return w.state_hash()


func test_routes_are_deterministic() -> void:
	assert_eq(_route_hash(), _route_hash())


func test_a_route_changes_the_state_hash() -> void:
	var w1 := _world()
	var w2 := _world()
	for w: SimWorld in [w1, w2]:
		var tank: int = _spawn(w, "us_mbt", 1, 40, 40)
		_move(w, [tank], 100, 40)
	_move(w2, [w2.entity_ids[0]], 100, 100, true)
	w1.step()
	w2.step()
	assert_true(w1.state_hash() != w2.state_hash())


func test_the_view_draws_the_selected_routes() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 40, 40)
	var other: int = _spawn(w, "us_mbt", 1, 40, 80)
	_move(w, [tank], 100, 40)
	_move(w, [tank], 100, 100, true)
	_move(w, [other], 90, 80)
	w.step()
	var lines := WaypointLines.new()
	lines.show_routes(w, [tank, other])
	assert_eq(lines.segments_drawn, 2, "the current leg and one queued step")
	lines.show_routes(w, [other])
	assert_eq(lines.segments_drawn, 0, "a unit with no queued steps has no route line")
	lines.free()
