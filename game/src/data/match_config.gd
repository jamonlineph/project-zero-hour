class_name MatchConfig
extends RefCounted
## Hands the menu's choices to the game scene (P1-32), and builds skirmish
## scenarios from them. A static variable instead of an autoload, per the
## "no autoloads" coding standard.

## Scenario dictionary for the next match (see MatchSetup), or empty.
static var pending: Dictionary = {}
## A save (SaveGame.read) to load instead of a new match (P3-22), or empty.
static var load_save: Dictionary = {}
## A replay (ReplayViewer.read) to watch instead of a new match (P4-09), or empty.
static var watch_replay: Dictionary = {}
## The LAN session for the next match and its seed (P3-14a), or null.
static var net: NetSession = null
static var net_seed: int = 0
## A snapshot of a running online match to rejoin (P3-15, MatchRejoin); {} = none.
static var rejoin: Dictionary = {}
## The scenario of the match being played on this machine alone (P4-24), so the
## end screen can offer a rematch; {} for network matches and replays.
static var last_match: Dictionary = {}
## Faction ids that are playable in skirmish, with display names
## (docs/design/factions.md).
const FACTIONS: Dictionary = {"us": "America", "ae": "UAE", "kp": "North Korea", "eu": "EU"}


## The opponent picked when none is given: North Korea, or America for a
## North Korean player.
static func default_enemy(faction: String) -> String:
	return "us" if faction == "kp" else "kp"


## A LAN 1v1 (P3-14a): two humans, no AI; player 1 hosts.
static func lan(content: ContentDb, map_id: String, host_faction: String, client_faction: String, credits: int,
		host_command: String = "", client_command: String = "") -> Dictionary:
	var sc: Dictionary = skirmish(content, map_id, host_faction, credits, false, "normal", client_faction, "balanced",
		host_command, client_command)
	(sc["players"] as Array)[1].erase("ai")
	(sc["players"] as Array)[1].erase("difficulty")
	sc["id"] = "lan"
	sc["name"] = "LAN game"
	return sc


## A LAN 2v2 (P3-14b) on a four-start map, or a 3v3 on a six-start map
## (P4-24b): the players in `humans` have a person at the controls, every
## other seat is a computer player (normal). Team 1 (the odd players) plays
## the host's faction, team 2 the other one. The host's two Commands (P5-02)
## go to each team's players.
static func lan_2v2(content: ContentDb, map_id: String, host_faction: String, client_faction: String, credits: int,
		humans: Array[int], host_command: String = "", client_command: String = "") -> Dictionary:
	var sc: Dictionary = skirmish_2v2(content, map_id, host_faction, credits, false, "normal", client_faction, "balanced",
		"", "", host_command, client_command)
	for p: Dictionary in sc["players"]:
		if int(p["id"]) > 2:
			_set_command(p, host_command if int(p["id"]) % 2 == 1 else client_command)
	for p: Dictionary in sc["players"]:
		if humans.has(int(p["id"])):
			p.erase("ai")
			p.erase("difficulty")
			p.erase("personality")
	sc["id"] = "lan"
	sc["name"] = "LAN game 3v3" if (sc["players"] as Array).size() == 6 else "LAN game 2v2"
	return sc


## The players a person controls in a scenario: those with no "ai" preset.
static func human_ids(sc: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for p: Variant in sc.get("players", []):
		if not (p as Dictionary).has("ai"):
			out.append(int(p["id"]))
	return out


## A 1v1 skirmish: player 1 (human, or AI when watching) against an AI.
## `enemy` is the computer's faction (default_enemy when empty); a mirror
## match (same faction) is allowed.
static func skirmish(content: ContentDb, map_id: String, faction: String, credits: int, watch_only: bool = false,
		difficulty: String = "normal", enemy: String = "", personality: String = "balanced",
		command: String = "", enemy_command: String = "") -> Dictionary:
	var map: MapDef = content.get_map(map_id)
	if enemy == "":
		enemy = default_enemy(faction)
	var players: Array = [
		{"id": 1, "team": 1, "faction": faction, "credits": credits},
		{"id": 2, "team": 2, "faction": enemy, "credits": credits, "ai": enemy + "_default", "difficulty": difficulty,
			"personality": personality},
	]
	_set_command(players[0], command)
	_set_command(players[1], enemy_command)
	if watch_only:
		players[0]["ai"] = faction + "_default"
		players[0]["difficulty"] = "normal"
	return {
		"id": "skirmish", "name": "Skirmish", "map": map_id, "victory": "buildings",
		"players": players, "spawns": _start_kits(content, map, players),
	}


## A 2v2 skirmish (P3-23b) on a map with four start positions: you (player
## 1) and a computer ally of your faction (player 3) against two computers
## of `enemy`'s faction (players 2 and 4). Player n starts at start n, so on
## a mirrored 2v2 map the odd players are west and the even ones east. On a
## map with six starts it's a 3v3 (P4-24): a second ally (player 5, `ally`'s
## faction) and a third enemy (player 6, `enemy`'s).
static func skirmish_2v2(content: ContentDb, map_id: String, faction: String, credits: int, watch_only: bool = false,
		difficulty: String = "normal", enemy: String = "", personality: String = "balanced",
		ally: String = "", enemy2: String = "", command: String = "", enemy_command: String = "") -> Dictionary:
	var map: MapDef = content.get_map(map_id)
	if enemy == "":
		enemy = default_enemy(faction)
	# Each seat's faction: you, the enemy, your ally, the second enemy (P3-23b).
	var factions: Array[String] = [faction, enemy, ally if ally != "" else faction, enemy2 if enemy2 != "" else enemy,
		ally if ally != "" else faction, enemy]
	var players: Array = []
	for pid: int in range(1, (6 if map.start_positions.size() >= 6 else 4) + 1):
		var mine: bool = pid % 2 == 1
		var f: String = factions[pid - 1]
		var p: Dictionary = {"id": pid, "team": 1 if mine else 2, "faction": f, "credits": credits}
		if (mine and pid > 1) or (pid == 1 and watch_only):
			p["ai"] = f + "_default"
			p["difficulty"] = "normal"
		elif not mine:
			p["ai"] = f + "_default"
			p["difficulty"] = difficulty
			p["personality"] = personality
		players.append(p)
	_set_command(players[0], command)
	_set_command(players[1], enemy_command)
	return {
		"id": "skirmish", "name": "Skirmish 3v3" if players.size() == 6 else "Skirmish 2v2", "map": map_id, "victory": "buildings",
		"players": players, "spawns": _start_kits(content, map, players),
	}


## A free-for-all skirmish (P4-09) on a map with four or six start
## positions (six since P4-24): every player is their own team. You are
## player 1 (a computer when watching); players 2–4 are computers of `enemy`,
## `rival3` and `rival4` (empty: the same as `enemy`), players 5 and 6 the
## factions after `enemy`'s in turn. The last one with buildings wins.
static func skirmish_ffa(content: ContentDb, map_id: String, faction: String, credits: int, watch_only: bool = false,
		difficulty: String = "normal", enemy: String = "", personality: String = "balanced",
		rival3: String = "", rival4: String = "", command: String = "", enemy_command: String = "") -> Dictionary:
	var map: MapDef = content.get_map(map_id)
	if enemy == "":
		enemy = default_enemy(faction)
	var ids: Array = FACTIONS.keys()
	var factions: Array[String] = [faction, enemy, rival3 if rival3 != "" else enemy, rival4 if rival4 != "" else enemy,
		ids[(ids.find(enemy) + 1) % ids.size()], ids[(ids.find(enemy) + 2) % ids.size()]]
	var players: Array = []
	for pid: int in range(1, mini(6, map.start_positions.size()) + 1):
		var f: String = factions[pid - 1]
		var p: Dictionary = {"id": pid, "team": pid, "faction": f, "credits": credits}
		if pid > 1 or watch_only:
			p["ai"] = f + "_default"
			p["difficulty"] = "normal" if pid == 1 else difficulty
			if pid > 1:
				p["personality"] = personality
		players.append(p)
	_set_command(players[0], command)
	_set_command(players[1], enemy_command)
	return {
		"id": "skirmish", "name": "Skirmish free-for-all", "map": map_id, "victory": "buildings",
		"players": players, "spawns": _start_kits(content, map, players),
	}


## A faction Command (P5-02) for a scenario player; "" leaves the standard one.
static func _set_command(player: Dictionary, command: String) -> void:
	if command != "":
		player["command"] = command


## Each player's starting units (rules start_kit) at its start position:
## player n at start n, mirrored for starts on the east half.
static func _start_kits(content: ContentDb, map: MapDef, players: Array) -> Array:
	var spawns: Array = []
	for slot: int in players.size():
		var f: String = players[slot]["faction"]
		var start: Vector2i = map.start_positions[slot] if slot < map.start_positions.size() else Vector2i(20 + slot * 80, 50)
		var mirror: int = -1 if start.x > map.width_m / 2 else 1
		for item: Variant in content.start_kit:
			var kit: Array = item
			spawns.append({
				"def": str(kit[0]).replace("{f}", f), "player": int(players[slot]["id"]),
				"x_m": start.x + int(kit[1]) * mirror, "y_m": start.y + int(kit[2]),
				"facing_deg": 0 if mirror > 0 else 180,
			})
	return spawns
