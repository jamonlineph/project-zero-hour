class_name SimMission
extends RefCounted
## A scripted mission's state (P4-04a, MissionSystem): its objectives and
## triggers, built from the scenario's "mission" block by MissionLoader.
## Ints and strings only.

const PENDING: int = 0
const DONE: int = 1
const FAILED: int = 2

var team: int = 1                         ## the side the mission is played for
var objectives: Array[Objective] = []
var triggers: Array[Trigger] = []


class Objective:
	extends RefCounted
	var id: String = ""
	var text: String = ""
	var kind: String = ""        ## destroy, protect, survive, reach, capture, eliminate, build
	var tag: String = ""         ## destroy, protect, capture: the tagged entities
	var def_id: String = ""      ## ...or every entity of this type (a map's own buildings); build: what to have
	var count: int = 1           ## build: how many (finished buildings, or units)
	var player: int = 0          ## eliminate: whose buildings
	var ticks: int = 0           ## survive: how long after it starts
	var rect := PackedInt64Array()   ## reach: x, y, w, h in fixed-point meters
	var after: String = ""       ## starts once this objective is done ("" = at once)
	var optional: bool = false   ## doesn't decide the mission
	var status: int = PENDING
	var start_tick: int = -1     ## -1 until it starts (shown to the player)


class Trigger:
	extends RefCounted
	var at_tick: int = -1        ## fires at this tick...
	var after: String = ""       ## ...or once this objective is done
	var message: String = ""
	var credits: int = 0
	var credits_player: int = 0
	var spawns: Array[Spawn] = []
	var fired: bool = false


class Spawn:
	extends RefCounted
	var def_id: String = ""
	var player: int = 0
	var count: int = 1
	var x: int = 0               ## fixed-point meters
	var y: int = 0
	var step_x: int = 0
	var step_y: int = 0
	var facing: int = 0
	var tag: String = ""
	var attack_x: int = -1       ## if >= 0, the spawned units attack-move here
	var attack_y: int = -1


func objective(id: String) -> Objective:
	for o: Objective in objectives:
		if o.id == id:
			return o
	return null


func write_hash(h: SimHash) -> void:
	h.add_int(team)
	for o: Objective in objectives:
		h.add_int(o.status)
		h.add_int(o.start_tick)
	for t: Trigger in triggers:
		h.add_bool(t.fired)
