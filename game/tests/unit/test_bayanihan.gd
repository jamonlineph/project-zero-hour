extends TestCase
# Bayanihan and the Scout Rangers (P3-26c2, docs/design/factions.md
# "defenders of the islands"): the Philippines' infantry and engineers pitch
# in. Standing still near a building that is being built or repaired, each
# counts as one more builder; next to a damaged vehicle of their own, they
# repair it. At most 3 count, and moving ones don't. Scout Rangers are hidden
# while they stand still.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


## A clean sandbox world: player 1 the Philippines, player 2 America.
func _world() -> SimWorld:
	var sc: Dictionary = {
		"id": "test", "map": "sandbox", "victory": "none",
		"players": [{"id": 1, "team": 1, "faction": "ph", "credits": 20000},
			{"id": 2, "team": 2, "faction": "us", "credits": 20000}],
		"spawns": [],
	}
	return MatchSetup.build_from(_content(), sc, 1)


func _cmd(world: SimWorld, c: SimCommand, player: int = 1) -> void:
	c.player_id = player
	c.seq = world.tick * 10 + 1
	c.tick = world.tick
	world.queue_command(c)


func _run(world: SimWorld, ticks: int) -> void:
	for i: int in ticks:
		world.step()


func _unit(world: SimWorld, def_id: String, player: int, x: int, y: int) -> SimEntity:
	return world.get_entity(world.spawn_unit(_content().get_unit(def_id), player, x, y))


func _find(world: SimWorld, def_id: String, player: int = 1) -> SimEntity:
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.def_id == def_id and e.player_id == player:
			return e
	return null


## A finished geothermal plant of player 1 centered near (40 m, 60 m).
func _plant(world: SimWorld) -> SimEntity:
	var b: BuildingDef = _content().get_building("ph_power_plant")
	var o: Vector2i = world.footprint_origin(b, Fx.from_int(40), Fx.from_int(60))
	return world.get_entity(world.spawn_building(b, 1, o.x, o.y, true))


## Squads standing in a row 5 m south of `t`'s edge.
func _squads_by(world: SimWorld, t: SimEntity, count: int, player: int = 1) -> Array[SimEntity]:
	var out: Array[SimEntity] = []
	for i: int in count:
		var s: SimEntity = _unit(world, "ph_rifle_squad", player, t.x + (i - 2) * 3 * Fx.ONE, t.y + t.radius + 5 * Fx.ONE)
		s.weapons.clear()
		out.append(s)
	return out


## Ticks an engineer takes (once it starts work) to build a geothermal plant with `helpers` squads beside the site.
func _build_ticks(helpers: int) -> int:
	var world := _world()
	var eng: int = world.spawn_unit(_content().get_unit("ph_engineer"), 1, Fx.from_int(30), Fx.from_int(30))
	_cmd(world, SimCommand.make_build([eng], "ph_power_plant", Fx.from_int(40), Fx.from_int(60)))
	world.step()
	var plant: SimEntity = _find(world, "ph_power_plant")
	assert_true(plant != null, "the plant was not placed")
	_squads_by(world, plant, helpers)
	var wait: int = 0
	while plant.building.progress == 0 and wait < 30 * SimWorld.TICK_RATE:   # the engineer drives over
		world.step()
		wait += 1
	var t: int = 0
	while not plant.building.built and t < 60 * SimWorld.TICK_RATE:
		world.step()
		t += 1
	assert_true(plant.building.built, "the plant was never finished")
	return t


func test_the_rules_are_data() -> void:
	assert_eq(_content().rules.bayanihan_radius, Fx.from_int(15))
	assert_eq(_content().rules.bayanihan_max_helpers, 3)
	assert_eq(_content().rules.bayanihan_vehicle_permille, 5)
	for id: String in ["ph_rifle_squad", "ph_at_team", "ph_sf_team", "ph_guard_unit", "ph_engineer"]:
		assert_true(_content().get_unit(id).bayanihan, "%s doesn't pitch in" % id)
	for id: String in ["us_rifle_squad", "cn_infantry_squad", "eu_rifle_squad", "ph_mbt"]:
		assert_false(_content().get_unit(id).bayanihan, "%s pitches in" % id)
	assert_true(_content().get_unit("ph_sf_team").stealth_when_still)


func test_squads_standing_by_speed_construction_up_to_three() -> void:
	var alone: int = _build_ticks(0)
	var three: int = _build_ticks(3)
	var five: int = _build_ticks(5)
	assert_true(three * 2 < alone, "three helpers didn't more than halve the time (%d vs %d ticks)" % [three, alone])
	assert_eq(five, three, "more than three helpers counted")


func test_only_still_own_units_nearby_count() -> void:
	var world := _world()
	var plant: SimEntity = _plant(world)
	var squads: Array[SimEntity] = _squads_by(world, plant, 2)
	world.step()
	assert_eq(BayanihanSystem.helpers(world, plant), 2)
	_cmd(world, SimCommand.make_move([squads[0].id], squads[0].x + 30 * Fx.ONE, squads[0].y))
	world.step()
	assert_eq(BayanihanSystem.helpers(world, plant), 1, "a moving squad still helped")
	_squads_by(world, plant, 2, 2)   # America's squads don't help a Philippine plant
	var far := _unit(world, "ph_rifle_squad", 1, plant.x, plant.y + plant.radius + 40 * Fx.ONE)
	far.weapons.clear()
	world.step()
	assert_eq(BayanihanSystem.helpers(world, plant), 1)


func test_helpers_speed_up_repairs() -> void:
	var gains: Array[int] = []
	for helpers: int in [0, 2]:
		var world := _world()
		var plant: SimEntity = _plant(world)
		plant.hp = plant.max_hp / 2
		var eng := _unit(world, "ph_engineer", 1, plant.x, plant.y - plant.radius - 3 * Fx.ONE)
		_squads_by(world, plant, helpers)
		_cmd(world, SimCommand.make_repair([eng.id], plant.id))
		_run(world, 3 * SimWorld.TICK_RATE)
		var start: int = plant.hp
		_run(world, 10 * SimWorld.TICK_RATE)
		gains.append(plant.hp - start)
	assert_true(gains[0] > 0, "the engineer didn't repair")
	assert_true(gains[1] >= gains[0] * 5 / 2, "two helpers didn't add two builders (%d vs %d)" % [gains[1], gains[0]])


func test_squads_repair_a_damaged_vehicle_beside_them() -> void:
	var world := _world()
	var tank := _unit(world, "ph_mbt", 1, Fx.from_int(60), Fx.from_int(60))
	tank.weapons.clear()
	tank.hp = tank.max_hp / 2
	_squads_by(world, tank, 2)
	var enemy := _unit(world, "us_mbt", 2, Fx.from_int(60), Fx.from_int(30))
	enemy.weapons.clear()
	enemy.hp = enemy.max_hp / 2
	_squads_by(world, enemy, 3)   # Philippine squads by an American tank don't fix it
	var start: int = tank.hp
	_run(world, 10 * SimWorld.TICK_RATE + 1)   # ticks 0 to 250: ten once-a-second repairs
	# 0.5% of max hp a second per helper: 2 helpers for 10 s = 10%.
	assert_eq(tank.hp - start, tank.max_hp * 5 * 2 * 10 / 1000)
	assert_eq(enemy.hp, enemy.max_hp / 2)
	var squad := _squads_by(world, tank, 1)[0]
	squad.hp = squad.max_hp / 2
	_run(world, 5 * SimWorld.TICK_RATE)
	assert_eq(squad.hp, squad.max_hp / 2, "squads healed each other")


func test_scout_rangers_hide_while_still_and_show_while_moving() -> void:
	var world := _world()
	var rangers := _unit(world, "ph_sf_team", 1, Fx.from_int(60), Fx.from_int(60))
	rangers.weapons.clear()   # firing gives them away
	var watcher := _unit(world, "us_rifle_squad", 2, Fx.from_int(60), Fx.from_int(85))   # 25 m: in sight, beyond 6 m
	watcher.weapons.clear()
	_run(world, 2)
	assert_true(rangers.stealth)
	assert_false(world.is_detected(2, rangers), "still rangers were seen")
	_cmd(world, SimCommand.make_move([rangers.id], Fx.from_int(80), Fx.from_int(60)))
	_run(world, 3)
	assert_false(rangers.stealth)
	assert_true(world.is_detected(2, rangers), "moving rangers stayed hidden")
	_run(world, 20 * SimWorld.TICK_RATE)
	assert_false(rangers.mover.has_target, "the rangers never arrived")
	assert_true(rangers.stealth)
	assert_false(world.is_detected(2, rangers), "the rangers didn't hide again once they stopped")


func test_bayanihan_is_deterministic() -> void:
	var hashes: Array[int] = []
	for run: int in 2:
		var world := _world()
		var eng: int = world.spawn_unit(_content().get_unit("ph_engineer"), 1, Fx.from_int(30), Fx.from_int(30))
		_cmd(world, SimCommand.make_build([eng], "ph_power_plant", Fx.from_int(40), Fx.from_int(60)))
		world.step()
		var plant: SimEntity = _find(world, "ph_power_plant")
		_squads_by(world, plant, 4)
		var tank := _unit(world, "ph_mbt", 1, Fx.from_int(80), Fx.from_int(60))
		tank.hp = tank.max_hp / 3
		_squads_by(world, tank, 2)
		var rangers := _unit(world, "ph_sf_team", 1, Fx.from_int(90), Fx.from_int(90))
		_cmd(world, SimCommand.make_move([rangers.id], Fx.from_int(100), Fx.from_int(70)))
		_run(world, 30 * SimWorld.TICK_RATE)
		hashes.append(world.state_hash())
	assert_eq(hashes[0], hashes[1])
