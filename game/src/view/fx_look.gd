class_name FxLook
extends RefCounted
## How every particle effect looks (P4-11, effects pass 2): one place that
## builds the particle systems for CombatEffects (one-shot bursts), DamageFx
## (smoke and fire that keep going) and ProjectileView (missile trails).
## Sprites are the generated textures in res://assets/textures/fx
## (tools/gen_textures.py), tinted by color ramps; billboards turn and grow
## so puffs don't look like flat squares. View only.

enum Kind { MUZZLE, EXPLOSION, SMOKE, DEATH, FIRE, DEBRIS, SPARKS, DUST }

const DIR: String = "res://assets/textures/fx/"

static var _textures: Dictionary = {}
## The materials and settings of each looping look, built once and shared by
## every emitter made from it, so a burning battle doesn't rebuild them for
## every smoke column. (Resources, not nodes: nothing to free at exit.)
static var _looks: Dictionary = {}


static func texture(name: String) -> Texture2D:
	if not _textures.has(name):
		var path: String = DIR + name + ".png"
		_textures[name] = load(path) if ResourceLoader.exists(path) else null
	return _textures[name]


## A one-shot burst of `kind` (CombatEffects pools these). `saver` halves it.
static func burst(kind: int, saver: bool) -> GPUParticles3D:
	var p := _base()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.95
	var m: ParticleProcessMaterial = p.process_material
	var draw: StandardMaterial3D = (p.draw_pass_1 as PrimitiveMesh).material
	match kind:
		Kind.MUZZLE:
			_shape(p, m, 5, 0.09, 25.0, 2.0, 4.0, 0.5, 0.9)
			_sprite(p, draw, "fx_glow", 0.8, true)
			_ramp(m, [Color(1.0, 0.95, 0.6, 1.0), Color(1.0, 0.5, 0.1, 0.0)])
		Kind.EXPLOSION:
			_shape(p, m, 14, 0.55, 80.0, 2.5, 6.5, 0.9, 1.8)
			_sprite(p, draw, "fx_flame", 1.4, true)
			_ramp(m, [Color(1.0, 0.95, 0.6, 1.0), Color(1.0, 0.45, 0.1, 0.9), Color(0.25, 0.15, 0.1, 0.0)])
			_grow(m, 0.6, 1.4)
		Kind.SMOKE:
			_shape(p, m, 12, 3.0, 30.0, 0.5, 1.6, 1.4, 2.8)
			p.explosiveness = 0.5
			m.gravity = Vector3(0.3, 0.9, 0.0)
			_sprite(p, draw, "fx_puff", 1.8, false)
			_ramp(m, [Color(0.3, 0.28, 0.26, 0.75), Color(0.42, 0.41, 0.4, 0.45), Color(0.5, 0.5, 0.5, 0.0)])
			_grow(m, 0.5, 2.2)
		Kind.DEATH:
			_shape(p, m, 26, 0.95, 90.0, 4.0, 10.0, 1.2, 2.6)
			_sprite(p, draw, "fx_flame", 1.8, true)
			_ramp(m, [Color(1.0, 0.97, 0.7, 1.0), Color(1.0, 0.5, 0.08, 0.95), Color(0.2, 0.12, 0.08, 0.0)])
			_grow(m, 0.5, 1.6)
		Kind.FIRE:
			_shape(p, m, 16, 0.8, 15.0, 1.0, 2.5, 0.8, 1.5)
			p.explosiveness = 0.3
			m.gravity = Vector3(0.0, 2.5, 0.0)
			_sprite(p, draw, "fx_flame", 1.1, true)
			_ramp(m, [Color(1.0, 0.9, 0.5, 0.9), Color(1.0, 0.4, 0.05, 0.7), Color(0.3, 0.1, 0.05, 0.0)])
			_grow(m, 1.0, 0.3)
		Kind.DEBRIS:
			_shape(p, m, 10, 1.6, 70.0, 5.0, 11.0, 0.6, 1.4)
			m.gravity = Vector3(0.0, -14.0, 0.0)
			m.angular_velocity_min = -540.0
			m.angular_velocity_max = 540.0
			var chunk := BoxMesh.new()
			chunk.size = Vector3(0.35, 0.25, 0.45)
			var dark := StandardMaterial3D.new()
			dark.albedo_color = Color(0.16, 0.15, 0.13)
			dark.roughness = 1.0
			chunk.material = dark
			p.draw_pass_1 = chunk
			p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_DISABLED
		Kind.SPARKS:
			_shape(p, m, 14, 0.4, 70.0, 6.0, 12.0, 0.15, 0.35)
			m.gravity = Vector3(0.0, -12.0, 0.0)
			_sprite(p, draw, "fx_glow", 0.5, true)
			_ramp(m, [Color(1.0, 0.95, 0.7, 1.0), Color(1.0, 0.55, 0.15, 0.0)])
		Kind.DUST:
			_shape(p, m, 6, 1.8, 40.0, 0.4, 1.2, 1.0, 2.0)
			p.explosiveness = 0.7
			m.gravity = Vector3(0.0, 0.4, 0.0)
			_sprite(p, draw, "fx_puff", 1.6, false)
			_ramp(m, [Color(0.62, 0.55, 0.42, 0.5), Color(0.7, 0.65, 0.55, 0.0)])
			_grow(m, 0.6, 1.8)
	if saver:
		p.amount = maxi(2, p.amount / 2)
	return p


## Smoke or fire that keeps going (damage states, burning wrecks, missile
## trails): emitting on, not one-shot. `size` scales the puffs.
static func loop(kind: int, size: float, saver: bool) -> GPUParticles3D:
	var p: GPUParticles3D = _from_look("loop:%d:%s" % [kind, saver], func() -> GPUParticles3D: return _build_loop(kind, saver))
	p.scale = Vector3.ONE * size
	return p


static func _build_loop(kind: int, saver: bool) -> GPUParticles3D:
	var p: GPUParticles3D = burst(kind, saver)
	p.one_shot = false
	p.explosiveness = 0.0
	p.emitting = true
	var m: ParticleProcessMaterial = p.process_material
	match kind:
		Kind.SMOKE:
			p.amount = 6 if saver else 10
			p.lifetime = 2.6
			m.initial_velocity_min = 0.6
			m.initial_velocity_max = 1.2
			m.spread = 12.0
		Kind.FIRE:
			p.amount = 6 if saver else 10
			p.lifetime = 0.7
	return p


## A missile's smoke trail: puffs left behind where it flew.
static func trail(saver: bool) -> GPUParticles3D:
	var p: GPUParticles3D = _from_look("trail:%s" % saver, func() -> GPUParticles3D: return _build_trail(saver))
	p.scale = Vector3.ONE * 0.45
	return p


## A new emitter with the shared look `key` (built by `build` the first time).
static func _from_look(key: String, build: Callable) -> GPUParticles3D:
	if not _looks.has(key):
		var proto: GPUParticles3D = build.call()
		_looks[key] = {"pm": proto.process_material, "mesh": proto.draw_pass_1, "amount": proto.amount,
			"lifetime": proto.lifetime, "explosiveness": proto.explosiveness}
		proto.free()
	var look: Dictionary = _looks[key]
	var p := GPUParticles3D.new()
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = look["pm"]
	p.draw_pass_1 = look["mesh"]
	p.amount = look["amount"]
	p.lifetime = look["lifetime"]
	p.explosiveness = look["explosiveness"]
	p.visibility_aabb = AABB(Vector3(-14, -4, -14), Vector3(28, 28, 28))
	p.emitting = true
	return p


static func _build_trail(saver: bool) -> GPUParticles3D:
	var p: GPUParticles3D = _build_loop(Kind.SMOKE, saver)
	p.scale = Vector3.ONE * 0.45
	p.amount = 10 if saver else 20
	p.lifetime = 1.4
	var m: ParticleProcessMaterial = p.process_material
	m.initial_velocity_min = 0.0
	m.initial_velocity_max = 0.3
	m.gravity = Vector3(0.0, 0.3, 0.0)
	_ramp(m, [Color(0.85, 0.83, 0.8, 0.6), Color(0.7, 0.7, 0.7, 0.0)])
	return p


static func _base() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.gravity = Vector3(0, -2.0, 0)
	m.angle_min = -180.0   # every puff turned differently
	m.angle_max = 180.0
	p.process_material = m
	var quad := QuadMesh.new()
	var draw := StandardMaterial3D.new()
	draw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	draw.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	draw.billboard_keep_scale = true
	draw.vertex_color_use_as_albedo = true
	draw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = draw
	p.draw_pass_1 = quad
	# Effects fly a little way from their origin; keep them from culling.
	p.visibility_aabb = AABB(Vector3(-14, -4, -14), Vector3(28, 28, 28))
	return p


static func _shape(p: GPUParticles3D, m: ParticleProcessMaterial, amount: int, life: float, spread: float,
		v_min: float, v_max: float, s_min: float, s_max: float) -> void:
	p.amount = amount
	p.lifetime = life
	m.spread = spread
	m.initial_velocity_min = v_min
	m.initial_velocity_max = v_max
	m.scale_min = s_min
	m.scale_max = s_max


static func _sprite(p: GPUParticles3D, draw: StandardMaterial3D, tex: String, size: float, additive: bool) -> void:
	(p.draw_pass_1 as QuadMesh).size = Vector2(size, size)
	draw.albedo_texture = texture(tex)
	if additive:
		draw.blend_mode = BaseMaterial3D.BLEND_MODE_ADD


static func _ramp(m: ParticleProcessMaterial, colors: Array[Color]) -> void:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray(colors)
	if colors.size() == 3:
		ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var tex := GradientTexture1D.new()
	tex.gradient = ramp
	m.color_ramp = tex


## Puffs start at `from` times their size and end at `to` times it.
static func _grow(m: ParticleProcessMaterial, from: float, to: float) -> void:
	var curve := Curve.new()
	curve.max_value = maxf(from, to)
	curve.add_point(Vector2(0.0, from))
	curve.add_point(Vector2(1.0, to))
	var tex := CurveTexture.new()
	tex.curve = curve
	m.scale_curve = tex
