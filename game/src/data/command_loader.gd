class_name CommandLoader
extends RefCounted
## Loads faction Commands (P5-02, CommandDef) into ContentDb and checks that
## everything they name exists and belongs to their faction.


static func load_command(db: ContentDb, path: String) -> void:
	var parsed: Variant = db.read_json(path)
	if not parsed is Dictionary:
		db.errors.append("%s: expected a JSON object" % path)
		return
	var src: Dictionary = parsed
	var c := CommandDef.new()
	c.id = db.req_string(src, "id", path)
	c.faction = db.req_string(src, "faction", path)
	c.name = db.req_string(src, "name", path)
	c.description = str(src.get("description", ""))
	c.upgrades = db.string_list(src, "upgrades", path)
	c.banned = db.string_list(src, "banned", path)
	var costs: Variant = src.get("cost_percent", {})
	if not costs is Dictionary:
		db.errors.append("%s: 'cost_percent' must be an object" % path)
	else:
		for k: Variant in costs:
			var pct: int = int(costs[k])
			if pct <= -100:
				db.errors.append("%s: cost_percent for %s must be above -100" % [path, k])
			c.cost_percent[str(k)] = pct
	var own: Variant = src.get("units", {})
	if not own is Dictionary:
		db.errors.append("%s: 'units' must be an object" % path)
	else:
		for k: Variant in own:
			c.units[str(k)] = maxi(0, int(own[k]))
	var mix: Variant = src.get("ai_mix", {})
	if not mix is Dictionary:
		db.errors.append("%s: 'ai_mix' must be an object" % path)
	else:
		for k: Variant in mix:
			c.ai_mix[str(k)] = int(mix[k])
	if c.id != "":
		db.commands[c.id] = c


## Every id a Command names must exist and be its own faction's. A unit can
## belong to one Command only, and must be built somewhere.
static func validate(db: ContentDb) -> void:
	db.command_units.clear()
	for c: CommandDef in db.commands.values():
		for u: String in c.units:
			if db.command_units.has(u):
				db.errors.append("unit %s belongs to two Commands: %s and %s" % [u, db.command_units[u], c.id])
			db.command_units[u] = c.id
			var made: bool = false
			for b: BuildingDef in db.buildings.values():
				if b.produces.has(u):
					made = true
			if not made:
				db.errors.append("command %s's own unit %s isn't built anywhere" % [c.id, u])
		for u: String in c.upgrades:
			var up: UpgradeDef = db.upgrades.get(u)
			if up == null:
				db.errors.append("command %s grants unknown upgrade '%s'" % [c.id, u])
			elif not up.granted:
				db.errors.append("command %s grants upgrade '%s', which isn't marked granted" % [c.id, u])
		for id: String in c.banned + PackedStringArray(c.cost_percent.keys()) + PackedStringArray(c.units.keys()) \
				+ PackedStringArray(c.ai_mix.keys()):
			var def_faction: String = ""
			if db.units.has(id):
				def_faction = db.units[id].faction
			elif db.buildings.has(id):
				def_faction = db.buildings[id].faction
			else:
				db.errors.append("command %s names unknown unit or building '%s'" % [c.id, id])
				continue
			if def_faction != c.faction:
				db.errors.append("command %s (%s) names %s of faction %s" % [c.id, c.faction, id, def_faction])
