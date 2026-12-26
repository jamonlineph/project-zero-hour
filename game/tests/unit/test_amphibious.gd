extends TestCase
# Amphibious movement (P3-26d2): units marked "amphibious" (China's amphibious
# light tank and IFV, the Philippines' amphibious assault vehicle and the
# Haribon) cross deep water on a path grid of their own, at half speed while
# afloat. Tank obstacles and buildings still stop them; everyone else still
# goes round. Passengers get out on the nearest shore, and go down with a
# transport sunk in deep water.

const AMPHIBIOUS: PackedStringArray = ["cn_amphibious_tank", "cn_ifv", "ph_ifv", "ph_hero"]

var _db: ContentDb
var _seq: int = 0


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


## A 40 m tall strip with deep water between x = water_from_m and water_to_m,
## and (with `ford`) a dry crossing along its top edge (y 36-40 m).
func _world(width_m: int = 100, water_from_m: int = 40, water_to_m: int = 60, ford: bool = true) -> SimWorld:
	var w := SimWorld.new(7, width_m, 40)
	w.content = _content()
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	for pid: int in [1, 2]:
		w.player_team[pid] = pid
		var p: SimPlayer = w.get_player(pid)
		p.team = pid
		p.faction = "cn" if pid == 1 else "us"
	var m: SimMap = w.map
	var heights := PackedInt32Array()
	heights.resize(m.width_cells * m.height_cells)
	for cy: int in m.height_cells:
		for cx: int in m.width_cells:
			var wet: bool = cx * 2 >= water_from_m and cx * 2 < water_to_m and (not ford or cy < 18)
			heights[m.index(cx, cy)] = 0 if wet else Fx.from_int(2)
	m.set_heights(heights)
	m.block_below(Fx.from_ratio(12, 10))
	return w


func _unit(w: SimWorld, def_id: String, player: int, x_m: int, y_m: int) -> SimEntity:
	return w.get_entity(w.spawn_unit(_content().get_unit(def_id), player, Fx.from_int(x_m), Fx.from_int(y_m)))


func _cmd(w: SimWorld, c: SimCommand, player: int) -> void:
	c.player_id = player
	_seq += 1
	c.seq = _seq
	c.tick = w.tick
	w.queue_command(c)


func _move(w: SimWorld, units: Array[SimEntity], x_m: int, y_m: int) -> void:
	var ids: Array[int] = []
	for u: SimEntity in units:
		ids.append(u.id)
	_cmd(w, SimCommand.make_move(ids, Fx.from_int(x_m), Fx.from_int(y_m)), units[0].player_id)


func _run(w: SimWorld, seconds: int) -> void:
	for i: int in seconds * SimWorld.TICK_RATE:
		w.step()


func _near(e: SimEntity, x_m: int, y_m: int, within_m: int) -> bool:
	return Fx.length(e.x - Fx.from_int(x_m), e.y - Fx.from_int(y_m)) <= Fx.from_int(within_m)


func _length(path: Array[Vector2i], from: Vector2i) -> int:
	var total: int = 0
	var at: Vector2i = from
	for p: Vector2i in path:
		total += Fx.length(p.x - at.x, p.y - at.y)
		at = p
	return total


func test_only_the_four_amphibious_units_are_marked() -> void:
	for id: String in _content().units:
		assert_eq(_content().get_unit(id).amphibious, AMPHIBIOUS.has(id), id)
	assert_eq(_content().get_unit("cn_ifv").name, "Amphibious IFV")
	assert_eq(_content().rules.amphibious_water_speed_percent, 50)


func test_they_swim_straight_across_while_tanks_go_round_by_the_ford() -> void:
	var w := _world()
	var tank := _unit(w, "cn_mbt", 1, 20, 14)
	assert_true(w.amphibious_pathfinder == null, "a grid was made before any amphibious unit came")
	var boat := _unit(w, "cn_amphibious_tank", 1, 20, 10)
	assert_true(boat.amphibious and not tank.amphibious)
	assert_true(w.amphibious_pathfinder != null, "no amphibious grid on a map with water")
	assert_true(w.pathfinder_for(boat) == w.amphibious_pathfinder)
	assert_true(w.pathfinder_for(tank) == w.pathfinder)
	_move(w, [boat, tank], 80, 12)   # one group order: they can't share a path
	var boat_wet: bool = false
	var tank_wet: bool = false
	var tank_top: int = 0
	for i: int in 30 * SimWorld.TICK_RATE:
		w.step()
		boat_wet = boat_wet or w.map.is_water_at(boat.x, boat.y)
		tank_wet = tank_wet or w.map.is_water_at(tank.x, tank.y)
		tank_top = maxi(tank_top, tank.y)
	assert_true(boat_wet, "the amphibious tank never went into the water")
	assert_false(tank_wet, "a main battle tank drove into deep water")
	assert_true(tank_top > Fx.from_int(34), "the tank didn't go round by the ford")
	assert_true(_near(boat, 80, 12, 6), "the amphibious tank didn't get across")
	assert_true(_near(tank, 80, 12, 6), "the tank didn't get across")


func test_they_are_half_as_fast_afloat() -> void:
	var w := _world()
	var dry := _unit(w, "cn_amphibious_tank", 1, 4, 6)
	var wet := _unit(w, "cn_amphibious_tank", 1, 42, 20)
	_move(w, [dry], 36, 6)
	_move(w, [wet], 58, 20)
	_run(w, 2)
	var dry_moved: int = dry.x - Fx.from_int(4)
	var wet_moved: int = wet.x - Fx.from_int(42)
	assert_true(w.map.is_water_at(wet.x, wet.y), "the swimmer left the water")
	assert_true(dry_moved > Fx.from_int(8), "the tank on land barely moved")
	assert_true(wet_moved * 100 >= dry_moved * 40 and wet_moved * 100 <= dry_moved * 60,
			"afloat it went %d against %d on land" % [wet_moved, dry_moved])


func test_maps_without_water_make_no_amphibious_grid() -> void:
	var w := SimWorld.new(3, 60, 60)
	w.content = _content()
	w.rules = _content().rules
	var boat := w.get_entity(w.spawn_unit(_content().get_unit("ph_ifv"), 1, Fx.from_int(10), Fx.from_int(10)))
	assert_true(w.map.amphibious == null and w.amphibious_pathfinder == null)
	assert_true(w.pathfinder_for(boat) == w.pathfinder)


func test_tank_obstacles_and_buildings_still_stop_them() -> void:
	# Tank obstacles placed before the first amphibious unit arrives...
	var w := _world()
	var blocks: BuildingDef = _content().get_building("cn_tank_obstacles")
	var o: Vector2i = w.footprint_origin(blocks, Fx.from_int(20), Fx.from_int(20))
	var first: int = w.spawn_building(blocks, 1, o.x, o.y, true)
	assert_true(first > 0)
	_unit(w, "cn_ifv", 1, 10, 10)
	var amph: SimMap = w.map.amphibious
	assert_false(amph.is_passable(o.x, o.y), "an amphibious vehicle drives through tank obstacles")
	var water: Vector2i = w.map.cell_of(Fx.from_int(50), Fx.from_int(10))
	assert_true(amph.is_passable(water.x, water.y), "deep water is closed to amphibious units")
	assert_false(w.map.is_passable(water.x, water.y), "deep water opened for everyone")
	assert_eq(amph.blocked_count(), w.map.blocked_count() - w.map.water_count())
	# ...and obstacles and buildings placed after it.
	var o2: Vector2i = w.footprint_origin(blocks, Fx.from_int(80), Fx.from_int(20))
	assert_true(w.spawn_building(blocks, 1, o2.x, o2.y, true) > 0)
	assert_false(amph.is_passable(o2.x, o2.y), "a later tank obstacle doesn't stop amphibious units")
	var plant: BuildingDef = _content().get_building("cn_power_plant")
	var o3: Vector2i = w.footprint_origin(plant, Fx.from_int(80), Fx.from_int(6))
	var plant_id: int = w.spawn_building(plant, 1, o3.x, o3.y, true)
	assert_true(plant_id > 0)
	assert_false(amph.is_passable(o3.x, o3.y), "a building doesn't stop amphibious units")
	w.map.clear_footprint(plant_id)
	assert_true(amph.is_passable(o3.x, o3.y), "a building's cells stayed shut after it was gone")


func test_passengers_get_out_on_the_nearest_shore() -> void:
	var w := _world()
	var ifv := _unit(w, "cn_ifv", 1, 30, 10)
	var squad := _unit(w, "cn_infantry_squad", 1, 30, 16)
	_cmd(w, SimCommand.make_garrison([squad.id], ifv.id), 1)
	_run(w, 4)
	assert_eq(squad.inside_id, ifv.id, "the squad didn't board")
	_move(w, [ifv], 50, 10)
	_run(w, 10)
	assert_true(w.map.is_water_at(ifv.x, ifv.y), "the IFV didn't swim out")
	_cmd(w, SimCommand.make_unload(ifv.id), 1)
	_run(w, 1)
	assert_eq(squad.inside_id, 0, "the squad stayed aboard with the shore 10 m away")
	assert_true(w.map.is_passable(SimMap.cell_coord(squad.x), SimMap.cell_coord(squad.y)),
			"the squad got out into the water")


func test_with_no_shore_in_reach_they_stay_aboard() -> void:
	var w := _world(140, 20, 120, false)
	var ifv := _unit(w, "cn_ifv", 1, 10, 10)
	var squad := _unit(w, "cn_infantry_squad", 1, 10, 16)
	_cmd(w, SimCommand.make_garrison([squad.id], ifv.id), 1)
	_run(w, 4)
	assert_eq(squad.inside_id, ifv.id, "the squad didn't board")
	_move(w, [ifv], 70, 10)
	_run(w, 25)
	assert_true(_near(ifv, 70, 10, 3), "the IFV didn't reach the middle of the lake")
	_cmd(w, SimCommand.make_unload(ifv.id), 1)
	_run(w, 1)
	assert_eq(squad.inside_id, ifv.id, "the squad got out in the middle of a lake")


func test_a_transport_sunk_in_deep_water_takes_everyone_down() -> void:
	var w := _world()
	var ifv := _unit(w, "ph_ifv", 1, 30, 10)
	var squad := _unit(w, "ph_rifle_squad", 1, 30, 16)
	_cmd(w, SimCommand.make_garrison([squad.id], ifv.id), 1)
	_run(w, 4)
	assert_eq(squad.inside_id, ifv.id, "the squad didn't board")
	_move(w, [ifv], 50, 10)
	_run(w, 10)
	assert_true(w.map.is_water_at(ifv.x, ifv.y), "the vehicle didn't swim out")
	w.apply_damage(ifv, 1000000, "anti_tank", 0)
	_run(w, 1)
	assert_true(squad.dead, "a squad survived its transport sinking in deep water")


func test_on_riverside_they_cross_away_from_the_bridges() -> void:
	var sc: Dictionary = {"id": "t", "map": "riverside", "spawns": [],
		"players": [{"id": 1, "team": 1, "faction": "cn"}, {"id": 2, "team": 2, "faction": "ph"}]}
	var w: SimWorld = MatchSetup.build_from(_content(), sc, 3)
	w.spawn_unit(_content().get_unit("cn_amphibious_tank"), 1, Fx.from_int(36), Fx.from_int(128))
	assert_true(w.amphibious_pathfinder != null)
	var from := Vector2i(Fx.from_int(100), Fx.from_int(128))
	var by_land: Array[Vector2i] = w.pathfinder.find_path(from.x, from.y, Fx.from_int(156), Fx.from_int(128))
	var by_water: Array[Vector2i] = w.amphibious_pathfinder.find_path(from.x, from.y, Fx.from_int(156), Fx.from_int(128))
	assert_false(by_land.is_empty() or by_water.is_empty())
	assert_true(_length(by_water, from) + Fx.from_int(40) < _length(by_land, from),
			"swimming saves no ground: %d m against %d m" % [Fx.round_to_int(_length(by_water, from)), Fx.round_to_int(_length(by_land, from))])


func test_every_map_with_water_opens_all_of_it() -> void:
	var maps: int = 0
	for id: String in _content().maps:
		var m: SimMap = _content().get_map(id).make_sim_map()
		if not m.has_water():
			assert_false(m.make_amphibious(), id)
			continue
		maps += 1
		assert_true(m.make_amphibious(), id)
		assert_eq(m.amphibious.blocked_count(), m.blocked_count() - m.water_count(), id)
	assert_true(maps >= 7, "only %d maps have water" % maps)


func _crossing_hash() -> int:
	var w := _world()
	var group: Array[SimEntity] = [_unit(w, "cn_amphibious_tank", 1, 20, 8), _unit(w, "cn_ifv", 1, 20, 12),
		_unit(w, "cn_mbt", 1, 20, 16), _unit(w, "ph_hero", 1, 24, 10)]
	_move(w, group, 80, 12)
	_run(w, 15)
	return w.state_hash()


func test_crossing_is_deterministic() -> void:
	assert_eq(_crossing_hash(), _crossing_hash())
