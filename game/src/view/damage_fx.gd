class_name DamageFx
extends Node
## Damage you can see (P4-12): vehicles, aircraft and buildings smoke below
## half health and burn below a quarter; the smoke and fire ride on the unit's
## view and go when it's repaired or destroyed. Wrecks burn for a while.
## Strike missiles and jets from powers trail smoke. Moving ground vehicles
## kick up dust. Infantry and drones are too small for any of it. A cap keeps
## a huge battle within the phone budget. View only.

const SMOKE_BELOW: float = 0.5
const FIRE_BELOW: float = 0.25
const MAX_EMITTERS: int = 60
const DUST_EVERY: int = 18   ## frames between puffs per moving vehicle (staggered by id)
const MAX_DUST_PER_FRAME: int = 4
## Each unit is looked at every CHECK_EVERY frames (staggered by id): smoke
## needn't start the very frame a unit is hit, and 300 units every frame
## cost the view budget (perf harness, view_300).
const CHECK_EVERY: int = 4

var emitters: int = 0   ## smoke and fire emitters alive (tests, cap)
var _smoke: Dictionary[int, GPUParticles3D] = {}
var _fire: Dictionary[int, GPUParticles3D] = {}
var _trail: Dictionary[int, GPUParticles3D] = {}
var _last_pos: Dictionary[int, Vector3] = {}
var _frame: int = 0
var _saver: bool = false


func _init() -> void:
	name = "DamageFx"
	_saver = GameSettings.current().battery_saver


## Once per frame, after the views moved. `views`: entity id -> UnitView.
func update(world: SimWorld, views: Dictionary, effects: CombatEffects) -> void:
	_frame += 1
	var dust: int = 0
	for id: int in world.entity_ids:
		if (id + _frame) % CHECK_EVERY != 0:
			continue
		var e: SimEntity = world.entities[id]
		var v: UnitView = views.get(id, null)
		if v == null or e.dead or not v.visible or not _big_enough(e):
			continue
		if e.strike != null:
			_ensure(_trail, id, v, FxLook.Kind.SMOKE, 0.5, 0.0, true)
			continue
		var ratio: float = float(e.hp) / float(maxi(e.max_hp, 1))
		var building_done: bool = e.building == null or e.building.built
		var size: float = 2.2 if e.building != null else 1.0
		var top: float = v._height * (0.85 if e.building != null else 0.7)
		_toggle(_smoke, id, v, building_done and ratio < SMOKE_BELOW, FxLook.Kind.SMOKE, size, top)
		_toggle(_fire, id, v, building_done and ratio < FIRE_BELOW, FxLook.Kind.FIRE, size * 0.8, top * 0.8)
		if e.mover != null and not e.mover.flying and e.building == null and dust < MAX_DUST_PER_FRAME \
				and (_frame / CHECK_EVERY + id) % (DUST_EVERY / CHECK_EVERY) == 0:
			var was: Vector3 = _last_pos.get(id, v.position)
			_last_pos[id] = v.position
			if was.distance_squared_to(v.position) > 0.04:
				effects.play(CombatEffects.Kind.DUST, v.position + Vector3(0.0, 0.3, 0.0), 0.8)
				dust += 1
	if _frame % CHECK_EVERY != 0:
		return
	# Views that went away took their emitters with them.
	for table: Dictionary in [_smoke, _fire, _trail]:
		for id: int in table.keys():
			if not views.has(id) or not is_instance_valid(table[id]):
				table.erase(id)
				emitters -= 1
	for id: int in _last_pos.keys():
		if not views.has(id):
			_last_pos.erase(id)


## A destroyed vehicle or building keeps burning on its wreck for a while.
func burn_wreck(v: UnitView, building: bool) -> void:
	var size: float = 2.4 if building else 1.1
	var fire: GPUParticles3D = FxLook.loop(FxLook.Kind.FIRE, size, _saver)
	var smoke: GPUParticles3D = FxLook.loop(FxLook.Kind.SMOKE, size * 1.3, _saver)
	for p: GPUParticles3D in [fire, smoke]:
		p.position = Vector3(0.0, v._height * (0.25 if building else 0.5), 0.0)   # buildings collapse (P4-12b)
		v.fx_parent().add_child(p)   # flyers: on the falling model
	if v.is_inside_tree():
		var t: Tween = v.create_tween()
		t.tween_interval(UnitView.WRECK_SECONDS * 0.6)
		t.tween_callback(func() -> void: fire.emitting = false)
		t.tween_interval(UnitView.WRECK_SECONDS * 0.3)
		t.tween_callback(func() -> void: smoke.emitting = false)


func smoking(id: int) -> bool:
	return _smoke.has(id)


func burning(id: int) -> bool:
	return _fire.has(id)


static func _big_enough(e: SimEntity) -> bool:
	return e.armor_class != "infantry" and e.drone == null and e.sensor == false and e.supply == null


func _toggle(table: Dictionary, id: int, v: UnitView, on: bool, kind: int, size: float, height: float) -> void:
	if on:
		_ensure(table, id, v, kind, size, height, false)
	elif table.has(id):
		(table[id] as Node).queue_free()   # repaired
		table.erase(id)
		emitters -= 1


func _ensure(table: Dictionary, id: int, v: UnitView, kind: int, size: float, height: float, trail: bool) -> void:
	if table.has(id) or emitters >= MAX_EMITTERS:
		return
	var p: GPUParticles3D = FxLook.trail(_saver) if trail else FxLook.loop(kind, size, _saver)
	p.position = Vector3(0.0, height, 0.0)
	v.fx_parent().add_child(p)   # flyers: on the model up in the air (P4-12b)
	table[id] = p
	emitters += 1
