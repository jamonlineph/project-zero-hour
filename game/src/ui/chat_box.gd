class_name ChatBox
extends VBoxContainer
## In-match chat for LAN and online games (P4-24), on the HUD's left side:
## the last few lines in their senders' colors, fading after SHOW_S seconds,
## and a text field that Enter (or the Chat button, for touch) opens. Enter
## sends, Esc closes. While the field has focus it takes the keys, so typing
## doesn't trigger hotkeys. Lines travel through NetSession's NetChat.

signal sent(text: String)

const SHOW_S: float = 12.0
const LINES: int = 6

var input: LineEdit
var lines: Array[String] = []   ## what is shown, oldest first (tests)
var _list: VBoxContainer


func _init() -> void:
	name = "Chat"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	_list = VBoxContainer.new()
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list)
	var row := HBoxContainer.new()
	add_child(row)
	var button := Button.new()
	button.name = "ChatButton"
	button.text = Loc.t("Chat")
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(72, 40)
	button.pressed.connect(open)
	row.add_child(button)
	input = LineEdit.new()
	input.name = "ChatInput"
	input.max_length = NetChat.MAX
	input.placeholder_text = Loc.t("Say something; Enter sends")
	input.custom_minimum_size = Vector2(340, 40)
	input.visible = false
	input.text_submitted.connect(submit)
	input.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
			close()
			input.accept_event())
	row.add_child(input)


## Connects a chat box on the HUD to a network match.
static func wire(hud: Hud, net: NetSession) -> ChatBox:
	var box := ChatBox.new()
	hud.add_child(box)
	net.chat.received.connect(func(pid: int, text: String) -> void:
		box.add_line(Loc.t("Player %d") % pid, TeamColors.for_player(pid), text))
	box.sent.connect(func(text: String) -> void: net.chat.send(text))
	return box


func open() -> void:
	input.visible = true
	input.grab_focus.call_deferred()


func close() -> void:
	input.clear()
	input.visible = false
	input.release_focus()


func submit(text: String) -> void:
	if text.strip_edges() != "":
		sent.emit(text)
	close()


func add_line(who: String, color: Color, text: String) -> void:
	var line := "%s: %s" % [who, text]
	lines.append(line)
	var label := Label.new()
	label.text = line
	label.add_theme_color_override("font_color", color.lightened(0.35))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 16)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 420
	_list.add_child(label)
	while _list.get_child_count() > LINES:
		var old: Node = _list.get_child(0)
		_list.remove_child(old)
		old.queue_free()
		lines.pop_front()
	if label.is_inside_tree():
		var fade: Tween = label.create_tween()
		fade.tween_interval(SHOW_S)
		fade.tween_property(label, "modulate:a", 0.0, 1.0)


func _process(_delta: float) -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	position = Vector2(12.0, view.y - 330.0 - size.y)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and not input.visible \
			and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER):
		open()
		get_viewport().set_input_as_handled()
