class_name BuildingMotion
extends Node3D
## Life on buildings (models pass 3, P4-20), the way RotorSpinner does for
## aircraft:
## - radar dishes (nodes named dish, dish_big) turn slowly about their own
##   middle once the building is up (PartPivot, P4-20b);
## - smoke stacks (stack_*, and a power plant's stack_cooling tower) puff a
##   plume from their top, as wide as the stack;
## - while it's being built, a scaffold of poles and rails stands around it
##   and the odd spark flies from the top (GameView plays the sparks).
## View only; `active` (built) and `building` come from UnitView every frame.

const DISH_SPEED: float = 0.6        ## radians a second
const SCAFFOLD_COLOR := Color(0.62, 0.55, 0.38)

var building: bool = false   ## under construction: the scaffold shows
var active: bool = false     ## built: dishes turn, stacks smoke
var dishes: Array[Node3D] = []
var stacks: Array[Node3D] = []
var scaffold: MeshInstance3D
var _pivots: Array[PartPivot] = []
var _smoke: Array[GPUParticles3D] = []


## Finds the moving parts in `model` and builds a scaffold `size` (x, height, z) around it.
func setup(model: Node3D, size: Vector3) -> void:
	name = "BuildingMotion"
	for node: Node in model.find_children("dish*", "Node3D", true, false):
		dishes.append(node as Node3D)
		_pivots.append(PartPivot.new(node as Node3D))
	for node: Node in model.find_children("stack_*", "Node3D", true, false):
		stacks.append(node as Node3D)
	scaffold = MeshInstance3D.new()
	scaffold.name = "Scaffold"
	scaffold.mesh = scaffold_mesh(size)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = SCAFFOLD_COLOR
	mat.roughness = 0.9
	scaffold.material_override = mat
	scaffold.visible = false
	add_child(scaffold)
	if not GameSettings.current().battery_saver:
		for s: Node3D in stacks:
			var plume: GPUParticles3D = FxLook.loop(FxLook.Kind.SMOKE, plume_size(s), false)
			plume.name = "StackSmoke"
			plume.position = plume_spot(s)
			plume.emitting = false
			s.add_child(plume)
			_smoke.append(plume)


## Just above the middle of the stack's top, in the stack's own space.
static func plume_spot(stack: Node3D) -> Vector3:
	var box: AABB = PartPivot.bounds(stack)
	return Vector3(box.get_center().x, box.end.y + 0.2, box.get_center().z)


## Thin smoke from a chimney, a broad plume of steam from a cooling tower.
static func plume_size(stack: Node3D) -> float:
	return clampf(PartPivot.bounds(stack).size.x * 0.3, 0.35, 1.6)


## Poles at the corners and along the sides, with rails every 1.5 m.
static func scaffold_mesh(size: Vector3) -> Mesh:
	var st := SurfaceTool.new()
	var hx: float = size.x * 0.5 + 0.4
	var hz: float = size.z * 0.5 + 0.4
	var pole := BoxMesh.new()
	pole.size = Vector3(0.12, size.y, 0.12)
	var spots: Array[Vector2] = []
	for i: int in 3:
		var t: float = -1.0 + i
		spots.append_array([Vector2(t * hx, -hz), Vector2(t * hx, hz), Vector2(-hx, t * hz), Vector2(hx, t * hz)])
	for p: Vector2 in spots:
		st.append_from(pole, 0, Transform3D(Basis(), Vector3(p.x, size.y * 0.5, p.y)))
	var level: float = 1.5
	while level < size.y:
		for side: int in 4:
			var rail := BoxMesh.new()
			var along_x: bool = side < 2
			rail.size = Vector3(hx * 2.0, 0.08, 0.08) if along_x else Vector3(0.08, 0.08, hz * 2.0)
			var at := Vector3(0.0, level, hz if side == 0 else -hz) if along_x else Vector3(hx if side == 2 else -hx, level, 0.0)
			st.append_from(rail, 0, Transform3D(Basis(), at))
		level += 1.5
	return st.commit()


func _process(delta: float) -> void:
	update(delta)


func update(delta: float) -> void:
	scaffold.visible = building
	if active:
		for p: PartPivot in _pivots:
			p.turn_to(Vector3.UP, fposmod(p.angle + DISH_SPEED * delta, TAU))
	for plume: GPUParticles3D in _smoke:
		plume.emitting = active
