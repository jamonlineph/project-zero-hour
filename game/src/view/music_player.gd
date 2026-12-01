class_name MusicPlayer
extends AudioStreamPlayer
## Music on the Music bus (P2-18; dynamic since P4-16). The main theme loops
## with a short fade-in. In a match, combat raises an intensity level
## (note_combat, from the hits and deaths the player sees); above BATTLE_AT the
## battle theme fades in over the main theme, and after CALM_AFTER_S below
## CALM_AT it fades back out. At the end, play_sting() fades both and plays a
## victory or defeat sting once. Tracks come from tools/gen_music.py and
## tools/gen_music_battle.py. View only.

const TRACK: String = "res://assets/audio/music/main_theme.ogg"
const BATTLE_TRACK: String = "res://assets/audio/music/battle_theme.ogg"
const STINGS: Dictionary = {true: "res://assets/audio/music/victory.ogg", false: "res://assets/audio/music/defeat.ogg"}
const FADE_S: float = 2.5
const LEVEL_DB: float = -6.0   ## sits under the effects
const SILENT_DB: float = -40.0
const BATTLE_AT: float = 6.0      ## intensity that starts the battle music
const CALM_AT: float = 2.0
const CALM_AFTER_S: float = 10.0  ## quiet this long before the calm music comes back
const DECAY_PER_S: float = 0.18   ## intensity lost per second (a share of it)

var intensity: float = 0.0
var in_battle: bool = false
var battle: AudioStreamPlayer     ## the battle theme, faded over this one
var _sting: AudioStreamPlayer
var _quiet_s: float = 0.0
var _ended: bool = false


func _init() -> void:
	name = "Music"
	GameSounds.ensure_buses()
	bus = "Music"
	stream = _looped(TRACK)
	if stream == null:
		push_warning("MusicPlayer: %s is missing (run tools/gen_music.py)" % TRACK)
	battle = AudioStreamPlayer.new()
	battle.bus = "Music"
	battle.stream = _looped(BATTLE_TRACK)
	battle.volume_db = SILENT_DB
	add_child(battle)
	_sting = AudioStreamPlayer.new()
	_sting.bus = "Music"
	add_child(_sting)


func _ready() -> void:
	if stream == null:
		return
	volume_db = SILENT_DB
	play()
	create_tween().tween_property(self, "volume_db", LEVEL_DB, FADE_S)


## Combat the player sees: a hit adds about 1, a destroyed unit more.
func note_combat(amount: float) -> void:
	if not _ended:
		intensity = minf(intensity + amount, 30.0)


func _process(delta: float) -> void:
	step(delta)


## Advances the intensity and switches between calm and battle music.
func step(delta: float) -> void:
	if _ended:
		return
	intensity = maxf(0.0, intensity - intensity * DECAY_PER_S * delta)
	_quiet_s = _quiet_s + delta if intensity < CALM_AT else 0.0
	if not in_battle and intensity >= BATTLE_AT:
		in_battle = true
		_fade(battle, LEVEL_DB)
		_fade(self, LEVEL_DB - 8.0)   # the main theme stays faintly underneath
	elif in_battle and _quiet_s >= CALM_AFTER_S:
		in_battle = false
		_fade(battle, SILENT_DB)
		_fade(self, LEVEL_DB)


## The match is over: the loops fade out and the sting plays once.
func play_sting(won: bool) -> void:
	if _ended:
		return
	_ended = true
	_fade(self, SILENT_DB)
	_fade(battle, SILENT_DB)
	var sting: AudioStream = load(STINGS[won]) if ResourceLoader.exists(STINGS[won]) else null
	if sting != null:
		_sting.stream = sting
		if _sting.is_inside_tree():
			_sting.play()


func _fade(player: AudioStreamPlayer, to_db: float) -> void:
	if player.stream == null:
		return
	if not player.is_inside_tree():
		player.volume_db = to_db
		return
	if not player.playing and to_db > SILENT_DB:
		player.play()
	player.create_tween().tween_property(player, "volume_db", to_db, FADE_S)


## How much fighting `events` hold that the local player can see: a hit 1,
## a blast 1.5, a destroyed unit or building 3.
static func combat_in(events: Array[Dictionary], world: SimWorld, local_player_id: int) -> float:
	var amount: float = 0.0
	for ev: Dictionary in events:
		var kind: String = str(ev["type"])
		if (kind == "hit" or kind == "died") and world.can_see(local_player_id, ev["x"], ev["y"]):
			amount += 3.0 if kind == "died" else (1.5 if int(ev.get("radius", 0)) > 0 else 1.0)
	return amount


static func _looped(path: String) -> AudioStreamOggVorbis:
	var track: AudioStreamOggVorbis = load(path) as AudioStreamOggVorbis if ResourceLoader.exists(path) else null
	if track != null:
		track.loop = true
	return track
