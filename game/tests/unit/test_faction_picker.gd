extends TestCase
# The faction picker (P4-21b): a card per faction in its own skin, with its
# units' pictures, how it plays, and its standard forces and Commands.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func test_every_faction_has_a_card_in_its_skin() -> void:
	var picker := FactionPicker.new()
	picker.setup(_content(), "Choose your side", ["us", ""])
	for f: String in MatchConfig.FACTIONS:
		var card: PanelContainer = picker.find_child("Card_" + f, true, false)
		assert_true(card != null, "no card for %s" % f)
		if card != null:
			assert_true(card.theme == UiTheme.for_faction(f), "%s's card isn't in its skin" % f)
		assert_true(FactionPicker.STYLE.has(f), "%s has no description" % f)
		for id: String in FactionPicker.SIGNATURE[f]:
			var unit: UnitDef = _content().get_unit(id)
			assert_true(unit != null and ResourceLoader.exists(unit.icon_path), "%s's picture %s is missing" % [f, id])
	assert_eq(picker.choices.size(), MatchConfig.FACTIONS.size() + _content().commands.size())
	picker.free()


func test_the_current_choice_is_marked_and_picking_reports_it() -> void:
	var command: String = _content().commands_of("eu")[0]
	var picker := FactionPicker.new()
	picker.setup(_content(), "Choose the enemy", ["eu", command])
	var mine: Button = picker.find_child("Pick_eu_" + command, true, false)
	assert_true(mine != null and mine.button_pressed, "the current Command isn't marked")
	var other: Button = picker.find_child("Pick_us_standard", true, false)
	assert_false(other.button_pressed)
	var got: Array = []
	picker.picked.connect(func(f: String, c: String) -> void: got.append_array([f, c]))
	other.pressed.emit()
	assert_eq(got, ["us", ""])
	picker.free()
