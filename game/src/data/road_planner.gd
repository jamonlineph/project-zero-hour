class_name RoadPlanner
extends RefCounted
## Plans a map's roads (P4-17): a main road between opposing start
## positions (and between allies on four- and six-start maps), and a lane from each town to the
## nearest start, along the paths a vehicle would drive (the sim's pathfinder,
## read only), so roads go round rocks and houses and cross rivers on the
## bridges. Scenery only: the sim never reads roads. Used by
## tests/tools/make_roads.gd (tools/gen_roads.sh).

const MAIN_WIDTH_M: int = 8
const TOWN_WIDTH_M: int = 6
const TOWN_GAP_M: float = 30.0   ## houses closer than this are one town


## [[width_m, x1, y1, x2, y2, ...], ...] in whole meters, as map.json holds them.
static func plan(content: ContentDb, def: MapDef) -> Array:
	return plan_map(content, def)


## The same for any map, in the content or not (the map editor's, P4-17b).
static func plan_map(content: ContentDb, def: MapDef) -> Array:
	var world: SimWorld = MatchSetup.build_on(content, def, {"id": "roads", "map": def.id, "victory": "none"}, 1)
	var finder := Pathfinder.new(world.map)
	var starts: Array[Vector2i] = []
	for p: Vector2i in def.start_positions:
		starts.append(Vector2i(Fx.from_int(p.x), Fx.from_int(p.y)))
	var out: Array = []
	# Player n's opponent is n + 1 (the skirmish map rule); allies are n and
	# n + 2 (one side of a 2v2 or 3v3 map, P4-24).
	var pairs: Array[Vector2i] = []
	for i: int in range(0, starts.size() - 1, 2):
		pairs.append(Vector2i(i, i + 1))
	for i: int in range(0, starts.size() - 2):
		pairs.append(Vector2i(i, i + 2))
	for pair: Vector2i in pairs:
		if pair.y < starts.size():
			out.append(_road(finder, starts[pair.x], starts[pair.y], MAIN_WIDTH_M))
	for town: Vector2 in towns(def):
		var at := Vector2i(Fx.from_int(int(town.x)), Fx.from_int(int(town.y)))
		var nearest: Vector2i = starts[0] if not starts.is_empty() else at
		for s: Vector2i in starts:
			if (s - at).length_squared() < (nearest - at).length_squared():
				nearest = s
		out.append(_road(finder, at, nearest, TOWN_WIDTH_M))
	return out.filter(func(r: Array) -> bool: return r.size() >= 5)


static func _road(finder: Pathfinder, from: Vector2i, to: Vector2i, width: int) -> Array:
	var start: Vector2i = finder.nearest_open_point(from.x, from.y)
	var road: Array = [width, Fx.floor_to_int(start.x), Fx.floor_to_int(start.y)]
	for w: Vector2i in finder.find_path(start.x, start.y, to.x, to.y):
		road.append(Fx.floor_to_int(w.x))
		road.append(Fx.floor_to_int(w.y))
	return road


## The middle of each group of two or more houses (meters).
static func towns(def: MapDef) -> Array[Vector2]:
	var groups: Array[Array] = []   # [middle, count]
	for r: PackedInt32Array in def.civilian_buildings_m:
		var c := Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)
		var joined: bool = false
		for g: Array in groups:
			if (g[0] as Vector2).distance_to(c) < TOWN_GAP_M:
				g[1] = int(g[1]) + 1
				g[0] = (g[0] as Vector2).lerp(c, 1.0 / float(g[1]))
				joined = true
				break
		if not joined:
			groups.append([c, 1])
	var out: Array[Vector2] = []
	for g: Array in groups:
		if int(g[1]) >= 2:
			out.append(g[0])
	return out
