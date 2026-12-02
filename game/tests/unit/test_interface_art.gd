extends TestCase
# Interface and menu art (P4-21): riveted plate skins per faction, the top
# bar's icons, the selection portrait, the loading screen and the battle
# behind the main menu.

var _db: ContentDb


func _content() -> ContentDb:
	if _db == null:
		_db = ContentDb.new()
		assert_true(_db.load_all(), ", ".join(_db.errors))
	return _db


func test_every_skin_has_its_plates() -> void:
	for skin: String in UiTheme.ACCENTS:
		for file: String in ["panel", "button", "button_hover", "button_pressed", "button_disabled"]:
			assert_true(ResourceLoader.exists(UiTheme.UI_DIR + skin + "/" + file + ".png"), "missing %s/%s" % [skin, file])
		var t: Theme = UiTheme.for_faction(skin)
		assert_true(t.get_stylebox("normal", "Button") is StyleBoxTexture, "%s buttons are flat" % skin)
		assert_true(t.get_stylebox("panel", "PanelContainer") is StyleBoxTexture, "%s panels are flat" % skin)
		assert_eq(t.get_color("font_hover_color", "Button"), UiTheme.accent(skin))
	for icon: String in ["credits", "power", "rank", "clock"]:
		assert_true(ResourceLoader.exists(ResourceBar.ICON_DIR + icon + ".png"), "missing icon " + icon)


func test_each_faction_wears_its_own_skin() -> void:
	assert_true(UiTheme.for_faction("us") != UiTheme.for_faction("kp"))
	assert_true(UiTheme.for_faction("us") == UiTheme.for_faction("us"), "skins are built once")
	assert_true(UiTheme.for_faction("martians") == UiTheme.get_theme(), "an unknown faction gets the menus' skin")
	assert_true(UiTheme.accent("kp") != UiTheme.accent("us"))
	var layer := CanvasLayer.new()
	var label := Label.new()
	layer.add_child(label)
	UiTheme.apply_to_layer(layer, "ae")
	assert_true(label.theme == UiTheme.for_faction("ae"))
	UiTheme.apply_to_layer(layer, "eu")
	assert_true(label.theme == UiTheme.for_faction("eu"), "the layer wasn't re-skinned")
	layer.free()


func test_the_top_bar_shows_the_numbers() -> void:
	var bar := ResourceBar.new()
	var p := SimPlayer.new()
	p.credits = 1234
	p.power_produced = 10
	p.power_used = 4
	p.rank = 3
	bar.refresh(p, 125, 0)
	assert_true(bar.credits.text.begins_with("1234"))
	assert_true(bar.power.text.begins_with("4 / 10"))
	assert_true(bar.rank.text.ends_with("3"))
	assert_eq(bar.clock.text, "2:05")
	assert_false(bar.power.has_theme_color_override("font_color"))
	bar.refresh(p, 125, 500)
	assert_true(bar.credits.text.contains("500"), "a fund payment doesn't show")
	p.power_used = 12
	bar.refresh(p, 125, 0)
	assert_true(bar.power.has_theme_color_override("font_color"), "low power isn't red")
	bar.free()


func test_one_type_selected_shows_its_portrait() -> void:
	var w := SimWorld.new(9, 200, 200)
	w.content = _content()
	var a: int = w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(50), Fx.from_int(50))
	var b: int = w.spawn_unit(_content().get_unit("us_mbt"), 1, Fx.from_int(55), Fx.from_int(50))
	var squad: int = w.spawn_unit(_content().get_unit("us_rifle_squad"), 1, Fx.from_int(60), Fx.from_int(50))
	assert_true(SelectionText.portrait(w, [a] as Array[int]) != null)
	assert_true(SelectionText.portrait(w, [a, b] as Array[int]) != null)
	assert_true(SelectionText.portrait(w, [a, squad] as Array[int]) == null, "a mixed group shows one type's picture")
	assert_true(SelectionText.portrait(w, [] as Array[int]) == null)


func test_the_loading_screen_names_the_map_and_sides() -> void:
	var sc: Dictionary = MatchConfig.skirmish(_content(), "riverside", "us", 10000)
	var lines: Array[Array] = LoadingScreen.sides(sc)
	assert_eq(lines.size(), 2)
	assert_true(str(lines[0][0]).contains("America") and str(lines[0][0]).contains("you"))
	assert_true(str(lines[1][0]).contains("computer"))
	var screen := LoadingScreen.new()
	screen.build(_content(), sc)
	assert_true(LoadingScreen.TIPS.has(screen.tip))
	var title: Label = screen.find_child("MapName", true, false)
	assert_true(title != null and title.text != "")
	screen.free()


func test_the_menu_battle_fights_and_stays_quiet() -> void:
	var battle := MenuBattle.new()
	assert_true(battle.build(_content(), 42))
	(Engine.get_main_loop() as SceneTree).root.add_child(battle)
	assert_true(battle.factions[0] != battle.factions[1], "a faction fights itself")
	var start: int = battle.world.entity_ids.size()
	assert_true(start >= 8, "the first wave is too small")
	var fired: bool = false
	for i: int in int(MenuBattle.WAVE_S * 15.0) + 30:
		battle.step(1.0 / 15.0)
		for ev: Dictionary in battle.world.events:
			fired = fired or ev["type"] == "fired"
	assert_true(fired, "the armies never met")
	assert_true(battle.waves >= 2, "no reinforcements came")
	assert_eq(battle.view.sounds.played, 0, "the backdrop made noise over the menu")
	battle.free()
