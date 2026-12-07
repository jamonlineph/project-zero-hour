class_name ModelLook
extends RefCounted
## Surfaces for the generated models (art pass, 2026-11-30). The Blender
## generator exports plain colored materials plus baked shading in the
## vertex colors (blender/sf_finish.py), and the textures live once in
## res://assets/textures, shared by every model instead of embedded in each.
## This maps them by material name, the same rules the icons use:
##
## - "<faction>_body" / "<faction>_accent": the faction's camouflage on
##   vehicles (the accent darker); painted concrete in the material's own
##   color on buildings.
## - "metal", "dark": scratched metal and rubber, in the material's color.
## - everything (team_color and glass too): times the baked shading.
##
## Models without the baked shading (a mod's or hand-made art) are left as
## they are. View only.

const DIR: String = "res://assets/textures/"
const TILE_M: float = 4.0   ## meters per texture repeat (sf_finish uses the same)

static var _made: Dictionary = {}       ## key -> StandardMaterial3D, shared by all units
static var _textures: Dictionary = {}   ## texture name -> Texture2D (or null if missing)
## Surface detail (P4-20c): a normal map on the shared materials, armor
## panels and rivets on vehicles, concrete blocks on buildings. It costs a
## texture read per pixel, so only the High preset turns it on
## (GameSettings.surface_detail; battery saver turns it off).
static var detail: bool = false
const NORMAL_STRENGTH: float = 0.7


## Applies the look to every generated surface under `model`. Call before
## TeamColors.apply, which then tints copies of team_color with shading on.
static func apply(model: Node, building: bool) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		var mesh: Mesh = mi.mesh
		if mesh == null or not _has_shading(mesh):
			continue
		for i: int in mesh.get_surface_count():
			var mat: Material = mesh.surface_get_material(i)
			if not mat is BaseMaterial3D:
				continue
			var base: BaseMaterial3D = mat
			base.vertex_color_use_as_albedo = true   # team_color and glass keep their own look, shaded
			var look: StandardMaterial3D = material_for(base, building)
			if look != null:
				mi.set_surface_override_material(i, look)


## The textured material for one imported material, or null to keep it.
static func material_for(mat: BaseMaterial3D, building: bool) -> StandardMaterial3D:
	var name: String = mat.resource_name
	var texture: String = ""
	var tint: Color = Color.WHITE
	if name.ends_with("_body") or name.ends_with("_accent"):
		if building:
			texture = "concrete"
			tint = wall_tint(mat.albedo_color)
		else:
			texture = "camo_" + name.get_slice("_", 0)
			tint = Color(0.75, 0.75, 0.75) if name.ends_with("_accent") else Color.WHITE
	elif name == "metal":
		texture = "metal"
		tint = _brighter(mat.albedo_color)
	elif name == "dark":
		texture = "rubber"
		tint = _brighter(mat.albedo_color)
	else:
		return null
	var tex: Texture2D = _texture(texture)
	if tex == null:
		return null
	var key: String = "%s|%s|%s" % [name, texture, tint.to_html()]
	if _made.has(key):
		return _made[key]
	var look := StandardMaterial3D.new()
	look.resource_name = name
	look.albedo_texture = tex
	look.albedo_color = tint
	look.vertex_color_use_as_albedo = true
	look.uv1_triplanar = true
	look.uv1_scale = Vector3.ONE / TILE_M
	look.uv1_triplanar_sharpness = 4.0
	look.roughness = maxf(mat.roughness, 0.55)
	# Without sky reflections (the game has none, and phones can't afford
	# them) metallic surfaces turn black: keep them mostly painted steel.
	look.metallic = minf(mat.metallic, 0.15)
	look.set_meta("detail_normal", "" if texture == "rubber" else ("blocks_n" if texture == "concrete" else "panels_n"))
	_set_normal(look, detail)
	_made[key] = look
	return look


## Turns surface detail on or off on every shared material, now and later.
static func set_detail(on: bool) -> void:
	detail = on
	for look: StandardMaterial3D in _made.values():
		_set_normal(look, on)


static func _set_normal(look: StandardMaterial3D, on: bool) -> void:
	var normal: String = str(look.get_meta("detail_normal", ""))
	var tex: Texture2D = _texture(normal) if on and normal != "" else null
	look.normal_enabled = tex != null
	look.normal_texture = tex
	look.normal_scale = NORMAL_STRENGTH


static func _has_shading(mesh: Mesh) -> bool:
	if not mesh is ArrayMesh:
		return false
	for i: int in mesh.get_surface_count():
		if ((mesh as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR) != 0:
			return true
	return false


static func _texture(name: String) -> Texture2D:
	if not _textures.has(name):
		var path: String = DIR + name + ".png"
		_textures[name] = load(path) if ResourceLoader.exists(path) else null
	return _textures[name]


## Buildings: the faction's paint color halfway to light concrete, so walls
## read as painted concrete, not as tank paint (the same as sf_finish.py).
static func wall_tint(c: Color) -> Color:
	return c.lerp(Color(0.93, 0.91, 0.86), 0.55)


## The plain material colors were picked for untextured surfaces; textures
## average a little below white, so lift the tint to keep the same brightness.
static func _brighter(c: Color) -> Color:
	return Color(minf(c.r * 1.25, 1.0), minf(c.g * 1.25, 1.0), minf(c.b * 1.25, 1.0))
