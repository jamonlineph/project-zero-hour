class_name VehicleMotion
extends RefCounted
## Motion on vehicles and aircraft (models pass 3, P4-20), driven by their
## UnitView every frame:
## - gun recoil: the barrel kicks back along its own axis when the unit fires
##   and eases forward again over RECOIL_S;
## - banking: aircraft (and, a little, drones) roll into their turns.
## View only.

const RECOIL_M: float = 0.35
const RECOIL_S: float = 0.25
const BANK_PER_TURN: float = 8.0    ## roll for each radian turned in a tick
const AIRCRAFT_BANK: float = 0.5    ## the most an aircraft rolls (radians)
const DRONE_BANK: float = 0.25

var barrel: Node3D
var barrel_rest := Vector3.ZERO
var model: Node3D
var max_bank: float = 0.0
var recoil_left: float = 0.0
var bank: float = 0.0


func _init(unit_model: Node3D, unit_barrel: Node3D, def: UnitDef) -> void:
	model = unit_model
	barrel = unit_barrel
	if barrel != null:
		barrel_rest = barrel.position
	if def != null and def.flying:
		max_bank = DRONE_BANK if def.armor_class == "drone" else AIRCRAFT_BANK


## Whether a unit of `def` with these parts has anything to move.
static func wanted(unit_barrel: Node3D, def: UnitDef) -> bool:
	return unit_barrel != null or (def != null and def.flying)


func recoil() -> void:
	if barrel != null:
		recoil_left = RECOIL_S


func step(e: SimEntity, delta: float) -> void:
	if barrel != null and (recoil_left > 0.0 or barrel.position != barrel_rest):
		recoil_left = maxf(0.0, recoil_left - delta)
		var k: float = recoil_left / RECOIL_S
		barrel.position = barrel_rest - barrel.basis.z.normalized() * RECOIL_M * k * k
	if max_bank > 0.0 and model != null:
		var turn: float = float(Fx.angle_diff(e.prev_facing, e.facing)) * TAU / float(Fx.ANGLE_FULL)
		var target: float = clampf(-turn * BANK_PER_TURN, -max_bank, max_bank)
		bank = lerpf(bank, target, clampf(delta * 5.0, 0.0, 1.0))
		model.rotation.z = bank
