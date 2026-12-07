class_name AirSystem
extends RefCounted
## Aircraft ammo and rearming (P3-04a), right after DroneSystem.
##
## - An aircraft's weapons with "ammo" fire only while they have some left;
##   nothing refills them in the air.
## - When every ammo weapon is empty, an aircraft with a living airbase of its
##   own flies home and ignores other orders until rearmed.
## - Parked near its airbase (not moving), it rearms: all ammo weapons from
##   empty to full in rearm_ticks, one round at a time, and repairs
##   REPAIR_PERCENT_PER_S of its max hp a second. Full again, it stays parked
##   until given an order.
## - Jets (P3-04b) can't loiter: when a jet's order is done (idle in the air)
##   and none of its weapons has a target left, it flies back to its airbase,
##   even with ammo left. A new order can send it out again on the way.
##   Parked jets hold their fire (CombatSystem). Jets don't hover over a
##   target either: they make strafing passes (JetPasses).

const DOCK_RANGE: int = 8 * Fx.ONE
const REPAIR_PERCENT_PER_S: int = 2


static func step(world: SimWorld) -> void:
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.dead or e.aircraft == null:
			continue
		var a: SimAircraft = e.aircraft
		var home: SimEntity = world.get_entity(a.home_id) if a.home_id != 0 else null
		if home != null and (home.dead or home.player_id != e.player_id):
			home = null
			a.home_id = 0
		var moving: bool = e.mover != null and (e.mover.has_target or e.mover.needs_path)
		# A jet with an order isn't parked, even if its target is in range from
		# the airbase: it fires, and it doesn't rearm while firing (P3-04b).
		a.docked = home != null and not moving and _near(e, home) and (not a.jet or e.order == SimEntity.Order.IDLE)
		if a.docked:
			_rearm(world, e)
			continue
		if home != null and not a.returning and out_of_ammo(e):
			a.returning = true
		# An idle jet that found a target itself makes passes over it (JetPasses).
		if a.jet and not a.returning and e.order == SimEntity.Order.IDLE and e.mover != null:
			var t: SimEntity = _target_in_range(world, e)
			if t != null:
				JetPasses.strafe(world, e, t)
				continue
		if home == null:
			continue
		if a.returning or (a.jet and e.order == SimEntity.Order.IDLE and not moving and not _engaged(e)):
			_head_home(world, e, home)


## True if the entity has ammo weapons and all of them are empty.
static func out_of_ammo(e: SimEntity) -> bool:
	var any: bool = false
	for w: SimWeapon in e.weapons:
		if w.stock_max > 0 and w.restock_ticks == 0:
			any = true
			if w.stock > 0:
				return false
	return any


static func _rearm(world: SimWorld, e: SimEntity) -> void:
	var a: SimAircraft = e.aircraft
	var total: int = 0
	var missing: int = 0
	for w: SimWeapon in e.weapons:
		if w.stock_max > 0 and w.restock_ticks == 0:
			total += w.stock_max
			missing += w.stock_max - w.stock
	if missing > 0:
		a.rearm_progress += 1
		if a.rearm_progress * total >= a.rearm_ticks:
			a.rearm_progress = 0
			for w: SimWeapon in e.weapons:
				if w.stock_max > 0 and w.restock_ticks == 0 and w.stock < w.stock_max:
					w.stock += 1
					break
	if world.tick % SimWorld.TICK_RATE == 0 and e.hp < e.max_hp:
		e.hp = mini(e.max_hp, e.hp + maxi(1, (e.max_hp * REPAIR_PERCENT_PER_S) / 100))
	if missing == 0:
		a.returning = false


static func _head_home(world: SimWorld, e: SimEntity, home: SimEntity) -> void:
	JetPasses.resume(e)
	var p: Vector2i = world.approach_point(home, e.x, e.y)
	if e.order != SimEntity.Order.MOVE or not e.mover.has_target \
			or e.mover.target_x != p.x or e.mover.target_y != p.y:
		e.order = SimEntity.Order.MOVE
		e.order_target_id = 0
		for w: SimWeapon in e.weapons:
			w.target_id = 0
		e.mover.order_move(p.x, p.y)


## The target of e's first weapon that has one in range, or null.
static func _target_in_range(world: SimWorld, e: SimEntity) -> SimEntity:
	for w: SimWeapon in e.weapons:
		var t: SimEntity = world.get_entity(w.target_id) if w.target_id != 0 else null
		if t != null and not t.dead and not w.empty() and CombatSystem.in_range(e, w, t):
			return t
	return null


## True while any weapon still has a target.
static func _engaged(e: SimEntity) -> bool:
	for w: SimWeapon in e.weapons:
		if w.target_id != 0:
			return true
	return false


static func _near(e: SimEntity, home: SimEntity) -> bool:
	var reach: int = DOCK_RANGE + home.radius
	var dx: int = e.x - home.x
	var dy: int = e.y - home.y
	return dx * dx + dy * dy <= reach * reach
