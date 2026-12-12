class_name GameView
extends Node3D
## Keeps one UnitView per sim entity and moves them smoothly every frame.
## The view only reads the sim. Player intent goes through SimCommands.

var world: SimWorld
var content: ContentDb
## Units of other teams are only drawn where this player can see (fog of war).
var local_player_id: int = 1
var _views: Dictionary[int, UnitView] = {}
var _flyers: Dictionary[int, UnitView] = {}   ## views up in the air (P4-12b)
var _wreck_material: StandardMaterial3D
var effects: CombatEffects
## Terrain height at (x, z) in meters (TerrainView.height_at); flat if unset.
var ground_height: Callable
## The map's water surface in meters (MapDef.water_level_cm), or -INF with no
## water: amphibious units over deep water float on it (P3-26d2).
var water_level_m: float = -INF
const FLOAT_DRAFT_M: float = 0.35
## Developer videos (`--reveal`): draw every unit, ignoring the fog.
var reveal_all: bool = false
var sounds: GameSounds
var wrecks_made: int = 0
## The selected units' queued routes (P4-09).
var routes: WaypointLines
## Where open "reach" objectives ask the player to go (P4-09).
var markers: MissionMarkers
var crates: CratesView   ## salvage crates (P4-10)
var marks: GroundMarks          ## scorch marks and shockwave rings (P4-11)
var projectiles: ProjectileView ## shells and missiles in flight (P4-11)
var damage: DamageFx            ## smoke and fire on hurt units, burning wrecks, dust (P4-12)
var listen_at: Vector3 = Vector3.ZERO   ## where engines are heard from with no camera (tests)


func setup(sim_world: SimWorld, content_db: ContentDb) -> void:
	world = sim_world
	content = content_db
	effects = CombatEffects.new()
	add_child(effects)
	sounds = GameSounds.new()
	add_child(sounds)
	routes = WaypointLines.new()
	add_child(routes)
	markers = MissionMarkers.new()
	add_child(markers)
	crates = CratesView.new()
	add_child(crates)
	marks = GroundMarks.new()
	add_child(marks)
	projectiles = ProjectileView.new()
	projectiles.lift_at = air_lift_at   # missiles meet aircraft in the air (P4-12b)
	add_child(projectiles)
	damage = DamageFx.new()
	add_child(damage)


## Call once per frame after the sim has stepped. alpha = progress into the tick.
func sync(alpha: float) -> void:
	markers.ground_height = ground_height
	markers.refresh(world)
	crates.refresh(world, local_player_id, ground_height, reveal_all, get_process_delta_time() if is_inside_tree() else 0.0)
	projectiles.ground_height = ground_height
	projectiles.refresh(world, local_player_id, reveal_all, alpha)
	for id: int in world.entity_ids:
		if not _views.has(id):
			_create_view(world.entities[id])
	for id: int in _views.keys():
		if not world.entities.has(id):
			_remove_view(id)
	var delta: float = get_process_delta_time() if is_inside_tree() else 0.0
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		var v: UnitView = _views[id]
		v.update_from_sim(e, alpha)
		if ground_height.is_valid():
			v.position.y = ground_height.call(v.position.x, v.position.z)
			if e.amphibious:   # afloat: the hull rides a little under the surface
				v.position.y = maxf(v.position.y, water_level_m - FLOAT_DRAFT_M)
		v.visible = is_shown(e)
		if v.visible:
			v.update_status(e)
			v.show_stunned(e.stunned_until > world.tick)
			_aim(e, v, delta)
			if v.building_motion != null and v.building_motion.building and (Engine.get_process_frames() + id * 7) % 45 == 0:
				effects.play(CombatEffects.Kind.SPARKS, v.position + Vector3(randf_range(-2.0, 2.0), 1.5 + randf() * 2.0,
					randf_range(-2.0, 2.0)), 0.5)   # work on a building going up (P4-20)
			_show_upgrades(e, v)
			if e.decoy_of != "":
				v.set_decoy_look(not world.are_enemies(local_player_id, e.player_id)
						or DecoySystem.is_known_decoy(world, local_player_id, e))
	damage.update(world, _views, effects)   # smoke, fire, dust (P4-12)
	if not sounds.muted:
		sounds.engines.update(world, _views, screen_middle())   # engine loops (P4-14)


## The ground point in the middle of the screen, where the camera looks.
func screen_middle() -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return listen_at
	var dir: Vector3 = -cam.global_transform.basis.z
	if dir.y > -0.05:
		return Vector3(cam.global_position.x, 0.0, cam.global_position.z)
	return cam.global_position + dir * (-cam.global_position.y / dir.y)


## Fog of war: enemies show only where this player sees; neutral things such
## as supply sites show once their ground has been explored.
func is_shown(e: SimEntity) -> bool:
	if e.inside_id != 0:
		return false   # inside a building (P3-05)
	if reveal_all:
		return true
	if e.player_id == 0:
		return world.vision.is_explored(world.team_of(local_player_id), e.x, e.y)
	return not world.are_enemies(local_player_id, e.player_id) \
		or (world.can_see(local_player_id, e.x, e.y) and world.is_detected(local_player_id, e))


## Upgrade parts on the model (P2-05): per-unit kits plus researched upgrades.
func _show_upgrades(e: SimEntity, v: UnitView) -> void:
	if e.player_id == 0 or content == null:
		return
	var player_ups: PackedStringArray = world.get_player(e.player_id).upgrades
	var sig: int = e.upgrades.size() * 1000 + player_ups.size()
	var parts := PackedStringArray()
	if sig > 0:
		for list: PackedStringArray in [e.upgrades, player_ups]:
			for up_id: String in list:
				var def: UpgradeDef = content.get_upgrade(up_id)
				if def != null and def.attachment != "" and def.applies(e.def_id):
					parts.append(def.attachment)
	v.update_upgrades(parts, sig)


## Points turrets at the first weapon's target. Ballistic weapons raise the
## barrel more the farther the target is.
func _aim(e: SimEntity, v: UnitView, delta: float) -> void:
	if not v.has_turret() or e.weapons.is_empty():
		return
	var w: SimWeapon = e.weapons[0]
	var t: SimEntity = world.get_entity(w.target_id) if w.target_id != 0 else null
	if t == null:
		v.aim(Vector3.ZERO, false, 0.0, delta)
		return
	var target := Vector3(Fx.to_float(t.x), 0.0, Fx.to_float(t.y))
	var elevation: float = 0.03
	if w.projectile == "ballistic" and w.max_range > 0:
		var dist: float = Vector2(Fx.to_float(t.x - e.x), Fx.to_float(t.y - e.y)).length()
		elevation = clampf(dist / Fx.to_float(w.max_range), 0.15, 1.0) * 0.7
	v.aim(target, true, elevation, delta)


func _remove_view(id: int) -> void:
	var v: UnitView = _views[id]
	_views.erase(id)
	_flyers.erase(id)
	if v.visible:
		if _wreck_material == null:
			_wreck_material = charred_material()
		var burns: bool = v.kind == UnitView.Kind.VEHICLE or v.kind == UnitView.Kind.BUILDING
		var already: bool = damage.burning(id)   # already on fire: its flames stay on the wreck
		v.become_wreck(_wreck_material)
		if v.wreck != null and v.wreck.style == Wreck.Style.CRASH:   # P4-12b: a burst in the air, then the crash
			var up: Vector3 = v.position + Vector3(0.0, v.lift() + v._height * 0.5, 0.0)
			var drone: bool = v.kind == UnitView.Kind.DRONE
			effects.play(CombatEffects.Kind.DEATH, up, 0.45 if drone else 0.9)
			effects.play(CombatEffects.Kind.DEBRIS, up, 0.5 if drone else 1.0)
			sounds.play_at("explosion_small", up)
			v.wreck.crashed.connect(_crash)
		if burns and not already:
			damage.burn_wreck(v, v.kind == UnitView.Kind.BUILDING)   # P4-12
		wrecks_made += 1
	else:
		v.queue_free()


## Effects for sim events (P1-28). Nothing plays where this player can't see.
func play_events(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		sounds.play_alert(ev, world, local_player_id)
		match ev["type"]:
			"salvage":   # P4-10
				if int(ev["player"]) == local_player_id:
					sounds.play_ui("upgrade_complete")
			"emp", "rally":   # hero abilities (P4-10): a burst over the area, blue or gold
				if not reveal_all and not world.can_see(local_player_id, ev["x"], ev["y"]):
					continue
				var at := Vector3(Fx.to_float(ev["x"]), 0.0, Fx.to_float(ev["y"]))
				at.y = _ground(at.x, at.z) + 1.0
				var r: float = Fx.to_float(ev["radius"])
				effects.tracer(at + Vector3(-r, 0.2, 0.0), at + Vector3(r, 0.2, 0.0),
					CombatEffects.LASER_COLOR if ev["type"] == "emp" else Color(1.0, 0.8, 0.3))
				effects.tracer(at + Vector3(0.0, 0.2, -r), at + Vector3(0.0, 0.2, r),
					CombatEffects.LASER_COLOR if ev["type"] == "emp" else Color(1.0, 0.8, 0.3))
				effects.play(CombatEffects.Kind.SMOKE, at, clampf(r * 0.15, 0.6, 3.0))
				sounds.play_at("jam_static" if ev["type"] == "emp" else "rank_up", at)
			"fired":
				var shooter: UnitView = _views.get(ev["attacker"], null)
				if shooter == null or not shooter.visible:
					continue
				if shooter.animator != null:
					shooter.animator.fired()
				shooter.recoil()   # P4-20
				var from: Vector3 = shooter.muzzle_position()
				effects.play(CombatEffects.Kind.MUZZLE, from)
				var weapon: WeaponDef = content.weapons.get(str(ev["weapon"]), null) if content != null else null
				if weapon == null or weapon.projectile == "instant":
					var tx: float = Fx.to_float(ev["tx"])
					var tz: float = Fx.to_float(ev["ty"])
					var beam: bool = weapon != null and weapon.damage_type == "counter_drone"
					var air: float = air_lift_at(tx, tz)   # an aircraft up there (P4-12b)
					var aim_y: float = air + 1.0 if air > 0.0 else (UnitView.DRONE_HOVER_M if beam else 1.0)
					effects.tracer(from, Vector3(tx, _ground(tx, tz) + aim_y, tz),
							CombatEffects.LASER_COLOR if beam else CombatEffects.TRACER_COLOR)
				sounds.play_at(GameSounds.weapon_sound(weapon), from)
			"hit":
				if reveal_all or world.can_see(local_player_id, ev["x"], ev["y"]):
					EventEffects.hit(self, ev)   # effects pass 2 (P4-11)
			"died":
				if reveal_all or world.can_see(local_player_id, ev["x"], ev["y"]):
					EventEffects.died(self, ev)
			"superweapon_fired":   # its aim point pulses for everyone (P4-13)
				EventEffects.superweapon_fired(self, ev)
			"intercepted", "intercept_failed":
				# Active protection firing (P2-06).
				if not world.can_see(local_player_id, ev["x"], ev["y"]):
					continue
				var at := Vector3(Fx.to_float(ev["x"]), 0.0, Fx.to_float(ev["y"]))
				at.y = _ground(at.x, at.z) + 2.0
				effects.play(CombatEffects.Kind.MUZZLE, at, 1.5)
				if ev["type"] == "intercepted":
					effects.play(CombatEffects.Kind.EXPLOSION, at, 0.5)
				sounds.play_at("aps_intercept", at)
			"built":
				if int(ev["player"]) == local_player_id:
					sounds.play_ui("build_complete")


## A white flash over the whole screen for a superweapon-sized blast (P4-13).
var flashes: int = 0
var _flash: ColorRect

func flash() -> void:
	flashes += 1
	if not is_inside_tree():
		return
	if _flash == null:
		var layer := CanvasLayer.new()
		layer.layer = 5
		add_child(layer)
		_flash = ColorRect.new()
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_flash)
	_flash.color = Color(1.0, 0.97, 0.9, 0.55)
	_flash.create_tween().tween_property(_flash, "color:a", 0.0, 0.5)


func _ground(x: float, z: float) -> float:
	return ground_height.call(x, z) if ground_height.is_valid() else 0.0


## Burnt metal for wrecks (P4-12b): mottled soot and rust, not flat black,
## so a wreck's shape still reads.
static func charred_material() -> StandardMaterial3D:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.09, 0.08, 0.075))
	ramp.set_color(1, Color(0.38, 0.31, 0.25))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.color_ramp = ramp
	tex.seamless = true
	tex.width = 128
	tex.height = 128
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	mat.roughness = 0.95
	return mat


## How high a flyer at ground point (x, z) is flying, or 0 if none is
## there (P4-12b): shots and hits at an aircraft show up in the air.
func air_lift_at(x: float, z: float) -> float:
	for v: UnitView in _flyers.values():
		if absf(v.position.x - x) < 1.5 and absf(v.position.z - z) < 1.5:
			return v.lift()
	return 0.0


## A falling aircraft or drone hits the ground (Wreck.crashed).
func _crash(at: Vector3, size: float) -> void:
	var ground: float = _ground(at.x, at.z)
	var low := Vector3(at.x, ground + 0.8, at.z)
	effects.play(CombatEffects.Kind.DEATH, low, size)
	effects.play(CombatEffects.Kind.DEBRIS, low, size)
	effects.play(CombatEffects.Kind.SMOKE, low, size * 1.2)
	marks.scorch(Vector3(at.x, ground, at.z), 1.8 * size)
	if size >= 1.0:
		marks.ring(Vector3(at.x, ground, at.z), 3.0)
	sounds.play_at("explosion_large" if size >= 1.0 else "explosion_small", low)


func get_view(entity_id: int) -> UnitView:
	return _views.get(entity_id, null)


## Small fading ring where a move order was given.
## Draws the queued routes of the units in `ids` (the selection), every frame.
func show_routes(ids: Array[int]) -> void:
	routes.ground_height = ground_height
	routes.show_routes(world, ids)


func show_move_marker(point: Vector3) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.4, 1.0, 0.5, 0.9)
	var marker := MeshInstance3D.new()
	marker.mesh = torus
	marker.material_override = mat
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.position = Vector3(point.x, _ground(point.x, point.z) + 0.08, point.z)
	marker.scale = Vector3(1.0, 0.1, 1.0)
	add_child(marker)
	var tween := marker.create_tween()
	tween.set_parallel(true)
	tween.tween_property(marker, "scale", Vector3(0.2, 0.1, 0.2), 0.6)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.6)
	tween.chain().tween_callback(marker.queue_free)


func _create_view(e: SimEntity) -> void:
	var v := UnitView.new()
	v.setup_entity(e, content, TeamColors.for_player(e.player_id))
	add_child(v)
	_views[e.id] = v
	if v.flight != null:
		_flyers[e.id] = v
