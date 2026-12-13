extends TestCase
# Skirmish options (P4-10): superweapons off, a starting army, game speed and
# salvage crates. The defaults change nothing.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _skirmish() -> Dictionary:
	return MatchConfig.skirmish(_content(), "twin_ridge", "us", 10000, false, "normal", "cn")


func _count(world: SimWorld, player: int, def_id: String) -> int:
	var n: int = 0
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.player_id == player and e.def_id == def_id:
			n += 1
	return n


func test_the_defaults_change_nothing() -> void:
	var sc: Dictionary = _skirmish()
	assert_eq(SkirmishOptions.apply(_content(), sc, SkirmishOptions.DEFAULTS), sc)


func test_superweapons_off_stops_everyone_building_them() -> void:
	var sc: Dictionary = SkirmishOptions.apply(_content(), _skirmish(), {"superweapons": false})
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 1)
	assert_true(w.superweapons_off)
	var p: SimPlayer = w.get_player(1)
	p.credits = 100000
	p.rank = 5
	var silo: BuildingDef = _content().get_building("us_hypersonic_battery")
	assert_true(silo.is_superweapon())
	assert_eq(BaseCommands.blocker(w, 1, silo), "superweapons are off in this match")
	assert_false(_content().get_building("us_barracks").is_superweapon())
	var ai: AiPlayer = AiPlayer.from_preset(_content(), "cn_default", 2)
	assert_true(ai != null and ai.superweapon != "", "the computer preset has no superweapon to rule out")
	w.get_player(2).rank = 5
	assert_eq(ai._superweapon_to_build(w, AiPlayer._Mine.new(w, 2)), "", "the computer still plans a superweapon")
	w.superweapons_off = false
	assert_eq(ai._superweapon_to_build(w, AiPlayer._Mine.new(w, 2)), ai.superweapon)


func test_a_starting_army_for_every_player() -> void:
	var sc: Dictionary = SkirmishOptions.apply(_content(), _skirmish(), {"start": "army"})
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 1)
	assert_eq(_count(w, 1, "us_mbt"), 2)
	assert_eq(_count(w, 2, "cn_mbt"), 2)
	assert_eq(_count(w, 2, "cn_infantry_squad"), 2)
	var plain: SimWorld = MatchSetup.build_from(_content(), _skirmish(), 1)
	assert_eq(_count(plain, 1, "us_mbt"), 0)
	# Each army stands on its own side of the map.
	for id: int in w.entity_ids:
		var e: SimEntity = w.entities[id]
		if e.def_id == "us_mbt":
			assert_true(e.x < w.map_width / 2)
		elif e.def_id == "cn_mbt":
			assert_true(e.x > w.map_width / 2)


func test_game_speed_goes_into_the_scenario() -> void:
	var sc: Dictionary = SkirmishOptions.apply(_content(), _skirmish(), {"speed": 150})
	assert_eq(int(sc["game_speed"]), 150)
	assert_false(SkirmishOptions.apply(_content(), _skirmish(), {"speed": 100}).has("game_speed"))


func test_options_cycle() -> void:
	var saved: Dictionary = SkirmishOptions.current.duplicate()
	SkirmishOptions.current = SkirmishOptions.DEFAULTS.duplicate()
	assert_true(SkirmishOptions.is_default())
	SkirmishOptions.cycle("speed")
	assert_eq(int(SkirmishOptions.get_value("speed")), 125)
	SkirmishOptions.cycle("superweapons")
	SkirmishOptions.cycle("start")
	assert_false(bool(SkirmishOptions.get_value("superweapons")))
	assert_eq(str(SkirmishOptions.get_value("start")), "army")
	assert_false(SkirmishOptions.is_default())
	SkirmishOptions.current = saved


func _salvage_world() -> SimWorld:
	var w := SimWorld.new(9, 200, 200)
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	w.content = _content()
	w.salvage = true
	return w


func test_a_destroyed_vehicle_leaves_salvage_for_whoever_reaches_it() -> void:
	var w := _salvage_world()
	var tank: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("cn_mbt"), 2, Fx.from_int(100), Fx.from_int(100)))
	var squad: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("cn_infantry_squad"), 2, Fx.from_int(40), Fx.from_int(40)))
	w.apply_damage(squad, 1000000, "high_explosive", 0)
	w.apply_damage(tank, 1000000, "high_explosive", 0)
	w.step()
	assert_eq(w.crates.size(), SalvageSystem.STRIDE, "infantry left a crate, or the tank didn't")
	assert_eq(w.crates[2], tank.cost * SalvageSystem.VALUE_PERCENT / 100)
	var before: int = w.get_player(1).credits
	var hash_with_crate: int = w.state_hash()
	var truck: int = w.spawn_unit(_content().get_unit("us_logistics_truck"), 1, Fx.from_int(90), Fx.from_int(100))
	var c := SimCommand.make_move([truck], Fx.from_int(100), Fx.from_int(100))
	c.player_id = 1
	c.tick = w.tick
	w.queue_command(c)
	var picked: bool = false
	for i: int in 10 * SimWorld.TICK_RATE:
		w.step()
		for ev: Dictionary in w.events:
			picked = picked or ev["type"] == "salvage"
	assert_true(picked)
	assert_true(w.crates.is_empty())
	assert_eq(w.get_player(1).credits - before, tank.cost * SalvageSystem.VALUE_PERCENT / 100)
	assert_true(hash_with_crate != 0)


func test_crates_expire_and_need_the_option() -> void:
	var w := _salvage_world()
	var tank: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(100), Fx.from_int(100)))
	w.apply_damage(tank, 1000000, "high_explosive", 0)
	w.step()
	assert_false(w.crates.is_empty())
	for i: int in SalvageSystem.EXPIRE_TICKS + 5:
		w.step()
	assert_true(w.crates.is_empty(), "the crate never expired")
	var off := SimWorld.new(9, 200, 200)
	off.damage_matrix = _content().damage_matrix
	off.rules = _content().rules
	var t2: SimEntity = off.get_entity(off.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(100), Fx.from_int(100)))
	off.apply_damage(t2, 1000000, "high_explosive", 0)
	off.step()
	assert_true(off.crates.is_empty(), "salvage dropped with the option off")


func test_the_options_menu_cycles_its_buttons() -> void:
	var saved: Dictionary = SkirmishOptions.current.duplicate()
	SkirmishOptions.current = SkirmishOptions.DEFAULTS.duplicate()
	var labels: Array[Array] = SkirmishOptionsMenu.labels()
	assert_eq(labels.size(), 5)
	assert_true(str(labels[0][1]).contains("On"))
	assert_eq(labels[4][0], "color", "your color isn't an option (P4-24)")
	SkirmishOptions.cycle("superweapons")
	assert_true(str(SkirmishOptionsMenu.labels()[0][1]).contains("Off"))
	SkirmishOptions.current = saved
