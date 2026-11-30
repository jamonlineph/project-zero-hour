class_name MenuSides
extends RefCounted
## The skirmish menu's side buttons (P5-02, split out of MainMenu in P4-09):
## each faction, then each of its Commands, then the next faction.


## [faction, command] after the given one: the faction's Commands in turn,
## then the next faction with its standard Command.
static func next(content: ContentDb, f: String, c: String) -> Array:
	var commands: Array[String] = content.commands_of(f)
	var i: int = commands.find(c)   # -1 for the standard Command
	if i + 1 < commands.size():
		return [f, commands[i + 1]]
	var ids: Array = MatchConfig.FACTIONS.keys()
	return [ids[(ids.find(f) + 1) % ids.size()], ""]


## "America" or "America · Air Cavalry Command".
static func label(content: ContentDb, f: String, c: String) -> String:
	var name: String = Loc.t(MatchConfig.FACTIONS[f])
	var def: CommandDef = content.get_command(c)
	return name if def == null else "%s · %s" % [name, Loc.t(def.name)]
