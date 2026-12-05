class_name MapDoc
extends RefCounted
## An editable skirmish map: the map editor's model (P3-16). Holds what a
## map.json holds (docs/design/maps-and-modes.md) as plain lists, mirrors
## what is placed across the middle (x = size / 2) while `mirror` is on, checks
## that the map can be played, and saves it as a mod (docs/modding.md) so the
## game picks it up like any other map. Hills, water and bridges live in
## `terrain` (MapTerrain). Positions are whole meters; rectangles snap to the
## 2 m grid.

const SIZES: Array[int] = [128, 192, 256, 384]
## Neutral buildings the editor can place (P3-08, P3-23c).
const NEUTRALS: Array[String] = ["oil_field", "solar_farm", "field_hospital", "data_center", "cell_tower",
	"rail_depot", "concrete_barrier"]
const SUPPLY_AMOUNT: int = 20000
const HOUSE_W: int = 10
const HOUSE_H: int = 8
const HOUSE_ROOF: int = 6
const MAX_STARTS: int = 6   ## six since P4-24 (3v3, six-player free-for-all)
## How close (meters) a tap must be to a point feature to erase it.
const ERASE_REACH: int = 8

var id: String = "my_map"
var name: String = "My Map"
var biome: String = "temperate"
var size_m: int = 256
var mirror: bool = true
var obstacles: Array[Rect2i] = []
var starts: Array[Vector2i] = []
var supply: Array[Vector3i] = []            ## x, y, credits
var neutrals: Array[Dictionary] = []        ## {"def", "x", "y"}
var houses: Array[Rect2i] = []
var terrain := MapTerrain.new()   ## hills, water and bridges
var ground := MapGround.new()   ## painted ground and roads (P4-17b)


## A rock or forest (impassable) over the rectangle between two corners.
func add_obstacle(a: Vector2i, b: Vector2i) -> void:
	var r: Rect2i = _snap_rect(a, b)
	if r.size.x <= 0 or r.size.y <= 0:
		return
	obstacles.append(r)
	if mirror and _mirror_rect(r) != r:
		obstacles.append(_mirror_rect(r))


## Ground painted dirt, rock or mud over the rectangle between two corners (P4-17b).
func add_paint(a: Vector2i, b: Vector2i, layer: String) -> void:
	var r: Rect2i = _snap_rect(a, b)
	ground.add_paint(r, layer, _mirror_rect(r) if mirror else Rect2i())


## A straight road from a to b (P4-17b).
func add_road(a: Vector2i, b: Vector2i) -> void:
	ground.add_road(_clamp(a), _clamp(b), size_m if mirror else 0)


## A start position; while mirroring, its mirror comes right after it, so
## player n's opposite is player n + 1 (the skirmish map rule).
func add_start(p: Vector2i) -> bool:
	p = _clamp(p)
	var adding: int = 2 if mirror else 1
	if starts.size() + adding > MAX_STARTS:
		return false
	starts.append(p)
	if mirror:
		starts.append(_mirror_point(p))
	return true


func add_supply(p: Vector2i, credits: int = SUPPLY_AMOUNT) -> void:
	p = _clamp(p)
	supply.append(Vector3i(p.x, p.y, credits))
	if mirror and _mirror_point(p) != p:
		supply.append(Vector3i(size_m - p.x, p.y, credits))


func add_neutral(def_id: String, p: Vector2i) -> void:
	p = _clamp(p)
	neutrals.append({"def": def_id, "x": p.x, "y": p.y})
	if mirror and _mirror_point(p) != p:
		neutrals.append({"def": def_id, "x": size_m - p.x, "y": p.y})


## A town house (garrisonable, P3-05) centered on the point.
func add_house(p: Vector2i) -> void:
	var r := Rect2i(_snap(p.x - HOUSE_W / 2), _snap(p.y - HOUSE_H / 2), HOUSE_W, HOUSE_H)
	houses.append(r)
	if mirror and _mirror_rect(r) != r:
		houses.append(_mirror_rect(r))


## A hill centered on the point.
func add_hill(p: Vector2i) -> void:
	p = _clamp(p)
	terrain.hills.append(p)
	if mirror and _mirror_point(p) != p:
		terrain.hills.append(_mirror_point(p))


## Water (a river or lake, impassable but for bridges) between two corners.
func add_water(a: Vector2i, b: Vector2i) -> void:
	_add_rect(terrain.water, a, b)


## A bridge deck between two corners, across water: a dry gap units cross
## until the bridge is blown.
func add_bridge(a: Vector2i, b: Vector2i) -> void:
	_add_rect(terrain.bridges, a, b)


func _add_rect(list: Array[Rect2i], a: Vector2i, b: Vector2i) -> void:
	var r: Rect2i = _snap_rect(a, b)
	if r.size.x <= 0 or r.size.y <= 0:
		return
	list.append(r)
	if mirror and _mirror_rect(r) != r:
		list.append(_mirror_rect(r))


## Removes what is at the point (a point feature within ERASE_REACH, else a
## rectangle under it), and its mirror while mirroring. True if anything went.
func erase_at(p: Vector2i) -> bool:
	var targets: Array[Vector2i] = [p]
	if mirror and _mirror_point(p) != p:
		targets.append(_mirror_point(p))
	var any: bool = false
	for t: Vector2i in targets:
		any = _erase_one(t) or any
	return any


## Moves everything onto a new size, dropping what no longer fits.
func resize(new_size: int) -> void:
	size_m = new_size
	var bounds := Rect2i(0, 0, size_m, size_m)
	obstacles.assign(obstacles.filter(func(r: Rect2i) -> bool: return bounds.encloses(r)))
	houses.assign(houses.filter(func(r: Rect2i) -> bool: return bounds.encloses(r)))
	starts.assign(starts.filter(func(s: Vector2i) -> bool: return bounds.has_point(s)))
	supply.assign(supply.filter(func(s: Vector3i) -> bool: return bounds.has_point(Vector2i(s.x, s.y))))
	neutrals.assign(neutrals.filter(func(n: Dictionary) -> bool: return bounds.has_point(Vector2i(n["x"], n["y"]))))
	terrain.resize(size_m)
	ground.resize(size_m)


## The map.json for this map.
func to_json() -> Dictionary:
	var d: Dictionary = {
		"id": id, "name": name,
		"_doc": "Made with the map editor (P3-16).",
		"skirmish": starts.size() in [2, 4, 6],
		"biome": biome, "width_m": size_m, "height_m": size_m,
		"obstacles_m": obstacles.map(func(r: Rect2i) -> Array: return [r.position.x, r.position.y, r.size.x, r.size.y]),
		"civilian_buildings_m": houses.map(func(r: Rect2i) -> Array: return [r.position.x, r.position.y, r.size.x, r.size.y, HOUSE_ROOF]),
		"neutral_buildings": neutrals.map(func(n: Dictionary) -> Array: return [n["def"], n["x"], n["y"]]),
		"start_positions_m": starts.map(func(s: Vector2i) -> Array: return [s.x, s.y]),
		"supply_sites_m": supply.map(func(s: Vector3i) -> Array: return [s.x, s.y, s.z]),
	}
	ground.write_json(d)
	terrain.write_json(d, size_m)
	return d


## Reads a map.json made by the editor (or any flat map) back in.
static func from_json(d: Dictionary) -> MapDoc:
	var doc := MapDoc.new()
	doc.id = str(d.get("id", doc.id))
	doc.name = str(d.get("name", doc.name))
	doc.biome = str(d.get("biome", doc.biome))
	doc.size_m = int(d.get("width_m", doc.size_m))
	for o: Variant in d.get("obstacles_m", []):
		doc.obstacles.append(Rect2i(int(o[0]), int(o[1]), int(o[2]), int(o[3])))
	for h: Variant in d.get("civilian_buildings_m", []):
		doc.houses.append(Rect2i(int(h[0]), int(h[1]), int(h[2]), int(h[3])))
	for n: Variant in d.get("neutral_buildings", []):
		doc.neutrals.append({"def": str(n[0]), "x": int(n[1]), "y": int(n[2])})
	for s: Variant in d.get("start_positions_m", []):
		doc.starts.append(Vector2i(int(s[0]), int(s[1])))
	for s: Variant in d.get("supply_sites_m", []):
		doc.supply.append(Vector3i(int(s[0]), int(s[1]), int(s[2])))
	doc.terrain = MapTerrain.from_json(d)
	doc.ground = MapGround.from_json(d)
	return doc


## The map as the game loads it (for checks and play without a restart).
func to_map_def() -> MapDef:
	var m := MapDef.new()
	m.id = id
	m.name = name
	m.biome = biome
	m.width_m = size_m
	m.height_m = size_m
	m.skirmish = starts.size() in [2, 4, 6]
	for r: Rect2i in obstacles:
		m.obstacles_m.append(PackedInt32Array([r.position.x, r.position.y, r.size.x, r.size.y]))
	for r: Rect2i in houses:
		m.civilian_buildings_m.append(PackedInt32Array([r.position.x, r.position.y, r.size.x, r.size.y, HOUSE_ROOF]))
	for n: Dictionary in neutrals:
		m.neutral_buildings.append(n.duplicate())
	m.start_positions.assign(starts)
	for s: Vector3i in supply:
		m.supply_sites.append(PackedInt32Array([s.x, s.y, s.z]))
	for r: Rect2i in terrain.bridges:
		m.bridges_m.append(PackedInt32Array([r.position.x, r.position.y, r.size.x, r.size.y]))
	ground.apply(m)
	if not terrain.is_flat():
		m.heights_cm = terrain.heights_cm(size_m)
		m.max_step_cm = MapTerrain.MAX_STEP_CM
		m.water_level_cm = MapTerrain.WATER_LEVEL_CM
	return m


## Problems that would spoil a match on this map, in plain words (in the
## player's language); empty if none. Checks the start count, that every start can reach the others and
## every supply site, building and house can be reached on foot, and that a
## skirmish can be set up on it (every start's base fits).
func problems(content: ContentDb) -> PackedStringArray:
	var out := PackedStringArray()
	if not starts.size() in [2, 4, 6]:
		out.append(Loc.t("Place 2, 4 or 6 start positions (now %d).") % starts.size())
		return out
	var map: SimMap = to_map_def().make_sim_map()
	var first: Vector2i = map.cell_of(Fx.from_int(starts[0].x), Fx.from_int(starts[0].y))
	if not map.is_passable(first.x, first.y):
		out.append(Loc.t("Start 1 is on blocked ground."))
		return out
	var reached: Dictionary = _flood(map, first)
	for i: int in range(1, starts.size()):
		if not reached.has(map.cell_of(Fx.from_int(starts[i].x), Fx.from_int(starts[i].y))):
			out.append(Loc.t("Start %d can't be reached from start 1.") % (i + 1))
	for s: Vector3i in supply:
		if not _near(reached, map.cell_of(Fx.from_int(s.x), Fx.from_int(s.y)), 3):
			out.append(Loc.t("The supply site at (%d, %d) can't be reached.") % [s.x, s.y])
	for n: Dictionary in neutrals:
		if not _near(reached, map.cell_of(Fx.from_int(n["x"]), Fx.from_int(n["y"])), 6):
			out.append(Loc.t("The %s at (%d, %d) can't be reached.") % [_building_name(content, str(n["def"])), n["x"], n["y"]])
	for h: Rect2i in houses:
		if not _near(reached, map.cell_of(Fx.from_int(h.get_center().x), Fx.from_int(h.get_center().y)), 6):
			out.append(Loc.t("The house at (%d, %d) can't be reached.") % [h.position.x, h.position.y])
	if out.is_empty() and content != null:
		out.append_array(_setup_problems(content))
	return out


## Saves the map as a mod: <root>/map_<id>/ with mod.json, index.json and
## maps/<id>/map.json. Returns the mod folder, or "" on failure.
func save(root: String = ModLoader.ROOT) -> String:
	var dir: String = root.path_join("map_" + id)
	var map_dir: String = dir.path_join("maps").path_join(id)
	if DirAccess.make_dir_recursive_absolute(map_dir) != OK:
		return ""
	var files: Dictionary = {
		dir.path_join("mod.json"): {"name": "Map: " + name, "version": "1", "author": "Map editor",
			"description": "A map made with the map editor."},
		dir.path_join("index.json"): {"maps": ["maps/%s/map.json" % id]},
		map_dir.path_join("map.json"): to_json(),
	}
	for path: String in files:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return ""
		f.store_string(JSON.stringify(files[path], "  ") + "\n")
		f.close()
	if not terrain.is_flat():
		var hf := FileAccess.open(map_dir.path_join(MapTerrain.HEIGHT_FILE), FileAccess.WRITE)
		if hf == null:
			return ""
		hf.store_buffer(terrain.height_file(size_m))
		hf.close()
	return dir


## Lowercase letters, digits and underscores from a name: a usable map id.
static func id_from_name(text: String) -> String:
	var out: String = ""
	for c: String in text.to_lower():
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			out += c
		elif not out.ends_with("_") and out != "":
			out += "_"
	out = out.trim_suffix("_")
	return out if out != "" else "my_map"


func _setup_problems(content: ContentDb) -> PackedStringArray:
	var out := PackedStringArray()
	var had: bool = content.maps.has(id)
	var old: MapDef = content.maps.get(id)
	content.maps[id] = to_map_def()
	var sc: Dictionary
	if starts.size() == 4:
		sc = MatchConfig.skirmish_2v2(content, id, "us", 10000, true, "normal", "kp")
	else:
		sc = MatchConfig.skirmish(content, id, "us", 10000, true, "normal", "kp")
	var w: SimWorld = MatchSetup.build_from(content, sc, 1)
	for pid: int in range(1, starts.size() + 1):
		var hq: bool = false
		for eid: int in w.entity_ids:
			hq = hq or (w.entities[eid].player_id == pid and w.entities[eid].def_id.ends_with("_command_hq"))
		if not hq:
			out.append(Loc.t("There is no room for player %d's base at start %d.") % [pid, pid])
	if had:
		content.maps[id] = old
	else:
		content.maps.erase(id)
	return out


## A building's name in the player's language (its id without content).
static func _building_name(content: ContentDb, def_id: String) -> String:
	var def: BuildingDef = content.get_building(def_id) if content != null else null
	return Loc.t(def.name) if def != null else def_id


func _erase_one(p: Vector2i) -> bool:
	var reach_sq: int = ERASE_REACH * ERASE_REACH
	for i: int in range(starts.size() - 1, -1, -1):
		if (starts[i] - p).length_squared() <= reach_sq:
			starts.remove_at(i)
			return true
	for i: int in range(supply.size() - 1, -1, -1):
		if (Vector2i(supply[i].x, supply[i].y) - p).length_squared() <= reach_sq:
			supply.remove_at(i)
			return true
	for i: int in range(neutrals.size() - 1, -1, -1):
		if (Vector2i(neutrals[i]["x"], neutrals[i]["y"]) - p).length_squared() <= reach_sq:
			neutrals.remove_at(i)
			return true
	for list: Array[Rect2i] in [houses, obstacles]:
		for i: int in range(list.size() - 1, -1, -1):
			if list[i].has_point(p):
				list.remove_at(i)
				return true
	return terrain.erase_at(p) or ground.erase_at(p)


func _snap(v: int) -> int:
	return clampi(v - posmod(v, 2), 0, size_m)


func _snap_rect(a: Vector2i, b: Vector2i) -> Rect2i:
	var x0: int = _snap(mini(a.x, b.x))
	var y0: int = _snap(mini(a.y, b.y))
	var x1: int = mini(_snap(maxi(a.x, b.x) + 1), size_m)
	var y1: int = mini(_snap(maxi(a.y, b.y) + 1), size_m)
	return Rect2i(x0, y0, x1 - x0, y1 - y0)


func _clamp(p: Vector2i) -> Vector2i:
	return Vector2i(clampi(p.x, 0, size_m), clampi(p.y, 0, size_m))


func _mirror_point(p: Vector2i) -> Vector2i:
	return Vector2i(size_m - p.x, p.y)


func _mirror_rect(r: Rect2i) -> Rect2i:
	return Rect2i(size_m - r.position.x - r.size.x, r.position.y, r.size.x, r.size.y)


static func _near(reached: Dictionary, c: Vector2i, r: int) -> bool:
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if reached.has(c + Vector2i(dx, dy)):
				return true
	return false


static func _flood(map: SimMap, from: Vector2i) -> Dictionary:
	var seen: Dictionary = {from: true}
	var queue: Array[Vector2i] = [from]
	var head: int = 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if map.in_bounds(n.x, n.y) and not seen.has(n) and map.is_passable(n.x, n.y):
				seen[n] = true
				queue.append(n)
	return seen
