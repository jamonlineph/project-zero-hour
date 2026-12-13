extends TestCase
# The Philippines (P3-26c, docs/design/factions.md "defenders of the
# islands"): a light tank instead of a main battle tank, coastal missile
# launchers, an anti-drone gun truck and gun turret instead of lasers, the
# close-support turboprop, and the Haribon's Coastal Strike.

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world() -> SimWorld:
	var w := SimWorld.new(31, 300, 200)
	w.content = _content()
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	w.victory_rule = "none"
	return w


func _spawn(w: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> SimEntity:
	return w.get_entity(w.spawn_unit(_content().get_unit(def_id), player, Fx.from_int(x_m), Fx.from_int(y_m)))


func _command(w: SimWorld, c: SimCommand, player: int = 1) -> void:
	c.player_id = player
	_seq += 1
	c.seq = _seq
	c.tick = w.tick
	w.queue_command(c)


func test_the_light_tank_is_cheaper_lighter_and_faster_than_every_main_tank() -> void:
	var light: UnitDef = _content().get_unit("ph_mbt")
	assert_eq(light.name, "Light Tank")
	for id: String in ["us_mbt", "cn_mbt", "eu_mbt"]:
		var mbt: UnitDef = _content().get_unit(id)
		assert_true(light.cost < mbt.cost, "not cheaper than %s" % id)
		assert_true(light.max_hp < mbt.max_hp, "not lighter than %s" % id)
		assert_true(light.speed > mbt.speed, "not faster than %s" % id)


func test_coastal_missiles_outrange_every_gun_and_rocket_but_need_a_spotter() -> void:
	var launcher: UnitDef = _content().get_unit("ph_rocket_artillery")
	assert_eq(launcher.name, "Coastal Missile Launcher")
	var missile: WeaponDef = launcher.weapons[0]
	assert_true(missile.needs_spotter, "coastal missiles fire without a spotter")
	for id: String in ["us_rocket_artillery", "cn_rocket_artillery", "us_howitzer", "cn_howitzer", "eu_howitzer", "ph_howitzer"]:
		var u: UnitDef = _content().get_unit(id)
		if u == null:
			continue
		for wd: WeaponDef in u.weapons:
			assert_true(missile.max_range > wd.max_range, "%s reaches as far" % id)
	# Few, heavy missiles: each hits a tank far harder than a squad.
	var tank_hit: int = _content().damage_matrix.apply(missile.damage, missile.damage_type, "heavy_armor")
	var squad_hit: int = _content().damage_matrix.apply(missile.damage, missile.damage_type, "infantry")
	assert_true(tank_hit > 2 * squad_hit, "coastal missiles don't favor vehicles (%d vs %d)" % [tank_hit, squad_hit])


func test_no_lasers_left_in_the_philippine_roster() -> void:
	for id: String in _content().units:
		var u: UnitDef = _content().units[id]
		if u.faction == "ph":
			for wd: WeaponDef in u.weapons:
				assert_false(wd.id.contains("laser"), "%s still has %s" % [id, wd.id])
	for id: String in _content().buildings:
		var b: BuildingDef = _content().buildings[id]
		if b.faction == "ph":
			for wd: WeaponDef in b.weapons:
				assert_false(wd.id.contains("laser"), "%s still has %s" % [id, wd.id])
	assert_eq(_content().get_unit("ph_laser_cuas").name, "Anti-Drone Gun Truck")
	assert_eq(_content().get_building("ph_point_defense").name, "Gun Turret")


func test_the_turboprop_is_built_at_the_airbase_and_rearms_there() -> void:
	var t: UnitDef = _content().get_unit("ph_turboprop")
	assert_true(_content().get_building("ph_airbase").produces.has("ph_turboprop"))
	assert_true(t.flying and t.jet, "the turboprop isn't a fixed-wing aircraft")
	var jet: UnitDef = _content().get_unit("ph_fighter")
	assert_true(t.cost < jet.cost and t.speed < jet.speed, "the turboprop should be cheaper and slower than the jet")
	assert_true(t.rearm_ticks > 0, "the turboprop never rearms")
	for wd: WeaponDef in t.weapons:
		assert_true(wd.stock > 0, "%s never runs dry, so the turboprop never goes home to rearm" % wd.id)


func test_the_haribon_calls_three_coastal_missiles() -> void:
	var w := _world()
	var hero: SimEntity = _spawn(w, "ph_hero", 1, 100, 100)
	var tank: SimEntity = _spawn(w, "cn_mbt", 2, 190, 100)
	_spawn(w, "ph_sf_team", 1, 170, 104)   # eyes on the point
	w.step()
	_command(w, SimCommand.make_use_ability([hero.id], "haribon_coastal_strike", tank.x, tank.y))
	w.step()
	var missiles: int = 0
	for id: int in w.entity_ids:
		var e: SimEntity = w.entities[id]
		if e.strike != null and e.def_id == "coastal_missile" and e.player_id == 1:
			missiles += 1
	assert_eq(missiles, 3)
	assert_true(int(hero.ability_ready.get("haribon_coastal_strike", 0)) > w.tick, "the strike didn't start its cooldown")


func test_the_turboprop_strafes_a_tank_then_rearms_at_its_airbase() -> void:
	var w := _world()
	for pid: int in [1, 2]:
		w.player_team[pid] = pid
		w.get_player(pid).team = pid
	w.spawn_building(_content().get_building("ph_power_plant"), 1, 6, 4, true)
	var base: SimEntity = w.get_entity(w.spawn_building(_content().get_building("ph_airbase"), 1, 6, 20, true))
	var plane: SimEntity = w.get_entity(ProductionSystem.spawn_from(w, base, _content().get_unit("ph_turboprop")))
	var tank: SimEntity = _spawn(w, "cn_mbt", 2, 200, 160)
	tank.weapons.clear()
	tank.max_hp = 1000000
	tank.hp = tank.max_hp
	for i: int in 2:
		w.step()
	_command(w, SimCommand.make_attack_move([plane.id] as Array[int], tank.x, tank.y))
	var hit: bool = false
	var emptied: bool = false
	for i: int in 60 * SimWorld.TICK_RATE:
		w.step()
		hit = hit or tank.hp < tank.max_hp
		emptied = emptied or AirSystem.out_of_ammo(plane)
	assert_true(hit, "the turboprop never hit the tank")
	assert_true(emptied, "the turboprop never used up its ammunition")
	assert_true(plane.aircraft.docked, "it didn't come home")
	for i: int in 30 * SimWorld.TICK_RATE:
		w.step()
	assert_false(AirSystem.out_of_ammo(plane), "it didn't rearm")
