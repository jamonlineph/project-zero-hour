class_name SeparationSystem
extends RefCounted
## Pushes overlapping units apart, once per tick, after movement (P1-06).
##
## - Pairs are found with a bucket grid, each pair once (the lower id first).
## - A moving unit pushing an idle unit moves the idle one most of the way
##   ("excuse me"); two moving or two idle units share the push equally.
## - Every push is worked out from where the units stood at the start of the
##   step, added up per unit and applied at the end (P3-23e), so the result
##   doesn't depend on the order pairs come up in.
## - A unit whose total push would put it on a blocked cell (rock, building;
##   for vehicles also tank obstacles) stays put this tick, so buildings and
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
	# tick cost more than the pushes. Buckets are filled in id order.
	var buckets: Dictionary[int, Array] = {}
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.mover == null or e.mover.flying or e.inside_id != 0:
			continue   # flyers and garrisoned units don't push or get pushed
		# The bucket worked out inline, and one lookup instead of two (P4-02).
		var k: int = clampi(e.y / BUCKET, 0, rows - 1) * cols + clampi(e.x / BUCKET, 0, cols - 1)
		var cell: Variant = buckets.get(k)
		if cell == null:
			buckets[k] = [e]
		else:
			(cell as Array).append(e)
	# Pushes are added up from where everyone stood at the start of the step
	# and applied together at the end (P3-23e): the order pairs come up in
	# no longer changes anything, so mirrored situations split as mirrors.
	var moved: Array[SimEntity] = []   ## each pushed unit once, in the order first pushed
	# Every pair once (P4-02): each bucket, in the order it was first filled,
	# with its own later members and with its 4 forward neighbors (east, then
	# the row below: south-west, south, south-east). Before, every unit
	# checked all 9 buckets around it and skipped half the pairs by id.
	for k: int in buckets:
		var cell: Array = buckets[k]
		var bx: int = k % cols
		var by: int = k / cols
		# The forward neighbors are looked up once per bucket, not per unit.
		var near: Array = []
		for d: int in 4:
			var nx: int = bx + FORWARD_X[d]
			var ny: int = by + FORWARD_Y[d]
			if nx >= 0 and nx < cols and ny < rows:
				var other: Variant = buckets.get(ny * cols + nx)
				if other != null:
					near.append(other)
		var n: int = cell.size()
		for i: int in n:
			var a: SimEntity = cell[i]
			# a's position and size in locals, and the box test written out
			# in both loops (P4-02): member reads and a call per candidate
			# cost more than the test. _pair runs only on overlaps.
			var ax: int = a.x
			var ay: int = a.y
			var ar: int = a.radius
			for j: int in range(i + 1, n):
				var b: SimEntity = cell[j]
				var reach: int = ar + b.radius
				if absi(b.x - ax) < reach and absi(b.y - ay) < reach:
					_pair(a, b, moved)
			for other: Array in near:
				for b: SimEntity in other:
					var reach: int = ar + b.radius
					if absi(b.x - ax) < reach and absi(b.y - ay) < reach:
						_pair(a, b, moved)
	for e: SimEntity in moved:
		_try_move(world, e, e.x + e.sep_dx, e.y + e.sep_dy)
		e.sep_dx = 0
		e.sep_dy = 0
		e.sep_listed = false


## The forward half of the 8 neighbor buckets: east, south-west, south,
## south-east. With the bucket itself, every nearby pair comes up once.
const FORWARD_X: Array[int] = [1, -1, 0, 1]
const FORWARD_Y: Array[int] = [0, 1, 1, 1]


## The push for a pair whose boxes overlap; the lower id always comes first,
## so a pair splits the same way whichever bucket it came up in.
static func _pair(a: SimEntity, b: SimEntity, moved: Array[SimEntity]) -> void:
	if a.id < b.id:
		_separate(a, b, moved)
	else:
		_separate(b, a, moved)


## Adds a's and b's shares of the push apart to their pending moves. The
## callers have already checked that the boxes around them overlap.
static func _separate(a: SimEntity, b: SimEntity, moved: Array[SimEntity]) -> void:
	var min_dist: int = a.radius + b.radius
	var dx: int = b.x - a.x
	var dy: int = b.y - a.y
	# The circles don't touch (only the boxes' corners do): no square root.
	# floor(sqrt(n)) >= m exactly when n >= m * m, so nothing else changes.
	if dx * dx + dy * dy >= min_dist * min_dist:
		return
	var dist: int = _length(dx, dy)
	var ux: int
	var uy: int
	if dist == 0:
		# Exactly stacked: split along an angle derived from the ids.
		var angle: int = Fx.wrap_angle(a.id * 977 + b.id * 131)
		ux = Fx.cos_a(angle)
		uy = Fx.sin_a(angle)
	else:
		# Fx.div and Fx.mul written out (P4-02): this runs hundreds of times
		# a tick, and the calls cost more than the math. Same results.
		ux = (dx * Fx.ONE) / dist
		uy = (dy * Fx.ONE) / dist
	var push: int = ((min_dist - dist) * PUSH_NUM) / PUSH_DEN
	var a_moving: bool = a.mover.has_target
	var b_moving: bool = b.mover.has_target
	var a_part: int = 2
	if a_moving and not b_moving:
		a_part = 4 - IDLE_SHARE
	elif b_moving and not a_moving:
		a_part = IDLE_SHARE
	var a_push: int = (push * a_part) / 4
	var b_push: int = (push * (4 - a_part)) / 4
	# Division truncates toward zero, so a push to the left and its mirror to
	# the right come out the same size (a shift would round them apart).
	a.sep_dx -= (ux * a_push) / Fx.ONE
	a.sep_dy -= (uy * a_push) / Fx.ONE
	b.sep_dx += (ux * b_push) / Fx.ONE
	b.sep_dy += (uy * b_push) / Fx.ONE
	# Listed once each, without a dictionary write per pair (P4-02).
	if not a.sep_listed:
		a.sep_listed = true
		moved.append(a)
	if not b.sep_listed:
		b.sep_listed = true
		moved.append(b)


## Fx.length(dx, dy), exactly: Newton's method for the integer square root
## gives the same floor(sqrt(n)) from any start at or above it, and
## |dx| + |dy| is one that is never far off, so it takes fewer steps than
## Fx.isqrt's general start (P4-02).
static func _length(dx: int, dy: int) -> int:
	var n: int = dx * dx + dy * dy
	var x: int = absi(dx) + absi(dy)
	if n < 2:
		return n
	while true:
		var y: int = (x + n / x) >> 1
		if y >= x:
			return x
		x = y
	return x


static func _try_move(world: SimWorld, e: SimEntity, nx: int, ny: int) -> void:
	nx = clampi(nx, 0, world.map_width)
	ny = clampi(ny, 0, world.map_height)
	# Same as map.is_passable(cell_of(nx, ny)): `walk` is 0 for blocked,
	# claimed and out-of-bounds cells (positions are >= 0 here).
	var map: SimMap = world.map
	if e.amphibious and map.amphibious != null:
		map = map.amphibious   # deep water is open to amphibious units (P3-26d2)
	elif map.vehicles != null and e.armor_class != "infantry":
		map = map.vehicles   # tank obstacles stop vehicles only (P3-10b)
	if map.walk[(ny / SimMap.CELL + 1) * map.padded_width + nx / SimMap.CELL + 1] == 0:
		return
	e.x = nx
	e.y = ny
