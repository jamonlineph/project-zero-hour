class_name EngineSounds
extends Node3D
## Engine and rotor loops (sound pass 2, P4-14): the few moving vehicles
## nearest the middle of the screen hum, clatter or whir as they go, so a
## column of tanks or a helicopter overhead sounds like one. A small pool of
## looping 3D players follows them; the choice of which units get one is made
## every few frames, and a unit keeps its player while it stays in the set so
## loops don't restart. Parked units, infantry, buildings and anything the
## player can't see are silent. View only: reads the sim, writes nothing.

const POOL: int = 4
const HEAR_M: float = 75.0      ## how far from the screen's middle a unit can be heard
const CHECK_EVERY: int = 6      ## frames between choosing which units are heard
const LEVEL_DB: float = -9.0
const LOOPS: Dictionary = {"ground": "engine_loop", "rotor": "rotor_loop", "jet": "jet_loop", "drone": "drone_loop"}

var _players: Array[AudioStreamPlayer3D] = []
var _heard: Dictionary[int, AudioStreamPlayer3D] = {}   ## entity id -> its player
var _streams: Dictionary[String, AudioStream] = {}
var _frame: int = 0


func _init() -> void:
	name = "EngineSounds"
	for i: int in POOL:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 18.0
		p.max_distance = 140.0
		p.volume_db = LEVEL_DB
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_players.append(p)


## Once per frame from GameView.sync. `focus` is the ground point in the
## middle of the screen. Only visible views (UnitView.visible) are heard.
func update(world: SimWorld, views: Dictionary[int, UnitView], focus: Vector3) -> void:
	_frame += 1
	if _frame % CHECK_EVERY == 1 or CHECK_EVERY == 1:
		_choose(world, views, focus)
	for id: int in _heard:
		var v: UnitView = views.get(id, null)
		if v != null:
			_heard[id].position = v.position + Vector3(0.0, 1.5, 0.0)


## Which loop a unit makes, or "" for none.
static func loop_for(def: UnitDef) -> String:
	if def == null or def.is_infantry():
		return ""
	if def.armor_class == "drone":
		return LOOPS["drone"]
	if def.jet:
		return LOOPS["jet"]
	if def.flying or def.rearm_ticks > 0:
		return LOOPS["rotor"]
	return LOOPS["ground"]


func heard_count() -> int:
	return _heard.size()


func is_heard(id: int) -> bool:
	return _heard.has(id)


func _choose(world: SimWorld, views: Dictionary[int, UnitView], focus: Vector3) -> void:
	var near: Array[Vector2] = []   # (distance, id)
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.mover == null or e.strike != null or (e.x == e.prev_x and e.y == e.prev_y):
			continue
		var v: UnitView = views.get(id, null)
		if v == null or not v.visible or v.is_wreck:
			continue
		var d: float = Vector2(v.position.x - focus.x, v.position.z - focus.z).length()
		if d <= HEAR_M and loop_for(_def(world, e)) != "":
			near.append(Vector2(d, id))
	near.sort()
	var keep: Dictionary[int, bool] = {}
	for i: int in mini(POOL, near.size()):
		keep[int(near[i].y)] = true
	for id: int in _heard.keys():
		if not keep.has(id):
			_heard[id].stop()
			_heard.erase(id)
	for id: int in keep:
		if _heard.has(id):
			continue
		var p: AudioStreamPlayer3D = _free_player()
		if p == null:
			break
		p.stream = _loop(loop_for(_def(world, world.entities[id])))
		_heard[id] = p
		if p.is_inside_tree() and p.stream != null:
			p.play(randf() * 1.5)   # from a random point, so two tanks don't drone in unison


func _free_player() -> AudioStreamPlayer3D:
	var used: Array[AudioStreamPlayer3D] = []
	used.assign(_heard.values())
	for p: AudioStreamPlayer3D in _players:
		if not used.has(p):
			return p
	return null


static func _def(world: SimWorld, e: SimEntity) -> UnitDef:
	return world.content.get_unit(e.def_id) if world.content != null else null


func _loop(sound: String) -> AudioStream:
	if not _streams.has(sound):
		_streams[sound] = GameSounds.looped(sound)
	return _streams[sound]
