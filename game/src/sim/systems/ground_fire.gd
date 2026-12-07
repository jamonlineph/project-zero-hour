class_name GroundFire
extends RefCounted
## Fire at a point on the ground (P4-09, the genre's force-fire). Units and
## defenses with area weapons (splash, against ground targets) shell the
## point until they get another order, even where nothing can be seen, and
## close in until it is in range. Their other weapons keep picking their own
## targets. Splash still hurts only enemies. Ints only.


## True if `w` can fire at a bare point: an area weapon against ground
## targets (not a drone attack, which needs a target to dive on).
static func can(w: SimWeapon) -> bool:
	return w.splash_radius > 0 and w.targets.has("ground") and not w.drone_attack and w.cone_half == 0


## True if `e` has such a weapon and may use it this way (not jets, which
## make passes, and not drones).
static func can_any(e: SimEntity) -> bool:
	if e.drone != null or JetPasses.is_jet(e):
		return false
	for w: SimWeapon in e.weapons:
		if can(w):
			return true
	return false


## The ATTACK_GROUND command: the chosen units start shelling the point.
static func apply_command(world: SimWorld, c: SimCommand) -> void:
	var x: int = clampi(c.target_x, 0, world.map_width)
	var y: int = clampi(c.target_y, 0, world.map_height)
	for e: SimEntity in WorldCommands.owned(world, c):
		if not can_any(e):
			continue
		e.order = SimEntity.Order.ATTACK_GROUND
		e.order_target_id = 0
		e.order_x = x
		e.order_y = y
		e.order_repath_tick = world.tick - OrderSystem.REPATH_TICKS   # plan a path at once if needed
		for w: SimWeapon in e.weapons:
			if can(w):
				w.target_id = 0
		if e.mover != null:
			e.mover.stop()


## True if the point is between `w`'s minimum and maximum range.
static func in_range(e: SimEntity, w: SimWeapon, x: int, y: int) -> bool:
	var dx: int = x - e.x
	var dy: int = y - e.y
	if absi(dx) > w.max_range or absi(dy) > w.max_range:
		return false
	var sq: int = dx * dx + dy * dy
	return sq < (w.max_range + 1) * (w.max_range + 1) and sq >= w.min_range * w.min_range


## Each tick (OrderSystem): drive toward the point until one area weapon has
## it in range, then hold there. Too close for every one of them: just wait.
static func step_unit(world: SimWorld, e: SimEntity) -> void:
	if not can_any(e):
		e.order = SimEntity.Order.IDLE
		return
	if e.mover == null:
		return
	var reach: bool = false
	var too_close: bool = true
	for w: SimWeapon in e.weapons:
		if can(w):
			reach = reach or in_range(e, w, e.order_x, e.order_y)
			too_close = too_close and Fx.length(e.order_x - e.x, e.order_y - e.y) < w.min_range
	if reach or too_close:
		if e.mover.has_target:
			e.mover.stop()
		return
	if not e.mover.has_target or world.tick - e.order_repath_tick >= OrderSystem.REPATH_TICKS:
		e.mover.order_move(e.order_x, e.order_y)
		e.order_repath_tick = world.tick


## Called by CombatSystem for each weapon: true if this weapon is busy with
## the point (it fires when ready and in range), so it picks no target.
static func handle(world: SimWorld, e: SimEntity, w: SimWeapon) -> bool:
	if e.order != SimEntity.Order.ATTACK_GROUND or not can(w):
		return false
	var x: int = e.order_x
	var y: int = e.order_y
	if not in_range(e, w, x, y):
		return true
	if e.mover != null and not e.mover.has_target:
		var heading: int = Fx.atan2_a(y - e.y, x - e.x)
		var turn: int = clampi(Fx.angle_diff(e.facing, heading), -e.mover.turn_rate, e.mover.turn_rate)
		e.facing = Fx.wrap_angle(e.facing + turn)
	if w.cooldown == 0 and (w.stock_max == 0 or w.stock > 0):
		StealthSystem.reveal(world, e)
		if w.stock_max > 0:
			w.stock -= 1
		_shoot(world, e, w, x, y)
	return true


static func _shoot(world: SimWorld, e: SimEntity, w: SimWeapon, x: int, y: int) -> void:
	w.cooldown = InteropSystem.reload_ticks(world, e, w)
	var damage: int = (w.damage * (100 + world.damage_bonus(e))) / 100
	world.events.append({"type": "fired", "attacker": e.id, "weapon": w.def_id, "x": e.x, "y": e.y, "tx": x, "ty": y})
	if w.projectile == "instant":
		CombatSystem.impact(world, e.player_id, e.id, 0, x, y, damage, w.damage_type, w.splash_radius,
			w.splash_edge_percent, w.targets)
		return
	var p := SimProjectile.new()
	p.id = world.next_projectile_id()
	p.guided = false   # nothing to follow: it lands on the point
	p.player_id = e.player_id
	p.attacker_id = e.id
	p.x = e.x
	p.y = e.y
	p.prev_x = e.x
	p.prev_y = e.y
	p.dest_x = x
	p.dest_y = y
	p.speed = w.projectile_speed
	p.damage = damage
	p.damage_type = w.damage_type
	p.splash_radius = w.splash_radius
	p.splash_edge_percent = w.splash_edge_percent
	p.weapon_id = w.def_id
	p.targets = w.targets
	world.projectiles.append(p)
