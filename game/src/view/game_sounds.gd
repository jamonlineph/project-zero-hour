class_name GameSounds
extends Node3D
## Sound effects (P1-29): audio buses, a pool of 3D players for battle sounds
## and one 2D player for the interface. Driven by sim events through
## GameView.play_events(); view only.
##
## Buses: Master, Music, SFX, UI, Voice (volumes from GameSettings). Each
## sound plays at most once per MIN_GAP_MS, so 300 rifles firing together
## don't turn into noise or run out of players.
##
## Sound pass 2 (P4-14): battle sounds vary a little in pitch and level each
## time, far-off ones are muffled as well as quieter, and a compressor on the
## SFX bus keeps a big fight from clipping. Engine loops follow the nearest
## moving vehicles (EngineSounds), and each biome has a quiet ambience loop.

const BUSES: Array[String] = ["Music", "SFX", "UI", "Voice"]
const POOL: int = 24
const MIN_GAP_MS: int = 60
## Longer gaps for alerts, so a lost battle doesn't become a siren (P2-18).
const GAPS_MS: Dictionary = {"under_attack": 8000, "strike_incoming": 1500, "power_alert": 500,
	"jam_static": 300, "rank_up": 1000, "upgrade_complete": 500, "unit_ready": 1200}
const ACKS: Array[String] = ["ack", "ack_2", "ack_3"]
const SFX_DIR: String = "res://assets/audio/sfx/"
const AMBIENCE_DB: float = -17.0
const PITCH_VARIETY: float = 1.08     ## AudioStreamRandomizer.random_pitch for battle sounds
const LEVEL_VARIETY_DB: float = 1.5
const MUFFLE_HZ: float = 3200.0       ## far sounds lose what's above this...
const MUFFLE_DB: float = -22.0        ## ...by up to this much
## Weapon sound by projectile, then by damage type.
const BY_PROJECTILE: Dictionary = {"ballistic": "artillery", "guided": "missile"}
const BY_DAMAGE: Dictionary = {
	"small_arms": "rifle", "autocannon": "autocannon", "anti_tank": "cannon",
	"high_explosive": "artillery", "anti_air": "missile", "counter_drone": "laser",
	"thermobaric": "artillery",
}

var voice: VoicePlayer   ## the announcer and unit replies (P4-15)
var engines: EngineSounds   ## engine and rotor loops (P4-14)
var ambience: AudioStreamPlayer   ## the biome's background loop (P4-14)
var _streams: Dictionary[String, AudioStream] = {}
var _varied: Dictionary[String, AudioStream] = {}
var _players: Array[AudioStreamPlayer3D] = []
var _next: int = 0
var _ui: AudioStreamPlayer
var _last_ms: Dictionary[String, int] = {}
var played: int = 0          ## sounds started (for tests)
var muted: bool = false      ## plays nothing (the menu's backdrop battle, P4-21)


## Creates the game's audio buses once (safe to call again).
static func ensure_buses() -> void:
	for bus: String in BUSES:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, "Master")
		if bus == "SFX":   # a big fight shouldn't clip (P4-14)
			var squeeze := AudioEffectCompressor.new()
			squeeze.threshold = -12.0
			squeeze.ratio = 3.0
			AudioServer.add_bus_effect(index, squeeze)


func _init() -> void:
	ensure_buses()   # before any player is put on one
	voice = VoicePlayer.new()
	add_child(voice)
	engines = EngineSounds.new()
	add_child(engines)
	ambience = AudioStreamPlayer.new()
	ambience.name = "Ambience"
	ambience.bus = "SFX"
	ambience.volume_db = AMBIENCE_DB
	add_child(ambience)


func _ready() -> void:
	name = "GameSounds"
	_build()


## Creates the players once (lazily too, so it also works before _ready).
func _build() -> void:
	if not _players.is_empty():
		return
	ensure_buses()
	for i: int in POOL:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 25.0
		p.max_distance = 220.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.attenuation_filter_cutoff_hz = MUFFLE_HZ
		p.attenuation_filter_db = MUFFLE_DB
		add_child(p)
		_players.append(p)
	_ui = AudioStreamPlayer.new()
	_ui.bus = "UI"
	add_child(_ui)


## Plays a named battle sound at a world position. Returns false if it was
## skipped (unknown sound, or the same sound played a moment ago).
func play_at(sound: String, at: Vector3, now_ms: int = -1) -> bool:
	if muted:
		return false
	var stream: AudioStream = _varied_stream(sound)
	if stream == null or not _ready_to_play(sound, now_ms):
		return false
	_build()
	var p: AudioStreamPlayer3D = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.position = at
	if p.is_inside_tree():
		p.play()
	played += 1
	return true


## Starts the biome's ambience loop (wind, birds, blowing sand), quietly.
func start_ambience(biome: String) -> bool:
	var loop: AudioStream = looped("ambience_" + biome)
	if loop == null:
		loop = looped("ambience_temperate")
	ambience.stream = loop
	if loop != null and ambience.is_inside_tree():
		ambience.play()
	return loop != null


## Plays an interface sound (not positioned).
func play_ui(sound: String, now_ms: int = -1) -> bool:
	if muted:
		return false
	var stream: AudioStream = _stream(sound)
	if stream == null or not _ready_to_play(sound, now_ms):
		return false
	_build()
	_ui.stream = stream
	if _ui.is_inside_tree():
		_ui.play()
	played += 1
	return true


## A radio acknowledgement, one of a few variants (view-side randomness).
## A selection reply: a unit's voice line (P4-15), or a radio chirp when
## there's none.
func play_ack() -> bool:
	if voice.reply("select"):
		return true
	return play_ui(ACKS[randi() % ACKS.size()])


## Interface alerts for sim events (P2-18). `local_player_id` is whose
## alerts these are.
func play_alert(ev: Dictionary, world: SimWorld, local_player_id: int) -> void:
	if muted:
		return
	var mine: bool = int(ev.get("player", -1)) == local_player_id
	match ev["type"]:
		"power_used":
			play_ui("power_alert")
		"strike_launched":
			if not mine:
				play_ui("strike_incoming")
				voice.announce("strike_incoming")
		"researched", "upgraded":
			if mine:
				play_ui("upgrade_complete")
				if ev["type"] == "researched":
					voice.announce("research_done")
		"rank_up":
			if mine:
				play_ui("rank_up")
				voice.announce("rank_up")
		"produced":   # a unit of ours is ready (P4-09)
			if mine:
				play_ui("unit_ready")
				var def: UnitDef = world.content.get_unit(str(ev.get("def_id", ""))) if world.content != null else null
				voice.announce("hero_ready" if def != null and def.hero else "unit_ready")
		"placed", "sold":   # P4-14
			if mine:
				play_ui("building_placed" if ev["type"] == "placed" else "building_sold")
		"built":
			var b: BuildingDef = world.content.get_building(str(ev.get("def_id", ""))) if world.content != null else null
			if mine:
				voice.announce("build_complete")
			elif b != null and b.is_superweapon() and world.are_enemies(local_player_id, int(ev.get("player", 0))):
				voice.announce("superweapon_detected")
		"died":
			if mine:
				play_ui("under_attack")
				if world.content != null and world.content.get_building(str(ev.get("def_id", ""))) != null:
					voice.announce("structure_lost")
		"jammed_shot":
			if world.can_see(local_player_id, ev["x"], ev["y"]):
				play_at("jam_static", Vector3(Fx.to_float(ev["x"]), 1.0, Fx.to_float(ev["y"])))


static func weapon_sound(weapon: WeaponDef) -> String:
	if weapon == null:
		return "rifle"
	if BY_PROJECTILE.has(weapon.projectile):
		return BY_PROJECTILE[weapon.projectile]
	return BY_DAMAGE.get(weapon.damage_type, "rifle")


func _ready_to_play(sound: String, now_ms: int) -> bool:
	var now: int = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	if now - _last_ms.get(sound, -100000) < int(GAPS_MS.get(sound, MIN_GAP_MS)):
		return false
	_last_ms[sound] = now
	return true


## A sound loaded to loop seamlessly (the engine and ambience loops), or null.
static func looped(sound: String) -> AudioStream:
	var path: String = SFX_DIR + sound + ".wav"
	var wav: AudioStreamWAV = load(path) as AudioStreamWAV if ResourceLoader.exists(path) else null
	if wav != null and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	return wav


## A battle sound that plays a little higher or lower, louder or softer, each time.
func _varied_stream(sound: String) -> AudioStream:
	if _varied.has(sound):
		return _varied[sound]
	var base: AudioStream = _stream(sound)
	var varied: AudioStream = null
	if base != null:
		var r := AudioStreamRandomizer.new()
		r.add_stream(-1, base)
		r.random_pitch = PITCH_VARIETY
		r.random_volume_offset_db = LEVEL_VARIETY_DB
		varied = r
	_varied[sound] = varied
	return varied


func _stream(sound: String) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	var path: String = SFX_DIR + sound + ".wav"
	var stream: AudioStream = load(path) if ResourceLoader.exists(path) else null
	_streams[sound] = stream
	return stream
