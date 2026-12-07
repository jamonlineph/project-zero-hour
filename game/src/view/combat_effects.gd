class_name CombatEffects
extends Node3D
## Pooled combat effects (P1-28; textured and extended in the effects pass 2,
## P4-11, with fire, debris, sparks and dust; looks in FxLook): muzzle
## flashes, tracers, explosions, smoke and death blasts. Every effect type has a fixed pool that is reused round
## robin, so a big fight never allocates nodes. View only: driven by sim
## events through GameView.play_events().
##
## Budget: about 50 explosions per second on a mid-range phone (the pools
## below cover that with room to spare). The battery-saver setting halves
## particle amounts.

enum Kind { MUZZLE, EXPLOSION, SMOKE, DEATH, FIRE, DEBRIS, SPARKS, DUST }   ## same order as FxLook.Kind

const POOL_SIZES: Dictionary = {Kind.MUZZLE: 32, Kind.EXPLOSION: 48, Kind.SMOKE: 32, Kind.DEATH: 16,
	Kind.FIRE: 16, Kind.DEBRIS: 16, Kind.SPARKS: 32, Kind.DUST: 24}
const TRACER_POOL: int = 32
const TRACER_SECONDS: float = 0.09
const TRACER_COLOR := Color(1.0, 0.85, 0.45)
const LASER_COLOR := Color(0.35, 0.9, 1.0)   ## counter-drone lasers and microwave

var _pools: Dictionary[int, Array] = {}
var _next: Dictionary[int, int] = {}
var _tracers: Array[MeshInstance3D] = []
var _next_tracer: int = 0
var played: int = 0          ## effects started (for tests and the perf harness)


## Pools are built at construction, so the effects work before the node
## enters the tree (tests run there).
func _init() -> void:
	name = "CombatEffects"
	var saver: bool = GameSettings.current().battery_saver
	for kind: int in POOL_SIZES:
		var pool: Array[GPUParticles3D] = []
		for i: int in POOL_SIZES[kind]:
			var p: GPUParticles3D = FxLook.burst(kind, saver)
			add_child(p)
			pool.append(p)
		_pools[kind] = pool
		_next[kind] = 0
	for i: int in TRACER_POOL:
		var t := _make_tracer()
		add_child(t)
		_tracers.append(t)


func pool_size(kind: Kind) -> int:
	return (_pools.get(kind, []) as Array).size()


## Starts one effect at a world position. `size` scales it (1 = default).
func play(kind: Kind, at: Vector3, size: float = 1.0) -> void:
	var pool: Array = _pools[kind]
	var i: int = _next[kind]
	_next[kind] = (i + 1) % pool.size()
	var p: GPUParticles3D = pool[i]
	p.position = at
	p.scale = Vector3.ONE * size
	p.restart()
	played += 1


## A short bright streak from a muzzle to the target.
func tracer(from: Vector3, to: Vector3, color: Color = TRACER_COLOR) -> void:
	var length: float = from.distance_to(to)
	if length < 0.5:
		return
	var t: MeshInstance3D = _tracers[_next_tracer]
	_next_tracer = (_next_tracer + 1) % _tracers.size()
	t.position = (from + to) * 0.5
	t.look_at_from_position(t.position, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	t.scale = Vector3(1.0, 1.0, length)
	t.visible = true
	var mat := t.material_override as StandardMaterial3D
	mat.albedo_color = Color(color, 1.0)
	var tween := t.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, TRACER_SECONDS)
	tween.tween_callback(func() -> void: t.visible = false)
	played += 1


func _make_tracer() -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.06, 0.06, 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.85, 0.45, 0.0)
	var t := MeshInstance3D.new()
	t.mesh = mesh
	t.material_override = mat
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.visible = false
	return t
