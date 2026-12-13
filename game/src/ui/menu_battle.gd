class_name MenuBattle
extends SubViewportContainer
## The main menu's backdrop (P4-21): a live battle behind the buttons. Two
## computer armies of random factions meet in the middle of an open map in a
## random biome, with fresh waves every few seconds, while the camera circles
## slowly. It runs the real sim and views (its own 3D world in a SubViewport)
## at a third of the menu's frame rate and lower resolution, and it's off in
## battery-saver mode. Its sounds stay silent; the menu music plays. UI only.

const MAPS: Array[String] = ["salt_flats", "old_frontier", "frostwood"]
const WAVE_S: float = 12.0     ## seconds between reinforcement waves
const MAX_SIDE: int = 16       ## a side gets no new wave while it has this many units
const SPREAD_M: int = 40       ## how far from the middle the waves start
const ORBIT_RAD_PER_S: float = 0.05
const RENDER_SCALE: float = 0.6

var world: SimWorld
var view: GameView
var factions: Array[String] = []
var waves: int = 0
var map_def: MapDef
var _middle := Vector2i.ZERO   ## fixed-point meters
var _camera: Camera3D
var _angle: float = 0.0
var _acc: float = 0.0
var _wave_s: float = 0.0


## Puts a battle under the menu's background `shade`, which turns
## see-through so the battle shows dimmed. Not in battery-saver mode.
static func add_behind(menu: Control, shade: ColorRect, content: ContentDb) -> MenuBattle:
	if GameSettings.current().battery_saver:
		return null
	var battle := MenuBattle.new()
	if not battle.build(content):
		battle.free()
		return null
	menu.add_child(battle)
	menu.move_child(battle, shade.get_index())
	shade.color.a = 0.55
	return battle


## Builds the battle; false if the content can't make one (missing maps).
func build(content: ContentDb, seed_value: int = 0) -> bool:
	name = "MenuBattle"
	stretch = true
	stretch_shrink = 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else int(Time.get_ticks_usec())
	var options: Array[String] = []
	for m: String in MAPS:
		if content.get_map(m) != null:
			options.append(m)
	if options.is_empty():
		return false
	var map_id: String = options[rng.randi() % options.size()]
	map_def = content.get_map(map_id)
	var ids: Array = MatchConfig.FACTIONS.keys()
	var first: String = ids[rng.randi() % ids.size()]
	var second: String = ids[(ids.find(first) + 1 + rng.randi() % (ids.size() - 1)) % ids.size()]
	factions = [first, second]
	world = MatchSetup.build_from(content, {"id": "menu_battle", "map": map_id, "victory": "none",
		"players": [{"id": 1, "faction": first, "team": 1}, {"id": 2, "faction": second, "team": 2}]}, rng.randi())
	if world == null:
		return false
	TeamColors.assign([{"id": 1}, {"id": 2}])
	_middle = _open_spot(Vector2i(Fx.from_int(map_def.width_m / 2), Fx.from_int(map_def.height_m / 2)))
	_angle = rng.randf() * TAU
	_build_scene(content)
	wave()
	return true


func _build_scene(content: ContentDb) -> void:
	var port := SubViewport.new()
	port.own_world_3d = true
	port.audio_listener_enable_3d = false   # the battle is seen, not heard
	port.scaling_3d_scale = RENDER_SCALE
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var scene := Node3D.new()
	port.add_child(scene)
	Lighting.build(scene, map_def.biome)
	var fog := FogOfWar.new()
	fog.reveal_all = true
	fog.setup(world, 1)
	scene.add_child(fog)
	var terrain := TerrainView.new()
	terrain.build(map_def, fog)
	scene.add_child(terrain)
	var props := PropsView.new()
	props.build(map_def, fog)
	scene.add_child(props)
	view = GameView.new()
	view.setup(world, content)
	view.reveal_all = true
	view.ground_height = terrain.height_at
	if map_def.has_water():
		view.water_level_m = map_def.water_level_cm / 100.0
	scene.add_child(view)
	view.sounds.muted = true
	_camera = Camera3D.new()
	_camera.fov = 45.0
	scene.add_child(_camera)
	_place_camera()


## Sends each side a wave: tanks, infantry and an aircraft or drone, ordered
## to attack-move through the middle to the far side.
func wave() -> void:
	waves += 1
	for side: int in 2:
		var player: int = side + 1
		if _count(player) >= MAX_SIDE:
			continue
		var dir: int = -1 if side == 0 else 1
		var ids: Array[int] = []
		var k: int = 0
		for def_id: String in army(world.content, factions[side]):
			var x: int = _middle.x + dir * Fx.from_int(SPREAD_M) + Fx.from_int((k % 3) * 6 - 6) * dir
			var y: int = _middle.y + Fx.from_int((k / 3) * 7 - 7)
			var spot: Vector2i = _open_spot(Vector2i(x, y))
			ids.append(world.spawn_unit(world.content.get_unit(def_id), player, spot.x, spot.y))
			k += 1
		var cmd: SimCommand = SimCommand.make_attack_move(ids, _middle.x - dir * Fx.from_int(SPREAD_M * 2), _middle.y)
		cmd.player_id = player
		cmd.tick = world.tick
		world.queue_command(cmd)


## The units a faction sends in each wave (those it has).
static func army(content: ContentDb, faction: String) -> Array[String]:
	var out: Array[String] = []
	for suffix: String in ["mbt", "mbt", "rifle_squad", "infantry_squad", "mbt", "attack_heli", "recon_drone"]:
		var id: String = faction + "_" + suffix
		if content.get_unit(id) != null:
			out.append(id)
	return out


func _process(delta: float) -> void:
	if world == null:
		return
	step(delta)


## Advances the battle by `delta` seconds (the sim at its own tick rate).
func step(delta: float) -> void:
	_acc += delta
	var tick_s: float = 1.0 / float(SimWorld.TICK_RATE)
	var steps: int = 0
	while _acc >= tick_s and steps < 3:
		world.step()
		if view.is_inside_tree():   # effects only where they can be seen
			view.play_events(world.events.duplicate())
		_acc -= tick_s
		steps += 1
	view.sync(clampf(_acc / tick_s, 0.0, 1.0))
	_wave_s += delta
	if _wave_s >= WAVE_S:
		_wave_s = 0.0
		wave()
	_angle += ORBIT_RAD_PER_S * delta
	_place_camera()


func _place_camera() -> void:
	if _camera == null:
		return
	var focus := Vector3(Fx.to_float(_middle.x), 0.0, Fx.to_float(_middle.y))
	var dist: float = 70.0
	_camera.position = focus + Vector3(cos(_angle) * dist, 38.0, sin(_angle) * dist)
	if _camera.is_inside_tree():
		_camera.look_at(focus, Vector3.UP)


func _count(player: int) -> int:
	var n: int = 0
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.player_id == player and e.mover != null:
			n += 1
	return n


## The nearest passable cell to `at` (fixed-point meters), searched outward.
func _open_spot(at: Vector2i) -> Vector2i:
	var cell: Vector2i = world.map.cell_of(at.x, at.y)
	for r: int in 12:
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				var c := Vector2i(cell.x + dx, cell.y + dy)
				if world.map.in_bounds(c.x, c.y) and world.map.is_passable(c.x, c.y):
					return Vector2i(c.x * SimMap.CELL + SimMap.CELL / 2, c.y * SimMap.CELL + SimMap.CELL / 2)
	return at
