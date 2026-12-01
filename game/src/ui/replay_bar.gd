class_name ReplayBar
extends PanelContainer
## The strip at the top of the screen while watching a replay (P4-09):
## where playback is, pause and speed buttons, and a warning when the
## replay stops matching this version of the game. Reads the runner only.

var viewer: ReplayViewer
var _label: Label
var _pause: Button
var _speed: Button


func setup(replay_viewer: ReplayViewer) -> void:
	viewer = replay_viewer


func _ready() -> void:
	name = "ReplayBar"
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH   # stays centered as it sizes itself
	position.y = 100   # under the Commander and power buttons
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	_label = Label.new()
	_label.custom_minimum_size.x = 300
	_label.add_theme_font_size_override("font_size", 18)
	row.add_child(_label)
	_pause = _button(row, "Pause", toggle_pause)
	_pause.name = "Pause"
	_speed = _button(row, "1x", faster)
	_speed.name = "Speed"
	_button(row, "+1:00", func() -> void: viewer.skip(60)).name = "Skip"   # jump a minute ahead (P4-10)
	_refresh()


func toggle_pause() -> void:
	if viewer.skipping():
		return   # the jump ahead holds playback still until it's done
	viewer.runner.paused = not viewer.runner.paused
	_refresh()


func faster() -> void:
	viewer.next_speed()
	_refresh()


func _process(_delta: float) -> void:
	if viewer != null and viewer.skipping():
		viewer.advance_skip()
	_refresh()


func _refresh() -> void:
	if viewer == null or _label == null:
		return
	var text: String = Loc.t("Replay %s") % viewer.position_text()
	if viewer.skipping():
		text += "  " + Loc.t("(skipping ahead…)")
	elif viewer.finished():
		text = Loc.t("End of replay (%s)") % viewer.position_text()
	elif viewer.desync_tick >= 0:
		text += "  " + Loc.t("(no longer matches: recorded with another version)")
	elif viewer.content_differs:
		text += "  " + Loc.t("(recorded with other game data)")
	_label.text = text
	_pause.text = Loc.t("Resume") if viewer.runner.paused else Loc.t("Pause")
	_speed.text = "%dx" % int(viewer.runner.speed)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(88, 44)   # touch-sized
	b.pressed.connect(action)
	parent.add_child(b)
	return b
