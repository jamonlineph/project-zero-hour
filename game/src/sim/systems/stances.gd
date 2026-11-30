class_name Stances
extends RefCounted
## Unit stances (P4-10): how a unit acts when nobody is telling it what to do.
##
## - AGGRESSIVE (the default): an idle unit goes after an enemy unit it can
##   hit that its team can see nearby (within its longest weapon's range plus
##   ALERT_MARGIN). It gives up once it is LEASH from where it stood,
##   or when the enemy dies or slips out of sight, and then goes back there.
##   Structures aren't chased (they don't come closer); they are still shot
##   when in range. Ground units only: aircraft, drones, workers and units in
##   a garrison stay put.
## - HOLD_GROUND: never moves on its own; shoots anything in range (what every
##   unit did before stances).
## - HOLD_FIRE: doesn't shoot unless told to: an attack, attack-move, guard,
##   patrol or fire-at order still fights. For ambushes and for stealthy units
##   that would give themselves away.
##
## Any order from the player ends a chase the unit started itself.

const ALERT_MARGIN: int = 10 * Fx.ONE
const LEASH: int = 30 * Fx.ONE
const HOME_SLACK: int = 3 * Fx.ONE   ## closer than this to its spot is home already
const LOOK_INTERVAL: int = 5         ## ticks between looks (staggered by id)


## SET_STANCE: each named unit of the player takes the stance in c.index.
static func apply_command(world: SimWorld, c: SimCommand) -> void:
	var stance: int = clampi(c.index, SimEntity.Stance.AGGRESSIVE, SimEntity.Stance.HOLD_FIRE)
	for e: SimEntity in WorldCommands.owned(world, c):
		if e.building != null or e.mover == null:
			continue
		e.stance = stance
		if stance != SimEntity.Stance.AGGRESSIVE and e.engaged:
			_drop_chase(e)   # holding now: stop where it is


## Before any other command naming the player's units: a chase a unit started
## itself ends, so the order (or a queued step) takes over at once.
static func obey(world: SimWorld, c: SimCommand) -> void:
	if c.type == SimCommand.Type.SET_STANCE:
		return
	for id: int in c.entity_ids:
		var e: SimEntity = world.get_entity(id)
		if e != null and e.engaged and e.player_id == c.player_id:
			_drop_chase(e)


## OrderSystem, for IDLE units: an aggressive unit looks for an enemy to go after.
static func step_idle(world: SimWorld, e: SimEntity) -> void:
	if e.stance != SimEntity.Stance.AGGRESSIVE or (world.tick + e.id) % LOOK_INTERVAL != 0:
		return
	if e.mover == null or e.weapons.is_empty() or e.building != null or e.aircraft != null or e.drone != null \
			or e.inside_id != 0 or e.gatherer != null or e.builder != null or not e.waypoints.is_empty():
		return
	if e.mover.has_target or e.mover.needs_path:
		return
	for w: SimWeapon in e.weapons:
		if w.target_id != 0:
			var current: SimEntity = world.get_entity(w.target_id)
			if current != null and not current.dead and CombatSystem.in_range(e, w, current):
				return   # already fighting where it stands
	var t: SimEntity = _quarry(world, e)
	if t == null:
		return
	e.engaged = true
	e.home_x = e.x
	e.home_y = e.y
	e.order = SimEntity.Order.ATTACK
	e.order_target_id = t.id
	e.order_repath_tick = world.tick
	e.mover.order_move(t.x, t.y)


## True if a unit chasing on its own has gone LEASH from its spot.
static func strayed(e: SimEntity) -> bool:
	return Fx.length_sq(e.x - e.home_x, e.y - e.home_y) > LEASH * LEASH


## Ends the unit's own chase and sends it back to its spot.
static func go_home(e: SimEntity) -> void:
	e.engaged = false
	e.order_target_id = 0
	if e.mover == null:
		e.order = SimEntity.Order.IDLE
		return
	if Fx.length_sq(e.x - e.home_x, e.y - e.home_y) > HOME_SLACK * HOME_SLACK:
		e.order = SimEntity.Order.MOVE
		e.mover.order_move(e.home_x, e.home_y)
	else:
		e.order = SimEntity.Order.IDLE
		e.mover.stop()


## CombatSystem: may this unit pick its own targets? Buildings always may.
static func fires_at_will(e: SimEntity) -> bool:
	if e.stance != SimEntity.Stance.HOLD_FIRE or e.building != null:
		return true
	return e.order == SimEntity.Order.ATTACK_MOVE or e.order == SimEntity.Order.PATROL \
		or e.order == SimEntity.Order.GUARD


static func _drop_chase(e: SimEntity) -> void:
	e.engaged = false
	if e.order == SimEntity.Order.ATTACK:
		e.order = SimEntity.Order.IDLE
		e.order_target_id = 0
		if e.mover != null:
			e.mover.stop()


## The nearest visible enemy unit (not a structure) within reach of the
## unit's alert radius that one of its weapons can hit but none has in range
## yet. Ties: lower id.
static func _quarry(world: SimWorld, e: SimEntity) -> SimEntity:
	var reach: int = 0
	for w: SimWeapon in e.weapons:
		if not w.empty():
			reach = maxi(reach, w.max_range)
	if reach == 0:
		return null
	var radius: int = reach + ALERT_MARGIN   # seen by anyone on the team, not only by this unit
	var best: SimEntity = null
	var best_d: int = 0
	for t: SimEntity in world.query_enemies(e.player_id, e.x, e.y, radius + SimWorld.MAX_UNIT_RADIUS):
		if t.dead or t.inside_id != 0 or t.armor_class == "structure" or t.sensor:
			continue
		if not world.can_see(e.player_id, t.x, t.y) or not world.is_detected(e.player_id, t) \
				or DecoySystem.is_known_decoy(world, e.player_id, t):
			continue
		var d: int = Fx.length_sq(t.x - e.x, t.y - e.y)
		if d > (radius + t.radius) * (radius + t.radius):
			continue
		var capable: bool = false
		var in_reach: bool = false   # some weapon has it in range already (or it's inside a min range)
		for w: SimWeapon in e.weapons:
			if not w.empty() and DamageMatrix.can_target(w.targets, t.armor_class):
				capable = true
				var far: int = w.max_range + t.radius
				in_reach = in_reach or d <= far * far
		if not capable or in_reach:
			continue
		if best == null or d < best_d or (d == best_d and t.id < best.id):
			best = t
			best_d = d
	return best
