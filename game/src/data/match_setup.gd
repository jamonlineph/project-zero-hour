class_name MatchSetup
extends RefCounted
## Builds a SimWorld from a scenario: map, players, starting credits and
## starting units/buildings. Deterministic, so a replay only needs the
## scenario id, the seed and the command log (P1-20).
##
## Scenario JSON (game/data/scenarios/<id>.json):
##   "map": map id, "victory": "buildings" | "units" | "none",
##   "players": [{"id": 1, "team": 1, "faction": "us", "credits": 10000,
##                "command": "us_air_cavalry"}],   (command: optional, P5-02)
##   "spawns":  [{"def": "us_mbt", "player": 1, "x_m": 30, "y_m": 56,
##                "count": 3, "step_x_m": 0, "step_y_m": 8, "facing_deg": 0,
##                "built": true}]


## What a Brutal computer player earns, in percent (P4-09).
const BRUTAL_INCOME_PERCENT: int = 120

static func build(content: ContentDb, scenario_id: String, seed_value: int) -> SimWorld:
	var sc: Dictionary = content.scenarios.get(scenario_id, {})
	if sc.is_empty():
		push_error("MatchSetup: unknown scenario '%s'" % scenario_id)
		return null
	return build_from(content, sc, seed_value)


static func build_from(content: ContentDb, sc: Dictionary, seed_value: int) -> SimWorld:
	var map_def: MapDef = content.get_map(str(sc.get("map", "")))
	if map_def == null:
		push_error("MatchSetup: scenario '%s' has an unknown map" % str(sc.get("id", "?")))
		return null
	return build_on(content, map_def, sc, seed_value)


## build_from on a map that isn't in the content (the map editor's, P4-17b).
static func build_on(content: ContentDb, map_def: MapDef, sc: Dictionary, seed_value: int) -> SimWorld:
	var world := SimWorld.from_map(seed_value, map_def)
	world.content = content
	world.damage_matrix = content.damage_matrix
	world.rules = content.rules
	world.victory_rule = str(sc.get("victory", "buildings"))
	world.superweapons_off = not bool(sc.get("superweapons", true))   # skirmish options (P4-10)
	world.salvage = bool(sc.get("salvage", false))
	for p: Variant in sc.get("players", []):
		var pd: Dictionary = p
		var pid: int = int(pd.get("id", 0))
		world.player_team[pid] = int(pd.get("team", pid))
		var player: SimPlayer = world.get_player(pid)
		player.team = world.team_of(pid)
		player.faction = str(pd.get("faction", ""))
		player.credits = int(pd.get("credits", 0))
		var command: CommandDef = content.get_command(str(pd.get("command", "")))
		if command != null and command.faction == player.faction:   # P5-02
			player.command = command.id
		# Brutal computer players earn a quarter more (P4-09), unless the
		# scenario says otherwise.
		var bonus: int = BRUTAL_INCOME_PERCENT if pd.has("ai") and str(pd.get("difficulty", "")) == "brutal" else 100
		player.income_percent = clampi(int(pd.get("income_percent", bonus)), 50, 300)
	for site: PackedInt32Array in map_def.supply_sites:
		world.spawn_supply_site(Fx.from_int(site[0]), Fx.from_int(site[1]), site[2])
	# Town houses are neutral buildings infantry can garrison (P3-05).
	var house: BuildingDef = content.get_building("civilian_house")
	if house != null:
		for r: PackedInt32Array in map_def.civilian_buildings_m:
			world.spawn_structure(house, r[0], r[1], r[2], r[3])
	# Bridge decks are neutral bridges that can be destroyed and repaired (P3-11).
	var bridge: BuildingDef = content.get_building("bridge")
	if bridge != null:
		for r: PackedInt32Array in map_def.bridges_m:
			world.spawn_structure(bridge, r[0], r[1], r[2], r[3])
	# Neutral capturable buildings (P3-08a), centered on their points.
	for nb: Dictionary in map_def.neutral_buildings:
		var nd: BuildingDef = content.get_building(str(nb["def"]))
		if nd != null:
			var origin: Vector2i = world.footprint_origin(nd, Fx.from_int(int(nb["x"])), Fx.from_int(int(nb["y"])))
			world.spawn_building(nd, 0, origin.x, origin.y, true)
	for s: Variant in sc.get("spawns", []):
		if (s as Dictionary).has("tag"):
			MissionSystem.spawn(world, MissionLoader.spawn_of(s as Dictionary))   # tagged (P4-04a)
		else:
			_spawn(world, content, s as Dictionary)
	if sc.has("mission"):
		world.mission = MissionLoader.build(sc["mission"])
		world.victory_rule = "mission"
	for pid: int in world.player_team:
		CommandRules.apply_start(world, pid)   # the Commands' upgrades, starting units included
	return world


static func _spawn(world: SimWorld, content: ContentDb, s: Dictionary) -> void:
	var def_id: String = str(s.get("def", ""))
	var player: int = int(s.get("player", 0))
	var count: int = int(s.get("count", 1))
	var x_m: int = int(s.get("x_m", 0))
	var y_m: int = int(s.get("y_m", 0))
	var step_x: int = int(s.get("step_x_m", 0))
	var step_y: int = int(s.get("step_y_m", 0))
	var facing: int = Fx.angle_from_degrees(int(s.get("facing_deg", 0)))
	for i: int in count:
		var x: int = Fx.from_int(x_m + i * step_x)
		var y: int = Fx.from_int(y_m + i * step_y)
		var unit: UnitDef = content.get_unit(def_id)
		if unit != null:
			world.spawn_unit(unit, player, x, y, facing)
			continue
		var building: BuildingDef = content.get_building(def_id)
		if building != null:
			var origin: Vector2i = world.footprint_origin(building, x, y)
			if world.spawn_building(building, player, origin.x, origin.y, bool(s.get("built", true))) == 0:
				push_error("MatchSetup: no room for %s at (%d, %d) m" % [def_id, x_m, y_m])
