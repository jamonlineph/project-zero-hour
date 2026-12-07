class_name MatchRejoin
extends SaveLoader
## Rejoining a running online match (P3-15). A player whose connection
## dropped gets their seat back:
##
## 1. While they were gone, a computer played their seat on every machine
##    (SimRunner.take_over).
## 2. They reconnect and ask the relay for the seat (NetRejoin). Another
##    player in the room sends them a snapshot of the match (snapshot_of):
##    the scenario and seed, every command run so far, the batches still
##    waiting, and every takeover and handback with its tick.
## 3. Their machine builds the match afresh and fast-forwards it like a
##    loaded save (this class): the people's commands are fed back at their
##    ticks, and the computers, including the one in their own seat, think
##    again from the same ticks, so they give the same orders. Takeovers and
##    handbacks are replayed just before their ticks.
## 4. Caught up, it tells the relay, which picks a tick far enough ahead for
##    every machine and tells everyone; from that tick the seat is the
##    player's again (SimRunner.hand_back).

const FOREVER: int = 1 << 30   ## ticks: the end of a span that hasn't ended

var session: NetSession   ## told when the match has caught up
var _events: Array[Array] = []   ## seat events still to replay: [kind, player, tick]
var _spans: Dictionary[int, Array] = {}   ## player -> [Vector2i(from, to)]: ticks a person played the seat
var _commands: Dictionary[int, Array] = {}   ## player -> their command dicts from the snapshot
var _pending: Dictionary = {}
var _stuck: bool = false   ## the last advance ran out of batches


## What a returning player needs, from this machine's runner.
static func snapshot_of(runner: SimRunner) -> Dictionary:
	return {
		"scenario": runner.scenario_data, "seed": runner.seed_value,
		"content_hash": runner.world.content.content_hash if runner.world.content != null else 0,
		"tick": runner.world.tick, "commands": runner.command_log.duplicate(),
		"pending": runner.pending_batches(), "events": runner.seat_events.duplicate(true),
	}


## Prepares `sim_runner` (built from the snapshot's scenario and seed,
## started, computer seats added) to catch up with the match in `snapshot`.
func begin(sim_runner: SimRunner, snapshot: Dictionary) -> void:
	runner = sim_runner
	target_tick = int(snapshot.get("tick", 0))
	runner.local_players.erase(runner.local_player_id)   # a computer has it until handed back
	for ev: Variant in snapshot.get("events", []):
		_events.append(ev as Array)
	for c: Variant in snapshot.get("commands", []):
		var pid: int = int((c as Dictionary).get("player_id", 0))
		if not _commands.has(pid):
			_commands[pid] = []
		_commands[pid].append(c)
	_pending = snapshot.get("pending", {})
	for pid: int in runner.players:
		_spans[pid] = _human_spans(pid)
		if not _spans[pid].is_empty() and (_spans[pid][0] as Vector2i).x == 0:
			_load_span(pid, _spans[pid][0])


## Runs as far as the batches allow, replaying seat events on time.
func advance(max_ticks: int) -> bool:
	var n: int = 0
	_stuck = false
	while n < max_ticks:
		_replay_events()
		if not runner.try_step():
			_stuck = true
			break
		n += 1
	return done()


## Caught up: past the snapshot's tick, and waiting for the others.
func done() -> bool:
	return runner.world.tick >= target_tick and _stuck and _events.is_empty()


func matches() -> bool:
	return true


func label_text() -> String:
	if session != null and session.watching:
		return Loc.t("Catching up with the match… %d%%") % int(progress() * 100.0)
	return Loc.t("Rejoining the match… %d%%") % int(progress() * 100.0)


## Caught up: a returning player asks for the seat back; a watcher (P4-24b)
## just carries on watching.
func finish() -> void:
	if session != null and session.rejoin != null and not session.watching:
		session.rejoin.ready_to_play()


## Takeovers and handbacks take effect just before their ticks, as they did
## on the other machines (a takeover's computer must be the same, fresh one
## that first thinks at the same tick). After a handback, that player's
## commands from then on are loaded (a takeover drops any loaded earlier).
func _replay_events() -> void:
	while not _events.is_empty():
		var ev: Array = _events[0]
		var pid: int = int(ev[1])
		var tick: int = int(ev[2])
		if runner.world.tick < tick - runner.input_delay - 2:
			return
		_events.pop_front()
		if ev[0] == "over":
			var faction: String = runner.world.get_player(pid).faction
			runner.take_over(pid, tick, AiPlayer.from_preset(runner.world.content, faction + "_default", pid))
		else:
			runner.hand_back(pid, tick)
			for span: Vector2i in _spans.get(pid, []):
				if span.x == tick:
					_load_span(pid, span)


## A person's batches for seat `pid` over `span`: run commands from the
## snapshot up to its tick, then the batches that were still waiting.
func _load_span(pid: int, span: Vector2i) -> void:
	if span.x < target_tick:
		var mine: Array = (_commands.get(pid, []) as Array).filter(func(c: Dictionary) -> bool:
			return int(c["tick"]) >= span.x and int(c["tick"]) < span.y)
		runner.preload_commands(pid, mine, mini(span.y, target_tick) - 1, span.x)
	for t: Variant in _pending:
		if int(t) >= span.x and int(t) < span.y and (_pending[t] as Dictionary).has(pid):
			var cmds: Array[SimCommand] = []
			for d: Variant in _pending[t][pid]:
				cmds.append(SimCommand.from_dict(d as Dictionary))
			runner.receive_batch(pid, int(t), cmds)


## The tick ranges [from, to) in which a person played seat `pid`.
func _human_spans(pid: int) -> Array[Vector2i]:
	var spans: Array[Vector2i] = []
	var from: int = 0
	for ev: Array in _events:
		if int(ev[1]) != pid:
			continue
		if ev[0] == "over" and from >= 0:
			spans.append(Vector2i(from, int(ev[2])))
			from = -1
		elif ev[0] == "back":
			from = int(ev[2])
	if from >= 0:
		spans.append(Vector2i(from, FOREVER))
	return spans
