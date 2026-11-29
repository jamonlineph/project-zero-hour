class_name SimVision
extends RefCounted
## Per-team fog of war (P1-11).
##
## The map is divided into 8 m vision cells. Every UPDATE_INTERVAL ticks each
## team's "visible" layer is brought up to date with its units' vision
## circles, and every visible cell is also marked "explored" (remembered
## forever). Teams share vision between all their players. Ints only.

const CELL: int = 8 * Fx.ONE
const UPDATE_INTERVAL: int = 3

var cols: int = 1
var rows: int = 1
var _visible: Dictionary[int, PackedByteArray] = {}    ## team -> 1 per visible cell
var _explored: Dictionary[int, PackedByteArray] = {}   ## team -> 1 per explored cell
var _counts: Dictionary[int, PackedInt32Array] = {}    ## team -> circles covering each cell (P4-02)
var _stamps: Dictionary[int, PackedInt32Array] = {}    ## entity id -> [team, cx, cy, r] of its circle
var _span_cache: Dictionary[int, PackedInt32Array] = {}   ## radius in cells -> (dy, dx from, dx to) rows


func _init(map_width: int, map_height: int) -> void:
	cols = maxi(1, (map_width + CELL - 1) / CELL)
	rows = maxi(1, (map_height + CELL - 1) / CELL)


func cell_index(x: int, y: int) -> int:
	return clampi(y / CELL, 0, rows - 1) * cols + clampi(x / CELL, 0, cols - 1)


func is_visible(team: int, x: int, y: int) -> bool:
	var layer: PackedByteArray = _visible.get(team, PackedByteArray())
	return not layer.is_empty() and layer[cell_index(x, y)] != 0


func is_explored(team: int, x: int, y: int) -> bool:
	var layer: PackedByteArray = _explored.get(team, PackedByteArray())
	return not layer.is_empty() and layer[cell_index(x, y)] != 0


## Brings every team's visible layer up to date with its living units'
## vision circles (P4-02: incrementally). Each team keeps, per cell, how many
## circles cover it; a cell is visible while that count is above zero, and is
## explored once it has been visible. Only units that changed cell, team or
## sight since the last update (or appeared, died or lost their sight) move
## their circle, so standing and slow units cost nothing. The layers come out
## exactly as if every circle were stamped afresh.
func update(world: SimWorld) -> void:
	var ops: Array[PackedInt32Array] = []   ## [team, cx, cy, r, +1 or -1]
	var seen: Dictionary[int, bool] = {}
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.dead or e.player_id == 0 or e.vision <= 0:
			continue
		seen[id] = true
		var team: int = world.team_of(e.player_id)
		var cx: int = e.x / CELL
		var cy: int = e.y / CELL
		var r: int = (e.vision + CELL / 2) / CELL
		var old: PackedInt32Array = _stamps.get(id, PackedInt32Array())
		if not old.is_empty():
			if old[0] == team and old[1] == cx and old[2] == cy and old[3] == r:
				continue
			ops.append(PackedInt32Array([old[0], old[1], old[2], old[3], -1]))
		ops.append(PackedInt32Array([team, cx, cy, r, 1]))
		_stamps[id] = PackedInt32Array([team, cx, cy, r])
	for id: int in _stamps.keys():
		if not seen.has(id):
			var old: PackedInt32Array = _stamps[id]
			ops.append(PackedInt32Array([old[0], old[1], old[2], old[3], -1]))
			_stamps.erase(id)
	# One team at a time, so each team's arrays are fetched and stored once.
	var teams: Array[int] = []
	for op: PackedInt32Array in ops:
		if not teams.has(op[0]):
			teams.append(op[0])
	for team: int in teams:
		_apply(team, ops)


## Adds or takes away the team's circles in `ops`, flipping visible cells as
## their counts pass zero and marking newly visible cells explored.
func _apply(team: int, ops: Array[PackedInt32Array]) -> void:
	if not _counts.has(team):
		var c := PackedInt32Array()
		c.resize(cols * rows)
		c.fill(0)
		_counts[team] = c
		var v := PackedByteArray()
		v.resize(cols * rows)
		v.fill(0)
		_visible[team] = v
		var ex := PackedByteArray()
		ex.resize(cols * rows)
		ex.fill(0)
		_explored[team] = ex
	var counts: PackedInt32Array = _counts[team]
	var vis: PackedByteArray = _visible[team]
	var explored: PackedByteArray = _explored[team]
	for op: PackedInt32Array in ops:
		if op[0] != team:
			continue
		var cx: int = op[1]
		var cy: int = op[2]
		var delta: int = op[4]
		# The circle as row spans, clipped to the map once per row.
		var spans: PackedInt32Array = _spans(op[3])
		for k: int in range(0, spans.size(), 3):
			var y: int = cy + spans[k]
			if y < 0 or y >= rows:
				continue
			var row: int = y * cols
			for x: int in range(maxi(cx + spans[k + 1], 0), mini(cx + spans[k + 2], cols - 1) + 1):
				var i: int = row + x
				var n: int = counts[i] + delta
				counts[i] = n
				if delta > 0 and n == 1:
					vis[i] = 1
					explored[i] = 1
				elif n == 0:
					vis[i] = 0
	_counts[team] = counts
	_visible[team] = vis
	_explored[team] = explored


## A sight circle of r cells (every cell with dx² + dy² <= r² + r) as rows:
## (dy, first dx, last dx) triples. Each row of a circle is one run of cells.
func _spans(r: int) -> PackedInt32Array:
	if _span_cache.has(r):
		return _span_cache[r]
	var out := PackedInt32Array()
	for dy: int in range(-r, r + 1):
		var lo: int = r + 1
		var hi: int = -r - 1
		for dx: int in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r + r:
				lo = mini(lo, dx)
				hi = maxi(hi, dx)
		if lo <= hi:
			out.append(dy)
			out.append(lo)
			out.append(hi)
	_span_cache[r] = out
	return out


func write_hash(h: SimHash) -> void:
	var teams: Array[int] = []
	for t: int in _explored:
		teams.append(t)
	teams.sort()
	for team: int in teams:
		h.add_int(team)
		var vis: PackedByteArray = _visible.get(team, PackedByteArray())
		var ex: PackedByteArray = _explored[team]
		var vis_sum: int = 0
		var ex_sum: int = 0
		for i: int in ex.size():
			if ex[i] != 0:
				ex_sum += i + 1
			if not vis.is_empty() and vis[i] != 0:
				vis_sum += (i + 1) * 3
		h.add_int(vis_sum)
		h.add_int(ex_sum)
