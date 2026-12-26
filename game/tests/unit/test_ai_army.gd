extends TestCase
# The AI's transports, aircraft, superweapons and mines (AiArmy): squads
# board a transport nearby (a helicopter too, which sets them down at the
# target once the army is close), aircraft rearm before flying out again, a
# superweapon goes to the most valuable cluster (P3-13c), and China
# lays minefields ahead of its base once its build order is done (P3-10b).

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
		# No faction lays mines since P3-26d1; the mine code keeps its tests with the
		# retired minefield (a fixture) and a test-only preset that lays three.
		BuildingLoader.load_building(_db, "res://tests/fixtures/cn_minefield.json")
		assert_true(_db.errors.is_empty(), ", ".join(_db.errors))
		var preset: Dictionary = (_db.ai_presets["cn_default"] as Dictionary).duplicate(true)
		preset["mines"] = {"def": "cn_minefield", "count": 3}
		_db.ai_presets["test_cn_mines"] = preset
	return _db


func _world() -> SimWorld:
	var w := SimWorld.new(31, 240, 240)
	w.content = _content()
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	for pid: int in [1, 2]:
		w.player_team[pid] = pid
		var p: SimPlayer = w.get_player(pid)
		p.team = pid
		p.faction = "us" if pid == 1 else "cn"
		p.credits = 20000
	return w


func _unit(w: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> SimEntity:
	return w.get_entity(w.spawn_unit(_content().get_unit(def_id), player, Fx.from_int(x_m), Fx.from_int(y_m)))


func _building(w: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> SimEntity:
	var def: BuildingDef = _content().get_building(def_id)
	var o: Vector2i = w.footprint_origin(def, Fx.from_int(x_m), Fx.from_int(y_m))
	return w.get_entity(w.spawn_building(def, player, o.x, o.y, true))


func _apply(w: SimWorld, cmds: Array[SimCommand]) -> void:
	for c: SimCommand in cmds:
		c.player_id = 1
		_seq += 1
		c.seq = _seq
		c.tick = w.tick
		w.queue_command(c)


func test_squads_nearby_board_a_transport_with_room() -> void:
	var w := _world()
	var ifv := _unit(w, "us_ifv", 1, 60, 60)
	var near_a := _unit(w, "us_rifle_squad", 1, 66, 60)
	var near_b := _unit(w, "us_at_team", 1, 60, 68)
	var near_c := _unit(w, "us_rifle_squad", 1, 54, 60)   # no room left for a third
	var far := _unit(w, "us_rifle_squad", 1, 140, 60)
	var army: Array[SimEntity] = [ifv, near_a, near_b, near_c, far]
	var cmds: Array[SimCommand] = []
	var boarding: Dictionary = AiArmy.mount_up(army, {}, cmds)
	assert_eq(boarding.size(), 2, "the transport holds two squads")
	assert_true(boarding.has(near_a.id) and boarding.has(near_b.id))
	assert_false(boarding.has(far.id), "a squad far away walked to the transport")
	_apply(w, cmds)
	for i: int in 10 * SimWorld.TICK_RATE:
		w.step()
	assert_eq(near_a.inside_id, ifv.id, "the squad didn't board")
	assert_eq(near_b.inside_id, ifv.id)
	assert_eq(near_c.inside_id, 0)
	cmds.clear()
	assert_true(AiArmy.mount_up(army, {}, cmds).is_empty(), "a full transport took more squads")


func test_squads_with_other_orders_stay_out() -> void:
	var w := _world()
	var ifv := _unit(w, "us_ifv", 1, 60, 60)
	var squad := _unit(w, "us_rifle_squad", 1, 66, 60)
	var army: Array[SimEntity] = [ifv, squad]
	var cmds: Array[SimCommand] = []
	assert_true(AiArmy.mount_up(army, {squad.id: true}, cmds).is_empty(), "a squad given another order boarded")
	cmds.append(SimCommand.make_move([squad.id], Fx.from_int(10), Fx.from_int(10)))
	assert_true(AiArmy.commanded(cmds).has(squad.id))


func test_aircraft_rearm_before_flying_out_again() -> void:
	var w := _world()
	var jet := _unit(w, "us_stealth_fighter", 1, 60, 60)
	assert_true(AiArmy.ready_to_fly(jet), "a loaded jet in the air was held back")
	jet.aircraft.docked = true
	var ammo: SimWeapon = null
	for wpn: SimWeapon in jet.weapons:
		if wpn.stock_max > 0 and wpn.restock_ticks == 0:
			ammo = wpn
	assert_true(ammo != null, "the fighter has no ammo weapon to test with")
	ammo.stock = 0
	assert_false(AiArmy.ready_to_fly(jet), "an empty parked jet was sent out")
	ammo.stock = ammo.stock_max
	assert_true(AiArmy.ready_to_fly(jet))
	jet.hp = jet.max_hp / 2
	assert_false(AiArmy.ready_to_fly(jet), "a badly damaged jet was sent out before repairs")
	jet.hp = jet.max_hp
	jet.aircraft.docked = false
	jet.aircraft.returning = true
	assert_false(AiArmy.ready_to_fly(jet), "a jet flying home empty was given new orders")
	assert_true(AiArmy.ready_to_fly(_unit(w, "us_mbt", 1, 20, 20)), "ground units are always ready")


func test_a_superweapon_aims_at_the_richest_cluster() -> void:
	var w := _world()
	var lone := _building(w, "cn_barracks", 2, 40, 180)
	_building(w, "cn_barracks", 2, 170, 60)
	var factory := _building(w, "cn_vehicle_plant", 2, 186, 60)
	_building(w, "cn_power_plant", 2, 178, 76)
	var radius: int = 20 * Fx.ONE
	var pick: SimEntity = AiArmy.strike_point(w, 1, radius)
	assert_true(pick != null and pick.id != lone.id, "the strike went to a lone building")
	assert_true(Fx.length(pick.x - factory.x, pick.y - factory.y) <= radius, "the strike missed the cluster")
	# Our own tanks fighting in the cluster: hit the lone building instead.
	for i: int in 6:
		_unit(w, "us_mbt", 1, 172 + i * 3, 66)
	w.rebuild_index()   # as after a tick: the AI thinks between ticks
	assert_eq(AiArmy.strike_point(w, 1, radius).id, lone.id, "the strike would hit our own army")
	assert_true(AiArmy.strike_point(_world(), 1, radius) == null, "a strike target with no enemy buildings")


func test_the_strike_radius_comes_from_the_charged_superweapon() -> void:
	var w := _world()
	var site := _building(w, "us_hypersonic_battery", 1, 60, 60)
	assert_eq(AiArmy.strike_radius(w, [site]), 0, "an uncharged superweapon has a blast")
	site.ability_ready["us_hypersonic_strike"] = 0
	var strike: StrikeDef = _content().get_strike("hypersonic_missile")
	assert_eq(AiArmy.strike_radius(w, [site]), strike.splash_radius + strike.spread)


func test_minefields_go_ahead_of_the_base_until_the_preset_count() -> void:
	var w := _world()
	var hq := _building(w, "cn_command_hq", 2, 40, 120)
	var def: BuildingDef = _content().get_building("cn_minefield")
	var spots: Array[Vector2i] = []
	for n: int in 3:
		var p: Vector2i = AiArmy.mine_spot(w, def, hq, n)
		assert_true(p.x > hq.x, "minefield %d isn't toward the middle of the map" % n)
		var d: int = Fx.length(p.x - hq.x, p.y - hq.y) / Fx.ONE
		assert_true(d >= 30 and d <= 60, "minefield %d is %d m from the HQ" % [n, d])
		assert_false(spots.has(p), "two minefields on one spot")
		spots.append(p)
	var buildings: Array[SimEntity] = [hq]
	assert_eq(AiArmy.mine_to_lay("cn_minefield", 2, buildings), "cn_minefield")
	for i: int in 2:
		buildings.append(_building(w, "cn_minefield", 2, spots[i].x / Fx.ONE, spots[i].y / Fx.ONE))
	assert_eq(AiArmy.mine_to_lay("cn_minefield", 2, buildings), "", "laid more than the preset's count")
	assert_eq(AiArmy.mine_to_lay("", 3, [hq] as Array[SimEntity]), "", "a preset without mines laid one")


func test_an_ai_with_mines_lays_them_once_its_base_is_up() -> void:
	var w := _world()
	w.get_player(2).credits = 5000
	var hq := _building(w, "cn_command_hq", 2, 40, 120)
	_building(w, "cn_barracks", 2, 40, 96)
	w.get_entity(w.spawn_unit(_content().get_unit("cn_engineer"), 2, Fx.from_int(52), Fx.from_int(120)))
	var ai: AiPlayer = AiPlayer.from_preset(_content(), "test_cn_mines", 2)
	assert_eq(ai.mine_def, "cn_minefield")
	ai.build_order = PackedStringArray()   # the base is "done"
	ai.superweapon = ""
	var built: Array = ai.think(w).filter(func(c: SimCommand) -> bool: return c.type == SimCommand.Type.BUILD)
	assert_eq(built.size(), 1, "the AI didn't lay a minefield")
	assert_eq((built[0] as SimCommand).def_id, "cn_minefield")
	assert_true((built[0] as SimCommand).target_x > hq.x)
	var rusher: AiPlayer = AiPlayer.from_preset(_content(), "test_cn_mines", 2, "normal", "rusher")
	assert_eq(rusher.mine_count, 0, "a rusher spends on mines")


var _far_home := Vector2i(Fx.from_int(5), Fx.from_int(230))


## A transport helicopter of player 1 at (x, y) carrying `squads` rifle squads.
func _loaded_heli(w: SimWorld, x_m: int, y_m: int, squads: int) -> SimEntity:
	var heli := _unit(w, "eu_transport_heli", 1, x_m, y_m)
	var ids: Array[int] = []
	for i: int in squads:
		ids.append(_unit(w, "us_rifle_squad", 1, x_m + 2 + i, y_m).id)
	if not ids.is_empty():
		_apply(w, [SimCommand.make_garrison(ids, heli.id)] as Array[SimCommand])
		for i: int in 3 * SimWorld.TICK_RATE:
			w.step()
	assert_eq(heli.garrison.occupants.size(), squads, "the squads didn't board")
	heli.mover.stop()
	return heli


func test_squads_board_a_transport_helicopter_too() -> void:
	var w := _world()
	var heli := _unit(w, "eu_transport_heli", 1, 60, 60)
	var squad := _unit(w, "us_rifle_squad", 1, 70, 60)
	var cmds: Array[SimCommand] = []
	var boarding: Dictionary = AiArmy.mount_up([heli, squad] as Array[SimEntity], {}, cmds)
	assert_true(boarding.has(squad.id), "a squad next to a transport helicopter didn't board it")


func test_transport_helicopters_leave_the_escort_while_attacking() -> void:
	var w := _world()
	var heli := _unit(w, "eu_transport_heli", 1, 60, 60)
	var medic := _unit(w, "eu_medics", 1, 62, 60)
	var support: Array[SimEntity] = [medic, heli]
	var lifts: Array[SimEntity] = AiArmy.take_lifts(support)
	assert_eq(lifts, [heli] as Array[SimEntity])
	assert_eq(support, [medic] as Array[SimEntity])


func test_a_loaded_helicopter_waits_over_the_army_then_drops_at_the_target() -> void:
	var w := _world()
	var heli := _loaded_heli(w, 40, 40, 2)
	var target := _building(w, "cn_barracks", 2, 200, 40)
	var tank := _unit(w, "us_mbt", 1, 60, 40)
	var fighters: Array[SimEntity] = [tank]
	var cmds: Array[SimCommand] = []
	AiArmy.airlift([heli] as Array[SimEntity], target, fighters, fighters, _far_home, cmds)
	assert_eq(cmds.size(), 1)
	assert_eq(cmds[0].type, SimCommand.Type.MOVE)
	assert_eq(Vector2i(cmds[0].target_x, cmds[0].target_y), Vector2i(tank.x, tank.y), "it should stay over the army")
	# The army's lead is near the target: in it goes.
	tank.x = target.x - Fx.from_int(AiArmy.LIFT_GO_M - 10)
	cmds.clear()
	AiArmy.airlift([heli] as Array[SimEntity], target, fighters, fighters, _far_home, cmds)
	assert_eq(cmds.size(), 1)
	assert_eq(Vector2i(cmds[0].target_x, cmds[0].target_y), Vector2i(target.x, target.y), "it should fly to the target")
	# Close enough: the squads get out.
	heli.x = target.x - Fx.from_int(AiArmy.DROP_M - 5)
	heli.y = target.y
	cmds.clear()
	AiArmy.airlift([heli] as Array[SimEntity], target, fighters, fighters, _far_home, cmds)
	assert_eq(cmds.size(), 1)
	assert_eq(cmds[0].type, SimCommand.Type.UNLOAD, "it didn't set its squads down at the target")
	_apply(w, cmds)
	w.step()
	w.step()
	assert_true(heli.garrison.occupants.is_empty(), "the squads are still on board")


func test_an_empty_helicopter_flies_home_during_an_attack() -> void:
	var w := _world()
	var heli := _loaded_heli(w, 150, 150, 0)
	var hq := _building(w, "us_command_hq", 1, 30, 30)
	var target := _building(w, "cn_barracks", 2, 200, 200)
	var cmds: Array[SimCommand] = []
	AiArmy.airlift([heli] as Array[SimEntity], target, [] as Array[SimEntity], [] as Array[SimEntity], Vector2i(hq.x, hq.y), cmds)
	assert_eq(cmds.size(), 1)
	assert_eq(Vector2i(cmds[0].target_x, cmds[0].target_y), Vector2i(hq.x, hq.y), "an empty helicopter should head home")
	_apply(w, cmds)
	w.step()
	cmds.clear()
	AiArmy.airlift([heli] as Array[SimEntity], target, [] as Array[SimEntity], [] as Array[SimEntity], Vector2i(hq.x, hq.y), cmds)
	assert_true(cmds.is_empty(), "it was sent home again while already on its way")


func test_an_idle_builder_repairs_the_collapsed_bridge_nearest_home() -> void:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "us", 10000, false, "normal", "cn")
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 5)
	var bridges: Array[SimEntity] = []
	for id: int in w.entity_ids:
		if w.entities[id].building != null and w.entities[id].building.bridge:
			bridges.append(w.entities[id])
	assert_eq(bridges.size(), 2)
	var hq: SimEntity = null
	for id: int in w.entity_ids:
		if w.entities[id].player_id == 1 and w.entities[id].def_id == "us_command_hq":
			hq = w.entities[id]
	var builder := w.get_entity(w.spawn_unit(_content().get_unit("us_engineer"), 1, hq.x, hq.y + Fx.from_int(12)))
	var cmds: Array[SimCommand] = []
	assert_false(AiArmy.repair_bridge(w, builder, hq, cmds), "nothing to repair while both bridges stand")
	for b: SimEntity in bridges:
		w.apply_damage(b, 1000000, "anti_tank", 0)
		assert_true(b.building.collapsed)
	assert_true(AiArmy.repair_bridge(w, builder, hq, cmds))
	assert_eq(cmds[0].type, SimCommand.Type.REPAIR)
	var near: SimEntity = bridges[0] if Fx.length_sq(bridges[0].x - hq.x, bridges[0].y - hq.y) \
			<= Fx.length_sq(bridges[1].x - hq.x, bridges[1].y - hq.y) else bridges[1]
	assert_eq(cmds[0].target_entity, near.id, "it should repair the bridge nearest its HQ")


func test_a_helicopter_at_home_picks_up_new_squads_and_waits_for_them() -> void:
	var w := _world()
	var heli := _loaded_heli(w, 100, 100, 0)
	var fresh := _unit(w, "us_rifle_squad", 1, 110, 100)
	var target := _building(w, "cn_barracks", 2, 200, 200)
	var army: Array[SimEntity] = [heli, fresh]
	var cmds: Array[SimCommand] = []
	var boarding: Dictionary = AiArmy.airlift([heli] as Array[SimEntity], target, army, [fresh] as Array[SimEntity],
		Vector2i(heli.x, heli.y), cmds)
	assert_true(boarding.has(fresh.id), "a new squad at the rally point didn't board")
	assert_eq(cmds.size(), 1, "it should only call the squad in, not fly off")
	_apply(w, cmds)
	for i: int in 3 * SimWorld.TICK_RATE:
		w.step()
	assert_eq(heli.garrison.occupants.size(), 1)
	# Aboard, and nobody else nearby: off it goes with the army.
	cmds.clear()
	AiArmy.airlift([heli] as Array[SimEntity], target, army, [] as Array[SimEntity], Vector2i(heli.x, heli.y), cmds)
	assert_eq(cmds.size(), 1)
	assert_eq(Vector2i(cmds[0].target_x, cmds[0].target_y), Vector2i(target.x, target.y))
