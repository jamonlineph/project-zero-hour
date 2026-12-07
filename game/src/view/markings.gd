class_name Markings
extends RefCounted
## Paints the marking plates on vehicles and aircraft (models pass 3c,
## P4-20c). The Blender generator puts flat plates on the models
## (blender/sf_markings.py): "insignia*" ones get the faction's insignia,
## "number_*" ones the unit's two-digit number. Both textures are drawn by
## tools/gen_markings.py; materials are shared (one per faction, one per
## number), so a hundred tanks add no new materials. Models without plates
## (infantry, drones, a mod's art) are left as they are. View only.

const DIR: String = "res://assets/textures/markings/"
const NUMBER_COLUMNS: int = 10   ## unit_numbers.png: "00".."99", ten to a row
const PAINT: Color = Color(0.9, 0.9, 0.86)

static var _insignia: Dictionary = {}   ## faction -> StandardMaterial3D (or null if no texture)
static var _numbers: Dictionary = {}    ## number -> StandardMaterial3D
static var _number_texture: Texture2D


## Paints every plate under `model`. Returns how many it painted.
static func apply(model: Node, faction: String, number: int) -> int:
	var painted: int = 0
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		var mat: Material = null
		if mi.name.begins_with("insignia"):
			mat = insignia_material(faction)
		elif mi.name.begins_with("number_"):
			mat = number_material(number)
		if mat != null and mi.mesh != null:
			# A surface material, not material_override: a wreck swaps each
			# surface's material for the charred one (UnitView.become_wreck).
			mi.set_surface_override_material(0, mat)
			painted += 1
	return painted


## The number a unit wears: 01 to 99 from its entity id, so every unit
## keeps the same one for its whole life and neighbors differ.
static func number_of(entity_id: int) -> int:
	return posmod(entity_id, 99) + 1


static func insignia_material(faction: String) -> StandardMaterial3D:
	if not _insignia.has(faction):
		var path: String = DIR + "insignia_%s.png" % faction
		_insignia[faction] = _plate_material(load(path) as Texture2D) if ResourceLoader.exists(path) else null
	return _insignia[faction]


static func number_material(number: int) -> StandardMaterial3D:
	number = clampi(number, 0, 99)
	if not _numbers.has(number):
		if _number_texture == null:
			_number_texture = load(DIR + "unit_numbers.png") as Texture2D
		var mat: StandardMaterial3D = _plate_material(_number_texture)
		var cell: float = 1.0 / NUMBER_COLUMNS
		mat.uv1_scale = Vector3(cell, cell, 1.0)
		mat.uv1_offset = Vector3((number % NUMBER_COLUMNS) * cell, (number / NUMBER_COLUMNS) * cell, 0.0)
		_numbers[number] = mat
	return _numbers[number]


static func _plate_material(texture: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	# Not the baked shading: it darkens a plate that stands this close to a
	# wall almost to black. A painted mark is a little off-white.
	mat.albedo_color = PAINT
	mat.roughness = 0.8
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat
