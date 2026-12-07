class_name CommandRules
extends RefCounted
## A player's faction Command (P5-02, CommandDef) in the sim: its upgrades
## from the start, its prices, and what it rules out. Every price and every
## "may they build this" check goes through here, so the player, the AI and
## the HUD agree.


static func def_of(world: SimWorld, player_id: int) -> CommandDef:
	if not world.players.has(player_id):
		return null   # never create a player by asking (asking for neutral player 0 once wiped the map's neutral buildings)
	var p: SimPlayer = world.get_player(player_id)
	if p == null or p.command == "" or world.content == null:
		return null
	return world.content.get_command(p.command)


## What `id` (a unit or building) costs this player: `base`, changed by the
## Command's cost_percent.
static func cost(world: SimWorld, player_id: int, id: String, base: int) -> int:
	var c: CommandDef = def_of(world, player_id)
	if c == null or not c.cost_percent.has(id):
		return base
	return (base * (100 + c.cost_percent[id])) / 100


## False if the player's Command rules `id` out, or if `id` is another
## Command's own unit (P5-02b).
static func allowed(world: SimWorld, player_id: int, id: String) -> bool:
	var c: CommandDef = def_of(world, player_id)
	if world.content != null and world.content.command_units.has(id):
		return c != null and c.id == world.content.command_units[id]
	return c == null or not c.banned.has(id)


## How a computer player's unit mix changes with its Command: its own
## units' weights (P5-02b) plus its ai_mix changes (P5-02c).
static func ai_mix(world: SimWorld, player_id: int) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	var c: CommandDef = def_of(world, player_id)
	if c == null:
		return out
	for u: String in c.units:
		out[u] = c.units[u]
	for u: String in c.ai_mix:
		out[u] = out.get(u, 0) + c.ai_mix[u]
	return out


## At the start of a match: the Command's upgrades, for the units already
## there and every one built later (Upgrades.grant).
static func apply_start(world: SimWorld, player_id: int) -> void:
	var c: CommandDef = def_of(world, player_id)
	if c == null:
		return
	for u: String in c.upgrades:
		Upgrades.grant(world, player_id, u)
