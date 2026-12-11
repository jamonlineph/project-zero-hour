extends TestCase
# Sound pass 2 (P4-14): engine and rotor loops on the nearest moving vehicles,
# a biome ambience, battle sounds that vary and get muffled with distance,
# and sounds for placing, selling and a refused building spot.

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


func _view(w: SimWorld) -> GameView:
	var gv := GameView.new()
	gv.setup(w, _content())
	gv.reveal_all = true
	(Engine.get_main_loop() as SceneTree).root.add_child(gv)
	return gv


## A unit that moved this tick (its previous position is a meter behind).
func _moving(w: SimWorld, def_id: String, x: int, y: int) -> int:
	var id: int = w.spawn_unit(_content().get_unit(def_id), 1, Fx.from_int(x), Fx.from_int(y))
	w.get_entity(id).prev_x = Fx.from_int(x - 1)
	return id


func _frames(gv: GameView) -> void:
	for i: int in EngineSounds.CHECK_EVERY:
		gv.sync(0.0)


func test_every_new_sound_exists_and_the_loops_loop() -> void:
	for n: String in ["explosion_huge", "building_placed", "building_sold", "ui_open", "ui_error"]:
		assert_true(ResourceLoader.exists(GameSounds.SFX_DIR + n + ".wav"), "missing sound " + n)
	var loops: Array = EngineSounds.LOOPS.values()
	loops.append_array(["ambience_temperate", "ambience_desert", "ambience_winter"])
	for n: Variant in loops:
		var wav: AudioStreamWAV = GameSounds.looped(str(n)) as AudioStreamWAV
		assert_true(wav != null, "missing loop %s" % n)
		if wav != null:
			assert_true(wav.loop_mode != AudioStreamWAV.LOOP_DISABLED, "%s doesn't loop" % n)
			assert_true(wav.loop_end > wav.mix_rate, "%s loops too early" % n)


func test_each_kind_of_vehicle_has_its_engine() -> void:
	var c: ContentDb = _content()
	assert_eq(EngineSounds.loop_for(c.get_unit("us_mbt")), "engine_loop")
	assert_eq(EngineSounds.loop_for(c.get_unit("us_attack_heli")), "rotor_loop")
	assert_eq(EngineSounds.loop_for(c.get_unit("cn_strike_jet")), "jet_loop")
	assert_eq(EngineSounds.loop_for(c.get_unit("us_recon_drone")), "drone_loop")
	assert_eq(EngineSounds.loop_for(c.get_unit("us_rifle_squad")), "", "infantry has no engine")
	assert_eq(EngineSounds.loop_for(null), "")


func test_the_nearest_moving_vehicles_are_heard() -> void:
	var w := _world()
	var gv: GameView = _view(w)
	gv.listen_at = Vector3(100.0, 0.0, 100.0)
	var near: Array[int] = []
	for i: int in 6:
		near.append(_moving(w, "us_mbt", 100 + i * 5, 100))
	var far: int = _moving(w, "us_mbt", 100, 100 + int(EngineSounds.HEAR_M) + 20)
	var parked: int = w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(101), Fx.from_int(103))
	var squad: int = _moving(w, "us_rifle_squad", 100, 102)
	_frames(gv)
	assert_eq(gv.sounds.engines.heard_count(), EngineSounds.POOL)
	for i: int in EngineSounds.POOL:
		assert_true(gv.sounds.engines.is_heard(near[i]), "the %d-th nearest tank is silent" % i)
	assert_false(gv.sounds.engines.is_heard(near[5]), "a farther tank took a nearer one's place")
	assert_false(gv.sounds.engines.is_heard(far))
	assert_false(gv.sounds.engines.is_heard(parked), "a parked tank hums")
	assert_false(gv.sounds.engines.is_heard(squad))
	# Once the nearest stop, the next ones are heard instead.
	for i: int in 3:
		w.get_entity(near[i]).prev_x = w.get_entity(near[i]).x
	_frames(gv)
	assert_false(gv.sounds.engines.is_heard(near[0]))
	assert_true(gv.sounds.engines.is_heard(near[5]))
	gv.free()


func test_hidden_units_make_no_engine_noise() -> void:
	var w := _world()
	var gv: GameView = _view(w)
	gv.reveal_all = false
	gv.listen_at = Vector3(100.0, 0.0, 100.0)
	var enemy: int = w.spawn_unit(_content().get_unit("cn_mbt"), 2, Fx.from_int(100), Fx.from_int(100))
	w.get_entity(enemy).prev_x = Fx.from_int(99)
	_frames(gv)
	assert_false(gv.sounds.engines.is_heard(enemy), "an enemy in the fog gave itself away")
	gv.free()


func test_each_biome_has_its_ambience() -> void:
	var s := GameSounds.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	for biome: String in ["temperate", "desert", "winter"]:
		assert_true(s.start_ambience(biome))
		assert_eq(s.ambience.stream.resource_path, GameSounds.SFX_DIR + "ambience_%s.wav" % biome)
		assert_eq(s.ambience.bus, &"SFX")
	assert_true(s.start_ambience("moon"), "an unknown biome falls back to the temperate loop")
	assert_eq(s.ambience.stream.resource_path, GameSounds.SFX_DIR + "ambience_temperate.wav")
	s.free()


func test_battle_sounds_vary_and_far_ones_are_muffled() -> void:
	var s := GameSounds.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	assert_true(s.play_at("cannon", Vector3.ZERO, 1000))
	var p: AudioStreamPlayer3D = s._players[0]
	assert_true(p.stream is AudioStreamRandomizer, "battle sounds always play the same")
	assert_true((p.stream as AudioStreamRandomizer).random_pitch > 1.0)
	assert_eq(p.attenuation_filter_cutoff_hz, GameSounds.MUFFLE_HZ)
	assert_true(p.attenuation_filter_db < -10.0, "far sounds aren't muffled")
	var sfx: int = AudioServer.get_bus_index("SFX")
	var squeezed: bool = false
	for i: int in AudioServer.get_bus_effect_count(sfx):
		squeezed = squeezed or AudioServer.get_bus_effect(sfx, i) is AudioEffectCompressor
	assert_true(squeezed, "the SFX bus has no compressor")
	s.free()


func test_placing_and_selling_have_sounds() -> void:
	var w := _world()
	var s := GameSounds.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	s.play_alert({"type": "placed", "player": 1, "def_id": "ph_power_plant", "id": 5}, w, 1)
	assert_eq(s.played, 1)
	s.play_alert({"type": "sold", "player": 1, "def_id": "ph_power_plant", "id": 5, "x": 0, "y": 0}, w, 1)
	assert_eq(s.played, 2)
	s.play_alert({"type": "placed", "player": 2, "def_id": "cn_power_plant", "id": 6}, w, 1)
	assert_eq(s.played, 2, "an enemy's building made our sound")
	s.free()


func test_a_refused_spot_buzzes() -> void:
	var pc := PlacementController.new()
	var refused: Array[int] = [0]
	pc.rejected.connect(func() -> void: refused[0] += 1)
	assert_false(pc.confirm(), "nothing to place")
	assert_eq(refused[0], 0, "no placement going on, nothing refused")
	pc.active = true
	pc.valid = false
	assert_false(pc.confirm())
	assert_eq(refused[0], 1)
	pc.free()
