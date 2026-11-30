class_name RotorSpinner
extends Node
## Spins an aircraft model's rotors (art pass, 2026-11-30): nodes named
## rotor_main, rotor_l and rotor_r turn about their up axis, rotor_tail about
## its side axis. The Blender generator puts each hub's origin at its center
## (sf_aircraft.py). View only.

const MAIN_SPEED: float = 22.0   ## radians a second
const TAIL_SPEED: float = 40.0

var _main: Array[Node3D] = []
var _tail: Array[Node3D] = []


## The rotor hubs in `model` (not their blades or masts).
static func rotors_in(model: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node: Node in model.find_children("rotor_*", "Node3D", true, false):
		var n: String = str(node.name)
		if not n.contains("blade") and not n.contains("mast"):
			out.append(node as Node3D)
	return out


func _init(rotors: Array[Node3D] = []) -> void:
	name = "RotorSpinner"
	for r: Node3D in rotors:
		if str(r.name).begins_with("rotor_tail"):
			_tail.append(r)
		else:
			_main.append(r)


func _process(delta: float) -> void:
	for r: Node3D in _main:
		r.rotate_object_local(Vector3.UP, MAIN_SPEED * delta)
	for r: Node3D in _tail:
		r.rotate_object_local(Vector3.RIGHT, TAIL_SPEED * delta)
