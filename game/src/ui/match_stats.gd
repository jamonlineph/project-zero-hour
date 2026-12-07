class_name MatchStats
extends RefCounted
## What each player did in a match, for the score screen at the end (genre
## staple; our own layout): units built, lost and destroyed, buildings built
## and lost, credits earned and commander powers used. UI only: counted from
## the sim's events as the view drains them (main.gd), never written back.
## A loaded save counts from the moment it was loaded.

const KEYS: Array[String] = ["units_built", "units_lost", "destroyed", "buildings_built", "buildings_lost",
	"credits", "powers"]

var per_player: Dictionary[int, Dictionary] = {}   ## player id -> {key: count}


## The column headings, in KEYS order, in the player's language.
static func labels() -> Array[String]:
	return [Loc.t("Units built"), Loc.t("Units lost"), Loc.t("Destroyed"), Loc.t("Buildings built"),
		Loc.t("Buildings lost"), Loc.t("Credits earned"), Loc.t("Powers used")]


func add(player: int, key: String, amount: int = 1) -> void:
	if player <= 0:
		return   # neutral
	if not per_player.has(player):
		var row: Dictionary = {}
		for k: String in KEYS:
			row[k] = 0
		per_player[player] = row
	per_player[player][key] += amount


func get_stat(player: int, key: String) -> int:
	return int(per_player.get(player, {}).get(key, 0))


## Counts one tick's (or frame's) events.
func observe(world: SimWorld, events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		match str(ev.get("type", "")):
			"produced":
				add(int(ev["player"]), "units_built")
			"built":
				add(int(ev["player"]), "buildings_built")
			"income":
				add(int(ev["player"]), "credits", int(ev.get("amount", 0)))
			"power_used":
				add(int(ev["player"]), "powers")
			"died":
				_died(world, ev)


func _died(world: SimWorld, ev: Dictionary) -> void:
	var def_id: String = str(ev.get("def_id", ""))
	var content: ContentDb = world.content
	if content == null or content.cost_of(def_id) <= 0:
		return   # free things (swarm drones, markers) don't count
	var victim: int = int(ev.get("player", 0))
	add(victim, "buildings_lost" if content.get_building(def_id) != null else "units_lost")
	var killer: SimEntity = world.get_entity(int(ev.get("killer", 0)))
	if killer != null and victim > 0 and world.are_enemies(killer.player_id, victim):
		add(killer.player_id, "destroyed")


## The score table: a header row, then one row per player (in id order).
func table(world: SimWorld, local_player: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "Score"
	grid.columns = KEYS.size() + 1
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	_cell(grid, "", UiTheme.TEXT_DIM)
	for label: String in labels():
		_cell(grid, label, UiTheme.TEXT_DIM)
	var ids: Array = world.player_team.keys()
	ids.sort()
	for pid: int in ids:
		var p: SimPlayer = world.get_player(pid)
		var who: String = Loc.t("You") if pid == local_player else Loc.t("Player %d") % pid
		var side: String = Loc.t(MatchConfig.FACTIONS.get(p.faction, p.faction))
		var command: CommandDef = world.content.get_command(p.command) if world.content != null else null
		if command != null:
			side += " · " + Loc.t(command.name)
		_cell(grid, "%s\n%s" % [who, side], TeamColors.for_player(pid))
		for k: String in KEYS:
			_cell(grid, str(get_stat(pid, k)), Color.WHITE)
	return grid


static func _cell(grid: GridContainer, text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 16)
	grid.add_child(l)
