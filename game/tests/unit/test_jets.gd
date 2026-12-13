extends TestCase
# Jets (P3-04b): fighters for America, the Philippines and the EU, China's
# strike jet from its hardened airstrip. Jets can't loiter: when their order
# is done they fly home, even with ammo left; parked, they hold their fire.

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world() -> SimWorld:
	var w := SimWorld.new(97, 240, 240)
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


func _cmd(w: SimWorld, c: SimCommand, player: int = 1) -> void:
	c.player_id = player
	_seq += 1
	c.seq = _seq
	c.tick = w.tick
	w.queue_command(c)


func _run(w: SimWorld, ticks: int) -> void:
	for i: int in ticks:
		w.step()


## A jet built at a fresh airfield, so it knows its home. Player 1 flies
## America's stealth fighter, player 2 China's strike jet.
func _jet(w: SimWorld, player: int) -> Array[SimEntity]:
	var plant: String = "us_microreactor" if player == 1 else "cn_power_plant"
	var field: String = "us_airbase" if player == 1 else "cn_airstrip"
	var jet: String = "us_stealth_fighter" if player == 1 else "cn_strike_jet"
	var x: int = 6 if player == 1 else 90
	w.spawn_building(_content().get_building(plant), player, x, 4, true)
	var base: SimEntity = w.get_entity(w.spawn_building(_content().get_building(field), player, x, 20, true))
	var id: int = ProductionSystem.spawn_from(w, base, _content().get_unit(jet))
	return [w.get_entity(id), base]


func test_jets_and_airfields_are_data() -> void:
	for pair: Array in [["us_airbase", "us_stealth_fighter"], ["ph_airbase", "ph_fighter"], ["ph_airbase", "ph_turboprop"],
			["eu_airbase", "eu_fighter"], ["cn_airstrip", "cn_strike_jet"]]:
		var u: UnitDef = _content().get_unit(pair[1])
		assert_true(u != null and u.jet and u.flying and u.armor_class == "aircraft", pair[1])
		assert_true(_content().get_building(pair[0]).produces.has(pair[1]), "%s doesn't build %s" % pair)
	assert_true(AiPlayer.from_preset(_content(), "cn_default", 2).build_order.has("cn_airstrip"))


func test_a_jet_flies_home_when_its_order_is_done() -> void:
	var w := _world()
	var pair: Array[SimEntity] = _jet(w, 1)
	var jet: SimEntity = pair[0]
	var base: SimEntity = pair[1]
	_cmd(w, SimCommand.make_move([jet.id] as Array[int], Fx.from_int(150), Fx.from_int(150)))
	var far: bool = false
	for i: int in 30 * SimWorld.TICK_RATE:
		w.step()
		if Fx.length(jet.x - Fx.from_int(150), jet.y - Fx.from_int(150)) < Fx.from_int(6):
			far = true
	assert_true(far, "the jet never reached its destination")
	assert_true(jet.aircraft.docked, "the jet loitered instead of flying home")
	assert_true(Fx.length(jet.x - base.x, jet.y - base.y) < Fx.from_int(30))


func test_a_helicopter_still_hovers_where_it_was_sent() -> void:
	var w := _world()
	w.spawn_building(_content().get_building("us_microreactor"), 1, 6, 4, true)
	var base: SimEntity = w.get_entity(w.spawn_building(_content().get_building("us_airbase"), 1, 6, 20, true))
	var heli: SimEntity = w.get_entity(ProductionSystem.spawn_from(w, base, _content().get_unit("us_attack_heli")))
	_cmd(w, SimCommand.make_move([heli.id] as Array[int], Fx.from_int(150), Fx.from_int(150)))
	_run(w, 30 * SimWorld.TICK_RATE)
	assert_true(Fx.length(heli.x - Fx.from_int(150), heli.y - Fx.from_int(150)) < Fx.from_int(8), "a helicopter flew home")


func test_a_strike_jet_attacks_then_rearms_at_its_airstrip() -> void:
	var w := _world()
	var pair: Array[SimEntity] = _jet(w, 2)
	var jet: SimEntity = pair[0]
	var tank: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(200), Fx.from_int(160)))
	tank.weapons.clear()
	tank.max_hp = 1000000
	tank.hp = tank.max_hp
	_run(w, 2)
	_cmd(w, SimCommand.make_attack_move([jet.id] as Array[int], Fx.from_int(200), Fx.from_int(160)), 2)
	var hit: bool = false
	var emptied: bool = false
	for i: int in 60 * SimWorld.TICK_RATE:
		w.step()
		hit = hit or tank.hp < tank.max_hp
		emptied = emptied or AirSystem.out_of_ammo(jet)
	assert_true(hit, "the strike jet never hit the tank")
	assert_true(emptied, "the strike jet never used up its rockets")
	assert_true(jet.aircraft.docked, "it didn't come home")
	_run(w, 30 * SimWorld.TICK_RATE)
	assert_false(AirSystem.out_of_ammo(jet), "it didn't rearm")


func test_parked_jets_hold_their_fire() -> void:
	var w := _world()
	var jet: SimEntity = _jet(w, 1)[0]
	_run(w, 2 * SimWorld.TICK_RATE)
	assert_true(jet.aircraft.docked)
	var enemy: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("cn_ifv"), 2, jet.x + Fx.from_int(20), jet.y))
	enemy.weapons.clear()
	_run(w, 3 * SimWorld.TICK_RATE)
	assert_eq(enemy.hp, enemy.max_hp, "a parked jet fired")


func test_fighters_shoot_down_helicopters() -> void:
	var w := _world()
	var jet: SimEntity = _jet(w, 1)[0]
	# Close enough for the fighter to see it from the airbase.
	var heli: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_attack_heli"), 2, Fx.from_int(70), Fx.from_int(50)))
	heli.weapons.clear()
	_run(w, 2)
	_cmd(w, SimCommand.make_attack([jet.id] as Array[int], heli.id))
	_run(w, 30 * SimWorld.TICK_RATE)
	assert_true(heli.dead or heli.hp < heli.max_hp, "the fighter didn't hit the helicopter")


## A tough target that can't shoot back.
func _dummy(w: SimWorld, unit: String, player: int, x: int, y: int) -> SimEntity:
	var t: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit(unit), player, Fx.from_int(x), Fx.from_int(y)))
	t.weapons.clear()
	t.max_hp = 1000000
	t.hp = t.max_hp
	return t


func test_jets_strafe_instead_of_hovering() -> void:
	var w := _world()
	var jet: SimEntity = _jet(w, 2)[0]
	var tank: SimEntity = _dummy(w, "us_mbt", 1, jet.x / Fx.ONE + 30, jet.y / Fx.ONE + 40)
	_run(w, 2)
	_cmd(w, SimCommand.make_attack([jet.id] as Array[int], tank.id), 2)
	var passes: int = 0
	var was_close: bool = false
	var still: int = 0
	var longest_still: int = 0
	var far: int = 0
	for i: int in 40 * SimWorld.TICK_RATE:
		w.step()
		var d: int = Fx.length(jet.x - tank.x, jet.y - tank.y)
		if passes > 0:
			far = maxi(far, d)
		if d < Fx.from_int(8) and not was_close:
			was_close = true
			passes += 1
		elif d > Fx.from_int(20):
			was_close = false
		still = still + 1 if jet.x == jet.prev_x and jet.y == jet.prev_y else 0
		longest_still = maxi(longest_still, still)
		if AirSystem.out_of_ammo(jet):
			break
	assert_true(tank.hp < tank.max_hp, "the jet never hit the tank")
	assert_true(passes >= 2, "the jet flew %d passes over the tank, expected at least 2" % passes)
	assert_true(far >= Fx.from_int(25), "the jet didn't fly on past the tank")
	assert_true(longest_still < SimWorld.TICK_RATE, "the jet hovered for %d ticks" % longest_still)


func test_a_helicopter_still_hovers_to_fire() -> void:
	var w := _world()
	w.spawn_building(_content().get_building("us_microreactor"), 1, 6, 4, true)
	var base: SimEntity = w.get_entity(w.spawn_building(_content().get_building("us_airbase"), 1, 6, 20, true))
	var heli: SimEntity = w.get_entity(ProductionSystem.spawn_from(w, base, _content().get_unit("us_attack_heli")))
	var ifv: SimEntity = _dummy(w, "cn_ifv", 2, 60, 60)
	_run(w, 2)
	_cmd(w, SimCommand.make_attack([heli.id] as Array[int], ifv.id))
	_run(w, 15 * SimWorld.TICK_RATE)
	assert_true(ifv.hp < ifv.max_hp, "the helicopter never hit")
	assert_eq(heli.x, heli.prev_x, "a helicopter strafed")
	assert_false(heli.aircraft.strafing)


func test_a_strafing_jet_flies_on_with_its_attack_move() -> void:
	var w := _world()
	var jet: SimEntity = _jet(w, 2)[0]
	# On the jet's way, but out of its sight at the start.
	var ifv: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_ifv"), 1, jet.x + Fx.from_int(20), jet.y + Fx.from_int(80)))
	ifv.weapons.clear()
	_run(w, 2)
	var to_x: int = jet.x + Fx.from_int(40)
	var to_y: int = jet.y + Fx.from_int(160)
	_cmd(w, SimCommand.make_attack_move([jet.id] as Array[int], to_x, to_y), 2)
	var strafed: bool = false
	var arrived: bool = false
	for i: int in 60 * SimWorld.TICK_RATE:
		w.step()
		strafed = strafed or jet.aircraft.strafing
		if Fx.length(jet.x - to_x, jet.y - to_y) < Fx.from_int(6):
			arrived = true
			break
	assert_true(strafed, "the jet never strafed the IFV on its way")
	assert_true(ifv.dead, "the IFV survived the strafing")
	assert_true(arrived, "the jet didn't fly on to its attack-move destination")
	assert_false(jet.aircraft.strafing, "still strafing after the run")


func test_an_idle_jet_strafes_what_it_finds() -> void:
	var w := _world()
	var pair: Array[SimEntity] = _jet(w, 1)
	var jet: SimEntity = pair[0]
	_cmd(w, SimCommand.make_move([jet.id] as Array[int], Fx.from_int(120), Fx.from_int(120)))
	_run(w, 2)
	var heli: SimEntity = _dummy(w, "us_attack_heli", 2, 140, 140)
	var strafed: bool = false
	for i: int in 25 * SimWorld.TICK_RATE:
		w.step()
		strafed = strafed or jet.aircraft.strafing
	assert_true(heli.hp < heli.max_hp, "the idle jet didn't shoot")
	assert_true(strafed, "the idle jet hovered to shoot")


func test_jets_need_a_pass_distance() -> void:
	for id: String in ["us_stealth_fighter", "ph_fighter", "ph_turboprop", "eu_fighter", "cn_strike_jet"]:
		var u: UnitDef = _content().get_unit(id)
		assert_true(u.pass_distance > Fx.from_int(10), "%s passes too close" % id)
		assert_true(u.turn_rate < Fx.ANGLE_FULL, "%s turns on the spot" % id)


func _jet_hash() -> int:
	var w := _world()
	var jet: SimEntity = _jet(w, 2)[0]
	w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(200), Fx.from_int(160))
	_cmd(w, SimCommand.make_attack_move([jet.id] as Array[int], Fx.from_int(200), Fx.from_int(160)), 2)
	_run(w, 40 * SimWorld.TICK_RATE)
	return w.state_hash()


func test_jets_are_deterministic() -> void:
	assert_eq(_jet_hash(), _jet_hash())
