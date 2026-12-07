class_name WorldHash
extends RefCounted
## SimWorld.state_hash (split out of SimWorld in P4-04a to keep it under 400
## lines): every piece of state that decides the future, in a fixed order.


## Hash of the whole state. Equal hashes on two machines mean they agree.
static func compute(w: SimWorld) -> int:
	var h := SimHash.new()
	h.add_int(w.tick)
	h.add_int(w.rng.state)
	w.rules.write_hash(h)
	h.add_bool(w.game_over)
	h.add_int(w.winner_team)
	if w.mission != null:
		w.mission.write_hash(h)
	if w.superweapons_off or w.salvage:   # skirmish options (P4-10), so older replays hash as before
		h.add_bool(w.superweapons_off)
		h.add_bool(w.salvage)
		h.add_int(w.crates.size())
		for v: int in w.crates:
			h.add_int(v)
	w.map.write_hash(h)
	w.vision.write_hash(h)
	var player_ids: Array[int] = []
	for pid: int in w.players:
		player_ids.append(pid)
	player_ids.sort()
	for pid: int in player_ids:
		w.players[pid].write_hash(h)
	h.add_int(w.entity_ids.size())
	for id: int in w.entity_ids:
		w.entities[id].write_hash(h)
	h.add_int(w.projectiles.size())
	for p: SimProjectile in w.projectiles:
		p.write_hash(h)
	return h.value
