class_name SeparationSystem
extends RefCounted
## Pushes overlapping units apart, once per tick, after movement (P1-06).
##
## - Pairs are found with a bucket grid and handled in a fixed order (lower id
##   first, neighbor buckets in a fixed order), so every machine agrees.
## - A moving unit pushing an idle unit moves the idle one most of the way
##   ("excuse me"); two moving or two idle units share the push equally.
## - A push that would put a unit on a blocked cell (rock, building; for
##   vehicles also tank obstacles) is skipped for that unit, so buildings and
##   rocks block movement.
## - Exactly stacked units are split in a direction derived from their ids.

const BUCKET: int = 8 * Fx.ONE
## Share of the overlap moved per tick, as PUSH_NUM / PUSH_DEN. Less than 1 to
## avoid jitter; overlaps clear within a few ticks.
const PUSH_NUM: int = 3
const PUSH_DEN: int = 4
## Out of 4 parts of a push between a moving and an idle unit, the idle one
## takes this many.
const IDLE_SHARE: int = 3


static func step(world: SimWorld) -> void:
	var cols: int = maxi(1, (world.map_width + BUCKET - 1) / BUCKET)
	var rows: int = maxi(1, (world.map_height + BUCKET - 1) / BUCKET)
	# Only occupied buckets exist (P4-02): a full grid of empty arrays every
	# tick cost more than the pushes. Same buckets, same pair order.
	var buckets: Dictionary[int, Array] = {}
	var movers: Array[SimEntity] = []
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.mover == null or e.mover.flying or e.inside_id != 0:
			continue   # flyers and garrisoned units don't push or get pushed
		movers.append(e)
		var k: int = _bucket_of(e, cols, rows)
		if buckets.has(k):
			buckets[k].append(e)
		else:
			buckets[k] = [e]
	for a: SimEntity in movers:
		var bx: int = clampi(a.x / BUCKET, 0, cols - 1)
		var by: int = clampi(a.y / BUCKET, 0, rows - 1)
		for ny: int in range(maxi(by - 1, 0), mini(by + 2, rows)):
			for nx: int in range(maxi(bx - 1, 0), mini(bx + 2, cols)):
				var cell: Variant = buckets.get(ny * cols + nx)
				if cell == null:
					continue
				for b: SimEntity in cell:
					# Cheap box test inline; _separate repeats it exactly.
					if b.id > a.id:
						var reach: int = a.radius + b.radius
						if absi(b.x - a.x) < reach and absi(b.y - a.y) < reach:
							_separate(world, a, b)


static func _bucket_of(e: SimEntity, cols: int, rows: int) -> int:
	var bx: int = clampi(e.x / BUCKET, 0, cols - 1)
	var by: int = clampi(e.y / BUCKET, 0, rows - 1)
	return by * cols + bx


static func _separate(world: SimWorld, a: SimEntity, b: SimEntity) -> void:
	var min_dist: int = a.radius + b.radius
	var dx: int = b.x - a.x
	var dy: int = b.y - a.y
	if absi(dx) >= min_dist or absi(dy) >= min_dist:
		return
	var dist: int = Fx.length(dx, dy)
	if dist >= min_dist:
		return
	var ux: int
	var uy: int
	if dist == 0:
		# Exactly stacked: split along an angle derived from the ids.
		var angle: int = Fx.wrap_angle(a.id * 977 + b.id * 131)
		ux = Fx.cos_a(angle)
		uy = Fx.sin_a(angle)
	else:
		ux = Fx.div(dx, dist)
		uy = Fx.div(dy, dist)
	var push: int = ((min_dist - dist) * PUSH_NUM) / PUSH_DEN
	var a_moving: bool = a.mover.has_target
	var b_moving: bool = b.mover.has_target
	var a_part: int = 2
	if a_moving and not b_moving:
		a_part = 4 - IDLE_SHARE
	elif b_moving and not a_moving:
		a_part = IDLE_SHARE
	var a_push: int = (push * a_part) / 4
	var b_push: int = push - a_push
	_try_move(world, a, a.x - Fx.mul(ux, a_push), a.y - Fx.mul(uy, a_push))
	_try_move(world, b, b.x + Fx.mul(ux, b_push), b.y + Fx.mul(uy, b_push))


static func _try_move(world: SimWorld, e: SimEntity, nx: int, ny: int) -> void:
	nx = clampi(nx, 0, world.map_width)
	ny = clampi(ny, 0, world.map_height)
	# Same as map.is_passable(cell_of(nx, ny)): `walk` is 0 for blocked,
	# claimed and out-of-bounds cells (positions are >= 0 here).
	var map: SimMap = world.map
	if map.vehicles != null and e.armor_class != "infantry":
		map = map.vehicles   # tank obstacles stop vehicles only (P3-10b)
	if map.walk[(ny / SimMap.CELL + 1) * map.padded_width + nx / SimMap.CELL + 1] == 0:
		return
	e.x = nx
	e.y = ny
