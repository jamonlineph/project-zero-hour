class_name UnitDef
extends RefCounted
## A unit's content definition, already converted into simulation units.
## Built by ContentDb from res://data/units/<id>.json. Treat it as read-only.

var id: String = ""
var faction: String = ""        ## "us" (America), "ph" (Philippines), "cn" (China) or "eu" (EU)
var role: String = ""           ## see docs/design/units-and-buildings.md
var name: String = ""           ## generic display name (localization keys come later)
var armor_class: String = ""    ## see docs/design/combat.md
var max_hp: int = 1
var cost: int = 0
var speed: int = 0              ## fixed-point meters per tick
var turn_rate: int = Fx.ANGLE_FULL  ## binary angle units per tick; ANGLE_FULL = turns instantly
var radius: int = 0             ## fixed-point meters
var vision: int = 45 * Fx.ONE   ## sight radius, fixed-point meters (data: vision_cm)
var weapons: Array[WeaponDef] = []
var build_ticks: int = 1        ## production time (data: build_time_ms)
var requires: PackedStringArray = []   ## building ids the player must own (built)
var builder: bool = false       ## can construct and repair buildings
var gatherer: bool = false      ## collects supply
var flying: bool = false        ## flies over terrain (default: armor class "drone")
var endurance_ticks: int = 0    ## drones: flight time on a full charge (data: endurance_s); 0 = unlimited
var fiber_optic: bool = false   ## drones: immune to jamming and spoofing
var spotter: bool = false       ## marks targets for kill-chain weapons (P2-04)
var crusher: bool = false       ## hurts enemies it drives over (P3-07, CrushSystem)
var stealth: bool = false       ## hidden unless detected (P3-09, StealthSystem)
var bayanihan: bool = false    ## helps friendly builders and repairs vehicles nearby (P3-26c2, BayanihanSystem)
var amphibious: bool = false  ## crosses deep water at rules.amphibious_water_speed_percent (P3-26d2)
var veterancy: bool = true      ## false: never gains veterancy (P3-26d1: China's robot squads)
var stealth_when_still: bool = false  ## hidden like `stealth`, but only while it isn't moving (P3-26c2: Scout Rangers)
var detection: int = 0          ## fixed-point meters: sees stealthy units this close (P3-09)
var transport_capacity: int = 0 ## infantry squads it carries (P3-06); 0 = not a transport
var rearm_ticks: int = 0        ## aircraft (P3-04a, AirSystem): empty to full ammo at the airbase; 0 = not an aircraft
var jet: bool = false           ## a jet (P3-04b): never loiters, holds fire while parked
var pass_distance: int = 0      ## jets: how far past the target a strafing pass flies (fixed-point m)
## Swarm launchers (P3-02c, LaunchSystem; data: "launcher": {unit, count,
## range_cm, cooldown_s}). Empty unit = not a launcher.
var launch_unit: String = ""
var launch_count: int = 0
var launch_range: int = 0       ## fixed-point meters
var launch_cooldown_ticks: int = 0
## Special abilities (P3-02f, AbilitySystem; data: "abilities").
var abilities: Array[AbilityDef] = []
## Healing aura (P3-12a, HealSystem; data: "heal_aura": {radius_cm,
## percent_per_s, classes}). 0 radius = none.
var heal_radius: int = 0
var heal_percent_per_s: int = 0
var heal_classes: PackedStringArray = []
var aps_charges: int = 0        ## active protection charges (P2-06)
var cage_hits: int = 0          ## drone hits cage armor softens (P2-06)
var decoy_of: String = ""       ## decoys: the unit id it imitates (P2-08)
var requires_unlock: String = ""  ## a commander unlock (power id) needed to build it (P2-09)
var hero: bool = false          ## a hero (P4-10): one per player at a time, alive or queued
var requires_rank: int = 0      ## commander rank needed to train it (P4-10)
## Flown in instead of walking out (P3-12b): a cargo strike that brings the
## finished unit from the player's map edge to the rally point.
var arrives_by: String = ""
## Jammer (data: "jammer": {radius_cm, strength, spoof_radius_cm, spoof_range_cm, spoof_cooldown_s}).
var jam_radius: int = 0
var jam_strength: int = 0
var spoof_radius: int = 0
var spoof_range: int = 0
var spoof_cooldown_ticks: int = 0
var gather_capacity: int = 0
var gather_load_ticks: int = 1
var gather_unload_ticks: int = 1
var model_path: String = ""     ## res:// path to a .glb; may not exist yet
var icon_path: String = ""      ## res:// path to a .png build icon; may not exist yet


func is_infantry() -> bool:
	return armor_class == "infantry"
