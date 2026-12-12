extends TestCase
# Faction Commands (P5-02): variants of a faction picked before a match.
# Each grants upgrades from the start, changes some prices and rules some
# units or buildings out, for the player, the AI and the HUD alike.

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world(command_1: String = "", command_2: String = "", faction_1: String = "us", faction_2: String = "cn") -> SimWorld:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", faction_1, 10000, false, "normal", faction_2,
		"balanced", command_1, command_2)
	return MatchSetup.build_from(_content(), sc, 7)


func _cmd(w: SimWorld, c: SimCommand, player: int = 1) -> void:
	c.player_id = player
	_seq += 1
	c.seq = _seq
	c.tick = w.tick
	w.queue_command(c)


func _own(w: SimWorld, player: int, def_id: String) -> SimEntity:
	for id: int in w.entity_ids:
		if w.entities[id].player_id == player and w.entities[id].def_id == def_id:
			return w.entities[id]
	return null


func _factory(w: SimWorld, player: int, building: String) -> SimEntity:
	var def: BuildingDef = _content().get_building(building)
	var hq: SimEntity = null
	for id: int in w.entity_ids:
		if w.entities[id].player_id == player and w.entities[id].def_id.ends_with("_command_hq"):
			hq = w.entities[id]
	var o: Vector2i = w.footprint_origin(def, hq.x + Fx.from_int(30 if hq.x < w.map_width / 2 else -30), hq.y)
	return w.get_entity(w.spawn_building(def, player, o.x, o.y, true))


func test_every_faction_has_its_commands() -> void:
	# Two each; China three since P3-26d1 (Swarm Command moved over from the Philippines).
	var want: Dictionary = {"us": 2, "cn": 3, "ph": 2, "eu": 2}
	for f: String in MatchConfig.FACTIONS:
		var ids: Array[String] = _content().commands_of(f)
		assert_eq(ids.size(), int(want.get(f, 2)), "%s offers the wrong number of Commands: %s" % [f, ids])
		for id: String in ids:
			var c: CommandDef = _content().get_command(id)
			assert_true(c.name != "" and c.description != "", "%s has no name or description" % id)
			assert_false(c.upgrades.is_empty(), "%s grants nothing" % id)


func test_a_command_changes_prices_for_its_player_only() -> void:
	var w: SimWorld = _world("us_air_cavalry")
	var heli: UnitDef = _content().get_unit("us_attack_heli")
	var mbt: UnitDef = _content().get_unit("us_mbt")
	assert_eq(ProductionSystem.price(w, "us_airbase", heli, 1), heli.cost * 80 / 100)
	assert_eq(ProductionSystem.price(w, "us_vehicle_depot", mbt, 1), mbt.cost * 120 / 100)
	assert_eq(ProductionSystem.price(w, "us_airbase", heli, 2), heli.cost, "the other player's prices changed")
	# What production actually charges.
	var airbase: SimEntity = _factory(w, 1, "us_airbase")
	w.spawn_building(_content().get_building("us_microreactor"), 1, 4, 4, true)
	var before: int = w.get_player(1).credits
	_cmd(w, SimCommand.make_produce(airbase.id, "us_attack_heli"))
	w.step()
	assert_eq(before - w.get_player(1).credits, heli.cost * 80 / 100, "the discount wasn't charged")


func test_a_command_rules_units_out() -> void:
	var w: SimWorld = _world("us_air_cavalry")
	var depot: SimEntity = _factory(w, 1, "us_vehicle_depot")
	var before: int = w.get_player(1).credits
	_cmd(w, SimCommand.make_produce(depot.id, "us_rocket_artillery"))
	w.step()
	assert_true(depot.building.queue.is_empty(), "Air Cavalry built rocket artillery")
	assert_eq(w.get_player(1).credits, before)
	assert_false(CommandRules.allowed(w, 1, "us_rocket_artillery"))
	assert_true(CommandRules.allowed(w, 2, "cn_rocket_artillery"), "the other player lost a unit")


func test_a_command_rules_buildings_out() -> void:
	var db := ContentDb.new()
	assert_true(db.load_all())
	var c := CommandDef.new()
	c.id = "test_no_bunkers"
	c.faction = "us"
	c.name = "Test"
	c.banned = PackedStringArray(["us_bunker"])
	db.commands[c.id] = c
	var sc: Dictionary = MatchConfig.skirmish(db, "riverside", "us", 10000, false, "normal", "cn", "balanced", c.id)
	var w: SimWorld = MatchSetup.build_from(db, sc, 7)
	assert_eq(w.get_player(1).command, c.id)
	assert_true(BaseCommands.blocker(w, 1, db.get_building("us_bunker")) != "", "a ruled-out building could be placed")
	assert_eq(BaseCommands.blocker(w, 1, db.get_building("us_microreactor")), "", "other buildings should still be allowed")


func test_a_commands_upgrades_apply_from_the_start() -> void:
	var w: SimWorld = _world("", "cn_amphibious_assault")
	assert_true(w.get_player(2).upgrades.has("cn_assault_plating"))
	var ifv: UnitDef = _content().get_unit("cn_ifv")
	var tank: SimEntity = w.get_entity(w.spawn_unit(ifv, 2, Fx.from_int(200), Fx.from_int(100)))
	var hp: int = ifv.max_hp + ifv.max_hp * 15 / 100
	assert_eq(tank.max_hp, hp, "an IFV built later didn't get the Command's armor")
	var mbt: UnitDef = _content().get_unit("cn_mbt")
	var heavy: SimEntity = w.get_entity(w.spawn_unit(mbt, 2, Fx.from_int(200), Fx.from_int(110)))
	assert_eq(heavy.max_hp, mbt.max_hp, "the plating isn't for main battle tanks")
	var w2: SimWorld = _world()
	var tank2: SimEntity = w2.get_entity(w2.spawn_unit(ifv, 2, Fx.from_int(200), Fx.from_int(100)))
	assert_eq(tank2.max_hp, ifv.max_hp, "the standard Command changed the IFV")


func test_a_command_of_another_faction_is_ignored() -> void:
	var w: SimWorld = _world("cn_amphibious_assault")   # player 1 plays America
	assert_eq(w.get_player(1).command, "")
	assert_true(w.get_player(1).upgrades.is_empty())


func test_the_ai_follows_its_command() -> void:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "cn", 10000, true, "normal", "us",
		"balanced", "cn_rocket_force", "us_air_cavalry")
	var r := SimRunner.new()
	r.world = MatchSetup.build_from(_content(), sc, 11)
	r.players = [1, 2]
	r.local_players = []
	r.local_player_id = 0
	r.add_ai_from_scenario(_content(), sc)
	r.start()
	for i: int in 240 * SimWorld.TICK_RATE:
		r.try_step()
	var built: Dictionary[String, int] = {}
	for c: Dictionary in r.command_log:
		if int(c["type"]) == SimCommand.Type.PRODUCE:
			built[str(c["def_id"])] = built.get(str(c["def_id"]), 0) + 1
	assert_false(built.has("us_rocket_artillery"), "the Air Cavalry AI ordered rocket artillery")
	assert_false(built.has("cn_strike_jet"), "the Artillery Corps AI ordered strike jets")
	assert_true(built.size() > 3, "the AIs hardly built anything: %s" % str(built))
	r.free()


func test_commands_change_the_state_hash() -> void:
	assert_true(_world("us_air_cavalry").state_hash() != _world().state_hash())
	assert_eq(_world("us_precision_strike").state_hash(), _world("us_precision_strike").state_hash())


func test_every_command_has_a_unit_of_its_own() -> void:
	var seen: Dictionary[String, String] = {}
	for id: String in _content().commands:
		var c: CommandDef = _content().get_command(id)
		assert_eq(c.units.size(), 1, "%s should have one unit of its own" % id)
		for u: String in c.units:
			var def: UnitDef = _content().get_unit(u)
			assert_true(def != null and def.faction == c.faction, "%s's unit %s isn't of its faction" % [id, u])
			assert_false(seen.has(u), "%s is the own unit of two Commands" % u)
			seen[u] = id
			assert_true(c.units[u] > 0, "the AI would never build %s" % u)
			assert_eq(_content().command_units.get(u, ""), id)


func test_only_its_command_can_build_its_unit() -> void:
	var w: SimWorld = _world("us_air_cavalry")
	assert_true(CommandRules.allowed(w, 1, "us_heavy_gunship"))
	assert_false(CommandRules.allowed(w, 1, "us_strike_launcher"), "another Command's unit was allowed")
	var airbase: SimEntity = _factory(w, 1, "us_airbase")
	w.spawn_building(_content().get_building("us_microreactor"), 1, 4, 4, true)
	_cmd(w, SimCommand.make_produce(airbase.id, "us_heavy_gunship"))
	w.step()
	assert_true(airbase.building.queue.has("us_heavy_gunship"), "Air Cavalry couldn't build its own Heavy Gunship")
	var standard: SimWorld = _world()
	assert_false(CommandRules.allowed(standard, 1, "us_heavy_gunship"), "the standard Command could build it")
	var base: SimEntity = _factory(standard, 1, "us_airbase")
	standard.spawn_building(_content().get_building("us_microreactor"), 1, 4, 4, true)
	var before: int = standard.get_player(1).credits
	_cmd(standard, SimCommand.make_produce(base.id, "us_heavy_gunship"))
	standard.step()
	assert_true(base.building.queue.is_empty(), "the standard Command built the Heavy Gunship")
	assert_eq(standard.get_player(1).credits, before)


func test_the_ai_mix_gains_its_commands_unit() -> void:
	var w: SimWorld = _world("", "cn_amphibious_assault")
	assert_eq(CommandRules.ai_mix(w, 2).get("cn_amphibious_tank", 0), 2)
	assert_true(CommandRules.ai_mix(w, 1).is_empty(), "a standard Command changes nothing")
	var arty: SimWorld = _world("", "cn_rocket_force")
	var mix: Dictionary[String, int] = CommandRules.ai_mix(arty, 2)
	assert_true(mix.get("cn_rocket_artillery", 0) > 0 and mix.get("cn_mbt", 0) < 0, "Rocket Force should lean to rockets: %s" % mix)


func test_lan_games_carry_the_hosts_commands() -> void:
	var sc: Dictionary = MatchConfig.lan(_content(), "twin_ridge", "us", "cn", 10000, "us_air_cavalry", "cn_amphibious_assault")
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 3)
	assert_eq(w.get_player(1).command, "us_air_cavalry")
	assert_eq(w.get_player(2).command, "cn_amphibious_assault")
	var humans: Array[int] = [1, 2, 3, 4]
	var sc2: Dictionary = MatchConfig.lan_2v2(_content(), "pine_ridge", "us", "cn", 10000, humans,
		"us_precision_strike", "cn_rocket_force")
	var w2: SimWorld = MatchSetup.build_from(_content(), sc2, 3)
	assert_eq(w2.get_player(1).command, "us_precision_strike")
	assert_eq(w2.get_player(3).command, "us_precision_strike", "the host's teammate got another Command")
	assert_eq(w2.get_player(2).command, "cn_rocket_force")
	assert_eq(w2.get_player(4).command, "cn_rocket_force")
	var plain: SimWorld = MatchSetup.build_from(_content(), MatchConfig.lan(_content(), "twin_ridge", "us", "cn", 10000), 3)
	assert_eq(plain.get_player(1).command, "", "a LAN game without Commands changed")
