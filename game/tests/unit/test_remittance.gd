extends TestCase
# The Philippines' economy and powers (P3-26c2, docs/design/factions.md
# "defenders of the islands"): remittance offices pay a flat income (at most
# 2, +50% with the rank-5 unlock), Reservist Mobilization calls up 4 rifle
# squads at the HQ, and Bayanihan Repairs heals vehicles and buildings.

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
		"players": [{"id": 1, "team": 1, "faction": "ph", "credits": 5000},
			{"id": 2, "team": 2, "faction": "us", "credits": 5000}],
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


func _building(world: SimWorld, def_id: String, player: int, x_m: int, y_m: int, built: bool = true) -> SimEntity:
	var b: BuildingDef = _content().get_building(def_id)
	var o: Vector2i = world.footprint_origin(b, Fx.from_int(x_m), Fx.from_int(y_m))
	var id: int = world.spawn_building(b, player, o.x, o.y, built)
	assert_true(id != 0, "%s didn't fit at (%d m, %d m)" % [def_id, x_m, y_m])
	return world.get_entity(id)


func _count(world: SimWorld, def_id: String, player: int) -> int:
	var n: int = 0
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.def_id == def_id and e.player_id == player and not e.dead:
			n += 1
	return n


func test_the_remittance_office_is_data() -> void:
	var b: BuildingDef = _content().get_building("ph_remittance_office")
	assert_eq(b.name, "Remittance Office")
	assert_eq(b.faction, "ph")
	assert_eq(b.income, 40)
	assert_eq(b.limit, 2)
	assert_eq(b.income_bonus_unlock, "ph_unlock_remittances")
	assert_eq(b.income_bonus_percent, 50)
	assert_eq(_content().get_power(b.income_bonus_unlock).tier, 5)
	assert_true(b.requires.has("ph_logistics_hub"))
	for id: String in ["ph_procurement_office", "ph_emergency_procurement", "ph_laser_shield", "ph_unlock_fund"]:
		assert_true(_content().get_building(id) == null and _content().get_power(id) == null, "%s is still in the game" % id)
	assert_eq(_content().rules.fund_faction, "", "a faction still has the sovereign fund")
	assert_true(AiPlayer.from_preset(_content(), "ph_default", 1).build_order.has("ph_remittance_office"))


func test_an_office_pays_40_every_10_s_and_the_unlock_adds_half() -> void:
	var world := _world()
	_building(world, "ph_remittance_office", 1, 40, 60)
	_run(world, 10 * SimWorld.TICK_RATE + 1)   # the systems see ticks 0 to 250: one payday
	assert_eq(world.get_player(1).credits, 5000 + 40)
	assert_eq(world.get_player(2).credits, 5000)
	world.get_player(1).powers.append("ph_unlock_remittances")
	_run(world, 10 * SimWorld.TICK_RATE)
	assert_eq(world.get_player(1).credits, 5000 + 40 + 60)
	_building(world, "ph_remittance_office", 1, 100, 60)
	_run(world, 10 * SimWorld.TICK_RATE)
	assert_eq(world.get_player(1).credits, 5000 + 40 + 60 + 120)


func test_an_unfinished_office_pays_nothing() -> void:
	var world := _world()
	_building(world, "ph_remittance_office", 1, 40, 60, false)
	_run(world, 10 * SimWorld.TICK_RATE + 1)
	assert_eq(world.get_player(1).credits, 5000)


func test_reservist_mobilization_calls_up_four_squads_at_the_hq() -> void:
	var p: PowerDef = _content().get_power("ph_reservists")
	assert_eq(p.kind, "reinforce")
	assert_eq(p.tier, 3)
	var world := _world()
	var hq := _building(world, "ph_command_hq", 1, 40, 60)
	world.get_player(1).powers.append("ph_reservists")
	_cmd(world, SimCommand.make_use_power("ph_reservists", Fx.from_int(40), Fx.from_int(60)))
	_run(world, 2)
	assert_eq(_count(world, "ph_rifle_squad", 1), 4)
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.def_id == "ph_rifle_squad":
			assert_true(Fx.length(e.x - hq.x, e.y - hq.y) < 40 * Fx.ONE, "a squad arrived far from the HQ")
	_cmd(world, SimCommand.make_use_power("ph_reservists", Fx.from_int(40), Fx.from_int(60)))
	_run(world, 2)
	assert_eq(_count(world, "ph_rifle_squad", 1), 4, "the power ignored its cooldown")


func test_bayanihan_repairs_heal_vehicles_and_finished_buildings() -> void:
	var p: PowerDef = _content().get_power("ph_bayanihan_repairs")
	assert_eq(p.tier, 1)
	assert_true(p.repairs_buildings)
	var world := _world()
	var plant := _building(world, "ph_power_plant", 1, 40, 60)
	var site := _building(world, "ph_power_plant", 1, 52, 60, false)
	var theirs := _building(world, "us_microreactor", 2, 40, 72)
	var tank: SimEntity = world.get_entity(world.spawn_unit(_content().get_unit("ph_mbt"), 1, Fx.from_int(28), Fx.from_int(60)))
	var squad: SimEntity = world.get_entity(world.spawn_unit(_content().get_unit("ph_rifle_squad"), 1, Fx.from_int(32), Fx.from_int(50)))
	for e: SimEntity in [plant, theirs, tank, squad]:
		e.weapons.clear()
		e.hp = e.max_hp / 2
	var site_hp: int = site.hp
	world.get_player(1).powers.append("ph_bayanihan_repairs")
	_cmd(world, SimCommand.make_use_power("ph_bayanihan_repairs", Fx.from_int(40), Fx.from_int(60)))
	world.step()
	assert_eq(plant.hp, plant.max_hp / 2 + plant.max_hp / 4)
	assert_eq(tank.hp, tank.max_hp / 2 + tank.max_hp / 4)
	assert_eq(theirs.hp, theirs.max_hp / 2, "an enemy building was repaired")
	assert_eq(site.hp, site_hp, "an unfinished building was repaired")
	assert_true(squad.hp <= squad.max_hp / 2, "infantry were repaired")


func test_the_ai_uses_the_new_powers() -> void:
	var ai: AiPlayer = AiPlayer.from_preset(_content(), "ph_default", 1)
	for id: String in ["ph_bayanihan_repairs", "ph_reservists", "ph_unlock_remittances"]:
		assert_true(ai.power_priority.has(id), "the AI never picks %s" % id)
		assert_true(_content().get_power(id) != null)
