class_name VehicleMotion
extends RefCounted
## Motion on vehicles and aircraft (models pass 3, P4-20), driven by their
## UnitView every frame:
## - gun recoil: the barrel kicks back along its own axis when the unit fires
##   and eases forward again over RECOIL_S;
## - banking: aircraft (and, a little, drones) roll into their turns;
## - running gear (P4-20b): wheels, road wheels, sprockets and idlers turn
##   about their own axles by the distance driven, and tracks get a TREAD
##   material whose links run with them. UnitView moves them every
##   GEAR_EVERY frames and not while the unit is hidden, and turns every
##   wheel of one size alike from packed arrays (P4-20d: the gear was most of
##   the view's time in a big battle).
## View only.

const RECOIL_M: float = 0.35
const RECOIL_S: float = 0.25
const BANK_PER_TURN: float = 8.0    ## roll for each radian turned in a tick
const AIRCRAFT_BANK: float = 0.5    ## the most an aircraft rolls (radians)
const DRONE_BANK: float = 0.25
const GEAR: PackedStringArray = ["wheel_*", "road_wheel_*", "sprocket_*", "idler_*"]
const TREAD: Shader = preload("res://src/view/tread.gdshader")
const GEAR_EVERY: int = 2   ## frames between running-gear updates

var barrel: Node3D
var barrel_rest := Vector3.ZERO
var model: Node3D
var max_bank: float = 0.0
var recoil_left: float = 0.0
var bank: float = 0.0
var travel: float = 0.0      ## meters driven, forward positive
var wheels: Array[PartPivot] = []   ## the running gear (its turn: wheel_turn, not PartPivot.angle)
var tread: ShaderMaterial    ## shared by both of this vehicle's tracks
var _sizes: PackedFloat64Array = []     ## the wheel radii, one per size
var _turns: PackedFloat64Array = []     ## how far the wheels of each size have turned
var _size_of: PackedInt32Array = []     ## per wheel: its size
var _nodes: Array[Node3D] = []          ## per wheel: its node,
var _pivots := PackedVector3Array()     ## its middle at rest (parent's space)
var _centers := PackedVector3Array()    ## and its middle (own space)
var _rest_bases: Array[Basis] = []      ## per wheel, only when one has a turned rest
var _unrolled: float = 0.0              ## meters driven since the gear last moved


func _init(unit_model: Node3D, unit_barrel: Node3D, def: UnitDef) -> void:
	model = unit_model
	barrel = unit_barrel
	if barrel != null:
		barrel_rest = barrel.position
	if def != null and def.flying:
		max_bank = DRONE_BANK if def.armor_class == "drone" else AIRCRAFT_BANK
	elif model != null:
		_find_gear()


## Whether a unit of `def` with these parts has anything to move.
static func wanted(unit_model: Node3D, unit_barrel: Node3D, def: UnitDef) -> bool:
	if unit_barrel != null or (def != null and def.flying):
		return true
	if unit_model == null:
		return false
	for pattern: String in GEAR:
		if unit_model.find_child(pattern, true, false) != null:
			return true
	return unit_model.find_child("track_*", true, false) != null


func _find_gear() -> void:
	for pattern: String in GEAR:
		for node: Node in model.find_children(pattern, "MeshInstance3D", true, false):
			var p := PartPivot.new(node as Node3D)
			wheels.append(p)
			var radius: float = snappedf(maxf(p.size.y * 0.5, 0.05), 0.001)
			var at: int = _sizes.find(radius)
			if at < 0:
				at = _sizes.size()
				_sizes.append(radius)
				_turns.append(0.0)
			_size_of.append(at)
			_nodes.append(p.node)
			_pivots.append(p.pivot)
			_centers.append(p.center)
	if wheels.any(func(p: PartPivot) -> bool: return not p.plain):
		for p: PartPivot in wheels:
			_rest_bases.append(p.rest.basis)
	for node: Node in model.find_children("track_*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		if tread == null:
			tread = ShaderMaterial.new()
			tread.shader = TREAD
			var mat := mi.get_active_material(0) as BaseMaterial3D
			if mat != null:
				tread.set_shader_parameter("tint", mat.albedo_color)
		var box: AABB = mi.get_aabb()
		tread.set_shader_parameter("mid_y", box.get_center().y)
		for i: int in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, tread)


## Meters a second `e` is driving along its facing (negative in reverse).
static func ground_speed(e: SimEntity) -> float:
	var dx: float = Fx.to_float(e.x - e.prev_x)
	var dy: float = Fx.to_float(e.y - e.prev_y)
	var a: float = float(e.facing) * TAU / float(Fx.ANGLE_FULL)
	return (dx * cos(a) + dy * sin(a)) * float(SimWorld.TICK_RATE)


func recoil() -> void:
	if barrel != null:
		recoil_left = RECOIL_S


## `gear`: move the wheels and tracks this time (the distance driven
## meanwhile is kept and rolled on then).
func step(e: SimEntity, delta: float, gear: bool = true) -> void:
	if barrel != null and (recoil_left > 0.0 or barrel.position != barrel_rest):
		recoil_left = maxf(0.0, recoil_left - delta)
		var k: float = recoil_left / RECOIL_S
		barrel.position = barrel_rest - barrel.basis.z.normalized() * RECOIL_M * k * k
	if max_bank > 0.0 and model != null:
		var turn: float = float(Fx.angle_diff(e.prev_facing, e.facing)) * TAU / float(Fx.ANGLE_FULL)
		var target: float = clampf(-turn * BANK_PER_TURN, -max_bank, max_bank)
		bank = lerpf(bank, target, clampf(delta * 5.0, 0.0, 1.0))
		model.rotation.z = bank
	if not wheels.is_empty() or tread != null:
		_unrolled += ground_speed(e) * delta
		if gear and _unrolled != 0.0:
			roll(_unrolled)
			_unrolled = 0.0


## How far wheel `i` (of `wheels`) has turned, in radians.
func wheel_turn(i: int) -> float:
	return _turns[_size_of[i]]


## Turns the wheels and runs the tracks on by `meters` driven.
func roll(meters: float) -> void:
	travel += meters
	var spins: Array[Basis] = []
	for i: int in _sizes.size():
		_turns[i] = fposmod(_turns[i] + meters / _sizes[i], TAU)
		spins.append(Basis(Vector3.RIGHT, _turns[i]))
	# Each wheel turns about its own middle: rest * move(middle) * spin * move(-middle).
	if _rest_bases.is_empty():
		for j: int in _nodes.size():
			var spin: Basis = spins[_size_of[j]]
			_nodes[j].transform = Transform3D(spin, _pivots[j] - spin * _centers[j])
	else:
		for j: int in _nodes.size():
			var b: Basis = _rest_bases[j] * spins[_size_of[j]]
			_nodes[j].transform = Transform3D(b, _pivots[j] - b * _centers[j])
	if tread != null:
		tread.set_shader_parameter("travel", fposmod(travel, 64.0))
