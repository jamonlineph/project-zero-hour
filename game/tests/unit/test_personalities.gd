extends TestCase
# AI personalities (P3-13b): rusher, turtle and tech overlay a faction preset;
# "random" picks one from the AI's own seed, the same on every machine.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _ai(style: String, faction: String = "us") -> AiPlayer:
	return AiPlayer.from_preset(_content(), faction + "_default", 2, "normal", style)


func test_personalities_are_data() -> void:
	for name: String in AiPersonality.NAMES:
		var p: Dictionary = _content().ai_personalities.get(name, {})
		assert_true(p.has("name") and p.has("description"), "%s has no name or description" % name)


func test_balanced_is_the_plain_preset() -> void:
	var plain := AiPlayer.from_preset(_content(), "us_default", 2)
	var balanced := _ai("balanced")
	assert_eq(balanced.first_attack_tick, plain.first_attack_tick)
	assert_eq(balanced.build_order, plain.build_order)
	assert_eq(balanced.unit_mix, plain.unit_mix)


func test_a_rusher_attacks_sooner_with_light_units_and_no_research() -> void:
	var plain := _ai("balanced")
	var rusher := _ai("rusher")
	assert_true(rusher.first_attack_tick < plain.first_attack_tick)
	assert_true(rusher.attack_wave_size < plain.attack_wave_size)
	assert_true(rusher.research.is_empty())
	assert_eq(rusher.superweapon, "")
	assert_eq(rusher.unit_mix["us_rifle_squad"], plain.unit_mix["us_rifle_squad"] * 2)
	assert_eq(rusher.unit_mix["us_mbt"], plain.unit_mix["us_mbt"], "tanks shouldn't be boosted")


func test_a_turtle_builds_extra_defenses_and_attacks_late() -> void:
	var plain := _ai("balanced", "cn")
	var turtle := _ai("turtle", "cn")
	assert_true(turtle.first_attack_tick > plain.first_attack_tick)
	assert_true(turtle.attack_wave_size > plain.attack_wave_size)
	# The unmanned sentry post (P3-26d1) is one of China's defenses; the minefield it replaced never was.
	assert_eq(AiPersonality.defensive_buildings(_content(), "cn"),
		["cn_aa_guns", "cn_gun_position", "cn_sam_site", "cn_sentry_post", "cn_trench_line"] as Array[String])
	# Only defenses the order can reach: without an artillery post in the
	# order, the gun position (which needs one) would stall it (P3-01).
	var no_post: PackedStringArray = plain.build_order.duplicate()
	while no_post.has("cn_artillery_post"):
		no_post.remove_at(no_post.find("cn_artillery_post"))
	assert_eq(AiPersonality.buildable_defenses(_content(), "cn", no_post),
		["cn_aa_guns", "cn_sam_site", "cn_sentry_post", "cn_trench_line"] as Array[String])
	var extra: Array[String] = AiPersonality.buildable_defenses(_content(), "cn", plain.build_order)
	assert_true(plain.build_order.has("cn_artillery_post") == extra.has("cn_gun_position"))
	assert_eq(turtle.build_order.size(), plain.build_order.size() + 2 * extra.size())
	var starting: PackedStringArray = AiPersonality.start_buildings(_content(), "cn")
	assert_true(starting.has("cn_command_hq"))
	for id: String in turtle.build_order:
		for req: String in _content().buildings[id].requires:
			assert_true(turtle.build_order.has(req) or starting.has(req), "%s needs %s, which the turtle never builds" % [id, req])


func test_tech_researches_every_upgrade_of_its_faction() -> void:
	var tech := _ai("tech", "eu")
	for id: String in _content().upgrades:
		var up: UpgradeDef = _content().upgrades[id]
		if up.faction == "eu" and up.scope == "global" and not up.granted:
			assert_true(tech.research.has(id), "tech skipped %s" % id)
	assert_false(tech.research.has("eu_heavy_armor_doctrine"), "a doctrine bonus can't be researched")
	assert_eq(tech.unit_mix["eu_attack_heli"], _ai("balanced", "eu").unit_mix["eu_attack_heli"] * 3)


func test_random_resolves_the_same_way_for_the_same_match() -> void:
	var picks: Dictionary[String, bool] = {}
	for seed_value: int in [1, 2, 3, 4, 5, 6, 7, 8]:
		var a := _resolved(seed_value)
		assert_eq(a, _resolved(seed_value), "random picked differently for seed %d" % seed_value)
		assert_true(AiPersonality.NAMES.has(a))
		picks[a] = true
	assert_true(picks.size() >= 2, "random always picked the same style")


func _resolved(seed_value: int) -> String:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "twin_ridge", "us", 10000, false, "normal", "cn", "random")
	var runner := SimRunner.new()
	runner.world = MatchSetup.build_from(_content(), sc, seed_value)
	runner.add_ai_from_scenario(_content(), sc)
	var ai: AiPlayer = runner.ai_players[2]
	assert_eq(ai.personality, "random")
	ai.think(runner.world)
	var style: String = ai.personality
	runner.free()
	return style


## Research stops at the first upgrade it can't start (AiStrategy.research),
## so every upgrade a preset or the Tech personality wants must be researched
## at a building its build order (or the start kit) provides, or everything
## after it would never come (P3-01: the tech buildings joined the orders).
func test_every_upgrade_the_ai_wants_can_be_researched() -> void:
	for faction: String in ["us", "ph", "cn", "eu"]:
		for style: String in ["balanced", "tech"]:
			var ai: AiPlayer = _ai(style, faction)
			var have: PackedStringArray = ai.build_order.duplicate()
			have.append_array(AiPersonality.start_buildings(_content(), faction))
			for up_id: String in ai.research:
				var up: UpgradeDef = _content().get_upgrade(up_id)
				assert_true(up != null, "%s/%s: unknown upgrade %s" % [faction, style, up_id])
				if up != null:
					assert_true(have.has(up.researched_at), "%s/%s: %s is researched at %s, which the AI never builds" \
						% [faction, style, up_id, up.researched_at])
