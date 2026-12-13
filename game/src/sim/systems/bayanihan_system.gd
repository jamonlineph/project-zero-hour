class_name BayanihanSystem
extends RefCounted
## Bayanihan (P3-26c2, docs/design/factions.md): the Philippines' infantry and
## engineers ("bayanihan": true) pitch in. Each one standing still within
## rules.bayanihan_radius of a building that a builder is constructing or
## repairing counts as one more builder (ConstructionSystem asks helpers()),
## and near a damaged vehicle of its own player it repairs
## rules.bayanihan_vehicle_permille of the vehicle's max hp a second. At most
## rules.bayanihan_max_helpers count for one target; an engineer busy on a
## job of its own is a builder, not a helper. Only counts are used, so
## the order of the nearby search doesn't matter; vehicles in id order.

const VEHICLES: Array[String] = ["light_vehicle", "heavy_armor"]


## How many helpers of t's owner stand still near `t` (never `t` itself).
static func helpers(world: SimWorld, t: SimEntity) -> int:
	var r: SimRules = world.rules
	if r == null or r.bayanihan_radius <= 0 or r.bayanihan_max_helpers <= 0 or t.player_id == 0:
		return 0
	var n: int = 0
	for h: SimEntity in world.query_radius(t.x, t.y, r.bayanihan_radius + t.radius):
		if h == t or h.dead or not h.bayanihan or h.player_id != t.player_id or h.inside_id != 0:
			continue
		if h.mover != null and h.mover.has_target:
			continue
		if h.builder != null and h.builder.target_id != 0:
			continue   # busy on its own build or repair job: already a builder
		if world.distance_to_body(h.x, h.y, t) > r.bayanihan_radius:
			continue
		n += 1
		if n >= r.bayanihan_max_helpers:
			break
	return n


## Once a second: helpers repair the damaged vehicles they stand next to.
static func step(world: SimWorld) -> void:
	var r: SimRules = world.rules
	if r == null or r.bayanihan_vehicle_permille <= 0 or world.tick == 0 or world.tick % SimWorld.TICK_RATE != 0:
		return
	for id: int in world.entity_ids:
		var t: SimEntity = world.entities[id]
		if t.dead or t.building != null or t.mover == null or t.inside_id != 0 or t.hp >= t.max_hp:
			continue
		if not t.armor_class in VEHICLES:
			continue
		var n: int = helpers(world, t)
		if n > 0:
			t.hp = mini(t.max_hp, t.hp + maxi(1, (t.max_hp * r.bayanihan_vehicle_permille * n) / 1000))
