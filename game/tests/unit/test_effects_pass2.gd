extends TestCase
# Effects pass 2 (P4-11, P4-12): textured particles, scorch marks and rings,
# shells and missiles in flight with trails, smoke and fire on hurt units,
# burning wrecks, and the hit and death effects.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func _world() -> SimWorld:
	var w := SimWorld.new(9, 200, 200)
	w.content = _content()
	w.damage_matrix = _content().damage_matrix
	w.rules = _content().rules
	return w


## A GameView in the scene tree (its pools are made in _ready).
func _view(w: SimWorld) -> GameView:
	var gv := GameView.new()
	gv.setup(w, _content())
	(Engine.get_main_loop() as SceneTree).root.add_child(gv)
	return gv


## Enough frames for every unit to be looked at once (DamageFx.CHECK_EVERY).
func _frames(gv: GameView) -> void:
	for i: int in DamageFx.CHECK_EVERY:
		gv.sync(0.0)


func test_every_effect_kind_has_its_look() -> void:
	for name: String in ["fx_puff", "fx_flame", "fx_glow", "fx_ring", "fx_scorch"]:
		assert_true(FxLook.texture(name) != null, "missing effect sprite %s" % name)
	for kind: int in FxLook.Kind.values():
		var p: GPUParticles3D = FxLook.burst(kind, false)
		assert_true(p.amount > 0 and p.process_material != null)
		if kind != FxLook.Kind.DEBRIS:
			var draw: StandardMaterial3D = (p.draw_pass_1 as PrimitiveMesh).material
			assert_true(draw.albedo_texture != null, "kind %d is an untextured square" % kind)
		p.free()
	var saver: GPUParticles3D = FxLook.burst(FxLook.Kind.EXPLOSION, true)
	var full: GPUParticles3D = FxLook.burst(FxLook.Kind.EXPLOSION, false)
	assert_true(saver.amount < full.amount, "battery saver didn't cut particles")
	saver.free()
	full.free()


func test_hits_and_deaths_leave_marks() -> void:
	var w := _world()
	var gv: GameView = _view(w)
	gv.reveal_all = true
	var before: int = gv.effects.played
	gv.play_events([{"type": "hit", "x": Fx.from_int(50), "y": Fx.from_int(50), "radius": Fx.from_int(6)}] as Array[Dictionary])
	assert_true(gv.effects.played >= before + 3, "a big blast played too little")
	assert_eq(gv.marks.scorches_made, 1)
	assert_eq(gv.marks.rings_made, 1, "a big blast had no shockwave")
	gv.play_events([{"type": "hit", "x": Fx.from_int(60), "y": Fx.from_int(50), "radius": 0}] as Array[Dictionary])
	assert_eq(gv.marks.scorches_made, 1, "a bullet left a scorch mark")
	gv.play_events([{"type": "died", "id": 99, "def_id": "kp_mbt", "player": 2, "x": Fx.from_int(70),
		"y": Fx.from_int(50), "killer": 0}] as Array[Dictionary])
	assert_eq(gv.marks.scorches_made, 2, "a destroyed tank left no scorch mark")
	for i: int in 60:   # more than the pool: oldest marks are reused
		gv.marks.scorch(Vector3(float(i), 0.0, 0.0), 1.0)
	assert_eq(gv.marks.get_child_count(), GroundMarks.SCORCH_POOL + GroundMarks.RING_POOL)
	gv.free()


func test_shells_and_missiles_are_seen_in_flight() -> void:
	var w := _world()
	var gv: GameView = _view(w)
	gv.reveal_all = true
	for guided: bool in [false, true]:
		var p := SimProjectile.new()
		p.id = w.next_projectile_id()
		p.guided = guided
		p.x = Fx.from_int(20)
		p.y = Fx.from_int(20)
		p.prev_x = p.x
		p.prev_y = p.y
		p.dest_x = Fx.from_int(120)
		p.dest_y = Fx.from_int(20)
		w.projectiles.append(p)
	gv.sync(0.0)
	assert_eq(gv.projectiles.flying_count(), 2)
	assert_eq(gv.projectiles.shown, 2)
	(w.projectiles[0] as SimProjectile).x = Fx.from_int(70)
	(w.projectiles[0] as SimProjectile).prev_x = Fx.from_int(70)
	gv.sync(0.0)
	var shell: Node3D = null
	for c: Node in gv.projectiles.get_children():
		if c is Node3D and not c is GPUParticles3D and (c as Node3D).visible and (c as Node3D).position.x > 60.0:
			shell = c
	assert_true(shell != null and shell.position.y > 8.0, "an artillery shell doesn't arc")
	w.projectiles.clear()
	gv.sync(0.0)
	assert_eq(gv.projectiles.flying_count(), 0, "landed shells are still drawn")
	gv.free()


func test_hurt_units_smoke_then_burn_and_stop_when_repaired() -> void:
	var w := _world()
	var tank: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(50), Fx.from_int(50)))
	var squad: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("us_rifle_squad"), 1, Fx.from_int(60), Fx.from_int(50)))
	var gv: GameView = _view(w)
	_frames(gv)
	assert_false(gv.damage.smoking(tank.id))
	tank.hp = tank.max_hp * 4 / 10
	squad.hp = squad.max_hp / 10
	_frames(gv)
	assert_true(gv.damage.smoking(tank.id), "a tank at 40% doesn't smoke")
	assert_false(gv.damage.burning(tank.id))
	assert_false(gv.damage.smoking(squad.id), "infantry smoke")
	tank.hp = tank.max_hp / 5
	_frames(gv)
	assert_true(gv.damage.burning(tank.id), "a tank at 20% doesn't burn")
	tank.hp = tank.max_hp
	_frames(gv)
	assert_false(gv.damage.smoking(tank.id) or gv.damage.burning(tank.id), "a repaired tank still smokes")
	assert_eq(gv.damage.emitters, 0)
	gv.free()


func test_a_destroyed_tank_burns_on_its_wreck() -> void:
	var w := _world()
	var tank: SimEntity = w.get_entity(w.spawn_unit(_content().get_unit("kp_mbt"), 1, Fx.from_int(50), Fx.from_int(50)))
	var gv: GameView = _view(w)
	gv.sync(0.0)
	var v: UnitView = gv.get_view(tank.id)
	w.apply_damage(tank, 1000000, "high_explosive", 0)
	w.step()
	gv.sync(0.0)
	assert_true(is_instance_valid(v) and v.is_wreck, "no wreck")
	var flames: int = 0
	for c: Node in v.get_children():
		if c is GPUParticles3D and (c as GPUParticles3D).emitting:
			flames += 1
	assert_true(flames >= 2, "the wreck doesn't burn and smoke")
	gv.free()


func test_superweapons_show_their_aim_and_land_big() -> void:
	var w := _world()
	var gv: GameView = _view(w)
	gv.reveal_all = true
	gv.play_events([{"type": "superweapon_fired", "player": 2, "def_id": "kp_heavy_missile_site",
		"x": Fx.from_int(80), "y": Fx.from_int(80)}] as Array[Dictionary])
	assert_eq(gv.marks.targets_shown, 1, "no aim marker for a superweapon")
	gv.play_events([{"type": "hit", "x": Fx.from_int(80), "y": Fx.from_int(80), "radius": Fx.from_int(15)}] as Array[Dictionary])
	assert_eq(gv.marks.columns_made, 1, "a giant blast left no smoke column")
	assert_eq(gv.flashes, 1, "a giant blast didn't flash")
	assert_eq(gv.marks.rings_made, 2)
	gv.play_events([{"type": "hit", "x": Fx.from_int(40), "y": Fx.from_int(40), "radius": Fx.from_int(6)}] as Array[Dictionary])
	assert_eq(gv.flashes, 1, "an ordinary blast flashed the screen")
	gv.free()


func test_each_biome_has_its_own_light() -> void:
	var holder := Node3D.new()
	var sun: DirectionalLight3D = Lighting.build(holder, "winter")
	assert_true(sun.rotation_degrees.x > -45.0, "the winter sun isn't low")
	assert_eq(holder.get_child_count(), 2, "no environment or no sun")
	var desert: Dictionary = Lighting.preset("desert")
	var temperate: Dictionary = Lighting.preset("temperate")
	assert_true(desert["energy"] > temperate["energy"] and desert["pitch"] < temperate["pitch"])
	assert_eq(Lighting.preset("no_such_biome"), temperate)
	holder.free()
