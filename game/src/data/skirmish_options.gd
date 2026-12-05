class_name SkirmishOptions
extends RefCounted
## Skirmish options (P4-10), chosen on the menu's Options screen and written
## into the scenario, so a replay or a saved game carries them:
##   "superweapons": false   nobody can build a superweapon (SimWorld.superweapons_off)
##   "salvage": true         destroyed vehicles drop credit crates (SalvageSystem)
##   start "army"            each player also starts with rules start_army
##   "game_speed": percent   single player only; the view runs the sim faster
##                           or slower (SimRunner.speed), the rules don't change
##   player 1's "color"      your color slot, 1-8 (P4-24, TeamColors); view only
## The defaults change nothing, so a scenario without options plays as before.

const SPEEDS: Array[int] = [75, 100, 125, 150]
const DEFAULTS: Dictionary = {"superweapons": true, "salvage": false, "start": "base", "speed": 100, "color": 1}
const COLORS: int = 8   ## TeamColors.NAMES.size()

## The choices for the next match (this session; the menu edits it).
static var current: Dictionary = DEFAULTS.duplicate()


static func get_value(key: String) -> Variant:
	return current.get(key, DEFAULTS[key])


static func is_default() -> bool:
	for k: String in DEFAULTS:
		if get_value(k) != DEFAULTS[k]:
			return false
	return true


## Moves one option on to its next choice.
static func cycle(key: String) -> void:
	match key:
		"superweapons", "salvage":
			current[key] = not bool(get_value(key))
		"start":
			current[key] = "army" if str(get_value(key)) == "base" else "base"
		"speed":
			current[key] = SPEEDS[(SPEEDS.find(int(get_value(key))) + 1) % SPEEDS.size()]
		"color":
			current[key] = int(get_value(key)) % COLORS + 1


## `sc` with the current options written in (a copy; `sc` is left alone).
static func apply(content: ContentDb, sc: Dictionary, options: Dictionary = current) -> Dictionary:
	var out: Dictionary = sc.duplicate(true)
	if not bool(options.get("superweapons", true)):
		out["superweapons"] = false
	if bool(options.get("salvage", false)):
		out["salvage"] = true
	if int(options.get("speed", 100)) != 100:
		out["game_speed"] = int(options.get("speed", 100))
	if int(options.get("color", 1)) != 1:
		for p: Variant in out.get("players", []):
			if int((p as Dictionary).get("id", 0)) == 1:
				(p as Dictionary)["color"] = int(options.get("color", 1))
	if str(options.get("start", "base")) == "army":
		var map: MapDef = content.get_map(str(out.get("map", "")))
		if map != null:
			(out["spawns"] as Array).append_array(_armies(content, map, out.get("players", [])))
	return out


## Every player's starting army, placed like the start kit: player n at
## start n, mirrored on the east half.
static func _armies(content: ContentDb, map: MapDef, players: Array) -> Array:
	var spawns: Array = []
	for slot: int in players.size():
		var p: Dictionary = players[slot]
		var start: Vector2i = map.start_positions[slot] if slot < map.start_positions.size() else Vector2i(20 + slot * 80, 50)
		var mirror: int = -1 if start.x > map.width_m / 2 else 1
		for item: Variant in content.start_army.get(str(p.get("faction", "")), []):
			var unit: Array = item
			spawns.append({"def": str(unit[0]), "player": int(p["id"]),
				"x_m": start.x + int(unit[1]) * mirror, "y_m": start.y + int(unit[2]),
				"facing_deg": 0 if mirror > 0 else 180})
	return spawns
