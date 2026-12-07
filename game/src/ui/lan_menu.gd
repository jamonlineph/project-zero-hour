class_name LanMenu
extends Control
## LAN game setup (P3-14a/b): host a game or join one by address. The host
## uses the main menu's map, credits and sides ("You" plays the host's team,
## "Enemy" the other) and starts the match for every machine. On a 1v1 map
## one other player can join; on a 2v2 map (four starts) up to three, on a
## 3v3 map (six starts, P4-24b) up to five, and computer players take the
## seats nobody took. Anyone past that watches. A client whose connection
## dropped mid-match can "Rejoin my last game" to get its seat back from the
## computer that took it over (MatchRejoin; the host must still be playing).

const GAME_SCENE: String = "res://scenes/main.tscn"

var menu: Control   ## the main menu (map, factions, credits)
var session: NetSession
var _status: Label
var _address: LineEdit
var _start: Button
var _rejoin_button: Button
var _joined_address: String = ""
var _wants_to_watch: bool = false   ## joined with Watch (P4-24)
var _rejoin_step: int = 0   ## 1: joining to take the last game's seat back; 2: waiting for the match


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
	title.text = "LAN game"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_button(box, "Host a game on this device", host).name = "Host"
	var join_row := HBoxContainer.new()
	box.add_child(join_row)
	_address = LineEdit.new()
	_address.name = "Address"
	_address.placeholder_text = "Host address, e.g. 192.168.1.20"
	_address.custom_minimum_size = Vector2(380, 50)
	join_row.add_child(_address)
	var join_button := _button(join_row, "Join", func() -> void: join(_address.text.strip_edges()))
	join_button.name = "Join"
	join_button.custom_minimum_size = Vector2(170, 50)
	var watch_button := _button(join_row, "Watch", func() -> void: join(_address.text.strip_edges(), true))   # P4-24
	watch_button.name = "Watch"
	watch_button.custom_minimum_size = Vector2(130, 50)
	_add_rejoin_button(box, "Rejoin my last game (host %s, player %d)")
	_status = Label.new()
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(560, 60)
	_status.text = "Every device must be on the same network."
	box.add_child(_status)
	_start = _button(box, "Start the match", start_match)
	_start.name = "Start"
	_start.disabled = true
	_button(box, "Back", close).name = "Back"


func _process(_delta: float) -> void:
	if session != null and _leads():
		_start.disabled = not session.connected() or session.human_players().size() < 2


## True on the device that picks the match and starts it: the LAN host
## (OnlineMenu: the room's player 1).
func _leads() -> bool:
	return session != null and session.is_host


func _session() -> NetSession:
	if session == null:
		session = NetSession.new()
		session.name = "NetSession"
		# Under the tree root, so it survives the change to the match scene.
		get_tree().root.add_child(session)
		session.peer_joined.connect(_show_players)
		session.peer_left.connect(_show_players)
		session.seat_assigned.connect(func(pid: int) -> void:
			if pid == 0:
				_status.text = Loc.t("Watching. The match starts when the host starts it.")
			elif _wants_to_watch:
				session.watch.watch()
			elif _rejoin_step == 1:
				_rejoin_step = 2
				_status.text = "Getting the match so far..."
				session.rejoin.rejoin("", int(_last_match()[1]))
			elif _rejoin_step == 0:
				_status.text = Loc.t("Joined as player %d (team %d). Waiting for the host to start.") % [pid, 2 - pid % 2])
		session.room_refused.connect(func() -> void:
			_status.text = "That game is over, or someone has the seat."
			_rejoin_step = 0
			_rejoin_button.disabled = false)
		session.rejoin.snapshot_received.connect(_begin_rejoin)
		session.match_received.connect(_begin)
	return session


func host() -> void:
	var err: Error = _session().host()
	if err != OK:
		_status.text = Loc.t("Could not host (port %d busy?).") % NetSession.PORT
		return
	var addresses: PackedStringArray = []
	for a: String in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127."):
			addresses.append(a)
	_status.text = Loc.t("Hosting. Other players join with: %s") % (", ".join(addresses) if not addresses.is_empty() else "this device's address")


func join(address: String, to_watch: bool = false) -> void:
	if address == "":
		_status.text = "Type the host's address first."
		return
	if _session().join(address) != OK:
		_status.text = Loc.t("Could not connect to %s.") % address
		return
	_joined_address = address
	_wants_to_watch = to_watch
	_status.text = Loc.t("Connecting to %s...") % address


## Joins the host of the last game again and asks for the old seat.
func rejoin_last() -> void:
	var last: Array = _last_match()
	if last.is_empty():
		return
	_rejoin_step = 1
	_rejoin_button.disabled = true
	join(str(last[0]))


## Host: who has joined so far.
func _show_players() -> void:
	if session == null or not _leads():
		return
	var humans: Array[int] = session.human_players()
	if humans.size() < 2:
		_status.text = "Everyone else left. Waiting for players to join."
		return
	var seats: int = _seats()
	if humans.size() > seats:
		_status.text = Loc.t("%d players are here, but this map has room for %d. Pick a map with more starts in the main menu.") % [humans.size(), seats]
		return
	_status.text = Loc.t("%d players are here (you are player 1).") % humans.size()
	if seats > humans.size():
		_status.text += " " + Loc.t("Computer players take the other %d seats. Press Start.") % (seats - humans.size())
	else:
		_status.text += " Press Start."


## How many players the main menu's map has room for: 2, 4 or 6.
func _seats() -> int:
	var content: ContentDb = menu.get("content") if menu != null else null
	var map: MapDef = content.get_map(str(menu.get("map_id"))) if content != null else null
	return seats_on(map)


static func seats_on(map: MapDef) -> int:
	if map == null:
		return 2
	return 6 if map.start_positions.size() >= 6 else (4 if map.start_positions.size() >= 4 else 2)


## Host: sends the match to the other players and starts it here too.
func start_match() -> void:
	if session == null or not _leads() or not session.connected():
		return
	var humans: Array[int] = session.human_players()
	if humans.size() > _seats():
		_show_players()
		return
	var content: ContentDb = menu.get("content")
	var credits: int = content.skirmish_credits[int(menu.get("credits_index"))]
	var sc: Dictionary
	if _seats() >= 4:
		sc = MatchConfig.lan_2v2(content, str(menu.get("map_id")), str(menu.get("faction")), str(menu.get("enemy")),
			credits, humans, str(menu.get("command")), str(menu.get("enemy_command")))
	else:
		sc = MatchConfig.lan(content, str(menu.get("map_id")), str(menu.get("faction")), str(menu.get("enemy")), credits,
			str(menu.get("command")), str(menu.get("enemy_command")))
	sc = SkirmishOptions.apply(content, sc)   # the host's Options screen (P4-10); game speed stays single player
	var config: Dictionary = {"scenario": sc, "seed": int(Time.get_unix_time_from_system()) % 1000000,
		"content_hash": content.content_hash}
	session.start_match(config)
	_begin(config)


func _begin(config: Dictionary) -> void:
	# Both machines need the same game data and mods (P3-17), or lockstep
	# would desync at once.
	var content: ContentDb = menu.get("content") if menu != null else null
	if content != null and config.has("content_hash") and int(config["content_hash"]) != content.content_hash:
		_status.text = "The host has different game data or mods. Use the same version and mods on both devices."
		return
	if _rejoinable():
		_remember_match(_match_place(), session.local_player_id)
	MatchConfig.rejoin = config.get("rejoin", {})
	MatchConfig.net = session
	MatchConfig.net_seed = int(config.get("seed", 0))
	MatchConfig.pending = config.get("scenario", {})
	get_tree().change_scene_to_file(GAME_SCENE)


## Starts the match from a snapshot; main.gd catches up with it (MatchRejoin).
func _begin_rejoin(snapshot: Dictionary) -> void:
	_begin({"scenario": snapshot.get("scenario", {}), "seed": snapshot.get("seed", 0),
		"content_hash": snapshot.get("content_hash", 0), "rejoin": snapshot})


# --- The last match, for rejoining (P3-14/15). ---------------------------------

## Where this screen keeps its settings and the last match.
func _save_path() -> String:
	return "user://lan.cfg"


## True if this player could rejoin the match after a dropped connection:
## on a LAN, the clients (when the host leaves, the game is over).
func _rejoinable() -> bool:
	return not session.is_host and session.local_player_id != 0


## How the last match is found again: the host's address (OnlineMenu: the room code).
func _match_place() -> String:
	return _joined_address


## [address or room code, player number] of the last match, or [].
func _last_match() -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(_save_path()) != OK or str(cfg.get_value("last", "where", "")) == "":
		return []
	return [str(cfg.get_value("last", "where")), int(cfg.get_value("last", "player", 0))]


func _remember_match(where: String, player: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(_save_path())   # keep the rest
	cfg.set_value("last", "where", where)
	cfg.set_value("last", "player", player)
	cfg.save(_save_path())


## "Rejoin my last …" (hidden until there is a last match); `label` takes the
## place and the player number.
func _add_rejoin_button(box: Control, label: String) -> void:
	_rejoin_button = _button(box, "", rejoin_last)
	_rejoin_button.name = "Rejoin"
	var last: Array = _last_match()
	_rejoin_button.visible = not last.is_empty()
	if not last.is_empty():
		_rejoin_button.text = Loc.t(label) % last


func close() -> void:
	if session != null:
		session.close()
		session.queue_free()
		session = null
	queue_free()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(560, 50)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
