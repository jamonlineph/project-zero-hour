class_name MapGround
extends RefCounted
## The look of the ground in the map editor (P4-17b): painted rectangles of
## dirt, rock or mud, and roads. Scenery only (the sim never reads them), saved
## as "ground_paint_m" and "roads_m". Mirrored across the middle like
## everything else while the document's mirror is on. Part of MapDoc, like
## MapTerrain.

const LAYERS: Array[String] = ["dirt", "rock", "mud"]
const ROAD_WIDTH_M: int = 8
const ERASE_REACH_M: float = 6.0

var paints: Array[Dictionary] = []   ## {"rect": Rect2i, "layer": String}
var roads: Array = []                ## [[width_m, x1, y1, x2, y2, ...]] as map.json holds them


func add_paint(r: Rect2i, layer: String, mirrored: Rect2i = Rect2i()) -> void:
	if r.size.x <= 0 or r.size.y <= 0 or not LAYERS.has(layer):
		return
	paints.append({"rect": r, "layer": layer})
	if mirrored.size.x > 0 and mirrored != r:
		paints.append({"rect": mirrored, "layer": layer})


## A straight road from a to b (meters); `mirror_size` > 0 adds its mirror
## across x = mirror_size / 2.
func add_road(a: Vector2i, b: Vector2i, mirror_size: int = 0) -> void:
	if a == b:
		return
	roads.append([ROAD_WIDTH_M, a.x, a.y, b.x, b.y])
	if mirror_size > 0:
		var ma := Vector2i(mirror_size - a.x, a.y)
		var mb := Vector2i(mirror_size - b.x, b.y)
		if ma != a or mb != b:
			roads.append([ROAD_WIDTH_M, ma.x, ma.y, mb.x, mb.y])


## Removes the paint under `p` and any road passing within reach of it.
func erase_at(p: Vector2i) -> bool:
	var before: int = paints.size() + roads.size()
	paints.assign(paints.filter(func(d: Dictionary) -> bool: return not (d["rect"] as Rect2i).has_point(p)))
	roads = roads.filter(func(r: Array) -> bool: return not _road_near(r, Vector2(p)))
	return paints.size() + roads.size() < before


static func _road_near(r: Array, p: Vector2) -> bool:
	for i: int in range(1, r.size() - 2, 2):
		var a := Vector2(float(r[i]), float(r[i + 1]))
		var b := Vector2(float(r[i + 2]), float(r[i + 3]))
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) <= float(r[0]) * 0.5 + ERASE_REACH_M * 0.5:
			return true
	return false


## Drops what no longer fits a smaller map.
func resize(size_m: int) -> void:
	var bounds := Rect2i(0, 0, size_m, size_m)
	paints.assign(paints.filter(func(d: Dictionary) -> bool: return bounds.encloses(d["rect"])))
	roads = roads.filter(func(r: Array) -> bool:
		for i: int in range(1, r.size(), 2):
			if not bounds.has_point(Vector2i(int(r[i]), int(r[i + 1]))):
				return false
		return true)


func write_json(d: Dictionary) -> void:
	if not paints.is_empty():
		d["ground_paint_m"] = paints.map(func(p: Dictionary) -> Array:
			var r: Rect2i = p["rect"]
			return [r.position.x, r.position.y, r.size.x, r.size.y, p["layer"]])
	if not roads.is_empty():
		d["roads_m"] = roads.duplicate(true)


static func from_json(d: Dictionary) -> MapGround:
	var g := MapGround.new()
	for p: Variant in d.get("ground_paint_m", []):
		if p is Array and (p as Array).size() == 5:
			g.add_paint(Rect2i(int(p[0]), int(p[1]), int(p[2]), int(p[3])), str(p[4]))
	g.roads = (d.get("roads_m", []) as Array).duplicate(true)
	return g


## Puts the paint and roads on a MapDef (for checks and play without a restart).
func apply(m: MapDef) -> void:
	for p: Dictionary in paints:
		m.ground_paint.append(p.duplicate())
	for r: Variant in roads:
		var road: Dictionary = MapLoader.road_of(r)
		if not road.is_empty():
			m.roads.append(road)
