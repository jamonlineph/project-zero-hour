class_name AiPlayer
extends RefCounted
## Skirmish AI (v0 P1-31, v1 P2-11). See docs/design/ai-opponent.md.
##
## Acts only through SimCommands, like a human, and decides only from the sim
## state, its preset and its own SimRng, so every machine running it makes
## the same decisions (it obeys the sim's determinism rules: ints only).
## Every think_interval ticks it:
## 1. keeps a builder alive and follows its build order (one building at a
##    time, placed with a clearance ring so lanes stay open);
## 2. keeps up to max_gatherers trucks working;
## 3. keeps every factory busy with the unit mix it lacks most;
## 4. defends buildings against visible enemies, and attacks in waves;
## 5. (v1, normal) shifts production toward counters of what it sees,
##    spends commander points and uses powers, and researches upgrades
##    (AiStrategy). Easy thinks half as often and attacks later and bigger.
## Known v0 shortcuts: it knows where enemy buildings are (start positions are
## public in skirmish), and it never retreats.

var player_id: int = 0
var preset_id: String = ""
var build_order: PackedStringArray = []
var unit_mix: Dictionary[String, int] = {}
var max_gatherers: int = 4
## Unarmed spotters (recon drones) kept at once. Without a cap the AI kept
## replacing lost drones and spent a third of its credits on them (P2-12).
var max_spotters: int = 2
## Units that only heal (a healing aura and no weapons: the EU's medics)
## wait until the army has this many armed units. Built from the start they
## were a quarter of the EU computer's first units, and it lost most early
## fights (P4-01, 2026-12-08).
var support_after: int = 6
var gatherer_unit: String = ""
var attack_wave_size: int = 6
var first_attack_tick: int = 2700
var think_interval: int = 15
var defend_radius: int = 45 * Fx.ONE
var difficulty: String = "normal"   ## "easy", "normal", "hard" (P3-13a) or "brutal" (P4-09)
var counters: Dictionary[String, PackedStringArray] = {}
var power_priority: PackedStringArray = []
var research: PackedStringArray = []
var superweapon: String = ""   ## building built after the build order once the rank allows (P3-03)
var mine_def: String = ""      ## minefield laid ahead of the base once the build order is done (P3-10b)
var mine_count: int = 0
var personality: String = "balanced"   ## AiPersonality (P3-13b); "random" is picked at the first think

var _attacking: bool = false
## Own random numbers, seeded from the sim's state at the first think, so each
## match seed plays out differently without touching the sim's rng (P2-11c).
var _rng: SimRng = null
var _wave_size: int = 0          ## this match's wave size (attack_wave_size +-1)
var _first_attack: int = 0       ## this match's first attack tick (+-15 s)
## An army that hasn't grown for this long attacks anyway, so a broke AI
## doesn't wait forever for a full wave (P2-12: a Twin Ridge duel stalled).
const STALL_TICKS: int = 90 * SimWorld.TICK_RATE
var _army_size: int = 0
var _grew_at: int = 0
var _target_id: int = 0
var call_tick: int = 0   ## the newest ally call answered (AiArmy.answer_call)
var _rally_set: Dictionary[int, bool] = {}


static func from_preset(content: ContentDb, id: String, player: int, level: String = "normal",
		style: String = "balanced") -> AiPlayer:
	var p: Dictionary = content.ai_presets.get(id, {})
	if p.is_empty():
		push_error("AiPlayer: unknown preset '%s'" % id)
		return null
	var ai := AiPlayer.new()
	ai.player_id = player
	ai.preset_id = id
	for b: Variant in p.get("build_order", []):
		ai.build_order.append(str(b))
	var mix: Dictionary = p.get("unit_mix", {})
	for u: Variant in mix:
		ai.unit_mix[str(u)] = int(mix[u])
	ai.max_gatherers = int(p.get("max_gatherers", 4))
	ai.max_spotters = int(p.get("max_spotters", 2))
	ai.support_after = int(p.get("support_after", 6))
	ai.gatherer_unit = str(p.get("gatherer_unit", ""))
	ai.attack_wave_size = int(p.get("attack_wave_size", 6))
	ai.first_attack_tick = int(p.get("first_attack_after_s", 180)) * SimWorld.TICK_RATE
	ai.think_interval = maxi(1, int(p.get("think_interval_ticks", 15)))
	ai.defend_radius = Fx.from_int(int(p.get("defend_radius_m", 45)))
	var ctr: Dictionary = p.get("counters", {})
	for cls: Variant in ctr:
		ai.counters[str(cls)] = PackedStringArray(ctr[cls])
	for pw: Variant in p.get("power_priority", []):
		ai.power_priority.append(str(pw))
	for r: Variant in p.get("research", []):
		ai.research.append(str(r))
	ai.superweapon = str(p.get("superweapon", ""))
	var mines: Dictionary = p.get("mines", {})
	ai.mine_def = str(mines.get("def", ""))
	ai.mine_count = int(mines.get("count", 0))
	AiPersonality.apply_difficulty(ai, level)
	if style == "random":
		ai.personality = style
	elif style != "balanced":
		AiPersonality.apply(ai, content, str(p.get("faction", "")), style)
	return ai


## Commands for this tick (usually none: the AI thinks every think_interval).
func think(world: SimWorld) -> Array[SimCommand]:
	var cmds: Array[SimCommand] = []
	if world.game_over or world.content == null or world.get_player(player_id).defeated:
		return cmds
	if world.tick % think_interval != 0:   # every AI on the same tick: no one reacts first (P2-11c)
		return cmds
	if _rng == null:
		_seed(world)
	var mine := _Mine.new(world, player_id)
	_keep_builders(world, mine, cmds)
	var hero_hold: int = AiProduction.hero_pending(world, self, mine.buildings)   # save for the hero first (P4-10)
	var reserve: int = _build(world, mine, cmds, hero_hold)
	_gatherers(world, mine, cmds, reserve)
	AiProduction.produce(world, self, mine.army, mine.buildings, cmds, reserve)
	_military(world, mine, cmds)
	AiStrategy.research(world, self, mine.buildings, reserve + hero_hold, cmds)
	if difficulty != "easy" or (world.tick / think_interval) % 2 == 0:
		AiStrategy.powers(world, self, mine.hq, mine.army, cmds)
	return cmds


## Picks this match's variations. Without them every seed plays the same
## game, so AI-vs-AI results said nothing about balance (P2-11c).
func _seed(world: SimWorld) -> void:
	_rng = SimRng.new(world.rng.state ^ (player_id * 0x9E3779B1))
	if personality == "random":
		var pick: String = AiPersonality.NAMES[_rng.range_int(AiPersonality.NAMES.size())]
		AiPersonality.apply(self, world.content, world.get_player(player_id).faction, pick)
	_wave_size = maxi(2, attack_wave_size - 1 + _rng.range_int(3))
	_first_attack = maxi(0, first_attack_tick - 15 * SimWorld.TICK_RATE + _rng.range_int(30 * SimWorld.TICK_RATE + 1))


## Everything the AI owns, sorted by kind. Built once per think.
class _Mine:
	var buildings: Array[SimEntity] = []
	var builders: Array[SimEntity] = []
	var gatherers: Array[SimEntity] = []
	var army: Array[SimEntity] = []
	var hq: SimEntity = null
	var garrisoned: int = 0   ## our units inside buildings (P3-05)

	func _init(world: SimWorld, pid: int) -> void:
		for id: int in world.entity_ids:
			var e: SimEntity = world.entities[id]
			if e.player_id != pid or e.dead:
				continue
			if e.inside_id != 0:
				var holder: SimEntity = world.get_entity(e.inside_id)
				if holder != null and holder.building != null:
					garrisoned += 1   # riding in a transport doesn't count (P3-13c)
				continue
			if e.building != null and e.garrison != null and e.garrison.neutral:
				continue   # a town house we hold isn't part of our base
			if e.building != null:
				buildings.append(e)
				if hq == null and e.def_id.ends_with("_command_hq"):
					hq = e
			elif e.builder != null:
				builders.append(e)
			elif e.gatherer != null:
				gatherers.append(e)
			elif e.mover != null and e.ttl == 0 and e.cost > 0:
				# Everything we built that fights or helps: armed units,
				# spotters (they mark kill-chain targets, P2-11c) and unarmed
				# support such as medics, swarm trucks and jammers. Until
				# 2026-11-28 unarmed support wasn't counted, so the AI kept
				# building it. Launched drones (cost 0) aren't army.
				army.append(e)
		if hq == null and not buildings.is_empty():
			hq = buildings[0]


func _keep_builders(world: SimWorld, mine: _Mine, cmds: Array[SimCommand]) -> void:
	if not mine.builders.is_empty():
		return
	for b: SimEntity in mine.buildings:
		if b.building.built and b.building.queue.is_empty():
			for unit_id: String in b.building.produces:
				var def: UnitDef = world.content.get_unit(unit_id)
				if def != null and def.builder and world.get_player(player_id).credits >= ProductionSystem.price(world, b.def_id, def, player_id):
					cmds.append(SimCommand.make_produce(b.id, unit_id))
					return


## Places the next building of the build order. Returns credits to keep in
## reserve for it (0 if nothing is waiting).
func _build(world: SimWorld, mine: _Mine, cmds: Array[SimCommand], hero_hold: int = 0) -> int:
	var idle: SimEntity = null
	for e: SimEntity in mine.builders:
		if e.builder.target_id == 0 and not e.mover.has_target:
			idle = e
			break
	# Resume any unfinished building nobody is working on.
	for b: SimEntity in mine.buildings:
		if not b.building.built and idle != null and not _someone_builds(mine, b.id):
			cmds.append(SimCommand.make_repair([idle.id], b.id))
			return 0
		if not b.building.built:
			return 0   # one construction at a time
	var next: String = _next_in_build_order(world, mine)
	if next == "":
		next = _superweapon_to_build(world, mine)
	var laying: bool = next == ""
	if laying and AiArmy.repair_bridge(world, idle, mine.hq, cmds):
		return 0   # a collapsed bridge comes first: the army needs the crossing
	if laying:
		next = AiArmy.mine_to_lay(mine_def, mine_count, mine.buildings)
	if next == "" or idle == null or mine.hq == null:
		return 0
	var def: BuildingDef = world.content.get_building(next)
	if def == null or not world.has_requirements(player_id, def.requires):
		return 0
	var cost: int = CommandRules.cost(world, player_id, def.id, def.cost)   # its Command's price (P5-02)
	if laying:   # minefields only from money the army doesn't need (P3-10b)
		if world.get_player(player_id).credits < cost + AiArmy.MINE_RESERVE:
			return 0
	elif world.get_player(player_id).credits < cost + hero_hold:
		return cost
	var spot: Vector2i
	if laying:
		spot = AiArmy.mine_spot(world, def, mine.hq, AiArmy.count_of(mine.buildings, next))
	else:
		spot = _find_spot(world, def, mine.hq)
	if spot.x >= 0:
		cmds.append(SimCommand.make_build([idle.id], def.id, spot.x, spot.y))
	return 0


## The preset's superweapon once the commander rank allows it and we have
## none (P3-03), else "".
func _superweapon_to_build(world: SimWorld, mine: _Mine) -> String:
	var def: BuildingDef = world.content.get_building(superweapon) if superweapon != "" else null
	if def == null or world.superweapons_off or world.get_player(player_id).rank < def.requires_rank:
		return ""
	for b: SimEntity in mine.buildings:
		if b.def_id == superweapon:
			return ""
	return superweapon


func _someone_builds(mine: _Mine, building_id: int) -> bool:
	for e: SimEntity in mine.builders:
		if e.builder.target_id == building_id:
			return true
	return false


func _next_in_build_order(world: SimWorld, mine: _Mine) -> String:
	var needed: Dictionary[String, int] = {}
	for id: String in build_order:
		if not CommandRules.allowed(world, player_id, id):
			continue   # its Command rules it out (P5-02)
		needed[id] = needed.get(id, 0) + 1
		var have: int = 0
		for b: SimEntity in mine.buildings:
			if b.def_id == id:
				have += 1
		if have < needed[id]:
			return id
	return ""


## A center point near the HQ where the building fits with one free cell all
## around it. Searches rings of 10 m in a fixed order.
func _find_spot(world: SimWorld, def: BuildingDef, hq: SimEntity) -> Vector2i:
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1),
		Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(-1, 0)]
	# Mirror the search for a base on the east half, so both sides lay out
	# their bases the same way relative to the front (P2-11b fairness), and
	# for one on the south half too: unmirrored, northern bases built toward
	# the middle and southern ones toward the edge, and in free-for-all the
	# southern starts won every decided game (P4-10).
	var sx: int = 1 if hq.x < world.map_width / 2 else -1
	var sy: int = 1 if hq.y <= world.map_height / 2 else -1
	for ring: int in range(1, 9):
		for d: Vector2i in dirs:
			var cx: int = hq.x + d.x * sx * ring * 10 * Fx.ONE
			var cy: int = hq.y + d.y * sy * ring * 10 * Fx.ONE
			var origin: Vector2i = world.footprint_origin(def, cx, cy)
			if _clear(world, def, origin) and world.can_place(def, origin):
				return Vector2i(cx, cy)
	return Vector2i(-1, -1)


func _clear(world: SimWorld, def: BuildingDef, origin: Vector2i) -> bool:
	for y: int in range(origin.y - 1, origin.y + def.footprint_h + 1):
		for x: int in range(origin.x - 1, origin.x + def.footprint_w + 1):
			if not world.map.is_passable(x, y):
				return false
	return true


func _gatherers(world: SimWorld, mine: _Mine, cmds: Array[SimCommand], reserve: int) -> void:
	if mine.gatherers.size() >= max_gatherers or gatherer_unit == "":
		return
	var def: UnitDef = world.content.get_unit(gatherer_unit)
	if def == null or world.get_player(player_id).credits - reserve < CommandRules.cost(world, player_id, def.id, def.cost):
		return
	for b: SimEntity in mine.buildings:
		if b.building.built and b.building.produces.has(gatherer_unit) and not b.building.queue.has(gatherer_unit):
			cmds.append(SimCommand.make_produce(b.id, gatherer_unit))
			return


## Rolls this match's noise in [0, bound) (AiProduction uses it).
func noise(bound: int) -> int:
	return _rng.range_int(maxi(1, bound))


func _military(world: SimWorld, mine: _Mine, cmds: Array[SimCommand]) -> void:
	if mine.hq == null:
		return
	_set_rally_points(world, mine, cmds)
	if AiTactics.superweapon_ready(world, mine.buildings):   # at the richest cluster (P3-13c)
		var radius: int = AiArmy.strike_radius(world, mine.buildings)
		AiTactics.fire_superweapons(world, mine.buildings, AiArmy.strike_point(world, player_id, radius), cmds)
	# Armed units fight; unarmed spotters (recon drones) hover over the army
	# instead of leading the charge, where rifles shot them down (P2-11e).
	var army_ids: Array[int] = []
	var fighters: Array[SimEntity] = []
	var spotters: Array[SimEntity] = []
	var support: Array[SimEntity] = []   ## unarmed helpers such as medics (P3-12a)
	for e: SimEntity in mine.army:
		if e.weapons.is_empty() and e.spotter:
			spotters.append(e)
		elif e.weapons.is_empty():
			support.append(e)
		else:
			fighters.append(e)
			if AiArmy.ready_to_fly(e):   # aircraft rearm before they go again (P3-13c)
				army_ids.append(e.id)
	var lead_target: SimEntity = world.get_entity(_target_id) if _attacking else null
	var lifts: Array[SimEntity] = AiArmy.take_lifts(support, _attacking)   # transport helicopters (P3-13c)
	var lifting: Dictionary = AiArmy.airlift(lifts, lead_target, mine.army, fighters, AiArmy.rally_point(world, mine.hq), cmds)
	AiTactics.escort(lead_target, spotters, fighters, cmds)
	AiTactics.escort(null, support, fighters, cmds)   # medics stay in the middle of the army
	AiTactics.use_abilities(world, fighters, cmds)
	if army_ids.is_empty():
		_attacking = false
		_army_size = 0
		_grew_at = world.tick
		return
	var threat: SimEntity = AiArmy.nearest_threat(world, player_id, mine.buildings, defend_radius)
	if threat != null and not _attacking:
		cmds.append(SimCommand.make_attack_move(army_ids, threat.x, threat.y))
		return
	var called: SimEntity = AiArmy.answer_call(world, player_id, self)   # "Ally: attack here" (P3-23b)
	if called != null:
		_attacking = true
		_target_id = called.id
		cmds.append(SimCommand.make_attack_move(army_ids, called.x, called.y))
		return
	if army_ids.size() > _army_size:
		_grew_at = world.tick
	_army_size = army_ids.size()
	var stalled: bool = world.tick - _grew_at >= STALL_TICKS
	if not _attacking and (army_ids.size() >= _wave_size or stalled) and world.tick >= _first_attack:
		_attacking = true
		_target_id = 0
	if not _attacking:
		AiTactics.occupy_town(world, mine.hq, mine.army, mine.garrisoned, cmds)
		AiTactics.capture(world, player_id, mine.hq, mine.army, cmds)
		AiArmy.mount_up(mine.army, AiArmy.commanded(cmds), cmds)   # infantry ride to the attack (P3-13c)
		return
	var target: SimEntity = world.get_entity(_target_id)
	var retarget: bool = target == null or target.dead
	if retarget:
		target = AiArmy.pick_target(world, player_id, mine.hq.x, mine.hq.y, _rng)
		_target_id = target.id if target != null else 0
		if target == null:
			return
		cmds.append(SimCommand.make_attack_move(army_ids, target.x, target.y))
		return
	# Units that finished their attack-move (or just arrived from a factory)
	# join the push.
	var idle: Array[int] = []
	for e: SimEntity in fighters:
		if e.order == SimEntity.Order.IDLE and AiArmy.ready_to_fly(e) and not lifting.has(e.id):
			idle.append(e.id)
	if not idle.is_empty():
		cmds.append(SimCommand.make_attack_move(idle, target.x, target.y))


func _set_rally_points(world: SimWorld, mine: _Mine, cmds: Array[SimCommand]) -> void:
	var rally: Vector2i = AiArmy.rally_point(world, mine.hq)
	for b: SimEntity in mine.buildings:
		if b.building.built and not b.building.produces.is_empty() and not _rally_set.has(b.id):
			_rally_set[b.id] = true
			cmds.append(SimCommand.make_rally(b.id, rally.x, rally.y))
