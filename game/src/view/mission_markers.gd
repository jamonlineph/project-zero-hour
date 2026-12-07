class_name MissionMarkers
extends MeshInstance3D
## The areas that open "reach" objectives ask for (P4-09): a gold border on
## the ground while the objective is running, so the player can see where
## to go. Rebuilt only when the set of open areas changes. View only.

const WIDTH: float = 0.7
const LIFT: float = 0.3
const STEP_M: float = 3.0   ## borders bend with the ground this often
const COLOR := Color(1.0, 0.8, 0.25, 0.85)

## Terrain height at (x, z) in meters (GameView.ground_height); flat if unset.
var ground_height: Callable
var shown: int = 0   ## areas drawn now
var _key: String = ""
var _mesh := ImmediateMesh.new()


func _init() -> void:
	name = "MissionMarkers"
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat


## The open reach areas as Rect2 in meters (x, z).
static func open_areas(world: SimWorld) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if world == null or world.mission == null:
		return out
	for o: SimMission.Objective in world.mission.objectives:
		if o.kind == "reach" and o.status == SimMission.PENDING and o.start_tick >= 0:
			out.append(Rect2(Fx.to_float(o.rect[0]), Fx.to_float(o.rect[1]), Fx.to_float(o.rect[2]), Fx.to_float(o.rect[3])))
	return out


## Call every frame; cheap unless the open areas changed.
func refresh(world: SimWorld) -> void:
	var areas: Array[Rect2] = open_areas(world)
	var key: String = str(areas)
	if key == _key:
		return
	_key = key
	shown = areas.size()
	_mesh.clear_surfaces()
	if areas.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Rect2 in areas:
		var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i: int in 4:
			_edge(corners[i], corners[(i + 1) % 4])
	_mesh.surface_end()


func _edge(a: Vector2, b: Vector2) -> void:
	var length: float = a.distance_to(b)
	if length < 0.01:
		return
	var side: Vector2 = (b - a).normalized().orthogonal() * (WIDTH * 0.5)
	var pieces: int = maxi(1, ceili(length / STEP_M))
	for i: int in pieces:
		var p: Vector2 = a.lerp(b, float(i) / pieces)
		var q: Vector2 = a.lerp(b, float(i + 1) / pieces)
		for v: Vector2 in [p - side, p + side, q + side, p - side, q + side, q - side]:
			_mesh.surface_set_color(COLOR)
			_mesh.surface_add_vertex(_at(v))


func _at(p: Vector2) -> Vector3:
	var y: float = ground_height.call(p.x, p.y) if ground_height.is_valid() else 0.0
	return Vector3(p.x, y + LIFT, p.y)
