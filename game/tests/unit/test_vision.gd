extends TestCase
# Vision and fog of war (P1-11).


func _def(vision_m: int) -> UnitDef:
	var d := UnitDef.new()
	d.id = "eye"
	d.max_hp = 100
	d.speed = Fx.from_int(1)
	d.radius = Fx.from_int(1)
	d.vision = Fx.from_int(vision_m)
	return d


func test_units_see_within_their_vision_radius() -> void:
	var world := SimWorld.new(1, 200, 200)
	world.spawn_unit(_def(40), 1, Fx.from_int(50), Fx.from_int(50))
	world.step()
	assert_true(world.can_see(1, Fx.from_int(60), Fx.from_int(60)))
	assert_true(world.can_see(1, Fx.from_int(85), Fx.from_int(50)))
	assert_false(world.can_see(1, Fx.from_int(150), Fx.from_int(150)))
	assert_false(world.can_see(2, Fx.from_int(50), Fx.from_int(50)), "other players see nothing")


func test_explored_ground_is_remembered() -> void:
	var world := SimWorld.new(1, 200, 200)
	var id: int = world.spawn_unit(_def(30), 1, Fx.from_int(30), Fx.from_int(30))
	world.step()
	var c := SimCommand.make_move([id], Fx.from_int(170), Fx.from_int(170))
	c.player_id = 1
	c.tick = world.tick
	world.queue_command(c)
	for i: int in 300:
		world.step()
	assert_false(world.can_see(1, Fx.from_int(30), Fx.from_int(30)), "start area should be fogged again")
	assert_true(world.vision.is_explored(1, Fx.from_int(30), Fx.from_int(30)), "start area should stay explored")


func test_allies_share_vision() -> void:
	var world := SimWorld.new(1, 200, 200)
	world.player_team = {1: 1, 3: 1, 2: 2}
	world.spawn_unit(_def(30), 3, Fx.from_int(150), Fx.from_int(150))
	world.step()
	assert_true(world.can_see(1, Fx.from_int(150), Fx.from_int(150)), "player 1 should see through ally 3")
	assert_false(world.are_enemies(1, 3))
	assert_true(world.are_enemies(1, 2))


func test_cannot_target_unseen_enemies() -> void:
	var db := ContentDb.new()
	db.load_all()
	var world := SimWorld.new(1, 200, 200)
	world.damage_matrix = db.damage_matrix
	var tank: int = world.spawn_unit(db.get_unit("us_mbt"), 1, Fx.from_int(50), Fx.from_int(50))
	world.get_entity(tank).vision = Fx.from_int(10)   # nearly blind
	var enemy: int = world.spawn_unit(db.get_unit("kp_infantry_squad"), 2, Fx.from_int(90), Fx.from_int(50))
	world.get_entity(enemy).weapons.clear()
	for i: int in 60:
		world.step()
	assert_eq(world.get_entity(enemy).hp, world.get_entity(enemy).max_hp, "fired at an enemy it could not see")
	# A friendly spotter next to the enemy lets the tank shoot.
	world.spawn_unit(db.get_unit("us_rifle_squad"), 1, Fx.from_int(95), Fx.from_int(60))
	for i: int in 60:
		world.step()
	assert_true(world.get_entity(enemy) == null or world.get_entity(enemy).hp < world.get_entity(enemy).max_hp)


## P4-02: vision updates incrementally (only units that changed cell, team or
## sight move their circle). Through a moving, dying battle the visible layer
## must equal one stamped from scratch at every update, and everything ever
## seen must stay explored.
func test_incremental_vision_matches_a_fresh_stamp() -> void:
	var db := ContentDb.new()
	assert_true(db.load_all())
	var w := SimWorld.new(9, 256, 256)
	w.content = db
	w.damage_matrix = db.damage_matrix
	w.rules = db.rules
	w.victory_rule = "none"
	for pid: int in [1, 2]:
		w.player_team[pid] = pid
		w.get_player(pid).team = pid
	var seq: int = 0
	for side: int in [1, 2]:
		var ids: Array[int] = []
		for i: int in 30:
			var def: UnitDef = db.get_unit("us_rifle_squad" if side == 1 else "kp_mbt")
			var x: int = (20 + (i % 5) * 6) if side == 1 else (236 - (i % 5) * 6)
			ids.append(w.spawn_unit(def, side, Fx.from_int(x), Fx.from_int(40 + (i / 5) * 25)))
		var c := SimCommand.make_attack_move(ids, Fx.from_int(128), Fx.from_int(128))
		c.player_id = side
		seq += 1
		c.seq = seq
		w.queue_command(c)
	for t: int in 60 * SimWorld.TICK_RATE:
		w.step()
		if w.tick % (SimVision.UPDATE_INTERVAL * 20) != 0:
			continue
		# The world updates vision mid-tick, before combat; bring it to the
		# same moment as the fresh stamp (another incremental step).
		w.vision.update(w)
		var fresh := SimVision.new(w.map_width, w.map_height)
		fresh.update(w)
		for team: int in [1, 2]:
			for cy: int in w.vision.rows:
				for cx: int in w.vision.cols:
					var x: int = cx * SimVision.CELL + 1
					var y: int = cy * SimVision.CELL + 1
					if w.vision.is_visible(team, x, y) != fresh.is_visible(team, x, y):
						assert_eq(w.vision.is_visible(team, x, y), fresh.is_visible(team, x, y),
							"tick %d, team %d, cell (%d, %d): incremental vision differs" % [w.tick, team, cx, cy])
						return
					if fresh.is_visible(team, x, y) and not w.vision.is_explored(team, x, y):
						assert_true(false, "tick %d: a visible cell isn't explored" % w.tick)
						return
