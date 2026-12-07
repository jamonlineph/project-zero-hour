class_name DressingView
extends Node3D
## Town and roadside dressing (map dressing, P4-19), so a town reads as a
## place, not as boxes: power poles with straight wires along the main
## roads, cars parked by the town houses (some of them burnt-out wrecks), and
## low fences round the houses' yards (mud-brick walls in the desert).
## Decoration only: the sim never sees it and units drive through it. Placed
## by a generator seeded with the map id, so a map always looks the same; one
## MultiMesh per kind, so it costs a few draw calls; fog materials darken it
## like the ground.

const POLE_SPACING_M: float = 26.0
const POLE_OFFSET_M: float = 3.0     ## beyond the road's edge
const POLE_HEIGHT_M: float = 7.0
const BASE_CLEAR_M: float = 32.0     ## no dressing this close to a start position
const CARS_PER_TOWN: int = 6
const WRECK_CHANCE: float = 0.3
const FENCE_CHANCE: float = 0.6
const CAR_COLORS: Array[Color] = [Color(0.62, 0.12, 0.10), Color(0.85, 0.85, 0.82), Color(0.18, 0.28, 0.45),
	Color(0.22, 0.22, 0.24), Color(0.55, 0.52, 0.40), Color(0.25, 0.40, 0.28)]
const WRECK_COLOR := Color(0.14, 0.12, 0.11)
const POLE_COLOR := Color(0.34, 0.26, 0.19)
const WIRE_COLOR := Color(0.07, 0.07, 0.07)

var counts: Dictionary[String, int] = {}   ## kind -> instances (tests)
var spots: Dictionary[String, Array] = {}  ## kind -> transforms (tests; headless MultiMeshes keep none)
var _def: MapDef
var _ground: Callable


## `ground` is the terrain height function (TerrainView.height_at).
func build(def: MapDef, fog: FogOfWar, ground: Callable) -> void:
	name = "Dressing"
	_def = def
	_ground = ground
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(def.id + "/dressing")
	var poles: Array[Transform3D] = []
	var wires: Array[Transform3D] = []
	for road: Dictionary in def.roads:
		if float(road["width"]) >= RoadPlanner.MAIN_WIDTH_M:
			_poles_along(road, poles, wires)
	var cars: Array[Transform3D] = []
	var car_colors: Array[Color] = []
	for town: Vector2 in RoadPlanner.towns(def):
		_park_cars(town, rng, cars, car_colors)
	var fences: Array[Transform3D] = []
	for h: PackedInt32Array in def.civilian_buildings_m:
		if rng.randf() < FENCE_CHANCE:
			_fence(h, rng, fences)
	var pal: Dictionary = Biomes.palette(def.biome)
	var desert: bool = pal.get("base_layer", "") == "sand"
	_add("Poles", _pole_mesh(), poles, [], fog, POLE_COLOR)
	_add("Wires", _box(Vector3(1.0, 0.1, 0.1)), wires, [], fog, WIRE_COLOR)
	_add("Cars", _car_mesh(), cars, car_colors, fog, Color.WHITE)
	_add("Fences", _box(Vector3(1.0, 1.1 if desert else 0.9, 0.3 if desert else 0.08)), fences, [], fog,
		(pal["walls"] as Array)[1] if desert else POLE_COLOR.lightened(0.15))


## Poles every POLE_SPACING_M along the road's right side, wired top to top.
func _poles_along(road: Dictionary, poles: Array[Transform3D], wires: Array[Transform3D]) -> void:
	var pts: PackedVector2Array = road["points"]
	var side: float = float(road["width"]) * 0.5 + POLE_OFFSET_M
	var carry: float = POLE_SPACING_M * 0.5
	var last: Vector3 = Vector3.INF
	for i: int in pts.size() - 1:
		var seg: Vector2 = pts[i + 1] - pts[i]
		var length: float = seg.length()
		if length < 0.01:
			continue
		var dir: Vector2 = seg / length
		var right := Vector2(-dir.y, dir.x)
		var t: float = carry
		while t < length:
			var p: Vector2 = pts[i] + dir * t + right * side
			if clear(p, 1.0):
				var top := Vector3(p.x, _ground.call(p.x, p.y) + POLE_HEIGHT_M, p.y)
				poles.append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), top - Vector3(0.0, POLE_HEIGHT_M, 0.0)))
				if last != Vector3.INF and last.distance_to(top) < POLE_SPACING_M * 1.6:
					wires.append(_span(last, top))
				last = top
			else:
				last = Vector3.INF   # no wire across a gap
			t += POLE_SPACING_M
		carry = t - length


## A unit box stretched from a to b.
static func _span(a: Vector3, b: Vector3) -> Transform3D:
	var d: Vector3 = b - a
	var x: Vector3 = d.normalized()
	var z: Vector3 = x.cross(Vector3.UP).normalized()
	var y: Vector3 = z.cross(x)
	return Transform3D(Basis(x * d.length(), y, z), (a + b) * 0.5)


## A few cars by the houses of a town, along a house's side, some wrecked.
func _park_cars(town: Vector2, rng: RandomNumberGenerator, cars: Array[Transform3D], colors: Array[Color]) -> void:
	var placed: int = 0
	for h: PackedInt32Array in _def.civilian_buildings_m:
		if placed >= CARS_PER_TOWN:
			return
		var c := Vector2(h[0] + h[2] * 0.5, h[1] + h[3] * 0.5)
		if c.distance_to(town) > RoadPlanner.TOWN_GAP_M or rng.randf() < 0.35:
			continue
		var along_x: bool = h[2] >= h[3]
		var offset: float = (h[3] if along_x else h[2]) * 0.5 + 3.0
		var sign: float = 1.0 if rng.randf() < 0.5 else -1.0
		var p: Vector2 = c + (Vector2(0.0, offset * sign) if along_x else Vector2(offset * sign, 0.0))
		p += (Vector2(1.0, 0.0) if along_x else Vector2(0.0, 1.0)) * rng.randf_range(-2.0, 2.0)
		if not clear(p, 0.0):
			continue
		var yaw: float = (PI * 0.5 if along_x else 0.0) + rng.randf_range(-0.15, 0.15)
		var wreck: bool = rng.randf() < WRECK_CHANCE
		var basis := Basis(Vector3.UP, yaw)
		if wreck:
			basis = basis * Basis(Vector3.FORWARD, rng.randf_range(-0.15, 0.15)) * Basis(Vector3.UP, rng.randf_range(-0.6, 0.6))
		cars.append(Transform3D(basis, Vector3(p.x, _ground.call(p.x, p.y), p.y)))
		colors.append(WRECK_COLOR if wreck else CAR_COLORS[rng.randi() % CAR_COLORS.size()])
		placed += 1


## A yard fence: a run along one long side of the house, 3 m out, with short returns.
func _fence(h: PackedInt32Array, rng: RandomNumberGenerator, out: Array[Transform3D]) -> void:
	var along_x: bool = h[2] >= h[3]
	var sign: float = 1.0 if rng.randf() < 0.5 else -1.0
	var c := Vector2(h[0] + h[2] * 0.5, h[1] + h[3] * 0.5)
	var half_long: float = (h[2] if along_x else h[3]) * 0.5 + 2.0
	var out_by: float = (h[3] if along_x else h[2]) * 0.5 + 4.0
	var axis := Vector2(1.0, 0.0) if along_x else Vector2(0.0, 1.0)
	var norm := Vector2(0.0, sign) if along_x else Vector2(sign, 0.0)
	var a: Vector2 = c - axis * half_long + norm * out_by
	var b: Vector2 = c + axis * half_long + norm * out_by
	for seg: Array in [[a, b], [a, a - norm * 3.0], [b, b - norm * 3.0]]:
		var p: Vector2 = seg[0]
		var q: Vector2 = seg[1]
		if clear(p.lerp(q, 0.5), 0.0) and clear(p, 0.0) and clear(q, 0.0):
			var y: float = _ground.call((p.x + q.x) * 0.5, (p.y + q.y) * 0.5)
			out.append(_span(Vector3(p.x, y + 0.45, p.y), Vector3(q.x, y + 0.45, q.y)))


## True where dressing may stand: on the map, dry, off the roads (by
## `road_margin`), clear of bases, obstacles, houses, bridges and sites.
func clear(p: Vector2, road_margin: float) -> bool:
	if p.x < 2.0 or p.y < 2.0 or p.x > _def.width_m - 2.0 or p.y > _def.height_m - 2.0:
		return false
	if _def.has_water() and _def.height_at_m(p.x, p.y) < _def.water_level_cm / 100.0 + 0.3:
		return false
	for s: Vector2i in _def.start_positions:
		if p.distance_to(Vector2(s)) < BASE_CLEAR_M:
			return false
	for site: PackedInt32Array in _def.supply_sites:
		if p.distance_to(Vector2(site[0], site[1])) < 8.0:
			return false
	for rects: Array in [_def.obstacles_m, _def.civilian_buildings_m, _def.bridges_m]:
		for r: PackedInt32Array in rects:
			if Rect2(r[0] - 1.0, r[1] - 1.0, r[2] + 2.0, r[3] + 2.0).has_point(p):
				return false
	return not PropsView.on_road(_def, p, road_margin) if road_margin > 0.0 else true


func _add(kind: String, mesh: Mesh, list: Array[Transform3D], colors: Array[Color], fog: FogOfWar, color: Color) -> void:
	counts[kind] = list.size()
	spots[kind] = list.duplicate()
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i: int in list.size():
		mm.set_instance_transform(i, list[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = kind
	mi.multimesh = mm
	if fog != null:
		var mat: ShaderMaterial = fog.make_material(color)
		mat.set_shader_parameter("use_vertex_color", mm.use_colors)   # each car its own color
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


## A wooden pole with a crossarm at the top (its foot at the origin).
static func _pole_mesh() -> Mesh:
	var st := SurfaceTool.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.1
	shaft.bottom_radius = 0.14
	shaft.height = POLE_HEIGHT_M
	shaft.radial_segments = 6
	st.append_from(shaft, 0, Transform3D(Basis(), Vector3(0.0, POLE_HEIGHT_M * 0.5, 0.0)))
	st.append_from(_box(Vector3(1.8, 0.14, 0.14)), 0, Transform3D(Basis(), Vector3(0.0, POLE_HEIGHT_M - 0.4, 0.0)))
	return st.commit()


## A small car: body and cabin, wheels hinted by a dark skirt (its foot at the origin).
static func _car_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.append_from(_box(Vector3(1.8, 0.65, 4.2)), 0, Transform3D(Basis(), Vector3(0.0, 0.62, 0.0)))
	st.append_from(_box(Vector3(1.6, 0.55, 2.1)), 0, Transform3D(Basis(), Vector3(0.0, 1.2, -0.25)))
	st.append_from(_box(Vector3(1.86, 0.32, 3.6)), 0, Transform3D(Basis(), Vector3(0.0, 0.25, 0.0)))
	return st.commit()
