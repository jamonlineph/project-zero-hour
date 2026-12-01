extends TestCase
# The neutral side (player 0) owns the supply sites, town houses, bridges and
# capturable buildings. It must never be "defeated": once, a computer's price
# check created a player 0 record, the victory check defeated it a second
# later and every neutral object on the map was removed (economies starved,
# matches stalled). Found 2026-12-01 in AI matches (P4-10 balance work).

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _neutrals(w: SimWorld) -> int:
	var n: int = 0
	for id: int in w.entity_ids:
		if w.entities[id].player_id == 0 and not w.entities[id].dead:
			n += 1
	return n


func test_the_neutral_side_survives_the_victory_check() -> void:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "ae", 10000, true, "normal", "eu")
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 1)
	var before: int = _neutrals(w)
	assert_true(before > 0, "the map has no neutral objects to check")
	w.get_player(0)   # however it happens, a record for player 0 exists
	for i: int in 3 * SimWorld.TICK_RATE:
		w.step()
	assert_eq(_neutrals(w), before, "neutral objects were removed")
	assert_false(w.get_player(0).defeated)
	assert_false(w.game_over)


func test_asking_a_price_creates_no_player() -> void:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "ae", 10000, true, "normal", "eu")
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 1)
	ProductionSystem.price(w, "ae_vehicle_depot", _content().get_unit("ae_mbt"))   # no player given
	assert_false(w.players.has(0), "a price check created a neutral player")
