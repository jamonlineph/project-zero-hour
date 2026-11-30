class_name MissionSystem
extends RefCounted
## Scripted missions (P4-04a, docs/design/maps-and-modes.md "Operations").
## With victory rule "mission", VictorySystem hands over to this once a
## second:
## - Objectives start at once, or when the objective named in `after` is
##   done (an "objective_added" event shows them). Kinds:
##   destroy (no living entity with the tag is left), protect (fails when
##   none is left), survive (the time has passed since it started), reach
##   (a unit of the mission's side stands in the rectangle), capture (an
##   entity with the tag belongs to the mission's side), eliminate (the
##   player has no buildings or builders left).
## - Triggers fire at a tick or when an objective is done: a message, credits
##   for a player, and spawned units or buildings (with tags, and optionally
##   an attack-move).
## - The mission is won when every required objective is done (protect
##   objectives just must not fail) and lost when a required one fails.

static func step(world: SimWorld) -> void:
	var m: SimMission = world.mission
	if m == null or world.game_over or world.tick % SimWorld.TICK_RATE != 0:
		return
	for o: SimMission.Objective in m.objectives:
		if o.status != SimMission.PENDING:
			continue
		if o.start_tick < 0:
			var before: SimMission.Objective = m.objective(o.after) if o.after != "" else null
			if before != null and before.status != SimMission.DONE:
				continue
			o.start_tick = world.tick
			if before != null:
				world.events.append({"type": "objective_added", "id": o.id, "text": o.text})
		var result: int = _check(world, m, o)
		if result != SimMission.PENDING:
			o.status = result
			world.events.append({"type": "objective_done" if result == SimMission.DONE else "objective_failed",
					"id": o.id, "text": o.text})
	for t: SimMission.Trigger in m.triggers:
		if t.fired:
			continue
		var due: bool = t.at_tick >= 0 and world.tick >= t.at_tick
		if t.after != "":
			var o: SimMission.Objective = m.objective(t.after)
			due = due or (o != null and o.status == SimMission.DONE)
		if due:
			t.fired = true
			_fire(world, t)
	_finish(world, m)


static func _check(world: SimWorld, m: SimMission, o: SimMission.Objective) -> int:
	match o.kind:
		"destroy":
			return SimMission.DONE if _matching(world, o).is_empty() else SimMission.PENDING
		"protect":
			return SimMission.FAILED if _matching(world, o).is_empty() else SimMission.PENDING
		"survive":
			return SimMission.DONE if world.tick - o.start_tick >= o.ticks else SimMission.PENDING
		"reach":
			for id: int in world.entity_ids:
				var e: SimEntity = world.entities[id]
				if not e.dead and e.mover != null and e.strike == null and world.team_of(e.player_id) == m.team \
						and e.x >= o.rect[0] and e.y >= o.rect[1] and e.x < o.rect[0] + o.rect[2] and e.y < o.rect[1] + o.rect[3]:
					return SimMission.DONE
		"capture":
			for e: SimEntity in _matching(world, o):
				if e.player_id != 0 and world.team_of(e.player_id) == m.team:
					return SimMission.DONE
		"build":   # the mission's side has `count` of def_id, buildings finished (P4-09, training)
			var have: int = 0
			for id: int in world.entity_ids:
				var e: SimEntity = world.entities[id]
				if not e.dead and e.def_id == o.def_id and e.player_id != 0 and world.team_of(e.player_id) == m.team \
						and (e.building == null or e.building.built):
					have += 1
			return SimMission.DONE if have >= o.count else SimMission.PENDING
		"eliminate":
			for id: int in world.entity_ids:
				var e: SimEntity = world.entities[id]
				if not e.dead and e.player_id == o.player and (e.builder != null or (e.building != null \
						and not e.building.walkable and e.building.capture_ticks == 0)):
					return SimMission.PENDING
			return SimMission.DONE
	return SimMission.PENDING


## The living entities an objective is about: by tag, or by type ("def").
static func _matching(world: SimWorld, o: SimMission.Objective) -> Array[SimEntity]:
	var out: Array[SimEntity] = []
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if not e.dead and ((o.tag != "" and e.tag == o.tag) or (o.tag == "" and o.def_id != "" and e.def_id == o.def_id)):
			out.append(e)
	return out


static func _fire(world: SimWorld, t: SimMission.Trigger) -> void:
	if t.message != "":
		world.events.append({"type": "mission_message", "text": t.message})
	if t.credits != 0 and t.credits_player != 0:
		world.get_player(t.credits_player).credits += t.credits
	for s: SimMission.Spawn in t.spawns:
		spawn(world, s)


## Spawns a group (also used for the scenario's own tagged spawns).
static func spawn(world: SimWorld, s: SimMission.Spawn) -> void:
	if world.content == null:
		return
	var ids: Array[int] = []
	for i: int in s.count:
		var x: int = s.x + i * s.step_x
		var y: int = s.y + i * s.step_y
		var id: int = 0
		var unit: UnitDef = world.content.get_unit(s.def_id)
		if unit != null:
			id = world.spawn_unit(unit, s.player, x, y, s.facing)
		else:
			var building: BuildingDef = world.content.get_building(s.def_id)
			if building != null:
				var origin: Vector2i = world.footprint_origin(building, x, y)
				id = world.spawn_building(building, s.player, origin.x, origin.y, true)
		if id != 0:
			world.get_entity(id).tag = s.tag
			ids.append(id)
	if s.attack_x >= 0 and not ids.is_empty():
		for id: int in ids:
			var e: SimEntity = world.get_entity(id)
			if e.mover != null:
				e.order = SimEntity.Order.ATTACK_MOVE
				e.order_x = s.attack_x
				e.order_y = s.attack_y
				e.mover.order_move(s.attack_x, s.attack_y)


static func _finish(world: SimWorld, m: SimMission) -> void:
	var all_done: bool = true
	for o: SimMission.Objective in m.objectives:
		if o.optional:
			continue
		if o.status == SimMission.FAILED:
			_end(world, m, false)
			return
		if o.kind != "protect" and o.status != SimMission.DONE:
			all_done = false
	if all_done:
		_end(world, m, true)


static func _end(world: SimWorld, m: SimMission, won: bool) -> void:
	world.game_over = true
	var other: int = 0
	for pid: int in world.players:
		if world.team_of(pid) != m.team:
			other = world.team_of(pid)
	world.winner_team = m.team if won else other
	world.events.append({"type": "game_over", "winner_team": world.winner_team})
