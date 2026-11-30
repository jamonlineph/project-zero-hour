class_name Waypoints
extends RefCounted
## Queued orders (P4-09, a genre staple): with Shift held (or the touch bar's
## Queue toggle on) a move, attack-move or attack goes to the end of each
## unit's route instead of replacing what it is doing. When the unit's
## current order ends (it arrives, or its target dies or is lost) the next
## step starts. Any order given without queuing drops the route. Ints only.
##
## SimEntity.waypoints holds STRIDE ints per step: the order
## (SimEntity.Order MOVE, ATTACK_MOVE or ATTACK), x and y (fixed-point
## meters: the unit's own slot, so a group keeps its layout from step to
## step) and the target entity (ATTACK only).

const STRIDE: int = 4
const MAX_STEPS: int = 16

## Commands that can be queued.
const QUEUES: Array[int] = [SimCommand.Type.MOVE, SimCommand.Type.ATTACK_MOVE, SimCommand.Type.ATTACK]
## Commands that give units a new order, so (when not queued) drop their route.
const CLEARS: Array[int] = [
	SimCommand.Type.MOVE, SimCommand.Type.STOP, SimCommand.Type.ATTACK, SimCommand.Type.ATTACK_MOVE,
	SimCommand.Type.HOLD, SimCommand.Type.BUILD, SimCommand.Type.GATHER, SimCommand.Type.REPAIR,
	SimCommand.Type.GUARD, SimCommand.Type.PATROL, SimCommand.Type.GARRISON, SimCommand.Type.CAPTURE,
	SimCommand.Type.ATTACK_GROUND,
]


## Called for every command before it is applied: a new order that isn't
## queued drops the units' routes.
static func clear_for(world: SimWorld, c: SimCommand) -> void:
	if c.queued or not CLEARS.has(int(c.type)):
		return
	for id: int in c.entity_ids:
		var e: SimEntity = world.get_entity(id)
		if e != null and e.player_id == c.player_id and not e.waypoints.is_empty():
			e.waypoints.clear()


## A queued move, attack-move or attack. Units busy with a move, an
## attack-move or an attack (or with steps already queued) get it as their
## next step; the others start it now, as if it weren't queued.
static func apply(world: SimWorld, c: SimCommand) -> void:
	var busy: Array[SimEntity] = []
	var free_ids: Array[int] = []
	for e: SimEntity in WorldCommands.owned_movers(world, c):
		if e.dead:
			continue
		if busy_with_route(e):
			busy.append(e)
		else:
			free_ids.append(e.id)
	if not free_ids.is_empty():
		var now: SimCommand = SimCommand.from_dict(c.to_dict())
		now.queued = false
		now.entity_ids = free_ids
		WorldCommands.apply_all(world, [now])
	if busy.is_empty():
		return
	if c.type == SimCommand.Type.ATTACK:
		var t: SimEntity = world.get_entity(c.target_entity)
		if t == null or t.dead or not world.can_see(c.player_id, t.x, t.y):
			return
		if not world.are_enemies(c.player_id, t.player_id) and not BridgeSystem.order_target(t):
			return
		for e: SimEntity in busy:
			if _can_hit(e, t):
				_push(e, SimEntity.Order.ATTACK, t.x, t.y, t.id)
		return
	# Lay the group out from where each route ends now, as a move from there would.
	var ends: Array[Vector2i] = []
	for e: SimEntity in busy:
		ends.append(route_end(world, e))
	var offsets: Array[Vector2i] = WorldCommands.slot_offsets(ends, c.target_x, c.target_y, busy)
	var kind: int = SimEntity.Order.MOVE if c.type == SimCommand.Type.MOVE else SimEntity.Order.ATTACK_MOVE
	for i: int in busy.size():
		_push(busy[i], kind,
			clampi(c.target_x + offsets[i].x, 0, world.map_width),
			clampi(c.target_y + offsets[i].y, 0, world.map_height), 0)


## True while a queued order should wait its turn: the unit is moving,
## attack-moving or attacking, or already has steps queued.
static func busy_with_route(e: SimEntity) -> bool:
	if not e.waypoints.is_empty():
		return true
	match e.order:
		SimEntity.Order.MOVE, SimEntity.Order.ATTACK_MOVE:
			return e.mover != null and (e.mover.has_target or e.mover.needs_path)
		SimEntity.Order.ATTACK:
			return true
	return false


## Where the unit will be when its route so far is done (fixed-point meters).
static func route_end(world: SimWorld, e: SimEntity) -> Vector2i:
	var n: int = e.waypoints.size()
	if n >= STRIDE:
		return Vector2i(e.waypoints[n - STRIDE + 1], e.waypoints[n - STRIDE + 2])
	if e.order == SimEntity.Order.ATTACK:
		var t: SimEntity = world.get_entity(e.order_target_id)
		return Vector2i(t.x, t.y) if t != null else Vector2i(e.x, e.y)
	if e.mover != null and e.mover.has_target:
		return Vector2i(e.mover.target_x, e.mover.target_y)
	return Vector2i(e.x, e.y)


## Called each tick (OrderSystem) for a unit whose order has ended: starts its
## next queued step. Attacks on targets that died or can no longer be seen
## are skipped.
static func advance(world: SimWorld, e: SimEntity) -> void:
	while not e.waypoints.is_empty():
		var kind: int = e.waypoints[0]
		var x: int = e.waypoints[1]
		var y: int = e.waypoints[2]
		var target_id: int = e.waypoints[3]
		for i: int in STRIDE:
			e.waypoints.remove_at(0)
		if kind == SimEntity.Order.ATTACK:
			var t: SimEntity = world.get_entity(target_id)
			if t == null or t.dead or not world.can_see(e.player_id, t.x, t.y):
				continue
			e.order = SimEntity.Order.ATTACK
			e.order_target_id = t.id
			e.order_repath_tick = world.tick
			e.mover.order_move(t.x, t.y)
			return
		e.mover.order_move(x, y)
		e.order = kind as SimEntity.Order
		e.order_target_id = 0
		if kind == SimEntity.Order.ATTACK_MOVE:
			e.order_x = x
			e.order_y = y
		return


static func _push(e: SimEntity, kind: int, x: int, y: int, target_id: int) -> void:
	if e.waypoints.size() >= MAX_STEPS * STRIDE:
		return   # a full route ignores further steps
	e.waypoints.append_array([kind, x, y, target_id])


static func _can_hit(e: SimEntity, t: SimEntity) -> bool:
	for w: SimWeapon in e.weapons:
		if DamageMatrix.can_target(w.targets, t.armor_class):
			return true
	return false
