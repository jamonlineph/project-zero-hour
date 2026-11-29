class_name JetPasses
extends RefCounted
## Strafing passes for jets (P3-04b). A jet can't hover over its target like
## a helicopter: once something it means to hit is in range, it flies on
## through and past it, pass_distance beyond, then turns and comes back
## through again from that side. Weapons fire regardless of facing, so a jet
## shoots while it passes. OrderSystem calls this for ATTACK, ATTACK_MOVE,
## PATROL and GUARD; AirSystem for an idle jet that found a target itself.
## When nothing is left to hit, the order resumes from where the pass ended:
## an attack-move or patrol flies on to its destination (resume).


## True while e's mover is still flying the pass it was given.
static func on_pass(e: SimEntity) -> bool:
	var a: SimAircraft = e.aircraft
	var m: SimMover = e.mover
	return a.strafing and m.has_target and m.target_x == a.pass_x and m.target_y == a.pass_y


## Called every tick e has `t` to hit: keeps the current pass, or starts a new
## one through t, aimed from where e is now.
static func strafe(world: SimWorld, e: SimEntity, t: SimEntity) -> void:
	var a: SimAircraft = e.aircraft
	var m: SimMover = e.mover
	m.paused = false
	if on_pass(e):
		return
	var dx: int = t.x - e.x
	var dy: int = t.y - e.y
	var d: int = Fx.length(dx, dy)
	var px: int
	var py: int
	if d == 0:   # right over it: carry on the way it faces
		px = t.x + Fx.mul(Fx.cos_a(e.facing), a.pass_distance)
		py = t.y + Fx.mul(Fx.sin_a(e.facing), a.pass_distance)
	else:
		px = t.x + (dx * a.pass_distance) / d
		py = t.y + (dy * a.pass_distance) / d
	# The same clamp PathingSystem applies to flights, so on_pass still matches.
	a.pass_x = clampi(px, 0, world.map_width)
	a.pass_y = clampi(py, 0, world.map_height)
	a.strafing = true
	m.order_move(a.pass_x, a.pass_y)


## Ends a strafing run. Returns true if e was on one, so an attack-move or a
## patrol can head on to its destination.
static func resume(e: SimEntity) -> bool:
	if e.aircraft == null or not e.aircraft.strafing:
		return false
	e.aircraft.strafing = false
	return true


static func is_jet(e: SimEntity) -> bool:
	return e.aircraft != null and e.aircraft.jet and e.mover != null
