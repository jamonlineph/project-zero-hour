class_name SimRunner
extends Node
## Steps the SimWorld at a fixed rate as a lockstep scheduler (P1-21).
##
## Every player in `players` must deliver a command batch (possibly empty)
## for a tick before that tick may run. Local players (the human here, and AI
## players later) seal their batch for tick T + input_delay as soon as tick T
## starts, so in single player the game never waits. Remote players' batches
## arrive through receive_batch() (P3-14/15); until then the runner waits.
## A state hash is logged every HASH_INTERVAL ticks for desync checks, and
## every command is recorded so the match can be saved as a replay.

signal ticked(tick: int)
## A local player's batch for a tick is sealed (NetSession sends it, P3-14).
signal batch_sealed(player_id: int, tick: int, cmds: Array[SimCommand])
## A state hash was logged (NetSession compares it with the other side's).
signal hash_logged(tick: int, hash_value: int)

const MAX_STEPS_PER_FRAME: int = 4
const HASH_INTERVAL: int = SimWorld.TICK_RATE

var world: SimWorld
var local_player_id: int = 1
## Every player whose batches the runner waits for. Defaults to the local one.
var players: Array[int] = []
## Players whose batches this machine fills itself (the human, AI players).
var local_players: Array[int] = []
## AI controllers by player id; each must also be in local_players.
var ai_players: Dictionary[int, AiPlayer] = {}
## A seat a computer took over (P3-14b): player id -> the first tick its AI
## seals. Earlier ticks come from the player who left (or are empty).
var ai_from: Dictionary[int, int] = {}
## A seat being handed back from its computer to the player who rejoined
## (P3-15, hand_back): player id -> the first tick that is theirs again.
var human_from: Dictionary[int, int] = {}
## Every takeover and handback so far, in order: ["over" or "back", player,
## tick]. A player who rejoins rebuilds the match from these (MatchRejoin).
var seat_events: Array[Array] = []
var input_delay: int = 1
## The local player's own delay (P3-14/15, DelayTuner): it may change during
## a network match; -1 uses input_delay. Computer seats, which every machine
## runs for itself, always use input_delay so all machines seal them alike.
var local_delay: int = -1
var paused: bool = false
## Game speed, 1 = real time (the replay viewer fast-forwards; at most
## MAX_STEPS_PER_FRAME ticks a frame either way).
var speed: float = 1.0
## Watching a replay (ReplayViewer): the world already holds every recorded
## command, so nobody seals batches, the runner only steps it up to
## `stop_tick`, and submit() drops orders.
var spectator: bool = false
var stop_tick: int = 0
## For saving a replay: what this match was built from.
var scenario_id: String = ""
## The full scenario (menu-made skirmishes aren't files, so replays embed it).
var scenario_data: Dictionary = {}
var seed_value: int = 0
## Every command that went into the world, in order.
var command_log: Array[Dictionary] = []
## tick -> state hash, every HASH_INTERVAL ticks.
var hash_log: Dictionary[int, int] = {}
## Progress into the current tick (0..1), for view interpolation.
var alpha: float = 0.0
## Sim events ("fired", "hit", "died", ...) from every tick stepped since the
## view last drained them. The view and audio consume these.
var pending_events: Array[Dictionary] = []
var _accumulator: float = 0.0
var _seq: int = 0
var _outbox: Array[SimCommand] = []       ## local commands not yet in a batch
var _batches: Dictionary[int, Dictionary] = {}   ## tick -> {player id: Array of SimCommand}
var _started: bool = false


## Call after setting world (and optionally players/local_players).
func start() -> void:
	if players.is_empty():
		players = [local_player_id]
	if local_players.is_empty():
		local_players = [local_player_id]
	# Nobody could have sent commands for the first input_delay ticks.
	for t: int in range(world.tick, world.tick + input_delay):
		for p: int in players:
			_store(p, t, [])
	_started = true


## Adds AI players for every scenario player that has an "ai" preset.
func add_ai_from_scenario(content: ContentDb, scenario: Dictionary) -> void:
	for p: Variant in scenario.get("players", []):
		var pd: Dictionary = p
		var preset: String = str(pd.get("ai", ""))
		if preset == "":
			continue
		var pid: int = int(pd.get("id", 0))
		var ai: AiPlayer = AiPlayer.from_preset(content, preset, pid, str(pd.get("difficulty", "normal")),
			str(pd.get("personality", "balanced")))
		if ai == null:
			continue
		ai_players[pid] = ai
		if not players.has(pid):
			players.append(pid)
		if not local_players.has(pid):
			local_players.append(pid)


## Queues a command from the local player. It joins the next batch, which
## runs input_delay ticks from now.
func submit(cmd: SimCommand) -> void:
	if spectator:
		return
	if not _started:
		start()
	_seq += 1
	cmd.player_id = local_player_id
	cmd.seq = _seq
	_outbox.append(cmd)


## Delivers another player's batch for a tick (network, later).
func receive_batch(player_id: int, tick: int, cmds: Array[SimCommand]) -> void:
	_store(player_id, tick, cmds)


## True if every player's batch for the current tick has arrived.
func can_step() -> bool:
	var batch: Dictionary = _batches.get(world.tick, {})
	for p: int in players:
		if not batch.has(p):
			return false
	return true


## Runs one tick if allowed. Returns false if still waiting for a batch.
func try_step() -> bool:
	if not _started:
		start()
	if spectator:
		if world.tick >= stop_tick:
			return false
	else:
		_seal_local_batches()
		if not can_step():
			return false
		var batch: Dictionary = _batches[world.tick]
		_batches.erase(world.tick)
		for p: int in players:
			for c: SimCommand in batch[p]:
				command_log.append(c.to_dict())
				world.queue_command(c)
	world.step()
	pending_events.append_array(world.events)
	if world.tick % HASH_INTERVAL == 0:
		hash_log[world.tick] = world.state_hash()
		hash_logged.emit(world.tick, hash_log[world.tick])
	ticked.emit(world.tick)
	return true


## Loads a player's recorded commands (SimCommand dicts) as their batches for
## every tick up to `until_tick`, so the runner can fast-forward a saved match
## (SaveLoader, P3-22). Ticks with no command get an empty batch.
func preload_commands(player_id: int, commands: Array, until_tick: int, from_tick: int = 0) -> void:
	var by_tick: Dictionary[int, Array] = {}
	for d: Variant in commands:
		var c: SimCommand = SimCommand.from_dict(d as Dictionary)
		if not by_tick.has(c.tick):
			by_tick[c.tick] = []
		by_tick[c.tick].append(c)
	for t: int in range(maxi(world.tick, from_tick), until_tick + 1):
		if _has_batch(player_id, t):
			continue
		var cmds: Array[SimCommand] = []
		for c: Variant in by_tick.get(t, []):
			cmds.append(c as SimCommand)
		_store(player_id, t, cmds)


## Everything needed to replay this match so far.
func make_replay() -> Replay:
	var r := Replay.new()
	r.scenario_id = scenario_id
	r.scenario_data = scenario_data
	r.seed_value = seed_value
	r.content_hash = world.content.content_hash if world.content != null else 0
	r.commands = command_log.duplicate()
	r.checkpoints = hash_log.duplicate()
	r.end_tick = world.tick
	return r


func _process(delta: float) -> void:
	if paused or world == null:
		return
	var tick_sec: float = 1.0 / float(SimWorld.TICK_RATE)
	_accumulator += delta * speed
	var steps: int = 0
	while _accumulator >= tick_sec and steps < MAX_STEPS_PER_FRAME:
		if not try_step():
			_accumulator = minf(_accumulator, tick_sec)   # waiting for others
			break
		_accumulator -= tick_sec
		steps += 1
	if steps == MAX_STEPS_PER_FRAME:
		# Too slow to keep up: drop the backlog instead of spiraling.
		_accumulator = minf(_accumulator, tick_sec)
	alpha = clampf(_accumulator / tick_sec, 0.0, 1.0)


## Local players' batches close now: each seat's batch for (current tick +
## delay). The local player's own seat uses its own delay (local_delay): when
## it grows, the ticks it skips get empty batches; when it shrinks, the ticks
## are already sealed and commands wait until sealing catches up. Either way
## every tick gets exactly one batch. Computer seats use input_delay, so every
## machine seals them alike.
func _seal_local_batches() -> void:
	for p: int in local_players.duplicate():
		if ai_from.has(p):
			_seal_taken_seat(p)
		elif p == local_player_id:
			_seal_own(p, 0, ai_players.has(p))
		else:
			_seal(p, world.tick + input_delay, true)   # a computer seat from the start


## A seat a computer took over (take_over): every machine seals it alike
## until it is handed back (hand_back). From then on its player seals it on
## their own machine and everyone else waits for their batches.
func _seal_taken_seat(p: int) -> void:
	var back: int = human_from.get(p, -1)
	var t: int = world.tick + input_delay
	if back >= 0 and t >= back:
		# The computer has sealed its last tick: the seat is a player's again.
		ai_players.erase(p)
		ai_from.erase(p)
		human_from.erase(p)
		if p != local_player_id:
			local_players.erase(p)
			return
	elif t >= ai_from[p]:
		_seal(p, t, true)
	if back >= 0 and p == local_player_id:
		_seal_own(p, back, false)


## This machine's own seat, from tick `from` on, with its own delay.
func _seal_own(p: int, from: int, use_ai: bool) -> void:
	var t: int = world.tick + (local_delay if local_delay > 0 else input_delay)
	if t < from:
		return
	for gap: int in range(maxi(world.tick + 1, from), t):
		if not _has_batch(p, gap):
			_store(p, gap, [] as Array[SimCommand])
			batch_sealed.emit(p, gap, [] as Array[SimCommand])
	_seal(p, t, use_ai)


## Seals one batch: the AI's orders, or the outbox for the local player.
func _seal(p: int, t: int, use_ai: bool) -> void:
	if _has_batch(p, t):
		return
	var cmds: Array[SimCommand] = []
	if use_ai and ai_players.has(p):
		var seq: int = 0
		for c: SimCommand in ai_players[p].think(world):
			seq += 1
			c.seq = seq
			cmds.append(c)
	elif p == local_player_id:
		for c: SimCommand in _outbox:
			c.tick = t
			cmds.append(c)
		_outbox.clear()
	_store(p, t, cmds)
	batch_sealed.emit(p, t, cmds)


func _has_batch(player_id: int, tick: int) -> bool:
	return _batches.has(tick) and (_batches[tick] as Dictionary).has(player_id)


## A computer takes over a player who left a LAN game (P3-14b). The player's
## batches up to `from_tick` - 1 still count; ticks from `from_tick` on are
## empty for a gap of input_delay + 1, after which `ai` seals them. Every
## machine calls this with the same tick (the host picks it), so they stay
## in step: none can have run `from_tick` without the departed player.
func take_over(player_id: int, from_tick: int, ai: AiPlayer) -> void:
	var gap: int = input_delay + 1
	for t: int in range(from_tick, from_tick + gap):
		_store(player_id, t, [] as Array[SimCommand])
	for t: int in _batches.keys():
		if t >= from_tick + gap and (_batches[t] as Dictionary).has(player_id):
			(_batches[t] as Dictionary).erase(player_id)   # never sent by them; the AI fills these
	ai_from[player_id] = from_tick + gap
	human_from.erase(player_id)
	seat_events.append(["over", player_id, from_tick])
	if ai != null:
		ai_players[player_id] = ai
	if not local_players.has(player_id):
		local_players.append(player_id)


func _store(player_id: int, tick: int, cmds: Array[SimCommand]) -> void:
	if not _batches.has(tick):
		_batches[tick] = {}
	for c: SimCommand in cmds:
		c.player_id = player_id
		c.tick = tick
	(_batches[tick] as Dictionary)[player_id] = cmds


## A player who left is back (P3-15, MatchRejoin): from `from_tick` on, the
## seat is theirs again. Every machine calls this with the same tick, which
## the relay picks far enough ahead that none has run it yet; batches the
## computer sealed early for that tick or later are dropped. Returns false if
## this machine has already run `from_tick` (it can't follow any more).
func hand_back(player_id: int, from_tick: int) -> bool:
	if not ai_from.has(player_id):
		return false
	human_from[player_id] = from_tick
	seat_events.append(["back", player_id, from_tick])
	for t: int in _batches.keys():
		if t >= from_tick and (_batches[t] as Dictionary).has(player_id):
			(_batches[t] as Dictionary).erase(player_id)
	return world.tick <= from_tick


## True if a computer has this seat at this tick (taken over, not yet handed
## back): nobody sends batches for it then, and any that come are ignored.
func ai_holds(player_id: int, tick: int) -> bool:
	return ai_from.has(player_id) and tick >= ai_from[player_id] - (input_delay + 1) \
			and not (human_from.has(player_id) and tick >= human_from[player_id])


## Batches waiting to run (this tick and later): tick -> {player: [command
## dicts]}, for a player who rejoins (MatchRejoin.snapshot_of).
func pending_batches() -> Dictionary:
	var out: Dictionary = {}
	for t: int in _batches:
		if t < world.tick:
			continue
		var by_player: Dictionary = {}
		for p: int in _batches[t]:
			by_player[p] = (_batches[t][p] as Array).map(func(c: SimCommand) -> Dictionary: return c.to_dict())
		out[t] = by_player
	return out
