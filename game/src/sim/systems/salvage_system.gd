class_name SalvageSystem
extends RefCounted
## Salvage crates (P4-10, a skirmish option): when the match has them
## (SimWorld.salvage), a destroyed vehicle leaves a crate worth VALUE_PERCENT
## of its cost where it died. The first ground unit to reach it (any player's,
## the side that lost the vehicle too) collects the credits; nobody's crate
## after EXPIRE_TICKS. Aircraft, drones, infantry and buildings leave none.
##
## SimWorld.crates holds STRIDE ints per crate: x, y (fixed-point meters),
## credits, the tick it expires. Runs after combat, while this tick's dead are
## still in the world (each dead entity is seen once: it is removed at the end
## of the tick).

const STRIDE: int = 4
const VALUE_PERCENT: int = 20
const EXPIRE_TICKS: int = 90 * SimWorld.TICK_RATE
const PICKUP_RADIUS: int = 3 * Fx.ONE
const CHECK_INTERVAL: int = 3
const VEHICLE_CLASSES: PackedStringArray = ["light_vehicle", "heavy_armor"]


static func step(world: SimWorld) -> void:
	if not world.salvage:
		return
	for id: int in world.entity_ids:   # the dead are removed at the end of the tick they die in
		var e: SimEntity = world.entities[id]
		if not e.dead or e.building != null or e.decoy_of != "" or not VEHICLE_CLASSES.has(e.armor_class):
			continue
		var value: int = (e.cost * VALUE_PERCENT) / 100
		if value > 0:
			world.crates.append_array([e.x, e.y, value, world.tick + EXPIRE_TICKS])
			world.events.append({"type": "crate_dropped", "x": e.x, "y": e.y, "amount": value})
	if world.crates.is_empty() or world.tick % CHECK_INTERVAL != 0:
		return
	var kept: Array[int] = []
	for i: int in range(0, world.crates.size(), STRIDE):
		var x: int = world.crates[i]
		var y: int = world.crates[i + 1]
		var value: int = world.crates[i + 2]
		if world.tick >= world.crates[i + 3]:
			continue   # gone to scrap
		var taker: SimEntity = _taker(world, x, y)
		if taker == null:
			kept.append_array([x, y, value, world.crates[i + 3]])
			continue
		world.get_player(taker.player_id).credits += value
		world.events.append({"type": "salvage", "player": taker.player_id, "x": x, "y": y, "amount": value})
	world.crates = kept


## The ground unit nearest the crate within PICKUP_RADIUS (ties: lower id).
static func _taker(world: SimWorld, x: int, y: int) -> SimEntity:
	var best: SimEntity = null
	var best_d: int = 0
	for t: SimEntity in world.query_radius(x, y, PICKUP_RADIUS + SimWorld.MAX_UNIT_RADIUS):
		if t.dead or t.player_id == 0 or t.building != null or t.mover == null or t.mover.flying \
				or t.inside_id != 0 or t.sensor or t.strike != null:
			continue
		var d: int = Fx.length_sq(t.x - x, t.y - y)
		var reach: int = PICKUP_RADIUS + t.radius
		if d > reach * reach:
			continue
		if best == null or d < best_d or (d == best_d and t.id < best.id):
			best = t
			best_d = d
	return best
