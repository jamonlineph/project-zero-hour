class_name WorldCommands
extends RefCounted
## Applies one tick's player commands to a SimWorld (split out of SimWorld in
## P2-11d): unit orders (move, stop, attack, attack-move, hold) here, the rest
## through BaseCommands, CommanderPowers, Upgrades and UnitCommands.

## Groups closer together than this keep their layout at the destination;
## more spread-out groups form a grid there instead.
const KEEP_LAYOUT_RADIUS: int = 12 * Fx.ONE


## Applies `cmds` (all queued for this tick) in the canonical order.
static func apply_all(world: SimWorld, cmds: Array) -> void:
	cmds.sort_custom(_command_before)
	for c: SimCommand in cmds:
		Waypoints.clear_for(world, c)
		Stances.obey(world, c)
		if c.queued and Waypoints.QUEUES.has(int(c.type)):
			Waypoints.apply(world, c)
			continue
		match c.type:
			SimCommand.Type.MOVE:
				move(world, c)
			SimCommand.Type.STOP:
				_stop(world, c)
			SimCommand.Type.ATTACK:
				_attack(world, c)
			SimCommand.Type.ATTACK_MOVE:
				move(world, c)
				for e: SimEntity in owned_movers(world, c):
					e.order = SimEntity.Order.ATTACK_MOVE
					e.order_x = c.target_x
					e.order_y = c.target_y
			SimCommand.Type.HOLD:
				_hold(world, c)
			SimCommand.Type.BUILD, SimCommand.Type.PRODUCE, SimCommand.Type.CANCEL, \
					SimCommand.Type.RALLY, SimCommand.Type.GATHER, SimCommand.Type.SELL, SimCommand.Type.REPAIR:
				BaseCommands.apply(world, c)
			SimCommand.Type.CHOOSE_POWER, SimCommand.Type.USE_POWER:
				CommanderPowers.apply_command(world, c)
			SimCommand.Type.RESEARCH, SimCommand.Type.UPGRADE_UNIT:
				Upgrades.apply_command(world, c)
			SimCommand.Type.GUARD, SimCommand.Type.PATROL, SimCommand.Type.SPOOF:
				UnitCommands.apply(world, c)
			SimCommand.Type.GARRISON, SimCommand.Type.UNLOAD:
				GarrisonSystem.apply_command(world, c)
			SimCommand.Type.USE_ABILITY:
				AbilitySystem.apply_command(world, c)
			SimCommand.Type.CAPTURE:
				CaptureSystem.apply_command(world, c)
			SimCommand.Type.SET_STANCE:   # P4-10
				Stances.apply_command(world, c)
			SimCommand.Type.ATTACK_GROUND:   # force-fire on a point (P4-09)
				GroundFire.apply_command(world, c)
			SimCommand.Type.ALLY_CALL:   # the computers on our team read it (AiArmy.ally_call)
				var p: SimPlayer = world.get_player(c.player_id)
				p.ally_call_x = clampi(c.target_x, 0, world.map_width)
				p.ally_call_y = clampi(c.target_y, 0, world.map_height)
				p.ally_call_tick = world.tick + 1
				world.events.append({"type": "ally_call", "player": c.player_id, "x": p.ally_call_x, "y": p.ally_call_y})
			_:
				push_error("SimWorld: unknown command type %d" % c.type)


## Canonical command order within a tick: by player, then by sequence number.
static func _command_before(a: SimCommand, b: SimCommand) -> bool:
	if a.player_id != b.player_id:
		return a.player_id < b.player_id
	return a.seq < b.seq


## A move order. One unit near the group's center (the leader) plans a path;
## the others reuse it (see PathingSystem) and end in their own slot.
static func move(world: SimWorld, c: SimCommand) -> void:
	var movers: Array[SimEntity] = owned_movers(world, c)
	if movers.is_empty():
		return
	var n: int = movers.size()
	var points: Array[Vector2i] = []
	for e: SimEntity in movers:
		points.append(Vector2i(e.x, e.y))
	var offsets: Array[Vector2i] = slot_offsets(points, c.target_x, c.target_y, movers)
	var center: Vector2i = _center(points)
	var leader: SimEntity = movers[0]
	var leader_dist: int = -1
	for i: int in n:
		var d: int = Fx.length(points[i].x - center.x, points[i].y - center.y)
		if leader_dist < 0 or d < leader_dist:
			leader = movers[i]
			leader_dist = d
	# Ground units in a group keep to the slowest one's pace (P2-11f); flyers
	# keep their own.
	var slowest: int = 0
	for e: SimEntity in movers:
		if not e.mover.flying and (slowest == 0 or e.mover.speed < slowest):
			slowest = e.mover.speed
	for i: int in n:
		var e: SimEntity = movers[i]
		e.mover.order_move(
			clampi(c.target_x + offsets[i].x, 0, world.map_width),
			clampi(c.target_y + offsets[i].y, 0, world.map_height))
		e.mover.follow_leader = 0 if e == leader or n == 1 else leader.id
		if n > 1 and not e.mover.flying:
			e.mover.group_speed = slowest
		e.order = SimEntity.Order.MOVE
		e.order_target_id = 0
		# A direct move order takes builders and gatherers off their jobs.
		if e.builder != null:
			e.builder.target_id = 0
		if e.gatherer != null:
			e.gatherer.state = SimGatherer.State.IDLE
			e.gatherer.auto = false
			e.gatherer.site_id = 0


## Where each unit ends relative to the destination (tx, ty), for units
## starting from `points`: a close group keeps its layout, a spread-out one
## forms a grid (spaced for the largest of `movers`).
static func slot_offsets(points: Array[Vector2i], tx: int, ty: int, movers: Array[SimEntity]) -> Array[Vector2i]:
	var n: int = points.size()
	var center: Vector2i = _center(points)
	var spread: int = 0
	for p: Vector2i in points:
		spread = maxi(spread, Fx.length(p.x - center.x, p.y - center.y))
	var offsets: Array[Vector2i] = []
	if spread <= KEEP_LAYOUT_RADIUS:
		for p: Vector2i in points:
			offsets.append(Vector2i(p.x - center.x, p.y - center.y))
		return offsets
	var spacing: int = 0
	for e: SimEntity in movers:
		spacing = maxi(spacing, e.radius * 2 + Fx.from_ratio(1, 2))
	offsets = Formation.grid_offsets(n, spacing)
	# Fill the grid from the side facing the destination, so two armies
	# marching at each other form up as mirror images (P2-12b: the grid
	# always filled west to east, which favored one side of a map).
	var fx: int = -1 if tx < center.x else 1
	var fy: int = -1 if ty < center.y else 1
	for i: int in n:
		offsets[i] = Vector2i(offsets[i].x * fx, offsets[i].y * fy)
	return offsets


static func _center(points: Array[Vector2i]) -> Vector2i:
	var cx: int = 0
	var cy: int = 0
	for p: Vector2i in points:
		cx += p.x
		cy += p.y
	return Vector2i(cx / points.size(), cy / points.size())


static func _stop(world: SimWorld, c: SimCommand) -> void:
	for e: SimEntity in owned(world, c):
		if e.mover != null:
			e.mover.stop()
		e.order = SimEntity.Order.IDLE
		e.order_target_id = 0
		for w: SimWeapon in e.weapons:
			w.target_id = 0


## Orders armed units to destroy an enemy entity. Units with no weapon able
## to hit it ignore the order.
static func _attack(world: SimWorld, c: SimCommand) -> void:
	var t: SimEntity = world.get_entity(c.target_entity)
	if t == null or t.dead or not world.can_see(c.player_id, t.x, t.y):
		return
	if not world.are_enemies(c.player_id, t.player_id) and not BridgeSystem.order_target(t):
		return   # bridges and map barriers are the only neutral targets (P3-11, P3-23c)
	for e: SimEntity in owned(world, c):
		var able: bool = false
		for w: SimWeapon in e.weapons:
			if DamageMatrix.can_target(w.targets, t.armor_class):
				able = true
		if not able:
			continue
		e.order = SimEntity.Order.ATTACK
		e.order_target_id = t.id
		e.order_repath_tick = world.tick
		if e.mover != null:
			e.mover.order_move(t.x, t.y)


static func _hold(world: SimWorld, c: SimCommand) -> void:
	for e: SimEntity in owned(world, c):
		if e.mover != null:
			e.mover.stop()
		e.order = SimEntity.Order.HOLD
		e.order_target_id = 0


## Entities named in the command that exist, are alive, belong to the
## issuing player and aren't inside a garrison. Sorted by id, duplicates removed.
static func owned(world: SimWorld, c: SimCommand) -> Array[SimEntity]:
	var ids: Array[int] = c.entity_ids.duplicate()
	ids.sort()
	var result: Array[SimEntity] = []
	var last: int = -1
	for id: int in ids:
		if id == last:
			continue
		last = id
		var e: SimEntity = world.get_entity(id)
		if e != null and not e.dead and e.player_id == c.player_id and e.inside_id == 0:
			result.append(e)
	return result


## Entities named in the command that exist, belong to the issuing player and
## can move. Sorted by id, duplicates removed.
static func owned_movers(world: SimWorld, c: SimCommand) -> Array[SimEntity]:
	var ids: Array[int] = c.entity_ids.duplicate()
	ids.sort()
	var result: Array[SimEntity] = []
	var last: int = -1
	for id: int in ids:
		if id == last:
			continue
		last = id
		var e: SimEntity = world.get_entity(id)
		if e != null and e.player_id == c.player_id and e.mover != null and e.inside_id == 0:
			result.append(e)
	return result
