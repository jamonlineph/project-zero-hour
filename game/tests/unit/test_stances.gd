extends TestCase
# Unit stances (Stances, P4-10): aggressive units go after enemies that come
# near and then return, within a leash; hold ground never moves on its own;
# hold fire shoots only when told to; any order ends a unit's own chase.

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


func _spawn(world: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> SimEntity:
	return world.get_entity(world.spawn_unit(_content().get_unit(def_id), player, Fx.from_int(x_m), Fx.from_int(y_m)))


func _command(world: SimWorld, c: SimCommand, player: int = 1) -> void:
	c.player_id = player
	_seq += 1
	c.seq = _seq
	c.tick = world.tick
	world.queue_command(c)


## A tank with an enemy engineer 57 m away: out of the tank's 50 m range,
## inside its alert radius, seen by a friendly engineer next to it.
func _setup(world: SimWorld) -> Array[SimEntity]:
	var tank: SimEntity = _spawn(world, "us_mbt", 1, 100, 100)
	_spawn(world, "us_engineer", 1, 160, 110)   # the spotter
	var prey: SimEntity = _spawn(world, "cn_engineer", 2, 157, 100)
	return [tank, prey]


func _run(world: SimWorld, seconds: int) -> void:
	for i: int in seconds * SimWorld.TICK_RATE:
		world.step()


func test_an_aggressive_unit_goes_after_a_nearby_enemy_then_comes_back() -> void:
	var w := _world()
	var units: Array[SimEntity] = _setup(w)
	var tank: SimEntity = units[0]
	var prey: SimEntity = units[1]
	var chased: bool = false
	for i: int in 3 * SimWorld.TICK_RATE:
		w.step()
		chased = chased or tank.engaged
	assert_true(chased, "the idle tank ignored an enemy just out of range")
	assert_true(tank.x > Fx.from_int(101), "the tank didn't move toward it")
	_run(w, 25)
	assert_true(prey.dead or w.get_entity(prey.id) == null, "the enemy got away")
	assert_false(tank.engaged)
	assert_eq(tank.order, SimEntity.Order.IDLE)
	assert_true(absi(tank.x - Fx.from_int(100)) <= Stances.HOME_SLACK, "the tank didn't go back to its spot: x=%d" % Fx.round_to_int(tank.x))


func test_hold_ground_never_moves_on_its_own() -> void:
	var w := _world()
	var units: Array[SimEntity] = _setup(w)
	_command(w, SimCommand.make_set_stance([units[0].id], SimEntity.Stance.HOLD_GROUND))
	_run(w, 10)
	assert_eq(units[0].stance, SimEntity.Stance.HOLD_GROUND)
	assert_eq(units[0].x, Fx.from_int(100), "a unit holding its ground moved")
	assert_false(units[1].dead)


func test_the_chase_ends_at_the_leash() -> void:
	var w := _world()
	var tank: SimEntity = _spawn(w, "us_mbt", 1, 100, 100)
	for sx: int in [150, 190, 230, 270]:
		_spawn(w, "us_engineer", 1, sx, 135)   # eyes along the road
	var truck: SimEntity = _spawn(w, "cn_light_truck", 2, 157, 100)   # faster than the tank
	_command(w, SimCommand.make_move([truck.id], Fx.from_int(295), Fx.from_int(100)), 2)
	var farthest: int = 0
	var chased: bool = false
	for i: int in 30 * SimWorld.TICK_RATE:
		w.step()
		farthest = maxi(farthest, tank.x)
		chased = chased or tank.engaged
	assert_true(chased, "the tank never gave chase")
	assert_true(farthest <= Fx.from_int(100) + Stances.LEASH + Fx.from_int(2),
		"the tank went %d m from its spot" % Fx.round_to_int(farthest - Fx.from_int(100)))
	assert_true(absi(tank.x - Fx.from_int(100)) <= Stances.HOME_SLACK, "the tank didn't come back")


func test_hold_fire_shoots_only_when_told() -> void:
	var w := _world()
	var tank: SimEntity = _spawn(w, "us_mbt", 1, 100, 100)
	var prey: SimEntity = _spawn(w, "cn_engineer", 2, 130, 100)   # in range
	_command(w, SimCommand.make_set_stance([tank.id], SimEntity.Stance.HOLD_FIRE))
	var fired: int = 0
	for i: int in 8 * SimWorld.TICK_RATE:
		w.step()
		for ev: Dictionary in w.events:
			if ev["type"] == "fired" and int(ev["attacker"]) == tank.id:
				fired += 1
	assert_eq(fired, 0, "a unit holding fire shot on its own")
	assert_false(prey.dead)
	_command(w, SimCommand.make_attack([tank.id], prey.id))
	_run(w, 20)   # four hits at one every 3 s
	assert_true(prey.dead or w.get_entity(prey.id) == null, "a unit holding fire ignored an attack order")


func test_an_order_ends_the_units_own_chase() -> void:
	var w := _world()
	var units: Array[SimEntity] = _setup(w)
	var tank: SimEntity = units[0]
	for i: int in 3 * SimWorld.TICK_RATE:
		w.step()
		if tank.engaged:
			break
	assert_true(tank.engaged)
	_command(w, SimCommand.make_move([tank.id], Fx.from_int(100), Fx.from_int(160)))
	w.step()
	assert_false(tank.engaged, "the player's order didn't end the chase")
	assert_eq(tank.order, SimEntity.Order.MOVE)
	_run(w, 15)
	assert_true(Fx.length(tank.x - Fx.from_int(100), tank.y - Fx.from_int(160)) <= Fx.from_int(3),
		"the tank went back to its old spot instead of where it was sent")


func test_the_default_stance_hashes_as_before() -> void:
	var w := _world()
	var tank: SimEntity = _spawn(w, "us_mbt", 1, 100, 100)
	var before: int = w.state_hash()
	_command(w, SimCommand.make_set_stance([tank.id], SimEntity.Stance.HOLD_FIRE))
	w.step()
	var holding: int = w.state_hash()
	_command(w, SimCommand.make_set_stance([tank.id], SimEntity.Stance.AGGRESSIVE))
	w.step()
	assert_true(holding != w.state_hash(), "the stance isn't in the state hash")
	var fresh := _world()
	_spawn(fresh, "us_mbt", 1, 100, 100)
	fresh.step()
	fresh.step()
	assert_eq(w.state_hash(), fresh.state_hash(), "an aggressive unit hashes differently from before stances")
	assert_true(before != 0)


func test_buildings_take_no_stance() -> void:
	var w := _world()
	var hq: int = w.spawn_building(_content().get_building("us_command_hq"), 1, 20, 20, true)
	_command(w, SimCommand.make_set_stance([hq], SimEntity.Stance.HOLD_FIRE))
	w.step()
	assert_eq(w.get_entity(hq).stance, SimEntity.Stance.AGGRESSIVE)
