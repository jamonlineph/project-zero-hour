class_name MapTerrain
extends RefCounted
## The map editor's terrain (P3-16): hills, water and bridges.
##
## Saved like the game's own maps (docs/design/maps-and-modes.md): a
## `terrain_gen` block in map.json (hills, and water as carved channels with
## sloped banks), the height file built from it, and the bridges as
## `bridges_m` decks. A bridge sits on a dry gap: the water under it isn't
## carved (as on Riverside), so its deck is the way across until it is blown.
## The heights are worked out here with floats, the same way as
## tools/make_heightmap.py; the game only ever reads back the integer file,
## so every machine gets the same heights.

const CELL_M: float = 2.0
const BASE_M: float = 2.0          ## ground level
const HILL_RADIUS_M: int = 14
const HILL_M: float = 2.0          ## a hill's height above the ground
const BED_M: float = 0.0           ## a water channel's bed: deep water
const BANK_M: float = 6.0          ## width of a channel's sloped bank
const SCALE_CM: int = 800          ## height_scale_cm: 65535 in the file
const WATER_LEVEL_CM: int = 120    ## below this is deep water (impassable)
const MAX_STEP_CM: int = 100
const HEIGHT_FILE: String = "height.r16"

var hills: Array[Vector2i] = []   ## centers (meters)
var water: Array[Rect2i] = []     ## as drawn; bridges are cut out when saved
var bridges: Array[Rect2i] = []


func is_flat() -> bool:
	return hills.is_empty() and water.is_empty()


## Removes the bridge, hill or water under the point. True if one went.
func erase_at(p: Vector2i) -> bool:
	for i: int in range(bridges.size() - 1, -1, -1):
		if bridges[i].has_point(p):
			bridges.remove_at(i)
			return true
	for i: int in range(hills.size() - 1, -1, -1):
		if (hills[i] - p).length_squared() <= (HILL_RADIUS_M / 2) * (HILL_RADIUS_M / 2):
			hills.remove_at(i)
			return true
	for i: int in range(water.size() - 1, -1, -1):
		if water[i].has_point(p):
			water.remove_at(i)
			return true
	return false


func resize(size_m: int) -> void:
	var bounds := Rect2i(0, 0, size_m, size_m)
	hills.assign(hills.filter(func(h: Vector2i) -> bool: return bounds.has_point(h)))
	water.assign(water.filter(func(r: Rect2i) -> bool: return bounds.encloses(r)))
	bridges.assign(bridges.filter(func(r: Rect2i) -> bool: return bounds.encloses(r)))


## Adds the terrain's keys to a map.json dictionary.
func write_json(d: Dictionary, size_m: int) -> void:
	if not bridges.is_empty():
		d["bridges_m"] = bridges.map(func(r: Rect2i) -> Array: return [r.position.x, r.position.y, r.size.x, r.size.y])
	if is_flat():
		return
	d["height"] = HEIGHT_FILE
	d["height_scale_cm"] = SCALE_CM
	d["max_step_cm"] = MAX_STEP_CM
	d["water_level_cm"] = WATER_LEVEL_CM
	d["terrain_gen"] = {
		"base_m": BASE_M, "bank_m": BANK_M, "mirror_x": _symmetric(size_m),
		"hills": hills.map(func(h: Vector2i) -> Array: return [h.x, h.y, HILL_RADIUS_M, HILL_M]),
		"channels": channels().map(func(r: Rect2i) -> Array: return [r.position.x, r.position.y, r.size.x, r.size.y, BED_M]),
	}
	# The water as drawn, so the editor can open the map again as it was.
	d["_editor_water_m"] = water.map(func(r: Rect2i) -> Array: return [r.position.x, r.position.y, r.size.x, r.size.y])


static func from_json(d: Dictionary) -> MapTerrain:
	var t := MapTerrain.new()
	var gen: Dictionary = d.get("terrain_gen", {})
	for h: Variant in gen.get("hills", []):
		t.hills.append(Vector2i(int(h[0]), int(h[1])))
	for r: Variant in d.get("_editor_water_m", gen.get("channels", [])):
		t.water.append(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	for r: Variant in d.get("bridges_m", []):
		t.bridges.append(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	return t


## The water to carve: what was drawn, less the bridges' gaps.
func channels() -> Array[Rect2i]:
	var out: Array[Rect2i] = water.duplicate()
	for b: Rect2i in bridges:
		var next: Array[Rect2i] = []
		for r: Rect2i in out:
			next.append_array(_minus(r, b))
		out = next
	return out


## The height file's samples (16-bit, one per 2 m cell, row by row), built
## like tools/make_heightmap.py builds them from terrain_gen.
func samples(size_m: int) -> PackedInt32Array:
	var n: int = ceili(size_m / CELL_M)
	var cut: Array[Rect2i] = channels()
	var scale_m: float = SCALE_CM / 100.0
	var out := PackedInt32Array()
	out.resize(n * n)
	for row: int in n:
		var y: float = (row + 0.5) * CELL_M
		for col: int in n:
			var x: float = (col + 0.5) * CELL_M
			var z: float = BASE_M
			for h: Vector2i in hills:
				var dsq: float = (x - h.x) * (x - h.x) + (y - h.y) * (y - h.y)
				z += HILL_M * exp(-dsq / (2.0 * HILL_RADIUS_M * HILL_RADIUS_M))
			for r: Rect2i in cut:
				var dx: float = maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
				var dy: float = maxf(maxf(r.position.y - y, y - r.end.y), 0.0)
				var t: float = clampf(sqrt(dx * dx + dy * dy) / BANK_M, 0.0, 1.0)
				z = minf(z, BED_M + (z - BED_M) * t)
			out[row * n + col] = roundi(clampf(z, 0.0, scale_m) / scale_m * 65535.0)
	if _symmetric(size_m):
		for row: int in n:
			for col: int in n / 2:
				out[row * n + n - 1 - col] = out[row * n + col]
	return out


## Heights in cm per cell, exactly as MapLoader reads them back from the file.
func heights_cm(size_m: int) -> PackedInt32Array:
	var s: PackedInt32Array = samples(size_m)
	for i: int in s.size():
		s[i] = (s[i] * SCALE_CM) / 65535
	return s


## The raw height file (16-bit little-endian).
func height_file(size_m: int) -> PackedByteArray:
	var s: PackedInt32Array = samples(size_m)
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i: int in s.size():
		bytes.encode_u16(i * 2, s[i])
	return bytes


## True if every hill and water rectangle has its mirror across the middle.
func _symmetric(size_m: int) -> bool:
	for h: Vector2i in hills:
		if not hills.has(Vector2i(size_m - h.x, h.y)):
			return false
	for r: Rect2i in water:
		if not water.has(Rect2i(size_m - r.position.x - r.size.x, r.position.y, r.size.x, r.size.y)):
			return false
	return true


## `r` less `b`: up to four rectangles.
static func _minus(r: Rect2i, b: Rect2i) -> Array[Rect2i]:
	var i: Rect2i = r.intersection(b)
	if i.size.x <= 0 or i.size.y <= 0:
		return [r]
	var out: Array[Rect2i] = []
	if i.position.y > r.position.y:   # above
		out.append(Rect2i(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y))
	if i.end.y < r.end.y:   # below
		out.append(Rect2i(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y))
	if i.position.x > r.position.x:   # left, beside the cut
		out.append(Rect2i(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y))
	if i.end.x < r.end.x:   # right
		out.append(Rect2i(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y))
	return out
