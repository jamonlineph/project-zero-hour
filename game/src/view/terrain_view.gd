class_name TerrainView
extends MeshInstance3D
## The ground mesh (P1-30), built from the same heights the sim uses
## (MapDef.heights_cm): one vertex per 2 m cell center, plus a border ring so
## the mesh reaches the map edges. Since terrain pass 2 (P4-17) the ground is
## textured in layers (TerrainLayers, terrain_layers.gdshader): the biome's
## grass, sand or snow, with rock on slopes and cliffs, worn dirt, wet banks,
## gravel roads and ground patches mixed in per vertex. The material darkens
## under the fog of war (FogOfWar). View only.


var map_def: MapDef


func build(def: MapDef, fog: FogOfWar) -> void:
	name = "Terrain"
	map_def = def
	var w: int = def.cells_x()
	var h: int = def.cells_y()
	# Grid lines at the map edge (0), every cell center, and the far edge.
	var xs := PackedFloat32Array([0.0])
	for i: int in w:
		xs.append(i * 2.0 + 1.0)
	xs.append(def.width_m)
	var zs := PackedFloat32Array([0.0])
	for j: int in h:
		zs.append(j * 2.0 + 1.0)
	zs.append(def.height_m)
	var layers: Dictionary = TerrainLayers.compute(def, xs, zs)
	var weights: PackedColorArray = layers["weights"]
	var road_uv: PackedVector2Array = layers["road"]
	var patch: PackedVector2Array = layers["patch"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = xs.size()
	for j: int in zs.size():
		for i: int in cols:
			var k: int = j * cols + i
			st.set_color(weights[k])
			st.set_uv(patch[k])
			st.set_uv2(road_uv[k])
			st.add_vertex(Vector3(xs[i], def.height_at_m(xs[i], zs[j]), zs[j]))
	for j: int in zs.size() - 1:
		for i: int in cols - 1:
			var a: int = j * cols + i
			var b: int = a + 1
			var c: int = a + cols
			var d: int = c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	st.generate_normals()
	mesh = st.commit()
	var mat: ShaderMaterial = TerrainLayers.material(def, fog)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Height of the view's ground at (x, z) in meters.
func height_at(x: float, z: float) -> float:
	return map_def.height_at_m(x, z) if map_def != null else 0.0
