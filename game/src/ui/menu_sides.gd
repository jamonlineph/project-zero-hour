class_name MenuSides
extends RefCounted
## The skirmish menu's side labels (P5-02, split out of MainMenu in P4-09).
## Since P4-21b the side buttons open the faction cards (FactionPicker).


## The skirmish modes in the menu's order: [players, teams, free-for-all].
const MODES: Array[Array] = [[2, false, false], [4, true, false], [4, false, true], [6, true, false], [6, false, true]]


## Skirmish maps for a mode with `seats` players, in id order.
static func maps_for(content: ContentDb, seats: int) -> Array[String]:
	var ids: Array[String] = []
	for id: String in content.maps:
		var m: MapDef = content.maps[id]
		if m.skirmish and m.start_positions.size() == seats:
			ids.append(id)
	ids.sort()
	return ids


static func mode_label(seats: int, team: bool, ffa: bool) -> String:
	if ffa:
		return Loc.t("Free-for-all (6)") if seats == 6 else Loc.t("Free-for-all")
	if team:
		return Loc.t("3v3 with allies") if seats == 6 else Loc.t("2v2 with ally")
	return "1v1"


## "America" or "America · Air Cavalry Command".
static func label(content: ContentDb, f: String, c: String) -> String:
	var name: String = Loc.t(MatchConfig.FACTIONS[f])
	var def: CommandDef = content.get_command(c)
	return name if def == null else "%s · %s" % [name, Loc.t(def.name)]


## The 2v2 row's two buttons: the ally and the second enemy, or in a
## free-for-all (P4-09) the second and third enemies.
static func team_row(ffa: bool, faction: String, enemy: String, ally: String, enemy2: String) -> Array[String]:
	var names: Dictionary = MatchConfig.FACTIONS
	if ffa:
		return [Loc.t("Enemy 2: %s") % Loc.t(names[ally if ally != "" else enemy]),
			Loc.t("Enemy 3: %s") % Loc.t(names[enemy2 if enemy2 != "" else enemy])]
	return [Loc.t("Ally: %s") % Loc.t(names[ally if ally != "" else faction]),
		Loc.t("Enemy 2: %s") % Loc.t(names[enemy2 if enemy2 != "" else enemy])]
