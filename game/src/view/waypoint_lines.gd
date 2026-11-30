class_name WaypointLines
extends MeshInstance3D
## Draws the queued route (Waypoints, P4-09) of each selected unit as a thin
## ribbon over the ground: from the unit through its current destination to
## every queued step, with a small diamond at each step. Green for moves,
## red for attack-moves and attacks. View only: reads the sim.

const WIDTH: float = 0.35
const LIFT: float = 0.3
const STEP_M: float = 4.0   ## ribbons bend with the ground this often
const DOT: float = 0.7
const MOVE_COLOR := Color(0.4, 1.0, 0.5, 0.8)
const ATTACK_COLOR := Color(1.0, 0.35, 0.3, 0.8)

## Terrain height at (x, z) in meters (GameView.ground_height); flat if unset.
var ground_height: Callable
var segments_drawn: int = 0
var _mesh := ImmediateMesh.new()


func _init() -> void:
	name = "WaypointLines"
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat


## Redraws the routes of the units in `ids` (the selection).
func show_routes(world: SimWorld, ids: Array[int]) -> void:
	var legs: Array[Array] = []   # [from: Vector2, to: Vector2, color: Color]
	for id: int in ids:
		var e: SimEntity = world.get_entity(id)
		if e == null or e.dead or e.mover == null or e.waypoints.is_empty():
			continue
		var at := Vector2(Fx.to_float(e.x), Fx.to_float(e.y))
		if e.mover.has_target:
			var now := Vector2(Fx.to_float(e.mover.target_x), Fx.to_float(e.mover.target_y))
			legs.append([at, now, _color(e.order)])
			at = now
		for i: int in range(0, e.waypoints.size(), Waypoints.STRIDE):
			var to := Vector2(Fx.to_float(e.waypoints[i + 1]), Fx.to_float(e.waypoints[i + 2]))
			var target: SimEntity = world.get_entity(e.waypoints[i + 3])
			if target != null and not target.dead:
				to = Vector2(Fx.to_float(target.x), Fx.to_float(target.y))   # attacks follow their target
			legs.append([at, to, _color(e.waypoints[i])])
			at = to
	if legs.is_empty() and segments_drawn == 0:
		return
	_mesh.clear_surfaces()
	segments_drawn = legs.size()
	if legs.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for leg: Array in legs:
		_ribbon(leg[0], leg[1], leg[2])
		_dot(leg[1], leg[2])
	_mesh.surface_end()


func _color(order: int) -> Color:
	return MOVE_COLOR if order == SimEntity.Order.MOVE else ATTACK_COLOR


func _ribbon(a: Vector2, b: Vector2, color: Color) -> void:
	var length: float = a.distance_to(b)
	if length < 0.01:
		return
	var side: Vector2 = (b - a).normalized().orthogonal() * (WIDTH * 0.5)
	var pieces: int = maxi(1, ceili(length / STEP_M))
	for i: int in pieces:
		var p: Vector2 = a.lerp(b, float(i) / pieces)
		var q: Vector2 = a.lerp(b, float(i + 1) / pieces)
		_quad(_at(p - side), _at(p + side), _at(q + side), _at(q - side), color)


func _dot(p: Vector2, color: Color) -> void:
	_quad(_at(p + Vector2(DOT, 0)), _at(p + Vector2(0, DOT)), _at(p - Vector2(DOT, 0)), _at(p - Vector2(0, DOT)), color)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		_mesh.surface_set_color(color)
		_mesh.surface_add_vertex(v)


func _at(p: Vector2) -> Vector3:
	var y: float = ground_height.call(p.x, p.y) if ground_height.is_valid() else 0.0
	return Vector3(p.x, y + LIFT, p.y)
