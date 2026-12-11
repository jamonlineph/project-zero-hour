extends TestCase
# Spoken lines (P4-15): every announcement and every faction's replies have
# a line and a subtitle; replies don't talk over each other; the announcer
# waits between repeats but always gets urgent lines out; sim events and
# orders pick the right lines.

const EVENTS: Array[String] = ["base_attack", "units_attack", "unit_ready", "build_complete", "low_power",
	"superweapon_detected", "strike_incoming", "rank_up", "research_done", "structure_lost", "hero_ready",
	"victory", "defeat"]


func test_every_line_exists_with_its_subtitle() -> void:
	var v := VoicePlayer.new()
	for event: String in EVENTS:
		assert_true(v.has_line("announcer_" + event), "no announcer line for " + event)
		assert_true(str(VoiceLines.TEXT.get("announcer_" + event, "")) != "", "no subtitle for " + event)
	for faction: String in MatchConfig.FACTIONS:
		for kind: String in ["select", "move", "attack"]:
			assert_true(v.has_line("%s_%s_1" % [faction, kind]), "%s has no %s reply" % [faction, kind])
	v.free()


func test_replies_take_turns() -> void:
	var v := VoicePlayer.new()
	v.faction = "cn"
	assert_true(v.reply("select", 1000))
	assert_false(v.reply("move", 1000 + VoicePlayer.REPLY_GAP_MS - 1), "two replies at once")
	assert_true(v.reply("move", 1000 + VoicePlayer.REPLY_GAP_MS))
	v.faction = "nobody"
	assert_false(v.reply("attack", 5000), "a faction without lines spoke")
	v.free()


func test_the_announcer_waits_between_repeats_and_shows_subtitles() -> void:
	var v := VoicePlayer.new()
	var heard: Array[String] = []
	v.announced.connect(func(text: String) -> void: heard.append(text))
	assert_true(v.announce("base_attack", 1000))
	assert_false(v.announce("base_attack", 5000), "the base alarm repeated after 4 s")
	assert_true(v.announce("base_attack", 1000 + int(VoicePlayer.ANNOUNCE_GAP_MS["base_attack"])))
	assert_true(v.announce("strike_incoming", 1001))
	assert_eq(heard.size(), 3)
	assert_eq(heard[0], str(VoiceLines.TEXT["announcer_base_attack"]))
	assert_false(v.announce("no_such_event", 9000))
	v.free()


func test_events_pick_the_right_announcement() -> void:
	var db := ContentDb.new()
	assert_true(db.load_all())
	var w := SimWorld.new(1, 64, 64)
	w.content = db
	var s := GameSounds.new()
	var heard: Array[String] = []
	s.voice.announced.connect(func(text: String) -> void: heard.append(text))
	s.play_alert({"type": "rank_up", "player": 2, "rank": 2}, w, 1)
	assert_true(heard.is_empty(), "another player's promotion was announced")
	s.play_alert({"type": "rank_up", "player": 1, "rank": 2}, w, 1)
	s.play_alert({"type": "built", "id": 5, "def_id": "cn_heavy_missile_site", "player": 2}, w, 1)
	s.play_alert({"type": "produced", "id": 6, "def_id": "us_hero", "player": 1, "building": 3}, w, 1)
	assert_eq(heard, [str(VoiceLines.TEXT["announcer_rank_up"]), str(VoiceLines.TEXT["announcer_superweapon_detected"]),
		str(VoiceLines.TEXT["announcer_hero_ready"])] as Array[String])
	s.free()


func test_orders_choose_attack_or_move_replies() -> void:
	assert_eq(VoiceCues.reply_kind(SimCommand.Type.ATTACK), "attack")
	assert_eq(VoiceCues.reply_kind(SimCommand.Type.ATTACK_MOVE), "attack")
	assert_eq(VoiceCues.reply_kind(SimCommand.Type.MOVE), "move")
	assert_eq(VoiceCues.reply_kind(SimCommand.Type.GUARD), "move")


func test_subtitles_are_a_saved_setting() -> void:
	var s := GameSettings.new()
	assert_true(s.subtitles, "subtitles should start on")
	s.subtitles = false
	var path: String = "user://test_voice_settings.cfg"
	assert_eq(s.save_to(path), OK)
	var loaded := GameSettings.new()
	loaded.load_from(path)
	assert_false(loaded.subtitles)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
