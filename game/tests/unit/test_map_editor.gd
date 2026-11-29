extends TestCase
# The map editor's model (P3-16, MapDoc): mirrored placement, erasing,
# playability checks, a saved map that loads as a mod and hosts a skirmish,
# and undo and redo (MapHistory).

const ROOT: String = "user://test_map_editor"

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


## Two starts, a supply site a side, a rock in the middle and a house pair.
func _doc() -> MapDoc:
	var doc := MapDoc.new()
	doc.id = "test_edited"
	doc.name = "Test Edited"
	doc.size_m = 256
	doc.add_start(Vector2i(40, 128))
	doc.add_supply(Vector2i(62, 118))
	doc.add_obstacle(Vector2i(120, 100), Vector2i(135, 155))
	doc.add_house(Vector2i(96, 60))
	doc.add_neutral("oil_field", Vector2i(30, 220))
	return doc


func test_placing_mirrors_across_the_middle() -> void:
	var doc := _doc()
	assert_eq(doc.starts, [Vector2i(40, 128), Vector2i(216, 128)] as Array[Vector2i], "start 2 must mirror start 1")
	assert_eq(doc.supply.size(), 2)
	assert_eq(doc.supply[1], Vector3i(256 - 62, 118, MapDoc.SUPPLY_AMOUNT))
	assert_eq(doc.obstacles.size(), 1, "a rock across the middle mirrors onto itself")
	assert_eq(doc.obstacles[0], Rect2i(120, 100, 16, 56))
	assert_eq(doc.houses.size(), 2)
	assert_eq(doc.houses[1].position.x, 256 - doc.houses[0].position.x - doc.houses[0].size.x)
	assert_eq(doc.neutrals.size(), 2)
	doc.add_neutral("data_center", Vector2i(128, 40))
	assert_eq(doc.neutrals.size(), 3, "a building on the middle line has no mirror")
	assert_true(doc.add_start(Vector2i(40, 60)))
	assert_false(doc.add_start(Vector2i(40, 200)), "a fifth and sixth start were accepted")
	assert_eq(doc.starts.size(), 4)
	doc.mirror = false
	doc.add_supply(Vector2i(10, 10))
	assert_eq(doc.supply.size(), 3, "mirroring off still mirrored")


func test_erasing_takes_the_mirror_too() -> void:
	var doc := _doc()
	assert_true(doc.erase_at(Vector2i(60, 120)), "nothing erased near the supply site")
	assert_eq(doc.supply.size(), 0, "the mirrored supply site stayed")
	assert_true(doc.erase_at(Vector2i(128, 128)))
	assert_eq(doc.obstacles.size(), 0)
	assert_false(doc.erase_at(Vector2i(5, 5)), "erased something from empty ground")


func test_problems_find_cut_off_starts_and_accept_a_good_map() -> void:
	var good := _doc()
	assert_eq(good.problems(_content()), PackedStringArray(), "a playable map had problems")
	var one := MapDoc.new()
	one.mirror = false
	one.add_start(Vector2i(40, 40))
	assert_eq(one.problems(_content()).size(), 1, "one start isn't enough")
	var walled := _doc()
	walled.add_obstacle(Vector2i(126, 0), Vector2i(129, 255))   # a wall from edge to edge
	var p: PackedStringArray = walled.problems(_content())
	assert_true(p.size() >= 1 and p[0].contains("can't be reached"), "a walled-off start passed: %s" % str(p))
	assert_false(_content().maps.has("test_edited"), "the check left the map in the game's content")


func test_a_saved_map_loads_as_a_mod_and_hosts_a_skirmish() -> void:
	var doc := _doc()
	var dir: String = doc.save(ROOT)
	assert_true(dir != "" and FileAccess.file_exists(dir.path_join("index.json")), "nothing saved")
	var db := ContentDb.new()
	assert_true(db.load_all(ContentDb.INDEX_PATH, PackedStringArray([dir])), ", ".join(db.errors))
	var m: MapDef = db.get_map("test_edited")
	assert_true(m != null and m.skirmish, "the saved map didn't load as a skirmish map")
	assert_eq(m.start_positions.size(), 2)
	assert_eq(m.obstacles_m.size(), 1)
	var again: MapDoc = MapDoc.from_json(doc.to_json())
	assert_eq(again.to_json(), doc.to_json(), "reading the map.json back changed it")
	var w: SimWorld = MatchSetup.build_from(db, MatchConfig.skirmish(db, "test_edited", "us", 10000, true, "normal", "kp"), 2)
	var hqs: int = 0
	for id: int in w.entity_ids:
		if w.entities[id].def_id.ends_with("_command_hq"):
			hqs += 1
	assert_eq(hqs, 2, "a skirmish on the saved map didn't place both bases")
	_remove_tree(ProjectSettings.globalize_path(ROOT))


func test_ids_come_from_names() -> void:
	assert_eq(MapDoc.id_from_name("Dust Bowl 2!"), "dust_bowl_2")
	assert_eq(MapDoc.id_from_name("  --  "), "my_map")


func _remove_tree(path: String) -> void:
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(d))
	DirAccess.remove_absolute(path)


func test_undo_and_redo_step_through_edits() -> void:
	var doc := _doc()
	var history := MapHistory.new()
	assert_false(history.can_undo())
	assert_true(history.undo(doc) == null, "undo with no edits")
	var before: String = MapHistory.snapshot(doc)
	doc.add_supply(Vector2i(100, 40))
	history.record(before, doc)
	before = MapHistory.snapshot(doc)
	doc.resize(192)
	history.record(before, doc)
	assert_eq(doc.supply.size(), 3, "the resize drops the site beyond 192 m")
	doc = history.undo(doc)
	assert_eq(doc.size_m, 256, "undo didn't bring the size back")
	assert_eq(doc.supply.size(), 4, "undo didn't bring back the dropped sites")
	doc = history.undo(doc)
	assert_eq(doc.supply.size(), 2, "the second undo didn't take the new pair away")
	assert_false(history.can_undo())
	doc = history.redo(doc)
	assert_eq(doc.supply.size(), 4)
	assert_true(doc.mirror, "undo and redo keep the editor's mirror setting")
	# A new edit clears what could be redone.
	before = MapHistory.snapshot(doc)
	doc.add_house(Vector2i(30, 30))
	history.record(before, doc)
	assert_false(history.can_redo(), "a new edit kept the redo steps")


func test_edits_that_change_nothing_are_not_undo_steps() -> void:
	var doc := _doc()
	var history := MapHistory.new()
	var before: String = MapHistory.snapshot(doc)
	doc.erase_at(Vector2i(250, 10))   # empty ground
	history.record(before, doc)
	assert_false(history.can_undo(), "erasing nothing became an undo step")


func test_history_keeps_the_last_steps_only() -> void:
	var doc := _doc()
	var history := MapHistory.new()
	for i: int in MapHistory.MAX_STEPS + 5:
		var before: String = MapHistory.snapshot(doc)
		doc.add_supply(Vector2i(10 + i, 10))
		history.record(before, doc)
	var undone: int = 0
	while history.can_undo():
		doc = history.undo(doc)
		undone += 1
	assert_eq(undone, MapHistory.MAX_STEPS)
	assert_eq(doc.supply.size(), 2 + 2 * 5, "the oldest steps should be gone, not the newest")
