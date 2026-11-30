class_name MissionLoader
extends RefCounted
## Turns a scenario's "mission" block (P4-04a) into a SimMission, with every
## number converted to the sim's integers. Format:
##   "mission": {"team": 1, "title": ..., "briefing": ...,
##     "objectives": [{"id", "text", "kind", "tag", "def", "count", "player",
##                     "seconds", "rect_m": [x, y, w, h], "after", "optional"}],
##     "triggers": [{"at_s" | "after", "message", "credits", "player",
##                   "spawn": [spawn entries as in the scenario, plus "tag"
##                   and "attack_m": [x, y]]}]}


static func build(src: Dictionary) -> SimMission:
	var m := SimMission.new()
	m.team = int(src.get("team", 1))
	for v: Variant in src.get("objectives", []):
		var d: Dictionary = v
		var o := SimMission.Objective.new()
		o.id = str(d.get("id", ""))
		o.text = str(d.get("text", ""))
		o.kind = str(d.get("kind", ""))
		o.tag = str(d.get("tag", ""))
		o.def_id = str(d.get("def", ""))
		o.count = maxi(1, int(d.get("count", 1)))
		o.player = int(d.get("player", 0))
		o.ticks = int(d.get("seconds", 0)) * SimWorld.TICK_RATE
		var r: Array = d.get("rect_m", [0, 0, 0, 0])
		o.rect = PackedInt64Array([Fx.from_int(int(r[0])), Fx.from_int(int(r[1])), Fx.from_int(int(r[2])), Fx.from_int(int(r[3]))])
		o.after = str(d.get("after", ""))
		o.optional = bool(d.get("optional", false))
		m.objectives.append(o)
	for v: Variant in src.get("triggers", []):
		var d: Dictionary = v
		var t := SimMission.Trigger.new()
		t.at_tick = int(d.get("at_s", -1)) * SimWorld.TICK_RATE if d.has("at_s") else -1
		t.after = str(d.get("after", ""))
		t.message = str(d.get("message", ""))
		t.credits = int(d.get("credits", 0))
		t.credits_player = int(d.get("player", 0))
		for sv: Variant in d.get("spawn", []):
			t.spawns.append(spawn_of(sv as Dictionary))
		m.triggers.append(t)
	return m


## A scenario spawn entry as a SimMission.Spawn.
static func spawn_of(s: Dictionary) -> SimMission.Spawn:
	var out := SimMission.Spawn.new()
	out.def_id = str(s.get("def", ""))
	out.player = int(s.get("player", 0))
	out.count = int(s.get("count", 1))
	out.x = Fx.from_int(int(s.get("x_m", 0)))
	out.y = Fx.from_int(int(s.get("y_m", 0)))
	out.step_x = Fx.from_int(int(s.get("step_x_m", 0)))
	out.step_y = Fx.from_int(int(s.get("step_y_m", 0)))
	out.facing = Fx.angle_from_degrees(int(s.get("facing_deg", 0)))
	out.tag = str(s.get("tag", ""))
	if s.has("attack_m"):
		var a: Array = s["attack_m"]
		out.attack_x = Fx.from_int(int(a[0]))
		out.attack_y = Fx.from_int(int(a[1]))
	return out
