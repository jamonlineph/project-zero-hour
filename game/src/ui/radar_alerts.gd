class_name RadarAlerts
extends RefCounted
## Radar alerts (genre staple, our own design): when one of the local
## player's units or buildings is damaged or destroyed, an alert marks the
## spot. The minimap pings it, the "under attack" sound plays, and Backspace
## (or the alert button by the minimap) jumps the camera there; pressing it
## again goes back through older alerts. UI only: reads the sim, never
## writes it.

const SCAN_MS: int = 250          ## how often health is compared
const MERGE_M: float = 40.0       ## a new hit this close to a recent alert joins it
const MERGE_MS: int = 6000
const PING_MS: int = 4000         ## how long the minimap pings an alert
const FRESH_MS: int = 15000       ## the alert button shows for this long
const KEEP: int = 6

## Newest last: {"x": meters, "z": meters, "ms": Time ms, "building": bool}.
var alerts: Array[Dictionary] = []
var _hp: Dictionary[int, int] = {}
var _last_scan: int = -SCAN_MS
var _cycle: int = 0   ## how far back the jump key has gone


## Call every frame. Returns true when a new alert was raised.
func observe(world: SimWorld, local_player: int, now_ms: int) -> bool:
	if now_ms - _last_scan < SCAN_MS:
		return false
	_last_scan = now_ms
	var raised: bool = false
	var seen: Dictionary[int, bool] = {}
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.player_id != local_player or e.ttl > 0 or e.sensor:
			continue
		seen[id] = true
		var before: int = _hp.get(id, e.hp)
		if e.hp < before or (e.dead and before > 0):
			raised = _raise(Fx.to_float(e.x), Fx.to_float(e.y), e.building != null, now_ms) or raised
		_hp[id] = e.hp
	for id: int in _hp.keys():
		if not seen.has(id):
			_hp.erase(id)   # gone: deaths come from observe_deaths
	return raised


## Our units and buildings destroyed (the sim's "died" events): a unit killed
## in one hit is gone before the next scan could see its health drop.
func observe_deaths(events: Array[Dictionary], local_player: int, now_ms: int) -> bool:
	var raised: bool = false
	for ev: Dictionary in events:
		if str(ev.get("type", "")) == "died" and int(ev.get("player", 0)) == local_player and ev.has("x"):
			raised = _raise(Fx.to_float(int(ev["x"])), Fx.to_float(int(ev["y"])), false, now_ms) or raised
	return raised


func _raise(x: float, z: float, building: bool, now_ms: int) -> bool:
	for a: Dictionary in alerts:
		if now_ms - int(a["ms"]) < MERGE_MS and Vector2(x, z).distance_to(Vector2(a["x"], a["z"])) < MERGE_M:
			a["ms"] = now_ms   # the same fight: keep it fresh, no new alert
			a["building"] = bool(a["building"]) or building
			return false
	alerts.append({"x": x, "z": z, "ms": now_ms, "building": building})
	if alerts.size() > KEEP:
		alerts.pop_front()
	_cycle = 0
	return true


## The alerts the minimap should ping now.
func pings(now_ms: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a: Dictionary in alerts:
		if now_ms - int(a["ms"]) < PING_MS:
			out.append(a)
	return out


func has_fresh(now_ms: int) -> bool:
	return not alerts.is_empty() and now_ms - int(alerts[-1]["ms"]) < FRESH_MS


## Where the camera should jump: the newest alert, then older ones on each
## further call. Null when there are none.
func next_jump() -> Variant:
	if alerts.is_empty():
		return null
	var a: Dictionary = alerts[alerts.size() - 1 - (_cycle % alerts.size())]
	_cycle += 1
	return Vector3(float(a["x"]), 0.0, float(a["z"]))
