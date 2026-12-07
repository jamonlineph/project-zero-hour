class_name CommandDef
extends RefCounted
## A faction's Command (P5-02, data/commands/<id>.json): a variant of the
## faction picked before a match, like the genre's sub-faction commanders,
## with original content. It grants upgrades from the start (stat changes
## for some units), changes some prices, rules some units or buildings out,
## and has units of its own that no other Command can build. Every faction also has its standard Command: no file, id "".

var id: String = ""
var faction: String = ""
var name: String = ""
var description: String = ""
var upgrades: PackedStringArray = []          ## global upgrades granted at the start (granted: true)
var cost_percent: Dictionary[String, int] = {}   ## unit or building id -> percent added to its price
var banned: PackedStringArray = []            ## unit and building ids it can't build
## Its own units (P5-02b): only players with this Command can build them.
## Unit id -> weight added to the AI's unit mix when it plays this Command.
var units: Dictionary[String, int] = {}
## How computer players with this Command change their unit mix (P5-02c):
## unit id -> weight added (negative: fewer). Steers them to its strengths.
var ai_mix: Dictionary[String, int] = {}
