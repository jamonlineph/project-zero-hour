class_name PartPivot
extends RefCounted
## Turns a model part about its own middle (P4-20b). The Blender scripts
## build each part with its vertices where they sit on the model, so a part's
## origin is usually the model's origin; rotating the node itself would swing
## a radar dish round the whole building, or a wheel round the tank's middle.
## PartPivot keeps the part's rest transform and the middle of its mesh, and
## turns it about an axis through that middle. View only.

var node: Node3D
var rest := Transform3D.IDENTITY
var center := Vector3.ZERO   ## the middle of the part's mesh, in its own space
var size := Vector3.ZERO     ## its mesh's size, in its own space
var angle: float = 0.0
var pivot := Vector3.ZERO   ## the middle at rest, in the parent's space
var plain: bool = true      ## the rest transform doesn't rotate or scale


func _init(part: Node3D) -> void:
	node = part
	rest = part.transform
	var box: AABB = bounds(part)
	center = box.get_center()
	size = box.size
	pivot = rest * center
	plain = rest.basis == Basis.IDENTITY


## Sets the part's turn about `axis` (in its own space) to `turn` radians:
## rest * move(center) * spin * move(-center), worked out directly.
func turn_to(axis: Vector3, turn: float) -> void:
	angle = turn
	var b: Basis = Basis(axis, turn) if plain else rest.basis * Basis(axis, turn)
	node.transform = Transform3D(b, pivot - b * center)


## Where the middle of the part is now, in its parent's space.
func middle() -> Vector3:
	return node.transform * center


## The box around `part`'s mesh and every mesh under it, in `part`'s own space.
static func bounds(part: Node3D) -> AABB:
	var box := AABB()
	var found: bool = false
	var meshes: Array[Node] = [part]
	meshes.append_array(part.find_children("*", "MeshInstance3D", true, false))
	for n: Node in meshes:
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var at: Node = mi
		while at != part and at != null:
			t = (at as Node3D).transform * t
			at = at.get_parent()
		var b: AABB = t * mi.get_aabb()
		box = b if not found else box.merge(b)
		found = true
	return box
