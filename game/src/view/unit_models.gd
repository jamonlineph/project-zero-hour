class_name UnitModels
extends RefCounted
## Makes the nodes a UnitView shows (split out of UnitView): the Blender
## model of a unit or building with its look, team colors and markings, or a
## placeholder shape when there is none; supply crates; missiles and strike
## jets; the selection ring and a jamming field's ring. View only.

const RING_COLOR := Color(0.35, 1.0, 0.45)


## A unit's model: the .glb (or a mod's, P3-17) with the shared textures and
## baked shading, team colors, insignia and number; a placeholder otherwise.
static func unit(def: UnitDef, radius_m: float, team_color: Color, entity_id: int) -> Node3D:
	var instance: Node3D = ModAssets.load_model(def.model_path) if def != null else null
	if instance != null:
		ModelLook.apply(instance, false)   # shared textures and baked shading (art pass)
		TeamColors.apply(instance, team_color)
		Markings.apply(instance, def.faction, Markings.number_of(entity_id))   # insignia and number (P4-20c)
		return instance
	return placeholder(def, radius_m, team_color)


static func building(def: BuildingDef, e: SimEntity, team_color: Color) -> Node3D:
	if def != null and def.id == "civilian_house":
		return HouseModel.make(e.building.w * 2.0, e.building.h * 2.0, e.building.cell_x + e.building.cell_y)
	if def != null and def.bridge:
		return BridgeModel.make(e.building.w * 2.0, e.building.h * 2.0)   # P3-11
	var instance: Node3D = ModAssets.load_model(def.model_path) if def != null else null   # or a mod's .glb (P3-17)
	if instance != null:
		ModelLook.apply(instance, true)
		TeamColors.apply(instance, team_color)
		return instance
	# Placeholder: a block the size of the footprint with a team-colored band.
	var size := Vector3(e.building.w * 2.0 * 0.9, 4.0, e.building.h * 2.0 * 0.9)
	var holder := Node3D.new()
	holder.name = "Placeholder"
	var body := _box(size, Color(0.5, 0.5, 0.47))
	body.position.y = size.y * 0.5
	holder.add_child(body)
	var band := _box(Vector3(size.x * 1.02, 0.6, size.z * 1.02), team_color)
	band.position.y = size.y * 0.7
	holder.add_child(band)
	return holder


static func supply_crates() -> Node3D:
	var holder := Node3D.new()
	holder.name = "SupplyCrates"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.62, 0.25)
	for i: int in 4:
		var crate := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.4, 1.0, 1.4)
		crate.mesh = box
		crate.material_override = mat
		crate.position = Vector3((i % 2) * 1.6 - 0.8, 0.5 + (1.0 if i == 3 else 0.0), (i / 2) * 1.6 - 0.8 if i < 3 else 0.0)
		holder.add_child(crate)
	return holder


## Used until a Blender model exists for this unit.
static func placeholder(def: UnitDef, radius_m: float, team_color: Color) -> Node3D:
	var mesh_instance := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = team_color
	if def != null and def.is_infantry():
		var capsule := CapsuleMesh.new()
		capsule.radius = radius_m * 0.35
		capsule.height = radius_m * 1.4
		mesh_instance.mesh = capsule
		mesh_instance.position.y = capsule.height * 0.5
	else:
		var box := BoxMesh.new()
		box.size = Vector3(radius_m * 1.2, radius_m * 0.6, radius_m * 1.8)
		mesh_instance.mesh = box
		mesh_instance.position.y = box.size.y * 0.5
	mesh_instance.material_override = mat
	var holder := Node3D.new()
	holder.name = "Placeholder"
	holder.add_child(mesh_instance)
	return holder


## Missiles and strike jets (P2-07): simple shapes in code; a jet's wing is
## team-colored.
static func strike(aircraft: bool, team_color: Color) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Placeholder"
	holder.add_child(_box(Vector3(0.5, 0.5, 3.2) if not aircraft else Vector3(1.4, 0.8, 7.0), Color(0.55, 0.56, 0.55)))
	if aircraft:
		holder.add_child(_box(Vector3(8.0, 0.2, 2.2), team_color))
	return holder


## A faint ring showing a jamming field's reach (P2-03).
static func field_ring(radius_m: float) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius_m - 0.4
	torus.outer_radius = radius_m
	torus.rings = 64
	torus.ring_segments = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.4, 1.0, 0.45)
	var ring := MeshInstance3D.new()
	ring.name = "JammingField"
	ring.mesh = torus
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(1.0, 0.05, 1.0)
	ring.position.y = 0.3
	return ring


## The selection ring, hidden until the unit is selected or hovered.
static func selection_ring(radius_m: float) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius_m * 1.05
	torus.outer_radius = radius_m * 1.2
	torus.rings = 32
	torus.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = RING_COLOR
	var ring := MeshInstance3D.new()
	ring.name = "SelectionRing"
	ring.mesh = torus
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(1.0, 0.15, 1.0)
	ring.position.y = 0.05
	ring.visible = false
	return ring


static func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	return mi
