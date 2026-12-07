class_name FlightLook
extends RefCounted
## Flyers in the air (P4-12b). The sim keeps every unit on the ground plane,
## so the view lifts helicopters, jets and drones to their flying height,
## sets them down while they're parked (aircraft rearming at their airbase,
## drones on their launcher) and puts a soft shadow on the ground under them,
## so it's clear where they are and what's under them. UnitView drives it
## every frame. View only.

const HELI_M: float = 8.0
const JET_M: float = 12.0
const DRONE_M: float = 6.0         ## UnitView.DRONE_HOVER_M
const PARKED_AIRCRAFT_M: float = 0.4
const PARKED_DRONE_M: float = 1.0
const CLIMB_M_PER_S: float = 4.0
const SHADOW_ALPHA: float = 0.4

var model: Node3D
var cruise: float = HELI_M    ## flying height
var parked: float = PARKED_AIRCRAFT_M
var lift: float = 0.0         ## the model's height above the ground now
var shadow: MeshInstance3D
var _shadow_size: float = 1.0

static var _shadow_mesh: PlaneMesh


## Units that fly: drones, and aircraft marked "flying" in their data.
static func wanted(def: UnitDef) -> bool:
	return def != null and def.flying


func _init(unit_model: Node3D, def: UnitDef, entity: SimEntity, width_m: float) -> void:
	model = unit_model
	if def.armor_class == "drone":
		cruise = DRONE_M
		parked = PARKED_DRONE_M
	else:
		cruise = JET_M if def.pass_distance > 0 else HELI_M
	lift = parked if is_parked(entity) else cruise
	model.position.y = lift
	_shadow_size = maxf(width_m, 1.2)
	shadow = make_shadow()
	_place_shadow()


## Parked on its pad: an aircraft rearming at home, a drone on its launcher.
static func is_parked(e: SimEntity) -> bool:
	return (e.drone != null and e.drone.docked) or (e.aircraft != null and e.aircraft.docked)


func step(e: SimEntity, delta: float) -> void:
	lift = move_toward(lift, parked if is_parked(e) else cruise, CLIMB_M_PER_S * delta)
	model.position.y = lift
	_place_shadow()


## The shadow shrinks a little as the flyer climbs.
func _place_shadow() -> void:
	var k: float = clampf(lift / maxf(cruise, 0.1), 0.0, 1.0)
	var s: float = _shadow_size * (1.0 - 0.3 * k)
	shadow.scale = Vector3(s, 1.0, s)


func make_shadow() -> MeshInstance3D:
	if _shadow_mesh == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(0.0, 0.0, 0.0, SHADOW_ALPHA))
		gradient.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = gradient
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = tex
		_shadow_mesh = PlaneMesh.new()
		_shadow_mesh.size = Vector2(1.0, 1.0)
		_shadow_mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "FlightShadow"
	mi.mesh = _shadow_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.08
	return mi
