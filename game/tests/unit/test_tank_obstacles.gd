extends TestCase
# Tank obstacles (P3-10b): North Korea's concrete blocks stop ground vehicles
# but not infantry. Vehicles path on their own grid, made when the first
# obstacle goes down; nothing can be built on top; destroying one reopens it.

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


## A 100 x 40 m strip cut in half by a rock wall at x 48-52 m, with one gap
## 8 m wide at y 16-24 m.
func _world() -> SimWorld:
	var w := SimWorld.new(5, 100, 40)
	w.content = _content()
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	for pid: int in [1, 2]:
		w.player_team[pid] = pid
		var p: SimPlayer = w.get_player(pid)
		p.team = pid
		p.faction = "us" if pid == 1 else "kp"
	w.map.add_obstacle_m(48, 0, 4, 16)
	w.map.add_obstacle_m(48, 24, 4, 16)
	return w


## Two obstacles (4 x 4 m each) filling the gap.
func _block_gap(w: SimWorld) -> Array[int]:
	var def: BuildingDef = _content().get_building("kp_tank_obstacles")
	var ids: Array[int] = []
	for y_m: int in [18, 22]:
		var o: Vector2i = w.footprint_origin(def, Fx.from_int(50), Fx.from_int(y_m))
		ids.append(w.spawn_building(def, 2, o.x, o.y, true))
	return ids


func _unit(w: SimWorld, def_id: String, x_m: int, y_m: int) -> SimEntity:
	return w.get_entity(w.spawn_unit(_content().get_unit(def_id), 1, Fx.from_int(x_m), Fx.from_int(y_m)))


func _move(w: SimWorld, e: SimEntity, x_m: int, y_m: int) -> void:
	var c := SimCommand.make_move([e.id], Fx.from_int(x_m), Fx.from_int(y_m))
	c.player_id = 1
	_seq += 1
	c.seq = _seq
	c.tick = w.tick
	w.queue_command(c)


func _run(w: SimWorld, seconds: int) -> void:
	for i: int in seconds * SimWorld.TICK_RATE:
		w.step()


func test_vehicles_stop_and_infantry_walk_through() -> void:
	var w := _world()
	var ids: Array[int] = _block_gap(w)
	assert_true(ids[0] != 0 and ids[1] != 0, "the obstacles didn't fit the gap")
	var tank := _unit(w, "us_mbt", 20, 20)
	var squad := _unit(w, "us_rifle_squad", 20, 30)
	_move(w, tank, 80, 20)
	_move(w, squad, 80, 30)
	_run(w, 40)
	assert_true(squad.x > Fx.from_int(70), "infantry couldn't walk between the blocks")
	assert_true(tank.x < Fx.from_int(48), "a tank drove through tank obstacles")


func test_maps_without_obstacles_keep_one_grid() -> void:
	var w := _world()
	assert_true(w.map.vehicles == null and w.vehicle_pathfinder == null)
	var tank := _unit(w, "us_mbt", 20, 20)
	assert_true(w.pathfinder_for(tank) == w.pathfinder)
	_block_gap(w)
	assert_true(w.map.vehicles != null and w.vehicle_pathfinder != null)
	assert_true(w.pathfinder_for(tank) == w.vehicle_pathfinder)
	assert_true(w.pathfinder_for(_unit(w, "us_rifle_squad", 20, 30)) == w.pathfinder)


func test_nothing_is_built_on_top_and_buildings_still_block_vehicles() -> void:
	var w := _world()
	_block_gap(w)
	var barracks: BuildingDef = _content().get_building("kp_barracks")
	var over: Vector2i = w.footprint_origin(barracks, Fx.from_int(50), Fx.from_int(20))
	assert_false(w.can_place(barracks, over), "a building fits on top of tank obstacles")
	assert_eq(w.spawn_building(barracks, 2, over.x, over.y, true), 0)
	# A building placed after the vehicles' grid exists blocks it too.
	var hq: BuildingDef = _content().get_building("us_command_hq")
	var spot: Vector2i = w.footprint_origin(hq, Fx.from_int(80), Fx.from_int(20))
	var id: int = w.spawn_building(hq, 1, spot.x, spot.y, true)
	assert_true(id != 0)
	var cell: Vector2i = w.map.cell_of(Fx.from_int(80), Fx.from_int(20))
	assert_false(w.map.vehicles.is_passable(cell.x, cell.y), "the vehicles' grid missed a new building")


func test_destroying_the_obstacles_reopens_the_gap() -> void:
	var w := _world()
	var ids: Array[int] = _block_gap(w)
	for id: int in ids:
		w.apply_damage(w.get_entity(id), 1000000, "anti_tank", 0)
	w.step()
	var tank := _unit(w, "us_mbt", 20, 20)
	_move(w, tank, 80, 20)
	_run(w, 40)
	assert_true(tank.x > Fx.from_int(70), "the gap stayed closed to vehicles")


func _hash_with_obstacles() -> int:
	var w := _world()
	_block_gap(w)
	var tank := _unit(w, "us_mbt", 20, 20)
	_move(w, tank, 80, 20)
	_run(w, 5)
	return w.state_hash()


func _map_hash(w: SimWorld) -> int:
	var h := SimHash.new()
	w.map.write_hash(h)
	return h.value


func test_obstacles_are_hashed_and_deterministic() -> void:
	var w := _world()
	var before: int = _map_hash(w)
	_block_gap(w)
	assert_true(_map_hash(w) != before, "obstacles only vehicles see aren't in the state hash")
	assert_eq(_hash_with_obstacles(), _hash_with_obstacles())
