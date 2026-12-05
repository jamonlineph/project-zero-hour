class_name GroundMarks
extends Node3D
## Marks on the ground from the effects pass 2 (P4-11): scorch marks where
## blasts and wrecks were, fading after SCORCH_SECONDS, and a shockwave ring
## for big blasts. Both are pooled and reused oldest first. View only.

const SCORCH_POOL: int = 48
const RING_POOL: int = 8
const SCORCH_SECONDS: float = 45.0
const RING_SECONDS: float = 0.5
const LIFT: float = 0.07   ## above the ground, against flicker

var scorches_made: int = 0   ## (tests)
var rings_made: int = 0
var targets_shown: int = 0
var columns_made: int = 0
var _scorch: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _next_scorch: int = 0
var _next_ring: int = 0


func _init() -> void:   # pools at construction: works before entering the tree
	name = "GroundMarks"
	for i: int in SCORCH_POOL:
		_scorch.append(_mark("fx_scorch", false))
	for i: int in RING_POOL:
		_rings.append(_mark("fx_ring", true))


## A dark scorch mark `radius` meters across, at a ground point.
func scorch(at: Vector3, radius: float) -> void:
	if _scorch.is_empty():
		return
	var m: MeshInstance3D = _scorch[_next_scorch]
	_next_scorch = (_next_scorch + 1) % _scorch.size()
	var mat := m.material_override as StandardMaterial3D
	m.position = Vector3(at.x, at.y + LIFT, at.z)
	m.rotation.y = fmod(at.x * 7.3 + at.z * 3.1, TAU)
	m.scale = Vector3.ONE * maxf(radius, 0.6) * 2.0
	m.visible = true
	mat.albedo_color.a = 1.0
	_retween(m, func(t: Tween) -> void:
		t.tween_interval(SCORCH_SECONDS * 0.7)
		t.tween_property(mat, "albedo_color:a", 0.0, SCORCH_SECONDS * 0.3)
		t.tween_callback(func() -> void: m.visible = false))
	scorches_made += 1


## A bright ring that races outward from a big blast.
func ring(at: Vector3, radius: float) -> void:
	if _rings.is_empty():
		return
	var m: MeshInstance3D = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _rings.size()
	var mat := m.material_override as StandardMaterial3D
	m.position = Vector3(at.x, at.y + LIFT * 2.0, at.z)
	m.scale = Vector3.ONE * radius * 0.4
	m.visible = true
	mat.albedo_color = Color(1.0, 0.85, 0.6, 0.9)
	_retween(m, func(t: Tween) -> void:
		t.set_parallel(true)
		t.tween_property(m, "scale", Vector3.ONE * radius * 2.6, RING_SECONDS)
		t.tween_property(mat, "albedo_color:a", 0.0, RING_SECONDS)
		t.chain().tween_callback(func() -> void: m.visible = false))
	rings_made += 1


func _mark(tex: String, additive: bool) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = FxLook.texture(tex)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if additive else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.roughness = 1.0
	var m := MeshInstance3D.new()
	m.mesh = plane
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m


## A superweapon's aim point (P4-13): a red ring that pulses for `seconds`,
## so everyone sees where it will land.
func target(at: Vector3, radius: float, seconds: float) -> void:
	var m: MeshInstance3D = _mark("fx_ring", true)
	var mat := m.material_override as StandardMaterial3D
	mat.albedo_color = Color(1.0, 0.15, 0.1, 0.9)
	m.position = Vector3(at.x, at.y + LIFT * 3.0, at.z)
	m.scale = Vector3.ONE * radius * 2.0
	m.visible = true
	targets_shown += 1
	if not is_inside_tree():
		m.queue_free()
		return
	var pulse: Tween = m.create_tween().set_loops(int(seconds / 0.8))
	pulse.tween_property(m, "scale", Vector3.ONE * radius * 2.4, 0.4)
	pulse.tween_property(m, "scale", Vector3.ONE * radius * 1.8, 0.4)
	get_tree().create_timer(seconds).timeout.connect(m.queue_free)


## A smoke column that rises over a giant blast and lingers (P4-13).
func column(at: Vector3, size: float, seconds: float) -> void:
	var smoke: GPUParticles3D = FxLook.loop(FxLook.Kind.SMOKE, size, GameSettings.current().battery_saver)
	smoke.position = at
	add_child(smoke)
	columns_made += 1
	if not is_inside_tree():
		return
	var t: Tween = smoke.create_tween()
	t.tween_interval(seconds)
	t.tween_callback(func() -> void: smoke.emitting = false)
	t.tween_interval(smoke.lifetime + 0.5)
	t.tween_callback(smoke.queue_free)


## Replaces the mark's running fade (a reused mark starts over).
func _retween(m: MeshInstance3D, build: Callable) -> void:
	var old: Variant = m.get_meta("tween") if m.has_meta("tween") else null   # a null default still logs an error
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	if not m.is_inside_tree():
		return
	var t: Tween = m.create_tween()
	build.call(t)
	m.set_meta("tween", t)
