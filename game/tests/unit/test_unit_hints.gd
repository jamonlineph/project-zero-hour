extends TestCase
# The build tooltip's "strong against / weak to" line (UnitHints, P4-09),
# worked out from the damage table.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func test_a_tank_beats_vehicles_and_fears_anti_tank_weapons() -> void:
	var def: UnitDef = _content().get_unit("us_mbt")
	var strong: Array[String] = UnitHints.strong_against(_content(), def)
	assert_true(strong.has("heavy_armor") and strong.has("light_vehicle"), str(strong))
	assert_false(strong.has("infantry"), "a tank gun isn't strong against infantry")
	assert_eq(UnitHints.weak_to(_content(), def), ["anti_tank"] as Array[String])


func test_riflemen_beat_infantry_and_fear_fire_most() -> void:
	var def: UnitDef = _content().get_unit("us_rifle_squad")
	var strong: Array[String] = UnitHints.strong_against(_content(), def)
	assert_true(strong.has("infantry"))
	assert_false(strong.has("heavy_armor"))
	assert_eq(UnitHints.weak_to(_content(), def)[0], "thermobaric", "the worst threat should come first")


func test_air_defense_beats_aircraft_it_can_reach() -> void:
	var def: UnitDef = _content().get_unit("us_shorad")
	assert_true(UnitHints.strong_against(_content(), def).has("aircraft"))


func test_every_armed_unit_has_a_strength_and_every_unit_a_line() -> void:
	for id: String in _content().units:
		var def: UnitDef = _content().get_unit(id)
		if not def.weapons.is_empty():
			assert_false(UnitHints.strong_against(_content(), def).is_empty(), "%s is strong against nothing" % id)
		assert_true(UnitHints.text(_content(), def) != "", "%s has no hint" % id)


func test_an_unarmed_truck_only_has_threats() -> void:
	var text: String = UnitHints.text(_content(), _content().get_unit("us_logistics_truck"))
	assert_false(text.contains("Strong against"))
	assert_true(text.begins_with("Weak to: "), text)
