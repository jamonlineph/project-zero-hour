extends TestCase
# Operations (P4-04b-d): every mission of every operation builds with all of
# its spawns and waves placed and every objective pointing at something
# real, progress moves on one mission at a time, and the first mission can
# be won.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func test_every_mission_builds_completely() -> void:
	assert_true(Operations.all().size() >= 1)
	for op: Dictionary in Operations.all():
		assert_true(MatchConfig.FACTIONS.has(str(op["faction"])), "%s: unknown faction" % op["id"])
		for i: int in (op["missions"] as Array).size():
			var sc: Dictionary = Operations.scenario(_content(), op, i)
			var id: String = str(op["missions"][i])
			assert_false(sc.is_empty(), "%s: no scenario %s" % [op["id"], id])
			var m: Dictionary = sc.get("mission", {})
			assert_true(str(m.get("title", "")) != "" and str(m.get("briefing", "")) != "", "%s: no title or briefing" % id)
			var w: SimWorld = MatchSetup.build_from(_content(), sc, 3)
			assert_true(w != null and w.mission != null, "%s didn't build" % id)
			_check_spawns(w, sc, id)
			for o: SimMission.Objective in w.mission.objectives:
				if o.kind in ["destroy", "protect", "capture"]:
					assert_false(MissionSystem._matching(w, o).is_empty(), "%s: objective %s points at nothing" % [id, o.id])
				if o.kind == "eliminate":
					assert_true(w.players.has(o.player), "%s: objective %s names a missing player" % [id, o.id])


## Every wave a trigger sends places all of its units, and every area to
## reach lies on the map.
func test_every_wave_and_area_fits() -> void:
	for op: Dictionary in Operations.all():
		for i: int in (op["missions"] as Array).size():
			var sc: Dictionary = Operations.scenario(_content(), op, i)
			var id: String = str(op["missions"][i])
			var w: SimWorld = MatchSetup.build_from(_content(), sc, 3)
			for t: Dictionary in (sc["mission"] as Dictionary).get("triggers", []):
				for s: Dictionary in t.get("spawn", []):
					var before: int = _count(w, str(s["def"]), int(s["player"]))
					MissionSystem.spawn(w, MissionLoader.spawn_of(s))
					var placed: int = _count(w, str(s["def"]), int(s["player"])) - before
					assert_eq(placed, int(s.get("count", 1)), "%s: a wave of %s didn't fit" % [id, s["def"]])
			for o: SimMission.Objective in w.mission.objectives:
				if o.kind == "reach":
					var r: PackedInt64Array = o.rect   # x, y, w, h
					assert_true(r[0] >= 0 and r[1] >= 0 and r[0] + r[2] <= w.map_width and r[1] + r[3] <= w.map_height,
						"%s: objective %s is off the map" % [id, o.id])


func _count(w: SimWorld, def_id: String, player: int) -> int:
	var n: int = 0
	for eid: int in w.entity_ids:
		var e: SimEntity = w.entities[eid]
		if e.def_id == def_id and e.player_id == player:
			n += 1
	return n


## Every spawn entry placed all of its units or buildings.
func _check_spawns(w: SimWorld, sc: Dictionary, id: String) -> void:
	var want: Dictionary = {}
	for s: Dictionary in sc["spawns"]:
		var key: String = "%s/%d" % [s["def"], int(s["player"])]
		want[key] = int(want.get(key, 0)) + int(s.get("count", 1))
	var have: Dictionary = {}
	for eid: int in w.entity_ids:
		var e: SimEntity = w.entities[eid]
		var key: String = "%s/%d" % [e.def_id, e.player_id]
		have[key] = int(have.get(key, 0)) + 1
	for key: String in want:
		assert_true(int(have.get(key, 0)) >= int(want[key]), "%s: only %d of %d %s placed" % [id, int(have.get(key, 0)), want[key], key])


func test_progress_moves_one_mission_at_a_time() -> void:
	Operations.save_path = "user://test_operations.json"
	Operations.reset("clear_sky")
	assert_eq(Operations.won("clear_sky"), 0)
	Operations.record_win("clear_sky", 1)
	assert_eq(Operations.won("clear_sky"), 0, "a locked mission counted")
	Operations.record_win("clear_sky", 0)
	assert_eq(Operations.won("clear_sky"), 1)
	Operations.reset("clear_sky")
	DirAccess.remove_absolute(Operations.save_path)
	Operations.save_path = Operations.SAVE_PATH


func test_first_light_can_be_won() -> void:
	var op: Dictionary = {}
	for o: Dictionary in Operations.all():
		if o["id"] == "clear_sky":   # Training comes first in the list (P4-09)
			op = o
	var w: SimWorld = MatchSetup.build_from(_content(), Operations.scenario(_content(), op, 0), 5)
	var site: SimEntity = MissionSystem._matching(w, w.mission.objective("site"))[0]
	w.apply_damage(site, 1000000, "anti_tank", 0)
	var waves: int = 0
	for i: int in 3 * SimWorld.TICK_RATE:
		w.step()
		for ev: Dictionary in w.events:
			if ev["type"] == "mission_message":
				waves += 1
	assert_true(waves >= 1, "destroying the site didn't send the counterattack")
	assert_eq(w.mission.objective("hold").status, SimMission.PENDING)
	# Keep the task force out of the counterattack's way, then wait it out.
	for eid: int in w.entity_ids:
		var e: SimEntity = w.entities[eid]
		if e.player_id == 2 and e.mover != null:
			e.dead = true
	for i: int in 95 * SimWorld.TICK_RATE:
		w.step()
		if w.game_over:
			break
	assert_true(w.game_over and w.winner_team == 1, "holding the bridge didn't win the mission")
