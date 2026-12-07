class_name MissionUi
extends Control
## A mission's screens (P4-04b): the briefing before it starts (the match
## waits, paused, until "Begin"), the objectives panel during it, notices for
## messages and objectives, and recording a win in its operation.

var runner: SimRunner
var scenario: Dictionary = {}
var _panel: Label
var _briefing: Control
var _since_refresh: float = 0.0


func setup(sim_runner: SimRunner, sc: Dictionary, briefing: bool = true) -> void:
	name = "MissionUi"
	runner = sim_runner
	scenario = sc
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = Label.new()
	_panel.name = "Objectives"
	_panel.position = Vector2(12, 170)
	_panel.add_theme_font_size_override("font_size", 16)
	_panel.add_theme_color_override("font_color", UiTheme.TEXT)
	_panel.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_panel.add_theme_constant_override("outline_size", 4)
	add_child(_panel)
	if briefing:
		_show_briefing()
	refresh()


func _show_briefing() -> void:
	var m: Dictionary = scenario.get("mission", {})
	if str(m.get("briefing", "")) == "":
		return
	runner.paused = true
	_briefing = Control.new()
	_briefing.name = "Briefing"
	_briefing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_briefing)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.06, 0.05, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(760, 0)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	var title := Label.new()
	title.text = Loc.t(str(m.get("title", scenario.get("name", ""))))
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	box.add_child(title)
	var text := Label.new()
	text.text = Loc.t(str(m["briefing"]))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 19)
	box.add_child(text)
	var goals := Label.new()
	goals.text = _objective_lines(true)
	goals.add_theme_font_size_override("font_size", 18)
	goals.add_theme_color_override("font_color", UiTheme.ACCENT)
	box.add_child(goals)
	var begin := Button.new()
	begin.name = "Begin"
	begin.text = "Begin"
	begin.custom_minimum_size = Vector2(240, 52)
	begin.add_theme_font_size_override("font_size", 22)
	begin.pressed.connect(begin_mission)
	box.add_child(begin)


func begin_mission() -> void:
	if _briefing != null:
		_briefing.queue_free()
		_briefing = null
	runner.paused = false


## Shows the mission's events as notices and keeps the panel current.
func observe(events: Array[Dictionary], hud: Hud) -> void:
	var changed: bool = false
	for ev: Dictionary in events:
		match ev["type"]:
			"mission_message":
				hud.show_notice(Loc.t(str(ev["text"])), 8.0)
			"objective_added":
				hud.show_notice(Loc.t("New objective: %s") % Loc.t(str(ev["text"])), 6.0)
				changed = true
			"objective_done":
				hud.show_notice(Loc.t("Objective complete: %s") % Loc.t(str(ev["text"])), 6.0)
				changed = true
			"objective_failed":
				hud.show_notice(Loc.t("Objective failed: %s") % Loc.t(str(ev["text"])), 6.0)
				changed = true
	if changed:
		refresh()


## Objectives start on the sim's own clock, so the panel also refreshes on
## its own, twice a second.
func _process(delta: float) -> void:
	_since_refresh += delta
	if _since_refresh >= 0.5:
		_since_refresh = 0.0
		refresh()


func refresh() -> void:
	_panel.text = Loc.t("Objectives") + "\n" + _objective_lines(false)


## One line per objective that has started (all of them for the briefing).
func _objective_lines(briefing: bool) -> String:
	var m: SimMission = runner.world.mission if runner != null and runner.world != null else null
	if m == null:
		return ""
	var lines: PackedStringArray = []
	for o: SimMission.Objective in m.objectives:
		if not briefing and o.start_tick < 0 and o.status == SimMission.PENDING:
			continue
		if briefing and o.after != "":
			continue
		var mark: String = "[x]" if o.status == SimMission.DONE else ("[!]" if o.status == SimMission.FAILED else "[ ]")
		lines.append("%s %s%s" % [mark, Loc.t(o.text), Loc.t(" (optional)") if o.optional else ""])
	return "\n".join(lines)


## Called when the match ends.
func finished(won: bool) -> void:
	if won and scenario.has("operation"):
		Operations.record_win(str(scenario["operation"]), int(scenario.get("operation_step", 0)))
