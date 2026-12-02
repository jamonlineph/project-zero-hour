class_name RockMeshes
extends RefCounted
## Rock obstacles (map dressing, P4-19), replacing the plain boxes: what
## blocks is still drawn over exactly the blocked rectangle, but as stone.
## - temperate rocks: a cluster of lumpy boulders filling the rectangle;
## - desert mesas: stacked, stepped tiers of sandstone with scree at the foot.
## Both use rock.gdshader (the terrain's rock layer from three sides). One
## MultiMesh per kind for the whole map. Shapes come from a generator seeded
## with the map id. View only.

const SHADER: Shader = preload("res://src/view/rock.gdshader")
const BOULDER_CELL_M: float = 5.0   ## one boulder per cell this size across a rocky rectangle
const VARIANTS: int = 3

static var _boulders: Array[Mesh] = []


## A lumpy boulder about 1 m across (its base flat at y = 0), one of a few
## fixed shapes.
static func boulder(variant: int) -> Mesh:
	if _boulders.is_empty():
		for v: int in VARIANTS:
			_boulders.append(_make_boulder(v))
	return _boulders[variant % VARIANTS]


static func _make_boulder(seed_value: int) -> Mesh:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 8   # few faces: chunky, faceted stone
	sphere.rings = 5
	var arrays: Array = sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = 7919 * (seed_value + 1)
	noise.frequency = 1.3
	var squash := Vector3(1.0 + 0.25 * (seed_value % 2), 0.8, 1.0 - 0.15 * (seed_value % 3))
	for i: int in verts.size():
		var v: Vector3 = verts[i] * squash
		var bump: float = 1.0 + 0.45 * noise.get_noise_3dv(v * 2.0)
		v = v * bump
		v.y = maxf(v.y, -0.18) + 0.18   # sits flat on the ground
		verts[i] = v
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = null
	arrays[Mesh.ARRAY_TANGENT] = null
	var st := SurfaceTool.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	st.create_from(mesh, 0)
	st.generate_normals()
	return st.commit()


## Boulder transforms filling rectangle `o` [x, y, w, h] (meters): big
## stones on a loose grid, of mixed sizes and heights, then smaller ones
## scattered between them. The ground under them is rock (TerrainLayers).
static func boulders_for(o: PackedInt32Array, ground: Callable, rng: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var cols: int = maxi(1, ceili(o[2] / BOULDER_CELL_M))
	var rows: int = maxi(1, ceili(o[3] / BOULDER_CELL_M))
	var cw: float = float(o[2]) / cols
	var ch: float = float(o[3]) / rows
	for r: int in rows:
		for c: int in cols:
			if rng.randf() < 0.15 and cols * rows > 2:
				continue   # a gap the small stones fill
			var x: float = o[0] + (c + 0.5) * cw + rng.randf_range(-0.35, 0.35) * cw
			var z: float = o[1] + (r + 0.5) * ch + rng.randf_range(-0.35, 0.35) * ch
			var big: float = rng.randf_range(0.9, 1.7)
			var size := Vector3(cw * big, rng.randf_range(1.2, 4.2), ch * big * rng.randf_range(0.8, 1.2))
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(size)
			out.append(Transform3D(basis, Vector3(x, ground.call(x, z) - 0.3, z)))
	for i: int in maxi(1, cols * rows / 2):
		var x: float = o[0] + rng.randf_range(0.0, o[2])
		var z: float = o[1] + rng.randf_range(0.0, o[3])
		var s: float = rng.randf_range(1.0, 2.2)
		out.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * 0.6, s)),
			Vector3(x, ground.call(x, z) - 0.15, z)))
	return out


## Stepped mesa tiers over rectangle `o`: [transform of a unit box, ...], and
## a little scree round the foot (boulder transforms).
static func mesa_for(o: PackedInt32Array, ground: Callable, rng: RandomNumberGenerator) -> Dictionary:
	var tiers: Array[Transform3D] = []
	var scree: Array[Transform3D] = []
	var cx: float = o[0] + o[2] * 0.5
	var cz: float = o[1] + o[3] * 0.5
	var base: float = ground.call(cx, cz) - 0.3
	var height: float = rng.randf_range(5.0, 9.0)
	var y: float = base
	for t: int in 3:
		var inset: float = [0.0, 0.12, 0.24][t]
		var h: float = height * [0.55, 0.3, 0.15][t]
		var w: float = o[2] * (1.0 - inset)
		var d: float = o[3] * (1.0 - inset)
		var jitter := Vector3(rng.randf_range(-0.04, 0.04) * o[2], 0.0, rng.randf_range(-0.04, 0.04) * o[3]) if t > 0 else Vector3.ZERO
		tiers.append(Transform3D(Basis().scaled(Vector3(w, h, d)), Vector3(cx, y + h * 0.5, cz) + jitter))
		y += h
	var around: int = clampi(int((o[2] + o[3]) / 6), 3, 12)
	for i: int in around:
		var a: float = rng.randf_range(0.0, TAU)
		var edge := Vector2(cos(a) * (o[2] * 0.5 + 0.6), sin(a) * (o[3] * 0.5 + 0.6))
		var p := Vector2(cx, cz) + edge
		var s: float = rng.randf_range(0.8, 1.8)
		scree.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(s, s * 0.7, s)), Vector3(p.x, ground.call(p.x, p.y) - 0.1, p.y)))
	return {"tiers": tiers, "scree": scree}


## The rock material for a biome's obstacle color, under the fog.
static func material(color: Color, fog: FogOfWar) -> ShaderMaterial:
	var mat: ShaderMaterial = fog.make_material(color, SHADER) if fog != null else ShaderMaterial.new()
	mat.shader = SHADER
	var rock: String = TerrainLayers.TEXTURE_DIR + "rock.png"
	if ResourceLoader.exists(rock):
		mat.set_shader_parameter("rock_layer", load(rock))
	return mat
