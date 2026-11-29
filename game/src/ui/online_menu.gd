class_name OnlineMenu
extends LanMenu
## Online game setup (P3-15): play over the internet through a relay server
## (docs/relay-server.md). Type the relay's address (remembered), then
## "Create a room" to get a code for your friends, or type a friend's code
## and "Join". The room's creator is player 1: their main menu choices (map,
## credits, sides) set the match, and they press Start. On a 2v2 map up to
## four join, and computer players take any empty seats. If the connection
## drops mid-match, "Rejoin my last match" gets the seat back from the
## computer that took it over (MatchRejoin).

const SAVE_PATH: String = "user://online.cfg"

var _relay: LineEdit
var _code: LineEdit
var _pending: String = ""   ## "create", "join" or "rejoin": what to do once the relay answers
var _rejoin_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.08, 0.07, 1.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var title := Label.new()
	title.text = "Online game"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_relay = LineEdit.new()
	_relay.name = "Relay"
	_relay.placeholder_text = "Relay server address"
	_relay.custom_minimum_size = Vector2(560, 50)
	_relay.text = _saved_relay()
	box.add_child(_relay)
	_button(box, "Create a room", create_room).name = "Create"
	var join_row := HBoxContainer.new()
	box.add_child(join_row)
	_code = LineEdit.new()
	_code.name = "Code"
	_code.placeholder_text = "Room code, e.g. KQXB"
	_code.custom_minimum_size = Vector2(380, 50)
	join_row.add_child(_code)
	var join_button := _button(join_row, "Join", func() -> void: join_room(_code.text))
	join_button.name = "Join"
	join_button.custom_minimum_size = Vector2(170, 50)
	_rejoin_button = _button(box, "", rejoin_last)
	_rejoin_button.name = "Rejoin"
	var last: Array = _last_match()
	_rejoin_button.visible = not last.is_empty()
	if not last.is_empty():
		_rejoin_button.text = Loc.t("Rejoin my last match (room %s, player %d)") % last
	_status = Label.new()
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(560, 60)
	_status.text = "Everyone connects to the same relay server; ask whoever runs it for its address."
	box.add_child(_status)
	_start = _button(box, "Start the match", start_match)
	_start.name = "Start"
	_start.disabled = true
	_button(box, "Back", close).name = "Back"


func create_room() -> void:
	_connect_then("create")


func join_room(code: String) -> void:
	if code.strip_edges() == "":
		_status.text = "Type the room code first."
		return
	_connect_then("join")


## Gets this player's seat back in the match they dropped out of.
func rejoin_last() -> void:
	if _last_match().is_empty():
		return
	_connect_then("rejoin")


func _leads() -> bool:
	return session != null and session.via_relay and session.local_player_id == 1


func _session() -> NetSession:
	if session == null:
		session = NetSession.new()
		session.name = "NetSession"
		get_tree().root.add_child(session)   # survives the change to the match scene
		session.peer_joined.connect(_on_relay_connected)
		session.room_created.connect(func(code: String) -> void:
			_code.text = code
			_status.text = Loc.t("Room %s. Your friends join with this code.") % code)
		session.room_players.connect(func(_players: Array) -> void:
			if _leads():
				_show_players()
			else:
				_status.text = Loc.t("Joined room %s as player %d (team %d). Waiting for player 1 to start.") \
					% [session.room_code, session.local_player_id, 2 - session.local_player_id % 2])
		session.room_refused.connect(func() -> void:
			_status.text = Loc.t("That match is over, or someone has the seat.") if _rejoin_button.disabled \
				else Loc.t("No room with that code, or it's full or already playing.")
			_rejoin_button.disabled = false)   # free to try again
		session.rejoin.snapshot_received.connect(_begin_rejoin)
		session.peer_left.connect(func() -> void:
			if not session.connected():
				_status.text = "Lost the connection to the relay.")
		session.match_received.connect(_begin)
	return session


## Connects to the relay (if not yet) and then creates or joins a room.
func _connect_then(action: String) -> void:
	var address: String = _relay.text.strip_edges()
	if address == "":
		_status.text = "Type the relay server's address first."
		return
	_save_relay(address)
	_pending = action
	if session != null and session.connected():
		_on_relay_connected()
		return
	if _session().join_relay(address) != OK:
		_status.text = Loc.t("Could not connect to %s.") % address
		return
	_status.text = Loc.t("Connecting to %s...") % address


func _on_relay_connected() -> void:
	match _pending:
		"create":
			session.create_room()
		"join":
			session.join_room(_code.text.strip_edges())
		"rejoin":
			var last: Array = _last_match()
			_rejoin_button.disabled = true
			_status.text = "Getting the match so far..."
			session.rejoin.rejoin(last[0], last[1])
	_pending = ""


## Remembers the room and seat, so a dropped player can come back.
func _begin(config: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("online", "last_room", session.room_code)
	cfg.set_value("online", "last_player", session.local_player_id)
	cfg.save(SAVE_PATH)
	MatchConfig.rejoin = config.get("rejoin", {})
	super._begin(config)


## Builds the match from a snapshot and catches up (MatchRejoin, in main.gd).
func _begin_rejoin(snapshot: Dictionary) -> void:
	_begin({"scenario": snapshot.get("scenario", {}), "seed": snapshot.get("seed", 0),
		"content_hash": snapshot.get("content_hash", 0), "rejoin": snapshot})


## [room code, player number] of the last online match, or [].
func _last_match() -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK or str(cfg.get_value("online", "last_room", "")) == "":
		return []
	return [str(cfg.get_value("online", "last_room")), int(cfg.get_value("online", "last_player", 0))]


func _saved_relay() -> String:
	var cfg := ConfigFile.new()
	return str(cfg.get_value("online", "relay", "")) if cfg.load(SAVE_PATH) == OK else ""


func _save_relay(address: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)   # keep the last match
	cfg.set_value("online", "relay", address)
	cfg.save(SAVE_PATH)
