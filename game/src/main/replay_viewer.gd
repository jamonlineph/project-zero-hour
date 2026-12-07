class_name ReplayViewer
extends RefCounted
## Watching a saved replay (P4-09). The match is rebuilt from the replay's
## scenario and seed, and every recorded command (the computers' too) goes
## into the world at its tick, so nobody thinks again: what plays is exactly
## what was recorded. You watch as a spectator, with no fog and no orders, at
## up to 8x speed; playback stops at the replay's last tick. The recorded
## state hashes are checked on the way, so a replay from another version of
## the game says when it stops matching.

## Jumping ahead (P4-10): SKIP_TICKS_PER_FRAME ticks are run each frame
## until the target, without playing their sounds and effects.
const SKIP_TICKS_PER_FRAME: int = 150

## Where replays are kept (F9 and the pause menu save there); tests point it
## elsewhere so they never touch a player's replays.
static var dir: String = "user://replays/"
const SPEEDS: Array[float] = [1.0, 2.0, 4.0, 8.0]

var replay: Replay
var runner: SimRunner
## Made with different game data (another version, or mods): it may not match.
var content_differs: bool = false
## The first recorded checkpoint that didn't match, or -1.
var desync_tick: int = -1
## Jumping ahead to this tick, or -1 (skip()).
var skip_until: int = -1
var _paused_before_skip: bool = false


## Replays in `dir`, newest first: [{"path", "map", "seconds", "saved_at"}].
static func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var folder := DirAccess.open(dir)
	if folder == null:
		return out
	for file: String in folder.get_files():
		if not file.ends_with(".json"):
			continue
		var path: String = dir.path_join(file)
		var d: Dictionary = read(path)
		if d.is_empty():
			continue
		var scenario: Dictionary = d.get("scenario_data", {})
		var stamp: int = FileAccess.get_modified_time(path)
		out.append({"path": path, "map": str(scenario.get("map", d.get("scenario", ""))),
			"seconds": int(d.get("end_tick", 0)) / SimWorld.TICK_RATE, "stamp": stamp,
			"saved_at": Time.get_datetime_string_from_unix_time(stamp, true)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["stamp"] > b["stamp"] or (a["stamp"] == b["stamp"] and a["path"] > b["path"]))
	return out


## A replay file's contents, or {} if it isn't a readable replay.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not (parsed as Dictionary).has("commands"):
		return {}
	return parsed


## The scenario a replay was recorded from: embedded (menu-made matches) or
## looked up by id.
static func scenario_of(content: ContentDb, data: Dictionary) -> Dictionary:
	var scenario: Dictionary = data.get("scenario_data", {})
	if scenario.is_empty():
		scenario = content.scenarios.get(str(data.get("scenario", "")), {})
	return scenario


## Sets `sim_runner` (its world built from scenario_of() and the replay's
## seed) to play the replay `data`. Call instead of adding AI players.
func begin(sim_runner: SimRunner, data: Dictionary, content: ContentDb) -> void:
	runner = sim_runner
	replay = Replay.from_dict(data)
	content_differs = content.content_hash != replay.content_hash
	runner.spectator = true
	runner.stop_tick = replay.end_tick
	for d: Dictionary in replay.commands:
		runner.world.queue_command(SimCommand.from_dict(d))
	runner.command_log = replay.commands.duplicate()   # saving it again saves the same
	runner.hash_logged.connect(_check)


func _check(tick: int, hash_value: int) -> void:
	if desync_tick < 0 and replay.checkpoints.has(tick) and replay.checkpoints[tick] != hash_value:
		desync_tick = tick


func finished() -> bool:
	return runner.world.tick >= replay.end_tick


## Jumps `seconds` ahead (no further than the end), a chunk per frame
## (advance_skip). Playback holds still meanwhile, then carries on as before.
func skip(seconds: int) -> void:
	if finished():
		return
	if skip_until < 0:
		_paused_before_skip = runner.paused
	skip_until = mini(maxi(skip_until, runner.world.tick) + seconds * SimWorld.TICK_RATE, replay.end_tick)
	runner.paused = true


func skipping() -> bool:
	return skip_until >= 0


## Runs up to `max_ticks` of a jump; the skipped ticks' events are dropped
## (no minute of explosions at once). True once the jump is done.
func advance_skip(max_ticks: int = SKIP_TICKS_PER_FRAME) -> bool:
	if skip_until < 0:
		return true
	var n: int = 0
	while runner.world.tick < skip_until and n < max_ticks:
		if not runner.try_step():
			break
		n += 1
	runner.pending_events.clear()
	if runner.world.tick >= skip_until or n == 0:
		skip_until = -1
		runner.paused = _paused_before_skip
		return true
	return false


## The next playback speed after the current one (1x, 2x, 4x, 8x, 1x...).
func next_speed() -> float:
	var i: int = SPEEDS.find(runner.speed)
	runner.speed = SPEEDS[(i + 1) % SPEEDS.size()]
	return runner.speed


## "3:05 / 12:40": where playback is, out of the whole replay.
func position_text() -> String:
	return "%s / %s" % [_clock(runner.world.tick), _clock(replay.end_tick)]


static func _clock(ticks: int) -> String:
	var s: int = ticks / SimWorld.TICK_RATE
	return "%d:%02d" % [s / 60, s % 60]
