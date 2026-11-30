class_name ProductionSystem
extends RefCounted
## Finished buildings work through their production queues (P1-13).
##
## The first item gains one tick of progress per tick (every other tick when
## the player is low on power). When done, the unit appears at the building's
## exit (the open cell next to it nearest its south side), drives to the rally
## point if one is set, and gatherers start gathering on their own.


static func step(world: SimWorld) -> void:
	if world.content == null:
		return
	var bonus: Dictionary[int, int] = _vehicle_bonus(world)
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		var b: SimBuilding = e.building
		if b == null or e.dead or not b.built or b.queue.is_empty() or b.is_disabled(world.tick):
			continue
		if world.get_player(e.player_id).low_power() and world.tick % 2 == 1:
			continue
		var def: UnitDef = world.content.get_unit(b.queue[0])
		if def == null:
			b.queue.remove_at(0)
			b.queue_progress = 0
			continue
		b.queue_progress += 1
		var bdef: BuildingDef = world.content.get_building(e.def_id)
		var needed: int = def.build_ticks
		if bdef != null and bdef.procurement_percent > 0:
			# An off-map order (P3-02e): a fixed delivery time, halved by
			# emergency procurement.
			needed = bdef.delivery_ticks
			if world.get_player(e.player_id).procurement_rush:
				b.queue_progress += 1
		# A captured rail depot (P3-08b): `pct` percent more progress for
		# vehicles, spread evenly over the ticks.
		var pct: int = bonus.get(e.player_id, 0)
		if pct > 0 and def.armor_class in ["light_vehicle", "heavy_armor"] \
				and (world.tick * pct) / 100 != ((world.tick - 1) * pct) / 100:
			b.queue_progress += 1
		if b.queue_progress < needed:
			continue
		b.queue.remove_at(0)
		b.queue_progress = 0
		if bdef != null and bdef.procurement_percent > 0:
			_order_delivery(world, e, bdef, def)
		elif def.arrives_by != "":
			_fly_in(world, e, def)
		else:
			spawn_from(world, e, def)


## What `def` costs at a building: its price, plus the procurement premium at
## a procurement office (P3-02e).
static func price(world: SimWorld, building_def_id: String, def: UnitDef, player_id: int = 0) -> int:
	var cost: int = CommandRules.cost(world, player_id, def.id, def.cost)   # the player's Command (P5-02)
	var bdef: BuildingDef = world.content.get_building(building_def_id) if world.content != null else null
	if bdef == null or bdef.procurement_percent <= 0:
		return cost
	return (cost * (100 + bdef.procurement_percent)) / 100


## A unit that arrives by air (P3-12b, the EU's air-assault squad): a
## helicopter brings it from the player's map edge to the rally point (or the
## building), where it is dropped. Shot down on the way, the squad is lost.
static func _fly_in(world: SimWorld, building: SimEntity, def: UnitDef) -> void:
	var b: SimBuilding = building.building
	var x: int = b.rally_x if b.has_rally else building.x
	var y: int = b.rally_y if b.has_rally else building.y
	var id: int = StrikeSystem.launch(world, world.content.get_strike(def.arrives_by), building.player_id, x, y)
	if id != 0:
		world.get_entity(id).strike.cargo = def.id
		world.get_entity(id).strike.cargo_home = 0   # dropped where it flew to


## Launches the cargo flight that brings an off-map order to its office.
static func _order_delivery(world: SimWorld, office: SimEntity, bdef: BuildingDef, def: UnitDef) -> void:
	world.get_player(office.player_id).procurement_rush = false
	var id: int = StrikeSystem.launch(world, world.content.get_strike(bdef.delivery_strike), office.player_id, office.x, office.y)
	if id != 0:
		world.get_entity(id).strike.cargo = def.id
		world.get_entity(id).strike.cargo_home = office.id


## Each player's best vehicle production bonus from buildings they own and
## that work (P3-08b: rail depots).
static func _vehicle_bonus(world: SimWorld) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.dead or e.player_id == 0 or e.building == null or not e.building.built or e.building.is_disabled(world.tick):
			continue
		var def: BuildingDef = world.content.get_building(e.def_id)
		if def != null and def.vehicle_build_bonus_percent > out.get(e.player_id, 0):
			out[e.player_id] = def.vehicle_build_bonus_percent
	return out


## Creates a unit at a building's exit and sends it to the rally point.
static func spawn_from(world: SimWorld, building: SimEntity, def: UnitDef) -> int:
	var b: SimBuilding = building.building
	var south := Vector2i(building.x, (b.cell_y + b.h) * SimMap.CELL + SimMap.CELL / 2)
	var exit: Vector2i = world.approach_point(building, south.x, south.y)
	var id: int = world.spawn_unit(def, building.player_id, exit.x, exit.y, Fx.ANGLE_QUARTER)
	var u: SimEntity = world.get_entity(id)
	if u.drone != null:
		u.drone.home_id = building.id   # drones return here to recharge
	if u.aircraft != null:
		u.aircraft.home_id = building.id   # aircraft rearm here (P3-04a)
	world.events.append({"type": "produced", "id": id, "def_id": def.id, "player": building.player_id, "building": building.id})
	if b.has_rally and u.mover != null:
		u.mover.order_move(b.rally_x, b.rally_y)
		u.order = SimEntity.Order.MOVE
	return id
