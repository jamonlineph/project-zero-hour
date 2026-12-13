class_name SimMap
extends RefCounted
## The battlefield grid: 2 m cells with passability, a building-footprint layer
## and integer heights (one per cell, from the map's height.r16; P1-30).
## Ints only, like the rest of the sim.
##
## Cell (cx, cy) covers sim X in [cx * 2 m, (cx + 1) * 2 m) and likewise Y.
## Terrain blocking comes from the map data; footprints are claimed and released
## by buildings (P1-12). Pathfinding (P1-04) reads is_passable().

const CELL_CM: int = 200
const CELL: int = (CELL_CM * Fx.ONE) / 100    ## cell size in fixed-point meters

var width_cells: int = 0
var height_cells: int = 0
var _blocked: PackedByteArray = PackedByteArray()      ## 1 = terrain blocks movement
var _footprint: PackedInt32Array = PackedInt32Array()  ## entity id occupying the cell, 0 = none
var _heights: PackedInt32Array = PackedInt32Array()    ## fixed-point meters
## Combined walkability with a 1-cell blocked border, for the pathfinder's
## inner loop (no bounds checks). 1 = walkable. Index with padded_index().
var walk: PackedByteArray = PackedByteArray()
var padded_width: int = 0
## Every cell rectangle whose walkability changed, in order. The pathfinder
## reads new entries to update its lookup tables.
var change_log: Array[Rect2i] = []
## Ground vehicles' own grid (P3-10b): this map plus the obstacles that stop
## only vehicles (tank obstacles), made when the first one is placed, so maps
## without them pay nothing. Every later change to this map is repeated on it.
var vehicles: SimMap = null
## Amphibious units' own grid (P3-26d2): the vehicles' grid (or this one) with
## deep water open, made when the first amphibious unit arrives on a map with
## water. Every later change to this map is repeated on it, like `vehicles`.
var amphibious: SimMap = null
var _water: PackedByteArray = PackedByteArray()        ## 1 = deep water (blocked by block_below)
var _water_cells: int = 0


func _init(width_m: int = 256, height_m: int = 256) -> void:
	width_cells = maxi(1, (width_m * 100 + CELL_CM - 1) / CELL_CM)
	height_cells = maxi(1, (height_m * 100 + CELL_CM - 1) / CELL_CM)
	var count: int = width_cells * height_cells
	_blocked.resize(count)
	_blocked.fill(0)
	_footprint.resize(count)
	_footprint.fill(0)
	_heights.resize(count)
	_heights.fill(0)
	_water.resize(count)
	_water.fill(0)
	padded_width = width_cells + 2
	walk.resize(padded_width * (height_cells + 2))
	walk.fill(0)
	for cy: int in height_cells:
		for cx: int in width_cells:
			walk[padded_index(cx, cy)] = 1


func in_bounds(cx: int, cy: int) -> bool:
	return cx >= 0 and cy >= 0 and cx < width_cells and cy < height_cells


func index(cx: int, cy: int) -> int:
	return cy * width_cells + cx


## Index into `walk` (grid with a blocked border). Valid for -1..width/height.
func padded_index(cx: int, cy: int) -> int:
	return (cy + 1) * padded_width + cx + 1


## Cell coordinate containing a fixed-point position (may be out of bounds).
static func cell_coord(v: int) -> int:
	# Floor division, so negative positions land in negative cells.
	if v >= 0:
		return v / CELL
	return -((-v + CELL - 1) / CELL)


func cell_of(x: int, y: int) -> Vector2i:
	return Vector2i(cell_coord(x), cell_coord(y))


## Center of a cell, in fixed-point meters.
static func cell_center(cx: int, cy: int) -> Vector2i:
	return Vector2i(cx * CELL + CELL / 2, cy * CELL + CELL / 2)


func is_blocked_terrain(cx: int, cy: int) -> bool:
	return not in_bounds(cx, cy) or _blocked[index(cx, cy)] != 0


## True for deep water (cells below the map's water level, block_below).
func is_water(cx: int, cy: int) -> bool:
	return in_bounds(cx, cy) and _water[index(cx, cy)] != 0


## True if the fixed-point point (x, y) is over deep water.
func is_water_at(x: int, y: int) -> bool:
	return _water_cells > 0 and is_water(cell_coord(x), cell_coord(y))


func has_water() -> bool:
	return _water_cells > 0


## Number of deep-water cells.
func water_count() -> int:
	return _water_cells


func is_passable(cx: int, cy: int) -> bool:
	if not in_bounds(cx, cy):
		return false
	var i: int = index(cx, cy)
	return _blocked[i] == 0 and _footprint[i] == 0


## Open to everyone: passable here and on the vehicles' grid. Buildings need
## this, so nothing is built on top of tank obstacles.
func is_open(cx: int, cy: int) -> bool:
	return is_passable(cx, cy) and (vehicles == null or vehicles.is_passable(cx, cy))


func footprint_owner(cx: int, cy: int) -> int:
	return _footprint[index(cx, cy)] if in_bounds(cx, cy) else 0


func height_at(cx: int, cy: int) -> int:
	return _heights[index(cx, cy)] if in_bounds(cx, cy) else 0


## Sets every cell's height (fixed-point meters, row by row). Sizes must match.
func set_heights(heights: PackedInt32Array) -> void:
	assert(heights.size() == width_cells * height_cells, "SimMap.set_heights: wrong size")
	_heights = heights.duplicate()


## Blocks cliff edges: every cell more than `max_step` (fixed-point meters)
## above one of its four neighbors. Blocking only the upper cell keeps the
## ground below a cliff open while making the step itself impassable.
## Returns how many cells it blocked.
func block_cliffs(max_step: int) -> int:
	var blocked: int = 0
	for cy: int in height_cells:
		for cx: int in width_cells:
			var i: int = index(cx, cy)
			if _blocked[i] != 0:
				continue
			var h: int = _heights[i]
			var cliff: bool = false
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = cx + d.x
				var ny: int = cy + d.y
				if in_bounds(nx, ny) and h - _heights[index(nx, ny)] > max_step:
					cliff = true
					break
			if cliff:
				_block_cell(cx, cy)
				blocked += 1
	return blocked


## Blocks every cell lower than `level` (fixed-point meters): deep water.
func block_below(level: int) -> int:
	var blocked: int = 0
	for cy: int in height_cells:
		for cx: int in width_cells:
			if _blocked[index(cx, cy)] == 0 and _heights[index(cx, cy)] < level:
				_block_cell(cx, cy)
				_water[index(cx, cy)] = 1
				blocked += 1
	_water_cells += blocked
	return blocked


func _block_cell(cx: int, cy: int) -> void:
	_blocked[index(cx, cy)] = 1
	walk[padded_index(cx, cy)] = 0
	change_log.append(Rect2i(cx, cy, 1, 1))
	if vehicles != null:
		vehicles._block_cell(cx, cy)
	if amphibious != null:
		amphibious._block_cell(cx, cy)


## Blocks every cell that overlaps the rectangle (meters, from its corner).
func add_obstacle_m(x_m: int, y_m: int, w_m: int, h_m: int) -> void:
	var x0: int = cell_coord(Fx.from_int(x_m))
	var y0: int = cell_coord(Fx.from_int(y_m))
	var x1: int = cell_coord(Fx.from_int(x_m + w_m) - 1)
	var y1: int = cell_coord(Fx.from_int(y_m + h_m) - 1)
	for cy: int in range(maxi(y0, 0), mini(y1, height_cells - 1) + 1):
		for cx: int in range(maxi(x0, 0), mini(x1, width_cells - 1) + 1):
			_blocked[index(cx, cy)] = 1
			walk[padded_index(cx, cy)] = 0
			if _water[index(cx, cy)] != 0:   # an obstacle in the water stops boats too
				_water[index(cx, cy)] = 0
				_water_cells -= 1
	change_log.append(Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1))
	if vehicles != null:
		vehicles.add_obstacle_m(x_m, y_m, w_m, h_m)
	if amphibious != null:
		amphibious.add_obstacle_m(x_m, y_m, w_m, h_m)


## Claims a w x h cell rectangle for an entity. Fails (claims nothing) unless
## every cell is in bounds and passable.
func place_footprint(cx: int, cy: int, w: int, h: int, entity_id: int) -> bool:
	assert(entity_id > 0, "SimMap.place_footprint: entity id must be positive")
	for y: int in range(cy, cy + h):
		for x: int in range(cx, cx + w):
			if not is_open(x, y):
				return false
	for y: int in range(cy, cy + h):
		for x: int in range(cx, cx + w):
			_footprint[index(x, y)] = entity_id
			walk[padded_index(x, y)] = 0
	change_log.append(Rect2i(cx, cy, w, h))
	if vehicles != null:
		vehicles.place_footprint(cx, cy, w, h, entity_id)
	if amphibious != null:
		amphibious.place_footprint(cx, cy, w, h, entity_id)
	return true


## Claims a w x h cell rectangle that stops ground vehicles only (tank
## obstacles, P3-10b): infantry still walk through it. Fails (claims nothing)
## unless every cell is open to everyone. Makes the vehicles' grid on first use.
func place_vehicle_block(cx: int, cy: int, w: int, h: int, entity_id: int) -> bool:
	for y: int in range(cy, cy + h):
		for x: int in range(cx, cx + w):
			if not is_open(x, y):
				return false
	if vehicles == null:
		vehicles = _copy()
	if amphibious != null:   # tank obstacles stop amphibious vehicles too
		amphibious.place_footprint(cx, cy, w, h, entity_id)
	return vehicles.place_footprint(cx, cy, w, h, entity_id)


## Makes the amphibious units' grid (P3-26d2) if this map has deep water and
## it doesn't exist yet: the vehicles' grid (tank obstacles stop them) with
## every deep-water cell open. Returns true if the grid exists afterwards.
func make_amphibious() -> bool:
	if amphibious != null:
		return true
	if _water_cells == 0:
		return false
	amphibious = (vehicles if vehicles != null else self)._copy()
	amphibious._water = _water.duplicate()
	amphibious._water_cells = _water_cells
	for i: int in _water.size():
		if _water[i] != 0:
			amphibious._blocked[i] = 0
			if amphibious._footprint[i] == 0:
				amphibious.walk[amphibious.padded_index(i % width_cells, i / width_cells)] = 1
	return true


## A copy of this grid with no change history (for the vehicles' grid).
func _copy() -> SimMap:
	var m := SimMap.new(1, 1)
	m.width_cells = width_cells
	m.height_cells = height_cells
	m._blocked = _blocked.duplicate()
	m._footprint = _footprint.duplicate()
	m._heights = _heights.duplicate()
	m._water = _water.duplicate()
	m._water_cells = _water_cells
	m.walk = walk.duplicate()
	m.padded_width = padded_width
	return m


## Claims the passable cells of a w x h rectangle for an entity, skipping
## the rest (a collapsed bridge's deck over water, P3-11). Returns how many.
func claim_passable(cx: int, cy: int, w: int, h: int, entity_id: int) -> int:
	var n: int = 0
	for y: int in range(maxi(cy, 0), mini(cy + h, height_cells)):
		for x: int in range(maxi(cx, 0), mini(cx + w, width_cells)):
			if is_passable(x, y):
				_footprint[index(x, y)] = entity_id
				walk[padded_index(x, y)] = 0
				n += 1
	change_log.append(Rect2i(cx, cy, w, h))
	if vehicles != null:
		vehicles.claim_passable(cx, cy, w, h, entity_id)
	if amphibious != null:
		amphibious.claim_passable(cx, cy, w, h, entity_id)
	return n


## Releases every cell claimed by an entity. Returns how many were released.
func clear_footprint(entity_id: int) -> int:
	var released: int = 0
	var area := Rect2i()
	for i: int in _footprint.size():
		if _footprint[i] == entity_id:
			_footprint[i] = 0
			released += 1
			var cell := Vector2i(i % width_cells, i / width_cells)
			area = Rect2i(cell, Vector2i.ONE) if released == 1 else area.expand(cell).merge(Rect2i(cell, Vector2i.ONE))
			if _blocked[i] == 0:
				walk[padded_index(cell.x, cell.y)] = 1
	if released > 0:
		change_log.append(area)
	if vehicles != null:
		released = maxi(released, vehicles.clear_footprint(entity_id))   # tank obstacles are only there
	if amphibious != null:
		released = maxi(released, amphibious.clear_footprint(entity_id))
	return released


## Number of terrain-blocked cells (handy for tests and debug overlays).
func blocked_count() -> int:
	var n: int = 0
	for b: int in _blocked:
		n += b
	return n


func write_hash(h: SimHash) -> void:
	h.add_int(width_cells)
	h.add_int(height_cells)
	# Terrain only changes when the map loads; footprints change in play.
	h.add_int(blocked_count())
	for i: int in _footprint.size():
		if _footprint[i] != 0:
			h.add_int(i)
			h.add_int(_footprint[i])
	if vehicles != null:   # obstacles only vehicles see (P3-10b)
		for i: int in _footprint.size():
			if vehicles._footprint[i] != 0 and _footprint[i] == 0:
				h.add_int(-i)
				h.add_int(vehicles._footprint[i])
