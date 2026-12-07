class_name TerrainLayers
extends RefCounted
## Which ground layers each terrain vertex shows (terrain pass 2, P4-17), for
## terrain_layers.gdshader. Over the biome's base (grass, sand or snow):
## - rock on steep slopes and cliff faces;
## - dirt in hollows, in worn patches, round each start position (where the
##   base stands) and round supply fields (truck tracks);
## - wet earth on banks just above the water;
## - gravel roads along the map's roads (MapDef.roads), with their ruts
##   running along the road;
## - the map's ground patches (a salt flat) in their own colors;
## - ground painted in the map editor: dirt, rock or mud (P4-17b).
## Computed once when the terrain is built; view only.

const SHADER: Shader = preload("res://src/view/terrain_layers.gdshader")
const TEXTURE_DIR: String = "res://assets/textures/terrain/"
const START_PAD_M := Vector2(18.0, 34.0)     ## fully worn within x, fading out by y
const SUPPLY_WORN_M := Vector2(6.0, 16.0)
const WET_ABOVE_M: float = 0.6               ## banks are wet up to this far above the water
const PATCH_EDGE_M: float = 14.0
const ROAD_EDGE_M: float = 1.4               ## a road's edge fades over this
const PAINT_EDGE_M: float = 3.0              ## painted ground (P4-17b) fades out over this
const MAX_PATCH_COLORS: int = 4


## Per vertex, for the grid of `xs` by `zs` (row by row):
## "weights" (dirt, rock, road, wet), "road" (across 0..1, along in widths),
## "patch" (weight, color index).
static func compute(def: MapDef, xs: PackedFloat32Array, zs: PackedFloat32Array) -> Dictionary:
	var cols: int = xs.size()
	var count: int = cols * zs.size()
	var weights := PackedColorArray()
	weights.resize(count)
	var road_uv := PackedVector2Array()
	road_uv.resize(count)
	var patch := PackedVector2Array()
	patch.resize(count)
	var low: float = INF
	var high: float = -INF
	for v: int in def.heights_cm:
		low = minf(low, v / 100.0)
		high = maxf(high, v / 100.0)
	var worn_max: float = float(Biomes.palette(def.biome).get("worn", 0.5))   # how much bare ground shows
	var rocky: bool = Biomes.palette(def.biome)["obstacle"] != "trees"
	var painted: Dictionary = {"dirt": [] as Array[PackedInt32Array], "rock": [] as Array[PackedInt32Array],
		"mud": [] as Array[PackedInt32Array]}
	for paint: Dictionary in def.ground_paint:
		var r: Rect2i = paint["rect"]
		(painted[str(paint["layer"])] as Array[PackedInt32Array]).append(PackedInt32Array([r.position.x, r.position.y, r.size.x, r.size.y]))
	var worn := FastNoiseLite.new()
	worn.seed = hash(def.id)
	worn.frequency = 0.025
	for j: int in zs.size():
		for i: int in cols:
			var x: float = xs[i]
			var z: float = zs[j]
			var y: float = def.height_at_m(x, z)
			var dx: float = def.height_at_m(x + 1.0, z) - def.height_at_m(x - 1.0, z)
			var dz: float = def.height_at_m(x, z + 1.0) - def.height_at_m(x, z - 1.0)
			var slope: float = clampf(Vector2(dx, dz).length() / 2.0, 0.0, 1.0)   # rise per meter
			var rock: float = smoothstep(0.25, 0.6, slope)
			var dirt: float = clampf((worn.get_noise_2d(x, z) - 0.3) * 2.0, 0.0, worn_max)
			if high - low > 0.1:
				dirt = maxf(dirt, (1.0 - smoothstep(0.0, 0.3, (y - low) / (high - low))) * 0.6)
			for s: Vector2i in def.start_positions:
				dirt = maxf(dirt, 1.0 - smoothstep(START_PAD_M.x, START_PAD_M.y, Vector2(x - s.x, z - s.y).length()))
			for site: PackedInt32Array in def.supply_sites:
				dirt = maxf(dirt, 0.8 * (1.0 - smoothstep(SUPPLY_WORN_M.x, SUPPLY_WORN_M.y, Vector2(x - site[0], z - site[1]).length())))
			var wet: float = 0.0
			if def.has_water():
				wet = 1.0 - smoothstep(0.0, WET_ABOVE_M, y - def.water_level_cm / 100.0)
			if rocky:   # bare rock under boulders and mesas (P4-19)
				rock = maxf(rock, _inside(def.obstacles_m, x, z, 2.0))
			if not def.ground_paint.is_empty():   # painted in the map editor (P4-17b)
				dirt = maxf(dirt, _inside(painted["dirt"], x, z, PAINT_EDGE_M))
				rock = maxf(rock, _inside(painted["rock"], x, z, PAINT_EDGE_M))
				wet = maxf(wet, _inside(painted["mud"], x, z, PAINT_EDGE_M))
			var k: int = j * cols + i
			weights[k] = Color(dirt, rock, 0.0, wet)
			patch[k] = _patch(def, x, z)
	for road: Dictionary in def.roads:
		_paint_road(road, xs, zs, weights, road_uv)
	return {"weights": weights, "road": road_uv, "patch": patch}


## 1 inside any of `rects` [x, y, w, h], fading to 0 `edge` meters outside.
static func _inside(rects: Array[PackedInt32Array], x: float, z: float, edge: float) -> float:
	var best: float = 0.0
	for r: PackedInt32Array in rects:
		var out_x: float = maxf(maxf(r[0] - x, x - (r[0] + r[2])), 0.0)
		var out_z: float = maxf(maxf(r[1] - z, z - (r[1] + r[3])), 0.0)
		if out_x <= edge and out_z <= edge:
			best = maxf(best, 1.0 - smoothstep(0.0, edge, Vector2(out_x, out_z).length()))
	return best


## The strongest ground patch at (x, z): (weight, its color's index).
static func _patch(def: MapDef, x: float, z: float) -> Vector2:
	var best := Vector2.ZERO
	for n: int in mini(def.ground_patches.size(), MAX_PATCH_COLORS):
		var r: Rect2i = def.ground_patches[n]["rect"]
		var out_x: float = maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
		var out_z: float = maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
		var w: float = 1.0 - smoothstep(0.0, PATCH_EDGE_M, Vector2(out_x, out_z).length())
		if w > best.x:
			best = Vector2(w, n)
	return best


## Paints one road: each vertex near a segment gets the road's weight and its
## coordinates across and along the road (for the ruts).
static func _paint_road(road: Dictionary, xs: PackedFloat32Array, zs: PackedFloat32Array,
		weights: PackedColorArray, road_uv: PackedVector2Array) -> void:
	var pts: PackedVector2Array = road["points"]
	var width: float = road["width"]
	var reach: float = width * 0.5 + ROAD_EDGE_M + 2.5   # a ring beyond the edge gets coordinates too
	var cols: int = xs.size()
	var along_start: float = 0.0
	for s: int in pts.size() - 1:
		var a: Vector2 = pts[s]
		var b: Vector2 = pts[s + 1]
		var seg: Vector2 = b - a
		var length: float = seg.length()
		if length < 0.01:
			continue
		var dir: Vector2 = seg / length
		var i0: int = _index_of(minf(a.x, b.x) - reach, cols)
		var i1: int = _index_of(maxf(a.x, b.x) + reach, cols)
		var j0: int = _index_of(minf(a.y, b.y) - reach, zs.size())
		var j1: int = _index_of(maxf(a.y, b.y) + reach, zs.size())
		for j: int in range(j0, j1 + 1):
			for i: int in range(i0, i1 + 1):
				var rel := Vector2(xs[i], zs[j]) - a
				var t: float = clampf(rel.dot(dir), 0.0, length)
				var across: float = rel.x * dir.y - rel.y * dir.x
				var dist: float = (rel - dir * t).length()
				var w: float = 1.0 - smoothstep(width * 0.5 - ROAD_EDGE_M, width * 0.5 + ROAD_EDGE_M * 0.5, dist)
				var k: int = j * cols + i
				var c: Color = weights[k]
				# The ring just outside gets the road's coordinates too (with no
				# weight), so a triangle on the edge doesn't squeeze the texture.
				if w > c.b or (c.b == 0.0 and dist < reach and road_uv[k] == Vector2.ZERO):
					if w > c.b:
						weights[k] = Color(c.r * (1.0 - w), c.g * (1.0 - w * 0.7), w, c.a)   # the road covers dirt and most rock
					road_uv[k] = Vector2(clampf(across / width + 0.5, 0.0, 1.0), (along_start + t) / width)
		along_start += length


## The grid index nearest meter `m` (grid lines at 0, 1, 3, 5, ..., size).
static func _index_of(m: float, count: int) -> int:
	return clampi(int((m + 1.0) * 0.5), 0, count - 1)


## The terrain's material for `def`'s biome, under the fog.
static func material(def: MapDef, fog: FogOfWar) -> ShaderMaterial:
	var pal: Dictionary = Biomes.palette(def.biome)
	var mat: ShaderMaterial = fog.make_material(Color.WHITE, SHADER) if fog != null else ShaderMaterial.new()
	mat.shader = SHADER
	var names: Dictionary = {"base_layer": pal.get("base_layer", "grass"), "dirt_layer": "dirt",
		"rock_layer": "rock", "road_layer": "road"}
	for param: String in names:
		var path: String = TEXTURE_DIR + str(names[param]) + ".png"
		if ResourceLoader.exists(path):
			mat.set_shader_parameter(param, load(path))
	for tint: String in ["base_tint", "dirt_tint", "rock_tint", "road_tint"]:
		var c: Color = pal.get(tint, Color.WHITE)
		mat.set_shader_parameter(tint, Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("wet_color", pal["mud"])
	var colors: Array[Vector4] = []
	for n: int in MAX_PATCH_COLORS:
		var c: Color = Color.html(str(def.ground_patches[n]["color"])) if n < def.ground_patches.size() else Color.WHITE
		colors.append(Vector4(c.r, c.g, c.b, 1.0))
	mat.set_shader_parameter("patch_colors", colors)
	return mat
