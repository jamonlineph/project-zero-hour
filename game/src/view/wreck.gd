class_name Wreck
extends Node3D
## How a destroyed vehicle, aircraft, drone or building goes (P4-12b), so
## not every death looks the same. UnitView.become_wreck adds one to the
## dead unit's view; it moves the view's model every frame and frees the view
## when it's done. View only; the style comes from the entity id, so a given
## death always looks the same.
## - HULK: the vehicle stays, tilted and dark, burns, then sinks away.
## - TURRET_POP (half the tanks): the turret is blown up and off and lands
##   beside the hull.
## - ROLL (half the light vehicles): thrown onto its side.
## - CRASH (aircraft and drones): spins down out of the sky; jets carry on
##   forward as they fall. `crashed` fires when it hits the ground, so
##   GameView can play the impact.
## - COLLAPSE (buildings): shakes and sinks into itself, then leaves a heap
##   of rubble for RUBBLE_SECONDS.

signal crashed(at: Vector3, size: float)

enum Style { HULK, TURRET_POP, ROLL, CRASH, COLLAPSE }

const HULK_SECONDS: float = 20.0      ## UnitView.WRECK_SECONDS
const RUBBLE_SECONDS: float = 45.0
const DRONE_SECONDS: float = 3.0
const SINK_SECONDS: float = 3.0
const POP_SECONDS: float = 1.0
const POP_HEIGHT_M: float = 4.0
const ROLL_SECONDS: float = 0.6
const FALL_SECONDS: float = 1.4
const DRONE_FALL_SECONDS: float = 0.9
const JET_GLIDE_M_PER_S: float = 14.0
const COLLAPSE_SECONDS: float = 1.6
const CONCRETE := Color(0.4, 0.38, 0.34)
const CHARRED := Color(0.2, 0.18, 0.16)

var style: Style = Style.HULK
var view: Node3D          ## the dead unit's view (this node's parent)
var model: Node3D
var t: float = 0.0
var stay: float = HULK_SECONDS   ## seconds before it sinks away
var depth: float = 3.0           ## how far it sinks
var landed: bool = false
var turret: Node3D
var rubble: Node3D
var _base_y: float = 0.0
var _turret_from := Vector3.ZERO
var _turret_dir := Vector3.ZERO
var _turret_spin := Vector3.ZERO
var _side: float = 1.0
var _fall_from: float = 0.0
var _fall_seconds: float = FALL_SECONDS
var _forward := Vector3.ZERO
var _scale_y: float = 1.0
var _footprint := Vector2(4.0, 4.0)
var _crash_size: float = 1.2
var _id: int = 0

static var _materials: Array[StandardMaterial3D] = []


## Which way a unit goes. `light` is a light vehicle (thrown on its side
## instead of losing a turret); `jet` carries on forward as it falls.
static func style_for(building: bool, flyer: bool, has_turret: bool, light: bool, id: int) -> Style:
	if building:
		return Style.COLLAPSE
	if flyer:
		return Style.CRASH
	if light and id % 2 == 1:
		return Style.ROLL
	if has_turret and not light and id % 2 == 1:
		return Style.TURRET_POP
	return Style.HULK


## Sets the wreck up on `unit_view` (already darkened), with its model and
## turret, its height and, for buildings, its footprint in meters.
func setup(unit_view: Node3D, unit_model: Node3D, unit_turret: Node3D, kind: Style, id: int,
		height: float, footprint: Vector2, lift: float, jet: bool, drone: bool) -> void:
	name = "Wreck"
	view = unit_view
	model = unit_model
	style = kind
	_base_y = view.position.y
	_id = id
	_side = 1.0 if id % 4 < 2 else -1.0
	depth = height + 0.5
	match style:
		Style.HULK:
			var tilt: float = float(id % 7 - 3) * 0.04
			view.rotation.z = tilt
			if unit_turret != null:
				unit_turret.rotation.y += tilt * 4.0
		Style.TURRET_POP:
			turret = unit_turret
			_turret_from = turret.position
			var away: float = float(id % 5) * 1.2
			_turret_dir = Vector3(cos(away), 0.0, sin(away)) * (1.8 + float(id % 3) * 0.5)
			_turret_spin = Vector3(3.0 * _side, 2.0, 1.5)
		Style.CRASH:
			_fall_from = lift
			_fall_seconds = DRONE_FALL_SECONDS if drone else FALL_SECONDS
			if jet:
				_forward = (view.basis * Vector3(0.0, 0.0, 1.0)).normalized() * JET_GLIDE_M_PER_S
			if drone:
				stay = DRONE_SECONDS
				_crash_size = 0.5
				depth = 1.0
		Style.COLLAPSE:
			stay = RUBBLE_SECONDS
			_scale_y = model.scale.y
			_footprint = footprint
			depth = 2.0


func _process(delta: float) -> void:
	step(delta)


## Moves the wreck on by `delta` seconds (tests call it directly).
func step(delta: float) -> void:
	t += delta
	match style:
		Style.TURRET_POP:
			_pop()
		Style.ROLL:
			var k: float = clampf(t / ROLL_SECONDS, 0.0, 1.0)
			model.rotation.z = _side * 1.6 * (1.0 - (1.0 - k) * (1.0 - k))
			model.position.y = sin(k * PI) * 0.8 + 0.4 * k
		Style.CRASH:
			_fall(delta)
		Style.COLLAPSE:
			_collapse()
	if t > stay:
		var k: float = clampf((t - stay) / SINK_SECONDS, 0.0, 1.0)
		view.position.y = _base_y - depth * k
		if k >= 1.0:
			view.queue_free()


func _pop() -> void:
	if turret == null:
		return
	var k: float = clampf(t / POP_SECONDS, 0.0, 1.0)
	var arc: float = 4.0 * k * (1.0 - k) * POP_HEIGHT_M
	turret.position = _turret_from + _turret_dir * k + Vector3(0.0, arc - 0.6 * k, 0.0)
	turret.rotation = _turret_spin * k


func _fall(delta: float) -> void:
	if landed:
		return
	var k: float = clampf(t / _fall_seconds, 0.0, 1.0)
	model.position.y = _fall_from * (1.0 - k * k)
	model.rotation.y += 5.0 * delta * (1.0 - k * 0.5)
	model.rotation.x = 0.45 * k
	view.position += _forward * delta * (1.0 - k)
	if k >= 1.0:
		landed = true
		crashed.emit(Vector3(view.position.x, _base_y, view.position.z), _crash_size)


func _collapse() -> void:
	if rubble != null:
		return
	var k: float = clampf(t / COLLAPSE_SECONDS, 0.0, 1.0)
	model.scale.y = _scale_y * (1.0 - 0.8 * k * k)
	model.position.x = sin(t * 45.0) * 0.25 * (1.0 - k)
	model.rotation.z = 0.05 * _side * k
	if k >= 1.0:
		model.visible = false
		rubble = make_rubble(_footprint, _id)
		view.add_child(rubble)


## A heap of concrete chunks over a `size` (x, z) footprint, highest in the
## middle, a few of them charred, on a dark slab.
static func make_rubble(size: Vector2, seed: int) -> Node3D:
	if _materials.is_empty():
		for c: Color in [CONCRETE, CHARRED]:
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			m.roughness = 1.0
			_materials.append(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var heaps: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new()]
	var slab := BoxMesh.new()
	slab.size = Vector3(size.x * 0.9, 0.25, size.y * 0.9)
	heaps[1].append_from(slab, 0, Transform3D(Basis(), Vector3(0.0, 0.12, 0.0)))
	var count: int = clampi(int(size.x * size.y * 1.1), 16, 80)
	for i: int in count:
		var x: float = rng.randf_range(-0.45, 0.45) * size.x
		var z: float = rng.randf_range(-0.45, 0.45) * size.y
		var middle: float = 1.0 - maxf(absf(x) / (size.x * 0.5), absf(z) / (size.y * 0.5))
		var s: float = rng.randf_range(0.25, 1.0) * (0.6 + 0.4 * middle)
		var chunk := BoxMesh.new()
		chunk.size = Vector3(s, s * rng.randf_range(0.4, 0.9), s * rng.randf_range(0.6, 1.4))
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.8, 0.8), rng.randf() * TAU, rng.randf_range(-0.8, 0.8)))
		var y: float = 0.2 + middle * rng.randf() * 1.2 + s * 0.2
		heaps[1 if rng.randf() < 0.35 else 0].append_from(chunk, 0, Transform3D(basis, Vector3(x, y, z)))
	var root := Node3D.new()
	root.name = "Rubble"
	for i: int in 2:
		var mi := MeshInstance3D.new()
		mi.name = "Concrete" if i == 0 else "Charred"
		mi.mesh = heaps[i].commit()
		mi.material_override = _materials[i]
		root.add_child(mi)
	return root
