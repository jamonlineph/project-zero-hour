extends TestCase
# Force-fire on the ground (GroundFire, P4-09): area weapons shell a point
# until another order, even where nothing can be seen.

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world() -> SimWorld:
	var w := SimWorld.new(9, 300, 200)
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	return w


func _spawn(world: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> int:
	return world.spawn_unit(_content().get_unit(def_id), player, Fx.from_int(x_m), Fx.from_int(y_m))


func _command(world: SimWorld, c: SimCommand, player: int = 1) -> void:
	c.player_id = player
	_seq += 1
	c.seq = _seq
	c.tick = world.tick
	world.queue_command(c)


func _shots_at(world: SimWorld, ticks: int, x_m: int, y_m: int) -> int:
	var n: int = 0
	for i: int in ticks:
		world.step()
		for ev: Dictionary in world.events:
			if ev["type"] == "fired" and ev["tx"] == Fx.from_int(x_m) and ev["ty"] == Fx.from_int(y_m):
				n += 1
	return n


func test_a_howitzer_shells_an_empty_point_until_stopped() -> void:
	var w := _world()
	var gun: int = _spawn(w, "kp_howitzer", 2, 40, 100)
	_command(w, SimCommand.make_attack_ground([gun], Fx.from_int(140), Fx.from_int(100)), 2)
	var shots: int = _shots_at(w, 20 * SimWorld.TICK_RATE, 140, 100)
	assert_true(shots >= 2, "fired %d times at the point in 20 s" % shots)
	assert_eq(w.get_entity(gun).order, SimEntity.Order.ATTACK_GROUND)
	_command(w, SimCommand.make_stop([gun]), 2)
	w.step()
	assert_eq(_shots_at(w, 10 * SimWorld.TICK_RATE, 140, 100), 0, "kept firing after stop")


func test_hidden_enemies_at_the_point_are_hit() -> void:
	var w := _world()
	var gun: int = _spawn(w, "kp_howitzer", 2, 40, 100)
	var tank: SimEntity = w.get_entity(_spawn(w, "us_mbt", 1, 160, 100))   # 120 m away: in range, out of sight
	assert_false(w.can_see(2, tank.x, tank.y), "the target should be out of sight")
	var hp: int = tank.hp
	_command(w, SimCommand.make_attack_ground([gun], Fx.from_int(160), Fx.from_int(100)), 2)
	for i: int in 25 * SimWorld.TICK_RATE:
		w.step()
	assert_true(tank.hp < hp, "the shells didn't hurt the hidden tank")


func test_out_of_range_it_closes_in_then_holds() -> void:
	var w := _world()
	var gun: int = _spawn(w, "kp_howitzer", 2, 20, 100)
	_command(w, SimCommand.make_attack_ground([gun], Fx.from_int(260), Fx.from_int(100)), 2)
	var fired: bool = false
	for i: int in 60 * SimWorld.TICK_RATE:
		w.step()
		for ev: Dictionary in w.events:
			if ev["type"] == "fired":
				fired = true
		if fired:
			break
	var e: SimEntity = w.get_entity(gun)
	assert_true(fired, "the howitzer never got in range")
	var dist: int = Fx.length(Fx.from_int(260) - e.x, Fx.from_int(100) - e.y)
	assert_true(dist <= e.weapons[0].max_range, "it fired from out of range")
	assert_true(Fx.to_float(e.x) > 100.0, "it didn't drive closer")


func test_units_without_area_weapons_ignore_it() -> void:
	var w := _world()
	var tank: int = _spawn(w, "us_mbt", 1, 40, 100)
	_command(w, SimCommand.make_attack_ground([tank], Fx.from_int(70), Fx.from_int(100)))
	w.step()
	assert_eq(w.get_entity(tank).order, SimEntity.Order.IDLE)
	assert_false(GroundFire.can_any(w.get_entity(tank)))
	assert_true(GroundFire.can_any(w.get_entity(_spawn(w, "kp_howitzer", 1, 40, 120))))


func test_splash_on_the_ground_spares_your_own_side() -> void:
	var w := _world()
	var gun: int = _spawn(w, "kp_howitzer", 2, 40, 100)
	var friend: SimEntity = w.get_entity(_spawn(w, "kp_mbt", 2, 120, 100))
	var hp: int = friend.hp
	_command(w, SimCommand.make_attack_ground([gun], Fx.from_int(120), Fx.from_int(100)), 2)
	for i: int in 20 * SimWorld.TICK_RATE:
		w.step()
	assert_eq(friend.hp, hp)


func test_the_command_round_trips() -> void:
	var c := SimCommand.from_dict(SimCommand.make_attack_ground([4], Fx.from_int(10), Fx.from_int(20)).to_dict())
	assert_eq(c.type, SimCommand.Type.ATTACK_GROUND)
	assert_eq(c.target_x, Fx.from_int(10))


func _hash() -> int:
	var w := _world()
	var gun: int = _spawn(w, "kp_howitzer", 2, 40, 100)
	_spawn(w, "us_mbt", 1, 150, 104)
	_spawn(w, "us_rifle_squad", 1, 146, 96)
	_command(w, SimCommand.make_attack_ground([gun], Fx.from_int(150), Fx.from_int(100)), 2)
	for i: int in 30 * SimWorld.TICK_RATE:
		w.step()
	return w.state_hash()


func test_ground_fire_is_deterministic() -> void:
	assert_eq(_hash(), _hash())
