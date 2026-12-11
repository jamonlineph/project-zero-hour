class_name AiProduction
extends RefCounted
## What the skirmish AI's factories build (split out of AiPlayer in P2-11e).
## Each idle factory picks the unit type the army lacks most against the
## preset's unit mix (plus counters, AiStrategy), at most `max_spotters`
## unarmed recon drones, and no healers until `support_after` armed units;
## then it buys in order of need and saves for the neediest unit when it
## can't afford it yet.


static func produce(world: SimWorld, ai: AiPlayer, army: Array[SimEntity], buildings: Array[SimEntity],
		cmds: Array[SimCommand], reserve: int) -> void:
	var credits: int = world.get_player(ai.player_id).credits - reserve
	var counts: Dictionary[String, int] = {}
	for e: SimEntity in army:
		counts[e.def_id] = counts.get(e.def_id, 0) + 1
	# Units still being built count too, so a factory doesn't queue the same
	# missing type over and over before the first one is out (P2-11c).
	for b: SimEntity in buildings:
		for queued: String in b.building.queue:
			counts[queued] = counts.get(queued, 0) + 1
	var mix: Dictionary[String, int] = ai.unit_mix.duplicate()
	var own: Dictionary[String, int] = CommandRules.ai_mix(world, ai.player_id)   # the Command's units and leanings (P5-02b, c)
	for u: String in own:
		mix[u] = maxi(0, mix.get(u, 0) + own[u])
		if mix[u] == 0:
			mix.erase(u)
	var bonus: Dictionary[String, int] = AiStrategy.counter_bonus(world, ai)
	for u: String in bonus:
		mix[u] = mix.get(u, 0) + bonus[u]
	var total_weight: int = 0
	for u: String in mix:
		total_weight += mix[u]
	var spotters: int = 0
	for u: String in counts:
		if unarmed_spotter(world, u):
			spotters += counts[u]
	var armed: int = 0
	for e: SimEntity in army:
		if not e.weapons.is_empty():
			armed += 1
	# Each idle factory's most-needed unit first; then buy in order of need,
	# and when the neediest can't be afforded yet, stop and save for it.
	# Without saving, the barracks spent every credit and America's depot
	# never built its 1300-credit rocket artillery or much else (P2-11e).
	# The hero comes before the money saved for buildings (P4-10).
	credits -= _hero(world, ai, buildings, world.get_player(ai.player_id).credits, cmds)
	var choices: Array[Dictionary] = []
	for b: SimEntity in buildings:
		if not b.building.built or b.building.queue.size() >= 2:
			continue
		var best: String = ""
		var best_score: int = 0
		for u: String in b.building.produces:
			if not mix.has(u) or (spotters >= ai.max_spotters and unarmed_spotter(world, u)) \
					or not CommandRules.allowed(world, ai.player_id, u):
				continue
			var def: UnitDef = world.content.get_unit(u)
			if def == null or not world.has_requirements(ai.player_id, def.requires):
				continue
			if def.requires_unlock != "" and not world.get_player(ai.player_id).powers.has(def.requires_unlock):
				continue   # not unlocked yet: don't hold the factory for it (P3-12b)
			if armed < ai.support_after and healer_only(def):
				continue   # fighters first (P4-01)
			# How far below its share of the army this unit type is, plus up
			# to one unit's worth of noise so mixes vary between matches.
			var score: int = (army.size() + 1) * mix[u] - counts.get(u, 0) * total_weight \
				+ ai.noise(total_weight)
			if best == "" or score > best_score or (score == best_score and u < best):
				best = u
				best_score = score
		if best != "":
			choices.append({"score": best_score, "building": b.id, "unit": best})
	choices.sort_custom(func(a: Dictionary, c: Dictionary) -> bool:
		return a["score"] > c["score"] or (a["score"] == c["score"] and a["building"] < c["building"]))
	for choice: Dictionary in choices:
		var def: UnitDef = world.content.get_unit(choice["unit"])
		var cost: int = ProductionSystem.price(world, world.get_entity(choice["building"]).def_id, def, ai.player_id)   # P3-02e, P5-02
		if credits < cost:
			break
		cmds.append(SimCommand.make_produce(choice["building"], choice["unit"]))
		credits -= cost


## A unit that only heals: a healing aura and no weapons (medics).
static func healer_only(def: UnitDef) -> bool:
	return def.heal_radius > 0 and def.weapons.is_empty()


static func unarmed_spotter(world: SimWorld, unit_id: String) -> bool:
	var def: UnitDef = world.content.get_unit(unit_id)
	return def != null and def.spotter and def.weapons.is_empty()


## Trains the faction's hero (P4-10) once the rank allows. With half its
## price or more in hand, the factories save for the rest (without saving,
## the Philippines and the EU spent every credit on the army and never had 1800 at
## once); poorer than that, the army comes first, so a starved economy
## doesn't stop building altogether. Returns the credits spent or set aside.
static func _hero(world: SimWorld, ai: AiPlayer, buildings: Array[SimEntity], credits: int, cmds: Array[SimCommand]) -> int:
	var order: Array = _hero_order(world, ai, buildings)
	if order.is_empty():
		return 0
	if credits < int(order[2]):
		return credits if credits * 2 >= int(order[2]) else 0   # saving for it
	cmds.append(SimCommand.make_produce(int(order[0]), str(order[1])))
	return int(order[2])


## The price of the hero the computer could train now and doesn't have, or
## 0: AiPlayer holds this back from new buildings and research (P4-10).
static func hero_pending(world: SimWorld, ai: AiPlayer, buildings: Array[SimEntity]) -> int:
	var order: Array = _hero_order(world, ai, buildings)
	if order.is_empty() or world.get_player(ai.player_id).credits * 2 < int(order[2]):
		return 0   # too poor to save for it yet (see _hero)
	return int(order[2])


## [building id, hero id, price] for a hero that may be trained now, or [].
static func _hero_order(world: SimWorld, ai: AiPlayer, buildings: Array[SimEntity]) -> Array:
	for b: SimEntity in buildings:
		# Even behind a full queue of others: computers keep their factories busy.
		if not b.building.built or b.building.queue.size() >= SimBuilding.MAX_QUEUE:
			continue
		for u: String in b.building.produces:
			var def: UnitDef = world.content.get_unit(u)
			if def == null or not def.hero or not CommandRules.allowed(world, ai.player_id, u) \
					or not world.has_requirements(ai.player_id, def.requires) or HeroAbilities.blocker(world, ai.player_id, def) != "":
				continue
			return [b.id, u, ProductionSystem.price(world, b.def_id, def, ai.player_id)]
	return []
