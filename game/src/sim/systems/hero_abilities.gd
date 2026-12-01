class_name HeroAbilities
extends RefCounted
## Hero units (P4-10): the rules for training them and their two new
## ability kinds, used through AbilitySystem (USE_ABILITY).
##
## - A hero (UnitDef.hero) needs its commander rank (requires_rank), and a
##   player has at most one of each hero at a time, alive or in a queue.
## - "emp": enemy vehicles and drones within `radius` of a point `range` away
##   can neither move nor fire for `duration_ticks` (SimEntity.stunned_until).
##   Infantry, aircraft and buildings aren't affected.
## - "rally": the hero's own side within `radius` of it gets `heal_percent`
##   of its health back at once and reloads `reload_percent` faster for
##   `duration_ticks` (rallied_until, InteropSystem.reload_ticks). Buildings
##   aren't affected. Needs no target point.

const EMP_CLASSES: PackedStringArray = ["light_vehicle", "heavy_armor", "drone"]


## Why the player can't train this unit now because of the hero rules, or "".
static func blocker(world: SimWorld, player_id: int, def: UnitDef) -> String:
	if def.requires_rank > 0 and world.get_player(player_id).rank < def.requires_rank:
		return "needs commander rank %d" % def.requires_rank
	if def.hero and has_hero(world, player_id, def.id):
		return "only one at a time"
	return ""


## True if the player has this hero alive, or queued in one of its buildings.
static func has_hero(world: SimWorld, player_id: int, def_id: String) -> bool:
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.player_id != player_id or e.dead:
			continue
		if e.def_id == def_id:
			return true
		if e.building != null and e.building.queue.has(def_id):
			return true
	return false


static func emp(world: SimWorld, e: SimEntity, a: AbilityDef, x: int, y: int) -> bool:
	if Fx.length(x - e.x, y - e.y) > a.range or not world.can_see(e.player_id, x, y):
		return false
	var until: int = world.tick + a.duration_ticks
	for t: SimEntity in world.query_enemies(e.player_id, x, y, a.radius + SimWorld.MAX_UNIT_RADIUS):
		if t.dead or t.building != null or not EMP_CLASSES.has(t.armor_class) or (t.mover != null and t.mover.flying and t.drone == null):
			continue
		if Fx.length_sq(t.x - x, t.y - y) > (a.radius + t.radius) * (a.radius + t.radius):
			continue
		t.stunned_until = maxi(t.stunned_until, until)
	world.events.append({"type": "emp", "player": e.player_id, "x": x, "y": y, "radius": a.radius})
	return true


static func rally(world: SimWorld, e: SimEntity, a: AbilityDef) -> bool:
	var until: int = world.tick + a.duration_ticks
	for t: SimEntity in world.query_radius(e.x, e.y, a.radius + SimWorld.MAX_UNIT_RADIUS):
		if t.dead or t.building != null or world.are_enemies(e.player_id, t.player_id) or t.player_id == 0:
			continue
		if Fx.length_sq(t.x - e.x, t.y - e.y) > (a.radius + t.radius) * (a.radius + t.radius):
			continue
		t.hp = mini(t.max_hp, t.hp + (t.max_hp * a.heal_percent) / 100)
		t.rallied_until = maxi(t.rallied_until, until)
		t.rally_reload = maxi(t.rally_reload, a.reload_percent)
	world.events.append({"type": "rally", "player": e.player_id, "x": e.x, "y": e.y, "radius": a.radius})
	return true
