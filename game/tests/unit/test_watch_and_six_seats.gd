extends TestCase
# Six-person network games and online watchers (P4-24b): relay rooms seat six
# and let four watch, before or during the match; a LAN host on a six-start
# map starts a 3v3 with people in every seat. smoke_watch.gd plays them.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func test_a_room_seats_six_and_refuses_a_seventh() -> void:
	var rooms := RelayRooms.new()
	var code: String = rooms.create(10)
	var seats: Array[int] = [1]
	for peer: int in range(11, 16):
		seats.append(rooms.join(code, peer))
	assert_eq(seats, [1, 2, 3, 4, 5, 6])
	assert_eq(rooms.join(code, 16), 0, "a seventh player got a seat")
	assert_eq(rooms.players(code), [1, 2, 3, 4, 5, 6])


func test_watchers_get_no_seat_but_hear_everything() -> void:
	var rooms := RelayRooms.new()
	var code: String = rooms.create(10)
	rooms.join(code, 11)
	assert_true(rooms.watch(code.to_lower(), 20), "a watcher was turned away")
	assert_true(rooms.is_watcher(20))
	assert_eq(rooms.player_of(20), 0, "a watcher has a seat")
	assert_eq(rooms.players(code), [1, 2], "a watcher counts as a player")
	assert_true(rooms.others(10).has(20), "a player's batches don't reach the watcher")
	assert_false(rooms.others(20).has(20))
	assert_eq(rooms.keeper(code, 0), 10, "a watcher would be asked for the match")
	assert_eq(rooms.join(code, 12), 3, "a watcher took a seat number")
	rooms.mark_started(code)
	assert_true(rooms.watch(code, 21), "a watcher can't join a match that's on")
	assert_eq(rooms.join(code, 13), 0, "a player joined a match that's on")
	assert_eq(rooms.leave(20), [code, 0, -1, []], "a watcher leaving looks like a player leaving")
	assert_eq(rooms.players(code), [1, 2, 3])


func test_a_room_has_four_watch_seats() -> void:
	var rooms := RelayRooms.new()
	var code: String = rooms.create(10)
	for peer: int in range(20, 20 + RelayRooms.MAX_WATCHERS):
		assert_true(rooms.watch(code, peer))
	assert_false(rooms.watch(code, 30), "a fifth watcher got in")
	assert_false(rooms.watch("ZZZZ" if code != "ZZZZ" else "YYYY", 31), "watching a room that doesn't exist")


func test_the_room_closes_when_the_last_player_leaves() -> void:
	var rooms := RelayRooms.new()
	var code: String = rooms.create(10)
	rooms.join(code, 11)
	rooms.watch(code, 20)
	rooms.watch(code, 21)
	rooms.mark_started(code)
	var first: Array = rooms.leave(11)
	assert_eq(first[3], [], "watchers were told too soon")
	assert_eq(rooms.everyone(code), [10, 20, 21])
	var last: Array = rooms.leave(10)
	assert_eq(last[3], [20, 21], "the watchers left behind weren't named")
	assert_eq(rooms.room_count(), 0, "a room of watchers stayed open")
	assert_eq(rooms.room_of(20), "", "a watcher still belongs to the closed room")


func test_a_lan_host_on_long_valley_starts_a_3v3_of_people() -> void:
	var content: ContentDb = _content()
	assert_eq(LanMenu.seats_on(content.get_map("long_valley")), 6)
	assert_eq(LanMenu.seats_on(content.get_map("twin_ridge")), 2)
	var humans: Array[int] = [1, 2, 3, 4, 5, 6]
	var sc: Dictionary = MatchConfig.lan_2v2(content, "long_valley", "us", "cn", 10000, humans, "", "")
	assert_eq(MatchConfig.human_ids(sc), humans)
	assert_eq(str(sc["name"]), "LAN game 3v3")
	for p: Dictionary in sc["players"]:
		var pid: int = int(p["id"])
		assert_eq(int(p["team"]), 1 if pid % 2 == 1 else 2)
		assert_eq(str(p["faction"]), "us" if pid % 2 == 1 else "cn")
	var some: Array[int] = [1, 2, 4]
	var mixed: Dictionary = MatchConfig.lan_2v2(content, "long_valley", "us", "cn", 10000, some)
	assert_eq(MatchConfig.human_ids(mixed), some, "the empty seats aren't computers")
	assert_eq((mixed["players"] as Array).size(), 6)

