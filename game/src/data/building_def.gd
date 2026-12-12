class_name BuildingDef
extends RefCounted
## A building's content definition in sim units, built by ContentDb from
## res://data/buildings/<id>.json.

var id: String = ""
var faction: String = ""
var name: String = ""
var armor_class: String = "structure"
var max_hp: int = 1
var cost: int = 0
var footprint_w: int = 1        ## cells (2 m each)
var footprint_h: int = 1
var build_ticks: int = 1
var power: int = 0
var vision: int = 50 * Fx.ONE
var requires: PackedStringArray = []
var produces: PackedStringArray = []
var dropoff: bool = false
var free_unit: String = ""
## Infantry units it can hold (P3-05); 0 = can't be garrisoned.
var garrison_capacity: int = 0
var limit: int = 0              ## most a player may have at once (0 = any number; superweapons: 1)
var requires_rank: int = 1      ## commander rank needed to build it (P3-03)
## Abilities (P3-03: the superweapon is one; AbilitySystem).
var abilities: Array[AbilityDef] = []
## Neutral capturable buildings (P3-08a): capture time (0 = not capturable),
## credits paid to the owner every 10 s, and a healing aura (HealSystem).
var capture_ticks: int = 0
var income: int = 0
## Remittance offices (P3-26c2): income rises by income_bonus_percent once
## the owner has chosen the income_bonus_unlock power.
var income_bonus_unlock: String = ""
var income_bonus_percent: int = 0
var heal_radius: int = 0
var heal_percent_per_s: int = 0
var heal_classes: PackedStringArray = []
## P3-08b: a cell tower spots for kill-chain weapons within its vision; a
## rail depot makes its owner's vehicles build this many percent faster.
var spotter: bool = false
var vehicle_build_bonus_percent: int = 0
## Procurement (P3-02e, Philippines): orders here cost this much more and are flown
## in by `delivery_strike` (a cargo flight) after delivery_ticks, instead of
## being built. 0 = an ordinary factory.
var procurement_percent: int = 0
var delivery_ticks: int = 0
var delivery_strike: String = ""
## Minefields (P3-10a): units walk over it (no footprint on the map), it is
## hidden from enemies, and it goes off under an enemy ground unit.
var walkable: bool = false
## Stops ground vehicles only; infantry walk through (tank obstacles, P3-10b).
var blocks_vehicles: bool = false
## A jamming field around the building while it is finished and powered
## (China's jamming station, P3-01); 0 = none.
var jam_radius: int = 0
var jam_strength: int = 1
## A map bridge (P3-11): collapses at 0 hp instead of dying; builders repair it.
var bridge: bool = false
var stealth: bool = false
var mine_damage: int = 0
var mine_damage_type: String = "anti_tank"
var mine_trigger: int = 0      ## fixed-point meters
var mine_splash: int = 0       ## fixed-point meters
var weapons: Array[WeaponDef] = []
var model_path: String = ""
var icon_path: String = ""


## True if one of its abilities is a superweapon (P3-03); skirmish options can
## rule these out (P4-10).
func is_superweapon() -> bool:
	for a: AbilityDef in abilities:
		if a.kind == "superweapon":
			return true
	return false
