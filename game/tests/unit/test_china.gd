extends TestCase
# China's content (P3-26d1, docs/design/factions.md): drones, robots and guided
# rockets. Swarm units moved over from the Philippines; robot squads never gain
# veterancy; an unmanned sentry post took the minefield's place; the Drone
# Mothership launches its swarm from the building itself; the Joint Operations
# Commander calls rockets and drones. Also the Philippines' new Coastal Defense
# Command, which came in the same change.

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world() -> SimWorld:
	var w := SimWorld.new(61, 240, 240)
	w.content = _content()
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	for pid: int in [1, 2]:
		w.player_team[pid] = pid
		var p: SimPlayer = w.get_player(pid)
		p.team = pid
		p.faction = "cn" if pid == 1 else "us"
		p.credits = 20000
		p.rank = 3
	return w


func _unit(w: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> SimEntity:
	return w.get_entity(w.spawn_unit(_content().get_unit(def_id), player, Fx.from_int(x_m), Fx.from_int(y_m)))


func _building(w: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> SimEntity:
	var def: BuildingDef = _content().get_building(def_id)
	var o: Vector2i = w.footprint_origin(def, Fx.from_int(x_m), Fx.from_int(y_m))
	return w.get_entity(w.spawn_building(def, player, o.x, o.y, true))


func _cmd(w: SimWorld, c: SimCommand, player: int = 1) -> void:
	c.player_id = player
	_seq += 1
	c.seq = _seq
	c.tick = w.tick
	w.queue_command(c)


func _run(w: SimWorld, ticks: int) -> void:
	for i: int in ticks:
		w.step()


func _strikes(w: SimWorld, player: int) -> Array[SimEntity]:
	var out: Array[SimEntity] = []
	for id: int in w.entity_ids:
		var e: SimEntity = w.entities[id]
		if e.strike != null and e.player_id == player:
			out.append(e)
	return out


func test_the_roster_is_chinas() -> void:
	for id: String in ["cn_swarm_launcher", "cn_swarm_hunters", "cn_robot_squad", "cn_amphibious_tank",
			"cn_long_range_rockets", "cn_hero"]:
		var u: UnitDef = _content().get_unit(id)
		assert_true(u != null and u.faction == "cn", "%s isn't China's" % id)
	var site: BuildingDef = _content().get_building("cn_drone_launch_site")
	assert_true(site.produces.has("cn_swarm_launcher") and site.produces.has("cn_robot_squad"))
	assert_true(_content().get_building("cn_barracks").produces.has("cn_swarm_hunters"))
	assert_false(_content().get_building("ph_barracks").produces.has("cn_swarm_hunters"))
	assert_eq(_content().get_command("cn_swarm_command").faction, "cn")
	var tank: UnitDef = _content().get_unit("cn_amphibious_tank")
	assert_eq(tank.role, "light_tank", "the Command's tank is a light amphibious one, not a heavy tank")
	assert_true(tank.max_hp < _content().get_unit("cn_mbt").max_hp)


func test_china_has_no_retired_mechanics() -> void:
	# Kept apart from other games' China on purpose (factions.md): no minefields, no
	# scattering rocket barrage, no reserve call-up.
	for id: String in ["cn_minefield"]:
		assert_true(_content().get_building(id) == null, "%s is still in the game" % id)
	for id: String in ["cn_rocket_barrage", "cn_reserve_callup"]:
		assert_true(_content().get_power(id) == null, "%s is still in the game" % id)
	assert_true(_content().get_strike("heavy_rocket") == null)
	assert_true(_content().get_strike("heavy_ballistic_missile") == null)
	var ai: AiPlayer = AiPlayer.from_preset(_content(), "cn_default", 2)
	assert_eq(ai.mine_def, "", "China's AI still lays mines")
	for p: String in ai.power_priority:
		assert_true(_content().get_power(p) != null, "the AI wants a power that isn't there: %s" % p)
	for b: BuildingDef in _content().buildings.values():
		if b.faction == "cn":
			assert_eq(b.mine_trigger, 0, "%s is a mine" % b.id)


func test_robots_never_gain_veterancy_but_their_commander_learns() -> void:
	var w := _world()
	var robots: SimEntity = _unit(w, "cn_robot_squad", 1, 100, 100)
	var squad: SimEntity = _unit(w, "cn_infantry_squad", 1, 100, 104)
	assert_true(robots.no_veterancy)
	assert_false(squad.no_veterancy)
	for i: int in 3:
		var foe: SimEntity = _unit(w, "us_rifle_squad", 2, 120, 100 + i * 2)
		foe.weapons.clear()
	var xp_before: int = w.get_player(1).xp
	_run(w, 30 * SimWorld.TICK_RATE)
	assert_true(w.get_player(1).xp > xp_before, "the commander learned nothing")
	assert_eq(robots.xp, 0, "a robot squad gained experience")
	assert_eq(robots.vet_rank, 0, "a robot squad was promoted")
	assert_true(squad.xp > 0, "the ordinary squad never fought")


func test_the_sentry_post_shoots_infantry_and_drones() -> void:
	var w := _world()
	_building(w, "cn_power_plant", 1, 30, 30)   # the post needs power to shoot
	var post: SimEntity = _building(w, "cn_sentry_post", 1, 60, 60)
	assert_false(post.weapons.is_empty(), "an unarmed sentry post")
	var def: BuildingDef = _content().get_building("cn_sentry_post")
	assert_eq(def.requires, PackedStringArray(["cn_barracks"]))
	var infantry: SimEntity = _unit(w, "us_rifle_squad", 2, 85, 60)
	infantry.weapons.clear()
	var drone: SimEntity = _unit(w, "us_recon_drone", 2, 60, 85)
	_run(w, 20 * SimWorld.TICK_RATE)
	assert_true(infantry.dead or infantry.hp < infantry.max_hp, "the post never shot the infantry")
	assert_true(drone.dead or drone.hp < drone.max_hp, "the post never shot the drone")


func test_the_mothership_launches_from_itself_and_can_be_intercepted() -> void:
	var w := _world()
	var site: SimEntity = _building(w, "cn_drone_mothership", 1, 30, 30)
	site.ability_ready["cn_mothership_swarm"] = 0
	var aa: SimEntity = _unit(w, "us_shorad", 2, 70, 70)
	aa.stance = SimEntity.Stance.HOLD_GROUND
	_cmd(w, SimCommand.make_use_ability([site.id], "cn_mothership_swarm", Fx.from_int(200), Fx.from_int(200)))
	w.step()
	var drones: Array[SimEntity] = _strikes(w, 1)
	assert_eq(drones.size(), 24)
	for d: SimEntity in drones:
		assert_true(Fx.length(d.x - site.x, d.y - site.y) < Fx.from_int(10), "a drone came from the map edge")
		assert_true(d.x >= site.x - Fx.from_int(10) and d.y >= site.y - Fx.from_int(10))
	var ids: Dictionary[int, bool] = {}
	for d: SimEntity in drones:
		ids[d.id] = true
	var shot_down: int = 0
	for i: int in 20 * SimWorld.TICK_RATE:
		w.step()
		for ev: Dictionary in w.events:
			if ev["type"] == "died" and ids.has(int(ev["id"])) and int(ev["killer"]) == aa.id:
				shot_down += 1
	assert_true(shot_down > 0, "air defense on the way never hit a drone")


func test_the_hero_calls_rockets_and_drones() -> void:
	var w := _world()
	var hero: SimEntity = _unit(w, "cn_hero", 1, 100, 100)
	w.step()   # the hero's sight
	_cmd(w, SimCommand.make_use_ability([hero.id], "drone_swarm", Fx.from_int(140), Fx.from_int(100)))
	w.step()
	assert_eq(_strikes(w, 1).size(), 6, "the drone swarm should be 6 drones")
	_cmd(w, SimCommand.make_use_ability([hero.id], "precision_salvo", Fx.from_int(150), Fx.from_int(100)))
	w.step()
	assert_eq(_strikes(w, 1).size(), 10, "the salvo should add 4 guided rockets")
	assert_true(int(hero.ability_ready.get("drone_swarm", 0)) > w.tick)
	assert_true(int(hero.ability_ready.get("precision_salvo", 0)) > w.tick)


func test_coastal_defense_command() -> void:
	var c: CommandDef = _content().get_command("ph_coastal_defense")
	assert_eq(c.faction, "ph")
	assert_true(c.units.has("ph_radar_truck"))
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "ph", 10000, false, "normal", "cn",
		"balanced", "ph_coastal_defense", "")
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 5)
	assert_true(CommandRules.allowed(w, 1, "ph_radar_truck"), "the Command can't build its own unit")
	assert_false(CommandRules.allowed(w, 2, "ph_radar_truck"))
	var rockets: UnitDef = _content().get_unit("ph_rocket_artillery")
	var launcher: SimEntity = w.get_entity(w.spawn_unit(rockets, 1, Fx.from_int(100), Fx.from_int(100)))
	var base_range: int = rockets.weapons[0].max_range
	assert_eq(launcher.weapons[0].max_range, base_range * 115 / 100, "coastal missiles don't reach farther")
	assert_eq(CommandRules.cost(w, 1, "ph_rocket_artillery", rockets.cost), rockets.cost * 85 / 100)
	var truck: UnitDef = _content().get_unit("ph_radar_truck")
	assert_true(truck.spotter and truck.weapons.is_empty(), "the radar truck spots and carries no weapon")


func _china_hash() -> int:
	var w := _world()
	var site: SimEntity = _building(w, "cn_drone_mothership", 1, 30, 30)
	site.ability_ready["cn_mothership_swarm"] = 0
	_building(w, "cn_power_plant", 1, 30, 60)
	_building(w, "cn_sentry_post", 1, 60, 60)
	_unit(w, "cn_robot_squad", 1, 100, 100)
	_unit(w, "cn_swarm_launcher", 1, 90, 110)
	_unit(w, "us_shorad", 2, 70, 70)
	for i: int in 4:
		_unit(w, "us_rifle_squad", 2, 125, 98 + i * 3)
	_cmd(w, SimCommand.make_use_ability([site.id], "cn_mothership_swarm", Fx.from_int(160), Fx.from_int(160)))
	_run(w, 40 * SimWorld.TICK_RATE)
	return w.state_hash()


func test_china_is_deterministic() -> void:
	assert_eq(_china_hash(), _china_hash())
