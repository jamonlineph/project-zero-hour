extends TestCase
# Hero units (P4-10): one per faction, commander rank 3, one at a time; the
# EMP stops enemy vehicles, the rally heals and speeds reloads; computers
# train and use them.

const HEROES: Dictionary = {"us": "us_hero", "cn": "cn_hero", "ph": "ph_hero", "eu": "eu_hero"}

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world() -> SimWorld:
	var w := SimWorld.new(9, 300, 200)
	w.content = _content()
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	return w


func _spawn(w: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> SimEntity:
	return w.get_entity(w.spawn_unit(_content().get_unit(def_id), player, Fx.from_int(x_m), Fx.from_int(y_m)))


func _command(w: SimWorld, c: SimCommand, player: int = 1) -> void:
	c.player_id = player
	_seq += 1
	c.seq = _seq
	c.tick = w.tick
	w.queue_command(c)


func _run(w: SimWorld, seconds: int) -> void:
	for i: int in seconds * SimWorld.TICK_RATE:
		w.step()


func test_every_faction_has_one_hero_at_rank_three() -> void:
	for faction: String in HEROES:
		var def: UnitDef = _content().get_unit(HEROES[faction])
		assert_true(def != null and def.hero, "%s has no hero" % faction)
		assert_eq(def.faction, faction)
		assert_eq(def.requires_rank, 3)
		assert_eq(def.abilities.size(), 2)
		var made_by: int = 0
		for id: String in _content().buildings:
			if (_content().buildings[id] as BuildingDef).produces.has(def.id):
				made_by += 1
		assert_eq(made_by, 1, "%s isn't trained at exactly one building" % def.id)


func test_one_hero_at_a_time_and_only_from_rank_three() -> void:
	var w := _world()
	var barracks: int = w.spawn_building(_content().get_building("us_barracks"), 1, 10, 10, true)
	var p: SimPlayer = w.get_player(1)
	p.credits = 10000
	_command(w, SimCommand.make_produce(barracks, "us_hero"))
	w.step()
	assert_eq(w.get_entity(barracks).building.queue.size(), 0, "a hero was queued below rank 3")
	p.rank = 3
	_command(w, SimCommand.make_produce(barracks, "us_hero"))
	_command(w, SimCommand.make_produce(barracks, "us_hero"))
	w.step()
	assert_eq(w.get_entity(barracks).building.queue.size(), 1, "two heroes were queued")
	assert_eq(p.credits, 10000 - 1500)
	_run(w, 65)   # 30 s to train, doubled on low power (no power plant here)
	var hero: SimEntity = null
	for id: int in w.entity_ids:
		if w.entities[id].def_id == "us_hero":
			hero = w.entities[id]
	assert_true(hero != null, "the hero wasn't trained")
	if hero == null:
		return
	assert_eq(HeroAbilities.blocker(w, 1, _content().get_unit("us_hero")), "only one at a time")
	w.apply_damage(hero, 1000000, "high_explosive", 0)
	w.step()
	assert_eq(HeroAbilities.blocker(w, 1, _content().get_unit("us_hero")), "", "a fallen hero can't be trained again")


func test_an_emp_stops_vehicles_not_infantry() -> void:
	var w := _world()
	var hero: SimEntity = _spawn(w, "us_hero", 1, 100, 100)
	var tank: SimEntity = _spawn(w, "cn_mbt", 2, 125, 100)
	var squad: SimEntity = _spawn(w, "cn_infantry_squad", 2, 127, 106)
	_spawn(w, "us_engineer", 1, 115, 104)   # eyes on the point
	w.step()
	_command(w, SimCommand.make_use_ability([hero.id], "emp_charge", tank.x, tank.y))
	w.step()
	assert_true(tank.stunned_until > w.tick, "the tank wasn't hit by the EMP")
	assert_eq(squad.stunned_until, 0, "infantry was stunned")
	var hash_stunned: int = w.state_hash()
	assert_true(hash_stunned != 0)
	_command(w, SimCommand.make_move([tank.id], Fx.from_int(200), Fx.from_int(100)), 2)
	var start_x: int = tank.x
	var fired: int = 0
	for i: int in 10 * SimWorld.TICK_RATE:
		w.step()
		for ev: Dictionary in w.events:
			if ev["type"] == "fired" and int(ev["attacker"]) == tank.id:
				fired += 1
	assert_eq(tank.x, start_x, "an EMP'd tank moved")
	assert_eq(fired, 0, "an EMP'd tank fired")
	_run(w, 5)
	assert_true(tank.dead or tank.x > start_x, "the tank never recovered")


func test_a_rally_heals_and_speeds_reloads() -> void:
	# The rally is the Philippine hero's Bayanihan Rally since P3-26d1: 25 m, 30% health, 20% faster reloads for 15 s.
	var w := _world()
	var hero: SimEntity = _spawn(w, "ph_hero", 1, 100, 100)
	var tank: SimEntity = _spawn(w, "ph_mbt", 1, 110, 100)
	var far_tank: SimEntity = _spawn(w, "ph_mbt", 1, 140, 100)
	tank.hp = tank.max_hp / 2
	far_tank.hp = far_tank.max_hp / 2
	var w0: SimWeapon = tank.weapons[0]
	var normal: int = InteropSystem.reload_ticks(w, tank, w0)
	var used_at: int = w.tick
	_command(w, SimCommand.make_use_ability([hero.id], "bayanihan_rally", hero.x, hero.y))
	w.step()
	assert_eq(tank.hp, tank.max_hp / 2 + tank.max_hp * 30 / 100, "the rally didn't heal 30%")
	assert_eq(far_tank.hp, far_tank.max_hp / 2, "the rally reached 40 m away")
	assert_true(InteropSystem.reload_ticks(w, tank, w0) < normal, "the rally didn't speed reloads")
	_run(w, 16)
	assert_eq(InteropSystem.reload_ticks(w, tank, w0), normal, "the rally never wore off")
	var a: AbilityDef = AbilitySystem.find(w, hero, "bayanihan_rally")
	var ready: int = int(hero.ability_ready.get("bayanihan_rally", 0))
	assert_true(ready > w.tick, "the rally was ready again at once")
	assert_true(ready <= used_at + 1 + a.cooldown_ticks, "the rally's cooldown is too long")


func test_a_computer_trains_its_hero_once_it_can() -> void:
	var w := _world()
	var barracks: int = w.spawn_building(_content().get_building("cn_barracks"), 2, 10, 10, true)
	w.get_player(2).credits = 5000
	var ai: AiPlayer = AiPlayer.from_preset(_content(), "cn_default", 2)
	var cmds: Array[SimCommand] = []
	assert_eq(AiProduction._hero(w, ai, [w.get_entity(barracks)], 5000, cmds), 0, "trained below rank 3")
	assert_true(cmds.is_empty())
	w.get_player(2).rank = 3
	var spent: int = AiProduction._hero(w, ai, [w.get_entity(barracks)], 5000, cmds)
	assert_eq(spent, 1400)
	assert_eq(cmds.size(), 1)
	assert_eq(cmds[0].def_id, "cn_hero")
	# Short of the price, it saves for the hero instead of spending on others.
	var saving: Array[SimCommand] = []
	var w2 := _world()
	var b2: int = w2.spawn_building(_content().get_building("cn_barracks"), 2, 10, 10, true)
	w2.get_player(2).rank = 3
	assert_eq(AiProduction._hero(w2, ai, [w2.get_entity(b2)], 900, saving), 900)
	assert_true(saving.is_empty())
	assert_eq(AiProduction._hero(w2, ai, [w2.get_entity(b2)], 500, saving), 0, "a poor computer stopped its army to save")


func test_a_computer_rallies_in_a_fight() -> void:
	var w := _world()
	var hero: SimEntity = _spawn(w, "ph_hero", 2, 100, 100)
	_spawn(w, "ph_rifle_squad", 2, 106, 100)
	_spawn(w, "ph_rifle_squad", 2, 100, 106)
	var a: AbilityDef = AbilitySystem.find(w, hero, "bayanihan_rally")
	w.step()
	assert_false(AiTactics._rally_worth(w, hero, a), "rallied with no enemy near")
	_spawn(w, "us_rifle_squad", 1, 125, 100)
	_run(w, 1)
	assert_true(AiTactics._rally_worth(w, hero, a), "no rally with an enemy 25 m away")


func test_a_stunned_unit_shows_it() -> void:
	var v := UnitView.new()
	v.show_stunned(true)
	var label: Label3D = v.find_child("Stunned", false, false)
	assert_true(label != null and label.visible, "no EMP marker over a stunned unit")
	v.show_stunned(false)
	assert_false(label.visible)
	v.free()
