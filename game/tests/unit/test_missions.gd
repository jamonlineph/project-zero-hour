extends TestCase
# Scripted missions (P4-04a): tagged spawns, objectives that start in order,
# triggers that spawn reinforcements and show messages, and a mission won
# or lost by its objectives.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


## America (player 1) against a North Korean post (player 2) on the sandbox.
func _scenario(objectives: Array, triggers: Array = []) -> Dictionary:
	return {
		"id": "test_mission", "map": "sandbox",
		"players": [{"id": 1, "team": 1, "faction": "us", "credits": 1000},
			{"id": 2, "team": 2, "faction": "kp", "credits": 0}],
		"spawns": [
			{"def": "us_command_hq", "player": 1, "x_m": 20, "y_m": 20, "tag": "my_hq"},
			{"def": "us_rifle_squad", "player": 1, "x_m": 30, "y_m": 40, "tag": "scouts"},
			{"def": "kp_sam_site", "player": 2, "x_m": 100, "y_m": 70, "tag": "radar"},
		],
		"mission": {"objectives": objectives, "triggers": triggers},
	}


func _world(sc: Dictionary) -> SimWorld:
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 7)
	assert_true(w != null)
	return w


func _run(w: SimWorld, seconds: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for i: int in seconds * SimWorld.TICK_RATE:
		w.step()
		events.append_array(w.events)
	return events


func _tagged(w: SimWorld, tag: String) -> SimEntity:
	for id: int in w.entity_ids:
		if w.entities[id].tag == tag:
			return w.entities[id]
	return null


func test_tagged_spawns_and_the_mission_rule() -> void:
	var w := _world(_scenario([{"id": "kill", "text": "Destroy the radar", "kind": "destroy", "tag": "radar"}]))
	assert_true(_tagged(w, "radar") != null, "the tagged site didn't spawn (no room?)")
	assert_eq(w.victory_rule, "mission")
	assert_true(_tagged(w, "radar") != null and _tagged(w, "my_hq") != null)
	_run(w, 3)
	assert_false(w.game_over, "the mission ended with its objective still open")


func test_destroying_the_target_wins_and_fires_its_trigger() -> void:
	var w := _world(_scenario(
		[{"id": "kill", "text": "Destroy the radar", "kind": "destroy", "tag": "radar"}],
		[{"after": "kill", "message": "Radar down.", "credits": 500, "player": 1}]))
	w.apply_damage(_tagged(w, "radar"), 1000000, "anti_tank", 0)
	var events: Array[Dictionary] = _run(w, 2)
	var kinds: Array = events.map(func(e: Dictionary) -> String: return str(e["type"]))
	assert_true(kinds.has("objective_done"))
	assert_true(kinds.has("mission_message"))
	assert_eq(w.get_player(1).credits, 1500, "the trigger's credits weren't paid")
	assert_true(w.game_over)
	assert_eq(w.winner_team, 1)


func test_objectives_start_in_order_and_survive_counts_from_its_start() -> void:
	var w := _world(_scenario([
		{"id": "kill", "text": "Destroy the radar", "kind": "destroy", "tag": "radar"},
		{"id": "hold", "text": "Hold for 10 s", "kind": "survive", "seconds": 10, "after": "kill"}]))
	_run(w, 20)
	assert_false(w.game_over, "a later objective counted before it started")
	assert_eq(w.mission.objective("hold").start_tick, -1)
	w.apply_damage(_tagged(w, "radar"), 1000000, "anti_tank", 0)
	var events: Array[Dictionary] = _run(w, 2)
	assert_true(events.any(func(e: Dictionary) -> bool: return e["type"] == "objective_added"))
	assert_false(w.game_over)
	_run(w, 10)
	assert_true(w.game_over and w.winner_team == 1, "holding out didn't win")


func test_losing_what_you_protect_loses_the_mission() -> void:
	var w := _world(_scenario([
		{"id": "kill", "text": "Destroy the radar", "kind": "destroy", "tag": "radar"},
		{"id": "keep", "text": "Keep your HQ", "kind": "protect", "tag": "my_hq"}]))
	w.apply_damage(_tagged(w, "my_hq"), 1000000, "anti_tank", 0)
	_run(w, 2)
	assert_true(w.game_over)
	assert_eq(w.winner_team, 2, "losing the HQ didn't lose the mission")


func test_reach_and_capture_and_eliminate() -> void:
	var w := _world(_scenario([
		{"id": "go", "text": "Reach the crossroads", "kind": "reach", "rect_m": [60, 60, 12, 12]}]))
	var scouts: SimEntity = _tagged(w, "scouts")
	scouts.x = Fx.from_int(65)
	scouts.y = Fx.from_int(65)
	_run(w, 2)
	assert_true(w.game_over and w.winner_team == 1, "reaching the area didn't count")
	var w2 := _world(_scenario([{"id": "wipe", "text": "Destroy the post", "kind": "eliminate", "player": 2}]))
	_run(w2, 2)
	assert_false(w2.game_over)
	w2.apply_damage(_tagged(w2, "radar"), 1000000, "anti_tank", 0)
	_run(w2, 2)
	assert_true(w2.game_over and w2.winner_team == 1, "eliminating player 2 didn't count")


func test_an_objective_can_name_a_building_type() -> void:
	var sc: Dictionary = _scenario([{"id": "take", "text": "Take the oil field", "kind": "capture", "def": "oil_field"}])
	(sc["spawns"] as Array).append({"def": "oil_field", "player": 0, "x_m": 40, "y_m": 70})
	var w := _world(sc)
	_run(w, 2)
	assert_false(w.game_over)
	for id: int in w.entity_ids:
		if w.entities[id].def_id == "oil_field":
			w.entities[id].player_id = 1
	_run(w, 2)
	assert_true(w.game_over and w.winner_team == 1, "taking the oil field didn't count")


func test_optional_objectives_dont_decide() -> void:
	var w := _world(_scenario([
		{"id": "kill", "text": "Destroy the radar", "kind": "destroy", "tag": "radar"},
		{"id": "bonus", "text": "Keep the scouts", "kind": "protect", "tag": "scouts", "optional": true}]))
	w.apply_damage(_tagged(w, "scouts"), 1000000, "small_arms", 0)
	_run(w, 2)
	assert_false(w.game_over, "an optional objective lost the mission")


func test_a_trigger_spawns_attackers_at_a_time() -> void:
	var w := _world(_scenario(
		[{"id": "kill", "text": "Destroy the radar", "kind": "destroy", "tag": "radar"}],
		[{"at_s": 3, "spawn": [{"def": "kp_infantry_squad", "player": 2, "x_m": 110, "y_m": 100, "count": 3,
			"step_x_m": 3, "tag": "wave", "attack_m": [20, 20]}]}]))
	_run(w, 2)
	assert_true(_tagged(w, "wave") == null, "the wave came early")
	_run(w, 2)
	var wave: SimEntity = _tagged(w, "wave")
	assert_true(wave != null, "the wave never came")
	assert_eq(wave.order, SimEntity.Order.ATTACK_MOVE)


func _mission_hash() -> int:
	var w := _world(_scenario(
		[{"id": "kill", "text": "Destroy the radar", "kind": "destroy", "tag": "radar"}],
		[{"at_s": 2, "spawn": [{"def": "kp_infantry_squad", "player": 2, "x_m": 110, "y_m": 100, "count": 2,
			"step_x_m": 3, "tag": "wave", "attack_m": [20, 20]}]}]))
	_run(w, 30)
	return w.state_hash()


func test_missions_are_deterministic() -> void:
	assert_eq(_mission_hash(), _mission_hash())


func test_build_objectives_count_finished_things() -> void:
	var w := _world(_scenario([
		{"id": "squads", "text": "Have two rifle squads", "kind": "build", "def": "us_rifle_squad", "count": 2},
		{"id": "rax", "text": "Build a barracks", "kind": "build", "def": "us_barracks"}]))
	_run(w, 1)
	assert_eq(w.mission.objective("squads").status, SimMission.PENDING, "one squad counted as two")
	w.spawn_unit(_content().get_unit("us_rifle_squad"), 1, Fx.from_int(34), Fx.from_int(44))
	w.spawn_unit(_content().get_unit("kp_infantry_squad"), 2, Fx.from_int(90), Fx.from_int(90))   # not ours
	_run(w, 1)
	assert_eq(w.mission.objective("squads").status, SimMission.DONE)
	var rax: SimEntity = w.get_entity(w.spawn_building(_content().get_building("us_barracks"), 1, 30, 30, false))
	_run(w, 1)
	assert_eq(w.mission.objective("rax").status, SimMission.PENDING, "an unfinished barracks counted")
	rax.building.built = true
	_run(w, 1)
	assert_eq(w.mission.objective("rax").status, SimMission.DONE)


func test_the_training_mission_plays_through() -> void:
	var op: Dictionary = {}
	for o: Dictionary in Operations.all():
		if o["id"] == "training":
			op = o
	assert_false(op.is_empty(), "no training operation")
	var w: SimWorld = MatchSetup.build_from(_content(), Operations.scenario(_content(), op, 0), 5)
	_run(w, 1)
	assert_eq(MissionMarkers.open_areas(w).size(), 1, "the area to reach isn't marked")
	var tanks: Array[int] = []
	for id: int in w.entity_ids:
		if w.entities[id].def_id == "us_mbt":
			tanks.append(id)
	var c := SimCommand.make_move(tanks, Fx.from_int(65), Fx.from_int(65))
	c.player_id = 1
	c.seq = 1
	c.tick = w.tick
	w.queue_command(c)
	_run(w, 20)
	assert_eq(w.mission.objective("move").status, SimMission.DONE, "the tanks didn't reach the gap")
	assert_true(MissionMarkers.open_areas(w).is_empty(), "the reached area is still marked")
	w.spawn_building(_content().get_building("us_microreactor"), 1, 4, 30, true)
	_run(w, 1)
	w.spawn_building(_content().get_building("us_barracks"), 1, 4, 4, true)
	_run(w, 1)
	for i: int in 3:
		w.spawn_unit(_content().get_unit("us_rifle_squad"), 1, Fx.from_int(30 + i * 4), Fx.from_int(30))
	_run(w, 1)
	assert_eq(w.mission.objective("squads").status, SimMission.DONE)
	assert_false(w.game_over, "won before the outpost fell")
	for e: SimEntity in MissionSystem._matching(w, w.mission.objective("outpost")):
		w.apply_damage(e, 1000000, "high_explosive", 0)
	_run(w, 2)
	assert_true(w.game_over and w.winner_team == 1, "destroying the outpost didn't win the training")
