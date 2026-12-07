class_name AiArmy
extends RefCounted
## How the skirmish AI uses its transports, aircraft and superweapons
## (P3-13c):
## - infantry squads board our ground transports (IFVs, carriers) while the
##   army gathers, so they ride into the attack where they can't be shot and
##   still fire through the ports, and our transport helicopters, which set
##   them down at the target once the army is close (airlift);
## - aircraft stay parked until they have rearmed and mostly repaired, instead
##   of flying out half-loaded every time they land;
## - a charged superweapon goes where it hurts most: the enemy building at the
##   center of the most valuable cluster within its blast, not just the
##   nearest building;
## - with its build order done and money to spare, it lays minefields ahead of
##   its base, across the way an attack comes in (P3-10b);
## - with its build order done, a builder repairs a collapsed bridge (the
##   nearest to its HQ) so the army can cross again (BridgeSystem).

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
## A loaded transport helicopter stays over the army until the army's lead
## is within LIFT_GO_M of the target, then flies in and sets its squads down
## within DROP_M of it (meters).
const LIFT_GO_M: int = 60
const DROP_M: int = 30
## A transport helicopter counts as home within HOME_M of the rally point (meters).
const HOME_M: int = 12


## Sends idle armed infantry squads into our transports nearby (vehicles and
## transport helicopters) that have room. Squads already given a command this think (`busy` ids) are
## left alone. Returns the ids sent to board, so attack orders skip them.
static func mount_up(army: Array[SimEntity], busy: Dictionary, cmds: Array[SimCommand]) -> Dictionary:
	var boarding: Dictionary = {}
	for t: SimEntity in army:
		if t.garrison == null or t.building != null or t.mover == null:
			continue
		_board(t, army, busy, boarding, cmds)
	return boarding


## Sends idle armed squads within MOUNT_REACH_M into transport `t` while it
## has room (counting squads already on their way in). Returns how many are
## on their way in now.
static func _board(t: SimEntity, army: Array[SimEntity], busy: Dictionary, boarding: Dictionary,
		cmds: Array[SimCommand]) -> int:
	var reach_sq: int = Fx.length_sq(MOUNT_REACH_M * Fx.ONE, 0)
	var coming: int = 0
	for e: SimEntity in army:
		if e.order == SimEntity.Order.GARRISON and e.order_target_id == t.id:
			coming += 1
	var room: int = t.garrison.capacity - t.garrison.occupants.size() - coming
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
		coming += 1
	return coming


## Takes the transport helicopters out of `support` while the army is
## `attacking` (P3-13c): they fly their own way then (airlift) instead of
## escorting it. Returns them (none when not attacking).
static func take_lifts(support: Array[SimEntity], attacking: bool = true) -> Array[SimEntity]:
	var lifts: Array[SimEntity] = []
	if not attacking:
		return lifts
	for e: SimEntity in support:
		if e.garrison != null and e.mover != null and e.mover.flying:
			lifts.append(e)
	for e: SimEntity in lifts:
		support.erase(e)
	return lifts


## While the army attacks `target`, transport helicopters ferry squads:
## - at `home` (the rally point, where new squads gather) one picks up idle
##   squads nearby (from `army`) and waits until they are aboard;
## - loaded, it stays over the army (`fighters`) until the army's lead is
##   within LIFT_GO_M of the target, then flies in and sets its squads down
##   within DROP_M of it, where they join the push;
## - empty, it flies back home for more.
## Returns the ids of squads sent to board, so attack orders skip them.
static func airlift(lifts: Array[SimEntity], target: SimEntity, army: Array[SimEntity], fighters: Array[SimEntity],
		home: Vector2i, cmds: Array[SimCommand]) -> Dictionary:
	var boarding: Dictionary = {}
	var home_sq: int = Fx.length_sq(HOME_M * Fx.ONE, 0)
	for h: SimEntity in lifts:
		var at_home: bool = Fx.length_sq(h.x - home.x, h.y - home.y) <= home_sq
		if at_home and h.garrison.has_room() and _board(h, army, AiArmy.commanded(cmds), boarding, cmds) > 0:
			continue   # wait for them to get in
		if h.garrison.occupants.is_empty():
			if not at_home:
				_fly(h, home, cmds)
			continue
		if target == null or target.dead:
			continue
		if Fx.length_sq(h.x - target.x, h.y - target.y) <= Fx.length_sq(DROP_M * Fx.ONE, 0):
			cmds.append(SimCommand.make_unload(h.id))
			continue
		var lead: SimEntity = _nearest(fighters, target.x, target.y)
		var go: bool = lead == null \
				or Fx.length_sq(lead.x - target.x, lead.y - target.y) <= Fx.length_sq(LIFT_GO_M * Fx.ONE, 0)
		_fly(h, Vector2i(target.x, target.y) if go else _middle(fighters), cmds)
	return boarding


## With its build order done, an idle `builder` repairs the collapsed bridge
## nearest the HQ (repairs are free; the deck opens at half health). Returns
## true if it sent the builder.
static func repair_bridge(world: SimWorld, builder: SimEntity, hq: SimEntity, cmds: Array[SimCommand]) -> bool:
	if builder == null or hq == null:
		return false
	var best: SimEntity = null
	var best_d: int = 0
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.dead or e.building == null or not e.building.bridge or not e.building.collapsed:
			continue
		var d: int = Fx.length_sq(e.x - hq.x, e.y - hq.y)
		if best == null or d < best_d:
			best = e
			best_d = d
	if best == null:
		return false
	cmds.append(SimCommand.make_repair([builder.id] as Array[int], best.id))
	return true


## The enemy to attack from (x, y): the nearest building, else the nearest
## builder (so the "buildings" victory rule can finish); null if none. With
## `rng`, up to 20 m of noise per candidate, so waves vary their route.
static func pick_target(world: SimWorld, player_id: int, x: int, y: int, rng: SimRng = null) -> SimEntity:
	var best: SimEntity = null
	var best_d: int = 0
	for pass_buildings: bool in [true, false]:
		for id: int in world.entity_ids:
			var e: SimEntity = world.entities[id]
			if e.dead or not world.are_enemies(player_id, e.player_id):
				continue
			if pass_buildings and e.building == null:
				continue
			if not pass_buildings and e.builder == null:
				continue
			var d: int = Fx.length(e.x - x, e.y - y) + (rng.range_int(20) * Fx.ONE if rng != null else 0)
			if best == null or d < best_d:
				best = e
				best_d = d
		if best != null:
			return best
	return null


## "Ally: attack here" (P3-23b): the newest call from a teammate that `ai`
## hasn't answered yet, as the enemy nearest the point (units too); null if
## none. Marks the call answered.
static func answer_call(world: SimWorld, player_id: int, ai: AiPlayer) -> SimEntity:
	var newest: SimPlayer = null
	for pid: int in world.player_team:
		var p: SimPlayer = world.get_player(pid)
		if pid != player_id and world.team_of(pid) == world.team_of(player_id) and p.ally_call_tick > ai.call_tick \
				and (newest == null or p.ally_call_tick > newest.ally_call_tick):
			newest = p
	if newest == null:
		return null
	ai.call_tick = newest.ally_call_tick
	var best: SimEntity = null
	var best_d: int = 0
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.dead or e.sensor or not world.are_enemies(player_id, e.player_id):
			continue
		var d: int = Fx.length_sq(e.x - newest.ally_call_x, e.y - newest.ally_call_y)
		if best == null or d < best_d:
			best = e
			best_d = d
	return best


## Where the AI's factories send new units: 22 m from the HQ toward the
## middle of the map.
static func rally_point(world: SimWorld, hq: SimEntity) -> Vector2i:
	var dx: int = world.map_width / 2 - hq.x
	var dy: int = world.map_height / 2 - hq.y
	var dist: int = maxi(1, Fx.length(dx, dy))
	return Vector2i(hq.x + (dx * 22 * Fx.ONE) / dist, hq.y + (dy * 22 * Fx.ONE) / dist)


## Orders a flight to `to` unless the helicopter is already headed close to it.
static func _fly(h: SimEntity, to: Vector2i, cmds: Array[SimCommand]) -> void:
	var near: int = Fx.length_sq(8 * Fx.ONE, 0)
	if h.mover.has_target and Fx.length_sq(h.mover.target_x - to.x, h.mover.target_y - to.y) <= near:
		return
	if not h.mover.has_target and Fx.length_sq(h.x - to.x, h.y - to.y) <= near:
		return
	cmds.append(SimCommand.make_move([h.id] as Array[int], to.x, to.y))


static func _nearest(units: Array[SimEntity], x: int, y: int) -> SimEntity:
	var best: SimEntity = null
	var best_d: int = 0
	for u: SimEntity in units:
		var d: int = Fx.length_sq(u.x - x, u.y - y)
		if best == null or d < best_d:
			best = u
			best_d = d
	return best


## The middle of a group (fixed-point meters); (0, 0) for none.
static func _middle(units: Array[SimEntity]) -> Vector2i:
	if units.is_empty():
		return Vector2i.ZERO
	var x: int = 0
	var y: int = 0
	for u: SimEntity in units:
		x += u.x
		y += u.y
	return Vector2i(x / units.size(), y / units.size())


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
