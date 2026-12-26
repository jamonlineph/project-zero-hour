class_name AbilityDef
extends RefCounted
## A unit's special ability (P3-02f; data: a unit's "abilities" list). Used
## with a USE_ABILITY command; see AbilitySystem.

const KINDS: PackedStringArray = ["strike", "disable", "superweapon", "emp", "rally"]

var id: String = ""
var kind: String = ""           ## "strike": call strikes on a point; "disable": shut down an enemy building;
                                ## "superweapon": strikes anywhere, after a charge (P3-03);
                                ## "emp", "rally": hero abilities (P4-10, HeroAbilities)
var name: String = ""
var description: String = ""
var range: int = 0              ## fixed-point meters from the unit
var cooldown_ticks: int = 0
var strike_id: String = ""      ## strike: the StrikeDef
var count: int = 1              ## strike: how many
var from_building: bool = false ## superweapon: the strikes start at the building, not the map edge (P3-26d1: Drone Mothership)
var duration_ticks: int = 0     ## disable, emp, rally: how long
var radius: int = 0             ## emp, rally (P4-10, HeroAbilities): fixed-point meters around the point / the unit
var heal_percent: int = 0       ## rally: health given back at once, percent of max
var reload_percent: int = 0     ## rally: faster reloads while it lasts
