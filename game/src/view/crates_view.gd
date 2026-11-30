class_name CratesView
extends Node3D
## Salvage crates on the ground (SalvageSystem, P4-10): a small banded box
## that turns slowly, where the local team can see it. View only.

const SIZE: float = 1.0
const SPIN: float = 0.8   ## radians per second

var shown: int = 0   ## crates drawn last refresh (tests)
var _pool: Array[MeshInstance3D] = []
var _mesh: BoxMesh
var _time: float = 0.0


func _init() -> void:
	name = "CratesView"
	_mesh = BoxMesh.new()
	_mesh.size = Vector3(SIZE, SIZE * 0.7, SIZE)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.66, 0.22)
	mat.emission_enabled = true   # stays readable in shadow and fog
	mat.emission = Color(0.35, 0.25, 0.05)
	mat.roughness = 0.6
	_mesh.material = mat


## Places a box on each crate the local team sees (all of them with reveal).
func refresh(world: SimWorld, player_id: int, ground_height: Callable, reveal_all: bool, delta: float) -> void:
	_time += delta
	shown = 0
	for i: int in range(0, world.crates.size(), SalvageSystem.STRIDE):
		var x: int = world.crates[i]
		var y: int = world.crates[i + 1]
		if not reveal_all and not world.can_see(player_id, x, y):
			continue
		var box: MeshInstance3D = _box(shown)
		var at := Vector3(Fx.to_float(x), 0.0, Fx.to_float(y))
		at.y = (ground_height.call(at.x, at.z) if ground_height.is_valid() else 0.0) + SIZE * 0.35
		box.position = at
		box.rotation.y = _time * SPIN + float(i)
		box.visible = true
		shown += 1
	for j: int in range(shown, _pool.size()):
		_pool[j].visible = false


func _box(index: int) -> MeshInstance3D:
	while _pool.size() <= index:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh
		add_child(mi)
		_pool.append(mi)
	return _pool[index]
