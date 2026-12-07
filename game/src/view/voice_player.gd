class_name VoicePlayer
extends Node
## Spoken lines (P4-15): the announcer and the local player's unit replies,
## on the Voice bus. Lines are res://assets/audio/voice/<id>.ogg
## (tools/gen_voices.py): "announcer_<event>" and "<faction>_<kind>_<n>"
## with kind select, move or attack. A reply never talks over another; the
## announcer waits ANNOUNCE_GAP_MS between lines of the same kind and skips a
## line while another plays, except for the ones that must be heard. Each
## announcement emits `announced` with its text for subtitles. View only.

signal announced(text: String)

const DIR: String = "res://assets/audio/voice/"
const REPLY_GAP_MS: int = 350
## Per announcement, how long before the same line may play again.
const ANNOUNCE_GAP_MS: Dictionary = {"base_attack": 20000, "units_attack": 20000, "unit_ready": 6000,
	"build_complete": 3000, "low_power": 15000, "structure_lost": 10000, "research_done": 3000}
const URGENT: PackedStringArray = ["strike_incoming", "superweapon_detected", "victory", "defeat"]

var faction: String = "us"   ## whose replies (the local player's faction)
var spoken: int = 0          ## lines started (tests)
var _reply: AudioStreamPlayer
var _announcer: AudioStreamPlayer
var _streams: Dictionary[String, AudioStream] = {}
var _last_ms: Dictionary[String, int] = {}


func _init() -> void:
	name = "VoicePlayer"
	_reply = AudioStreamPlayer.new()
	_announcer = AudioStreamPlayer.new()
	for p: AudioStreamPlayer in [_reply, _announcer]:
		p.bus = "Voice"
		add_child(p)


## A unit reply: "select", "move" or "attack". False if none was played.
func reply(kind: String, now_ms: int = -1) -> bool:
	var now: int = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	if (_reply.playing and _reply.is_inside_tree()) or now - int(_last_ms.get("reply", -100000)) < REPLY_GAP_MS:
		return false
	var choices: Array[String] = []
	for n: int in range(1, 5):
		var id: String = "%s_%s_%d" % [faction, kind, n]
		if _stream(id) != null:
			choices.append(id)
	if choices.is_empty():
		return false
	_last_ms["reply"] = now
	_play(_reply, choices[randi() % choices.size()])
	return true


## An announcement (an event id from tools/gen_voices.py ANNOUNCER).
func announce(event: String, now_ms: int = -1) -> bool:
	var id: String = "announcer_" + event
	if _stream(id) == null:
		return false
	var now: int = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	if now - int(_last_ms.get(id, -1000000)) < int(ANNOUNCE_GAP_MS.get(event, 1500)):
		return false
	var urgent: bool = URGENT.has(event)
	if _announcer.playing and _announcer.is_inside_tree() and not urgent:
		return false
	_last_ms[id] = now
	_play(_announcer, id)
	announced.emit(str(VoiceLines.TEXT.get(id, "")))
	return true


func has_line(id: String) -> bool:
	return _stream(id) != null


func _play(player: AudioStreamPlayer, id: String) -> void:
	player.stream = _stream(id)
	if player.is_inside_tree():
		player.play()
	spoken += 1


func _stream(id: String) -> AudioStream:
	if not _streams.has(id):
		var path: String = DIR + id + ".ogg"
		_streams[id] = load(path) if ResourceLoader.exists(path) else null
	return _streams[id]
