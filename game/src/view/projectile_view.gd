class_name ProjectileView
extends Node3D
## Shells and missiles in flight (P4-11). The sim moves projectiles on the
## ground plane; here they fly: artillery shells on a high arc, guided
## missiles on a low one with a smoke trail. A shell is a hot glowing slug,
## a missile a dark body with a bright exhaust. Shown only where the local
## team can see (or everywhere with reveal_all). View only.

const SHELL_ARC: float = 0.22     ## arc height per meter of range (artillery)
const MISSILE_ARC: float = 0.06
const MAX_ARC_M: float = 30.0
const START_HEIGHT: float = 1.6
const TRAIL_POOL: int = 32

var ground_height: Callable
var lift_at: Callable   ## GameView.air_lift_at: aim at aircraft up in the air (P4-12b)
var shown: int = 0   ## projectiles drawn in the last refresh (tests)
var _flying: Dictionary[int, Dictionary] = {}   ## projectile id -> {node, origin, total, arc, trail}
var _trails: Array[GPUParticles3D] = []         ## free trail emitters
var _shell_mesh: Mesh
var _missile_mesh: Mesh


func _init() -> void:   # pools at construction: works before entering the tree
	name = "ProjectileView"
	var saver: bool = GameSettings.current().battery_saver
	for i: int in TRAIL_POOL:
		var t: GPUParticles3D = FxLook.trail(saver)
		t.emitting = false
		add_child(t)
		_trails.append(t)
	var slug := CapsuleMesh.new()
	slug.radius = 0.12
	slug.height = 0.7
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.8, 0.4)
	slug.material = hot
	_shell_mesh = slug
	var body := CapsuleMesh.new()
	body.radius = 0.14
	body.height = 1.3
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.32, 0.33, 0.3)
	steel.emission_enabled = true   # a hint of exhaust glow so it reads at range
	steel.emission = Color(0.5, 0.25, 0.05)
	body.material = steel
	_missile_mesh = body


## Draws every projectile in `world` (`alpha` = progress into the tick).
func refresh(world: SimWorld, local_player_id: int, reveal_all: bool, alpha: float) -> void:
	var seen: Dictionary[int, bool] = {}
	shown = 0
	for p: SimProjectile in world.projectiles:
		seen[p.id] = true
		var x: float = lerpf(Fx.to_float(p.prev_x), Fx.to_float(p.x), alpha)
		var z: float = lerpf(Fx.to_float(p.prev_y), Fx.to_float(p.y), alpha)
		var f: Dictionary = _flying.get(p.id, {})
		if f.is_empty():
			f = _start(p, x, z)
			_flying[p.id] = f
		var node: Node3D = f["node"]
		var origin: Vector3 = f["origin"]
		var total: float = f["total"]
		var t: float = clampf(Vector2(x - origin.x, z - origin.z).length() / maxf(total, 0.01), 0.0, 1.0)
		var dx: float = Fx.to_float(p.dest_x)
		var dz: float = Fx.to_float(p.dest_y)
		var air: float = lift_at.call(dx, dz) if lift_at.is_valid() else 0.0
		var base: float = lerpf(origin.y, _ground(dx, dz) + 0.5 + air, t)
		var pos := Vector3(x, base + float(f["arc"]) * 4.0 * t * (1.0 - t), z)
		var visible: bool = reveal_all or world.can_see(local_player_id, p.x, p.y)
		var heading: Vector3 = pos - node.position
		node.position = pos
		if node.is_inside_tree() and Vector2(heading.x, heading.z).length_squared() > 0.0001:
			node.look_at(pos + heading, Vector3.UP)   # nose along the flight
		node.visible = visible
		var trail: GPUParticles3D = f["trail"]
		if trail != null:
			trail.position = pos
			trail.emitting = visible
		if visible:
			shown += 1
	for id: int in _flying.keys():
		if not seen.has(id):
			_land(id)


func flying_count() -> int:
	return _flying.size()


func _start(p: SimProjectile, x: float, z: float) -> Dictionary:
	var origin := Vector3(x, _ground(x, z) + START_HEIGHT, z)
	var total: float = Vector2(Fx.to_float(p.dest_x) - x, Fx.to_float(p.dest_y) - z).length()
	var node := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = _missile_mesh if p.guided else _shell_mesh
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.rotation.x = PI / 2.0   # capsules stand up; lie them along -Z, the way look_at points
	node.add_child(body)
	node.position = origin
	add_child(node)
	var trail: GPUParticles3D = null
	if p.guided and not _trails.is_empty():
		trail = _trails.pop_back()
		trail.position = origin
		trail.restart()
		trail.emitting = true
	var arc: float = minf(total * (MISSILE_ARC if p.guided else SHELL_ARC), MAX_ARC_M)
	return {"node": node, "origin": origin, "total": total, "arc": arc, "trail": trail}


## The projectile hit or was shot down: its body goes, its trail drifts away
## and returns to the pool once its last puffs have faded.
func _land(id: int) -> void:
	var f: Dictionary = _flying[id]
	_flying.erase(id)
	(f["node"] as Node).queue_free()
	var trail: GPUParticles3D = f["trail"]
	if trail != null:
		trail.emitting = false
		if is_inside_tree():
			get_tree().create_timer(trail.lifetime + 0.1).timeout.connect(func() -> void: _trails.append(trail))
		else:
			_trails.append(trail)


func _ground(x: float, z: float) -> float:
	return ground_height.call(x, z) if ground_height.is_valid() else 0.0
