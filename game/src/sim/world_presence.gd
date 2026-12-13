class_name WorldPresence
extends RefCounted
## Which kinds of entity exist this tick (P4-02 performance pass). SimWorld
## scans once at the start of a tick (the same pass that stores previous
## positions) and skips the systems whose whole job is about a kind that
## isn't there: a battle of tanks and infantry doesn't need to walk every
## entity looking for drones, aircraft, strikes, decoys, stealthy units,
## mines, swarm launchers, protection kits, captures or garrisons. A skipped
## system would have done nothing, so results are unchanged.

const DRONE: int = 1
const AIRCRAFT: int = 2
const STRIKE: int = 4
const DECOY: int = 8
const STEALTH: int = 16
const MINE: int = 32
const LAUNCHER: int = 64
const APS: int = 128
const CAPTURE: int = 256
const GARRISON: int = 512
const JAMMER: int = 1024


## Stores every entity's previous position and returns the kinds present.
static func scan(world: SimWorld) -> int:
	var present: int = 0
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		e.prev_x = e.x
		e.prev_y = e.y
		e.prev_facing = e.facing
		present |= bits(e)
	return present


## The kinds one entity counts as. SimWorld.add_entity adds a new entity's
## bits at once, so something spawned mid-tick is handled that same tick.
static func bits(e: SimEntity) -> int:
	var present: int = 0
	if e.drone != null:
		present |= DRONE
	if e.aircraft != null:
		present |= AIRCRAFT
	if e.strike != null:
		present |= STRIKE
	if e.decoy_of != "":
		present |= DECOY
	if e.stealth or e.stealth_when_still:   # it may hide again once it stops (P3-26c2)
		present |= STEALTH
	if e.launcher != null:
		present |= LAUNCHER
	if e.aps_max > 0:
		present |= APS
	if e.jammer != null:
		present |= JAMMER
	if e.order == SimEntity.Order.CAPTURE or e.order == SimEntity.Order.GARRISON or e.inside_id != 0:
		present |= CAPTURE | GARRISON
	if e.garrison != null and not e.garrison.occupants.is_empty():
		present |= GARRISON
	var b: SimBuilding = e.building
	if b != null:
		if b.walkable and e.player_id != 0:
			present |= MINE
		if b.capture_player != 0 or b.capture_progress != 0:
			present |= CAPTURE
	return present
