class_name CommandDef
extends RefCounted
## A faction's Command (P5-02, data/commands/<id>.json): a variant of the
## faction picked before a match, like the genre's sub-faction commanders,
## with original content. It grants upgrades from the start (stat changes
## for some units), changes some prices, and rules some units or buildings
## out. Every faction also has its standard Command: no file, id "".

var id: String = ""
var faction: String = ""
var name: String = ""
var description: String = ""
var upgrades: PackedStringArray = []          ## global upgrades granted at the start (granted: true)
var cost_percent: Dictionary[String, int] = {}   ## unit or building id -> percent added to its price
var banned: PackedStringArray = []            ## unit and building ids it can't build
