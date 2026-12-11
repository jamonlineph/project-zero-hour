extends TestCase
# Pace (P4-23, docs/design/combat.md "Pace targets"): a main battle tank dies
# to three or four equal tanks in about 4-6 s, measured in the sim from their
# first shot (turning, aiming and reloads included). Guards against damage or
# health changes that would make fights much faster or slower.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


## Seconds from the first shot until `shooters` units of `attacker` kill one `target`.
func _seconds_to_kill(attacker: String, target: String, shooters: int) -> float:
	var c: ContentDb = _content()
	var w := SimWorld.new(1, 200, 200)
	w.content = c
	w.damage_matrix = c.damage_matrix
	w.rules = c.rules
	w.victory_rule = "none"
	w.player_team = {1: 1, 2: 2}
	var victim: int = w.spawn_unit(c.get_unit(target), 2, Fx.from_int(100), Fx.from_int(100))
	w.get_entity(victim).weapons.clear()   # it doesn't shoot back
	var ids: Array[int] = []
	for i: int in shooters:
		ids.append(w.spawn_unit(c.get_unit(attacker), 1, Fx.from_int(70), Fx.from_int(88 + i * 8)))
	var cmd := SimCommand.make_attack(ids, victim)
	cmd.player_id = 1
	w.queue_command(cmd)
	var first_shot: int = -1
	while w.get_entity(victim) != null and w.tick < SimWorld.TICK_RATE * 60:
		w.step()
		for ev: Dictionary in w.events:
			if ev["type"] == "fired" and first_shot < 0:
				first_shot = w.tick
	assert_true(w.get_entity(victim) == null, "%s never died" % target)
	return float(w.tick - first_shot) / SimWorld.TICK_RATE


func test_tanks_die_to_three_or_four_equal_tanks_in_four_to_six_seconds() -> void:
	# The Philippines field a light tank instead (P3-26c); see the next test.
	for pair: Array in [["us_mbt", "cn_mbt"], ["cn_mbt", "us_mbt"], ["eu_mbt", "us_mbt"], ["us_mbt", "eu_mbt"]]:
		var three: float = _seconds_to_kill(pair[0], pair[1], 3)
		var four: float = _seconds_to_kill(pair[0], pair[1], 4)
		var mean: float = (three + four) * 0.5
		assert_true(mean >= 4.0 and mean <= 6.0, "%s vs %s: %.1f s with three, %.1f s with four" % [pair[0], pair[1], three, four])
		assert_true(four < three, "a fourth tank doesn't speed up the kill")


## The Philippines' light tank (P3-26c, docs/design/combat.md): it dies to
## three or four main battle tanks in about 2.5-4.5 s, and four light tanks
## (about the price of three main battle tanks) kill one in about 4.5-7 s.
func test_light_tanks_are_lighter_but_four_still_kill_a_main_battle_tank() -> void:
	for mbt: String in ["us_mbt", "cn_mbt", "eu_mbt"]:
		var three: float = _seconds_to_kill(mbt, "ph_mbt", 3)
		var four: float = _seconds_to_kill(mbt, "ph_mbt", 4)
		var mean: float = (three + four) * 0.5
		assert_true(mean >= 2.5 and mean <= 4.5, "%s vs the light tank: %.1f s with three, %.1f s with four" % [mbt, three, four])
		var light: float = _seconds_to_kill("ph_mbt", mbt, 4)
		assert_true(light >= 4.5 and light <= 7.0, "four light tanks vs %s: %.1f s" % [mbt, light])
