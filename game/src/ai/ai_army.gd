class_name AiArmy
extends RefCounted
## How the skirmish AI uses its transports, aircraft and superweapons
## (P3-13c):
## - infantry squads board our ground transports (IFVs, carriers) while the
##   army gathers, so they ride into the attack where they can't be shot and
##   still fire through the ports;
## - aircraft stay parked until they have rearmed and mostly repaired, instead
##   of flying out half-loaded every time they land;
## - a charged superweapon goes where it hurts most: the enemy building at the
##   center of the most valuable cluster within its blast, not just the
##   nearest building;
## - with its build order done and money to spare, it lays minefields ahead of
##   its base, across the way an attack comes in (P3-10b).

## How far an idle squad walks to board a transport (meters).
const MOUNT_REACH_M: int = 30
## An aircraft flies out again once its health is at least this percent.
const SORTIE_HP_PERCENT: int = 75
## Minefields go this far from the HQ toward the middle of the map (meters),
## MINE_SPACING_M apart across that line, and only while the AI keeps
## MINE_RESERVE credits on top of their cost for its army.
const MINE_DISTANCE_M: int = 42
const MINE_SPACING_M: int = 10
const MINE_RESERVE: int = 1000


## Sends idle armed infantry squads into our ground transports nearby that
## have room. Squads already given a command this think (`busy` ids) are
## left alone. Returns the ids sent to board, so attack orders skip them.
static func mount_up(army: Array[SimEntity], busy: Dictionary, cmds: Array[SimCommand]) -> Dictionary:
	var boarding: Dictionary = {}
	var reach_sq: int = Fx.length_sq(MOUNT_REACH_M * Fx.ONE, 0)
	for t: SimEntity in army:
		if t.garrison == null or t.building != null or t.mover == null or t.mover.flying:
			continue
		var room: int = t.garrison.capacity - t.garrison.occupants.size()
		for e: SimEntity in army:
			if e.order == SimEntity.Order.GARRISON and e.order_target_id == t.id:
				room -= 1   # already on its way in
		for e: SimEntity in army:   # army is in id order: deterministic
			if room <= 0:
				break
			if e.armor_class != "infantry" or e.weapons.is_empty() or e.inside_id != 0 \
					or e.order != SimEntity.Order.IDLE or busy.has(e.id) or boarding.has(e.id):
				continue
			if Fx.length_sq(e.x - t.x, e.y - t.y) > reach_sq:
				continue
			cmds.append(SimCommand.make_garrison([e.id], t.id))
			boarding[e.id] = true
			room -= 1
	return boarding


## Ids of every unit the commands so far in this think already move.
static func commanded(cmds: Array[SimCommand]) -> Dictionary:
	var ids: Dictionary = {}
	for c: SimCommand in cmds:
		for id: int in c.entity_ids:
			ids[id] = true
	return ids


## False for an aircraft flying home empty, or parked while it still rearms
## or repairs: sending it out now would undock it half-loaded.
static func ready_to_fly(e: SimEntity) -> bool:
	if e.aircraft == null:
		return true
	if e.aircraft.returning:
		return false
	if not e.aircraft.docked:
		return true
	if e.hp * 100 < e.max_hp * SORTIE_HP_PERCENT:
		return false
	for w: SimWeapon in e.weapons:
		if w.stock_max > 0 and w.restock_ticks == 0 and w.stock < w.stock_max:
			return false
	return true


## The enemy building to aim a superweapon at: the one whose surroundings,
## within `radius`, hold the most enemy value (buildings, and units we can
## see), less twice the value of our own units there. Superweapons, factories
## and the HQ count double, so a strike also slows the enemy down. Ties go to
## the lower id; null when no enemy building is left.
static func strike_point(world: SimWorld, player_id: int, radius: int) -> SimEntity:
	var best: SimEntity = null
	var best_score: int = 0
	for id: int in world.entity_ids:
		var c: SimEntity = world.entities[id]
		if c.dead or c.building == null or not world.are_enemies(player_id, c.player_id):
			continue
		var score: int = 0
		for e: SimEntity in world.query_radius(c.x, c.y, radius):
			if e.dead or e.inside_id != 0 or (e.mover != null and e.mover.flying):
				continue
			if e.player_id == player_id or (e.player_id != 0 and not world.are_enemies(player_id, e.player_id)):
				score -= 2 * e.cost
			elif world.are_enemies(player_id, e.player_id):
				if e.building != null:
					score += e.cost * (2 if _key_building(world, e) else 1)
				elif world.can_see(player_id, e.x, e.y):
					score += e.cost
		if best == null or score > best_score:
			best = c
			best_score = score
	return best


## The minefield to lay next, or "" once `count` of them stand (or none is
## set for this preset).
static func mine_to_lay(def_id: String, count: int, buildings: Array[SimEntity]) -> String:
	if def_id == "" or count <= 0:
		return ""
	return def_id if count_of(buildings, def_id) < count else ""


static func count_of(buildings: Array[SimEntity], def_id: String) -> int:
	var n: int = 0
	for b: SimEntity in buildings:
		if b.def_id == def_id:
			n += 1
	return n


## Where the next minefield goes: across the line from the HQ to the middle of
## the map, MINE_DISTANCE_M out (then a little nearer or farther if that spot
## is taken), the n-th one at offsets 0, +1, -1, +2... times MINE_SPACING_M
## across. Returns a center point (fixed-point), or (-1, -1).
static func mine_spot(world: SimWorld, def: BuildingDef, hq: SimEntity, n: int) -> Vector2i:
	var dx: int = world.map_width / 2 - hq.x
	var dy: int = world.map_height / 2 - hq.y
	var dist: int = maxi(1, Fx.length(dx, dy))
	var side: int = (n + 1) / 2 * (1 if n % 2 == 1 else -1)
	for depth_m: int in [MINE_DISTANCE_M, MINE_DISTANCE_M - 8, MINE_DISTANCE_M + 8]:
		var along: int = mini(depth_m * Fx.ONE, dist)
		var across: int = side * MINE_SPACING_M * Fx.ONE
		var cx: int = hq.x + (dx * along - dy * across) / dist
		var cy: int = hq.y + (dy * along + dx * across) / dist
		if cx < 0 or cy < 0 or cx >= world.map_width or cy >= world.map_height:
			continue
		if world.can_place(def, world.footprint_origin(def, cx, cy)):
			return Vector2i(cx, cy)
	return Vector2i(-1, -1)


## The visible enemy unit closest to one of our buildings, within `radius`
## (moved from AiPlayer).
static func nearest_threat(world: SimWorld, player_id: int, buildings: Array[SimEntity], radius: int) -> SimEntity:
	var best: SimEntity = null
	var best_d: int = 0
	for b: SimEntity in buildings:
		for e: SimEntity in world.query_radius(b.x, b.y, radius):
			if e.dead or e.mover == null or not world.are_enemies(player_id, e.player_id):
				continue
			if not world.can_see(player_id, e.x, e.y):
				continue
			var d: int = Fx.length(e.x - b.x, e.y - b.y)
			if best == null or d < best_d or (d == best_d and e.id < best.id):
				best = e
				best_d = d
	return best


## The largest blast of our charged superweapons (fixed-point meters), or 0.
static func strike_radius(world: SimWorld, buildings: Array[SimEntity]) -> int:
	var radius: int = 0
	for b: SimEntity in buildings:
		if b.ability_ready.is_empty() or not b.building.built:
			continue
		for a: AbilityDef in AbilitySystem.abilities_of(world, b):
			if a.kind != "superweapon" or world.tick < int(b.ability_ready.get(a.id, 0)):
				continue
			var s: StrikeDef = world.content.get_strike(a.strike_id)
			if s != null:
				radius = maxi(radius, s.splash_radius + s.spread)
	return radius


static func _key_building(world: SimWorld, e: SimEntity) -> bool:
	if e.def_id.ends_with("_command_hq") or not e.building.produces.is_empty():
		return true
	for a: AbilityDef in AbilitySystem.abilities_of(world, e):
		if a.kind == "superweapon":
			return true
	return false
