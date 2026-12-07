class_name EventEffects
extends RefCounted
## What hits and deaths look like (effects pass 2, P4-11/P4-12), split out of
## GameView.play_events:
## - a hit without splash: a small flash and sparks;
## - a blast: a fireball scaled to its splash, smoke, a scorch mark, and
##   debris and a shockwave ring when it's big;
## - infantry: a small puff (the soldier plays its fall, UnitView);
## - a vehicle: a fireball, debris, a smoke column, a scorch mark and a
##   shockwave (its wreck then burns, DamageFx.burn_wreck);
## - a building: blasts going off across its footprint over about a second,
##   a dust cloud, debris, a shockwave and a large scorch mark.

const BIG_BLAST_M: float = 4.0   ## splash radius from which blasts throw debris and a ring
const GIANT_BLAST_M: float = 10.0   ## superweapon-sized: a column, a flash, a wide ring (P4-13)
const TARGET_SECONDS: float = 10.0  ## how long a superweapon's aim point pulses


static func hit(gv: GameView, ev: Dictionary) -> void:
	var at := Vector3(Fx.to_float(ev["x"]), 0.0, Fx.to_float(ev["y"]))
	var ground: float = gv._ground(at.x, at.z)
	var radius_m: float = Fx.to_float(ev["radius"])
	var air: float = gv.air_lift_at(at.x, at.z)
	if air > 0.0:   # an aircraft or drone up in the air (P4-12b): no scorch on the ground
		gv.effects.play(CombatEffects.Kind.EXPLOSION, at + Vector3(0.0, ground + air + 0.8, 0.0), clampf(0.35 + radius_m * 0.2, 0.35, 1.2))
		gv.effects.play(CombatEffects.Kind.SPARKS, at + Vector3(0.0, ground + air + 0.8, 0.0), 0.8)
		return
	if radius_m <= 0.0:
		gv.effects.play(CombatEffects.Kind.EXPLOSION, at + Vector3(0.0, ground + 0.8, 0.0), 0.35)
		gv.effects.play(CombatEffects.Kind.SPARKS, at + Vector3(0.0, ground + 0.8, 0.0), 0.8)
		return
	var size: float = clampf(0.5 + radius_m * 0.3, 0.5, 3.5)
	gv.effects.play(CombatEffects.Kind.EXPLOSION, at + Vector3(0.0, ground + 0.6, 0.0), size)
	gv.effects.play(CombatEffects.Kind.SMOKE, at + Vector3(0.0, ground + 0.5, 0.0), size * 0.6)
	gv.marks.scorch(Vector3(at.x, ground, at.z), radius_m * 0.6)
	if radius_m >= BIG_BLAST_M:
		gv.effects.play(CombatEffects.Kind.DEBRIS, at + Vector3(0.0, ground + 0.5, 0.0), 0.8)
		gv.marks.ring(Vector3(at.x, ground, at.z), radius_m)
	if radius_m >= GIANT_BLAST_M:
		_giant(gv, at, ground, radius_m)
		return
	gv.sounds.play_at("explosion_small", at)


## A superweapon-sized blast: a huge fireball, a second wide ring, a rising
## smoke column that lingers, and a white flash on the screen.
static func _giant(gv: GameView, at: Vector3, ground: float, radius_m: float) -> void:
	gv.effects.play(CombatEffects.Kind.DEATH, at + Vector3(0.0, ground + 2.0, 0.0), clampf(radius_m * 0.35, 3.0, 6.0))
	gv.effects.play(CombatEffects.Kind.SPARKS, at + Vector3(0.0, ground + 1.0, 0.0), 3.0)
	gv.effects.play(CombatEffects.Kind.DEBRIS, at + Vector3(0.0, ground + 1.0, 0.0), 2.0)
	gv.marks.ring(Vector3(at.x, ground, at.z), radius_m * 1.7)
	gv.marks.column(Vector3(at.x, ground + 2.0, at.z), clampf(radius_m * 0.3, 2.5, 5.0), 8.0)
	gv.flash()
	gv.sounds.play_at("explosion_huge", at)


## Everyone sees where a superweapon will land, as soon as it's launched.
static func superweapon_fired(gv: GameView, ev: Dictionary) -> void:
	var at := Vector3(Fx.to_float(ev["x"]), 0.0, Fx.to_float(ev["y"]))
	gv.marks.target(Vector3(at.x, gv._ground(at.x, at.z), at.z), 12.0, TARGET_SECONDS)


static func died(gv: GameView, ev: Dictionary) -> void:
	var at := Vector3(Fx.to_float(ev["x"]), 0.0, Fx.to_float(ev["y"]))
	var ground: float = gv._ground(at.x, at.z)
	var content: ContentDb = gv.content
	var unit: UnitDef = content.get_unit(str(ev["def_id"])) if content != null else null
	var building: BuildingDef = content.get_building(str(ev["def_id"])) if content != null and unit == null else null
	if unit != null and unit.is_infantry():
		gv.effects.play(CombatEffects.Kind.EXPLOSION, at + Vector3(0.0, ground + 0.8, 0.0), 0.4)
		gv.effects.play(CombatEffects.Kind.DUST, at + Vector3(0.0, ground + 0.3, 0.0), 0.6)
		return
	if building != null:
		_collapse(gv, at, ground, building)
		return
	if unit != null and unit.flying:
		return   # it bursts in the air and crashes (GameView, Wreck: P4-12b)
	var lift: Vector3 = Vector3(0.0, ground + 0.9, 0.0)
	gv.effects.play(CombatEffects.Kind.DEATH, at + lift, 1.0)
	gv.effects.play(CombatEffects.Kind.DEBRIS, at + lift, 1.0)
	gv.effects.play(CombatEffects.Kind.SMOKE, at + lift, 1.2)
	gv.effects.play(CombatEffects.Kind.SPARKS, at + lift, 1.2)
	gv.marks.scorch(Vector3(at.x, ground, at.z), 2.2)
	gv.marks.ring(Vector3(at.x, ground, at.z), 3.0)
	gv.sounds.play_at("explosion_large", at)


## A building goes up in stages across its footprint, then a dust cloud.
static func _collapse(gv: GameView, at: Vector3, ground: float, def: BuildingDef) -> void:
	var half: float = maxf(def.footprint_w, def.footprint_h) * SimMap.CELL_CM / 200.0
	var spots: Array[Vector3] = [Vector3(-half * 0.5, 0.0, -half * 0.4), Vector3(half * 0.45, 0.0, half * 0.3),
		Vector3(0.0, 0.0, 0.0), Vector3(half * 0.3, 0.0, -half * 0.5)]
	var big: float = clampf(half * 0.35, 1.2, 3.0)
	gv.sounds.play_at("explosion_large", at)
	gv.marks.ring(Vector3(at.x, ground, at.z), half * 1.6)
	gv.marks.scorch(Vector3(at.x, ground, at.z), half * 1.2)
	if not gv.is_inside_tree():
		for s: Vector3 in spots:
			gv.effects.play(CombatEffects.Kind.DEATH, at + s + Vector3(0.0, ground + 1.5, 0.0), big)
		return
	var t: Tween = gv.create_tween()
	for i: int in spots.size():
		var s: Vector3 = spots[i]
		t.tween_callback(func() -> void:
			gv.effects.play(CombatEffects.Kind.DEATH, at + s + Vector3(0.0, ground + 1.5, 0.0), big)
			gv.effects.play(CombatEffects.Kind.DEBRIS, at + s + Vector3(0.0, ground + 1.0, 0.0), 1.2))
		t.tween_interval(0.25)
	t.tween_callback(func() -> void:
		gv.effects.play(CombatEffects.Kind.SMOKE, at + Vector3(0.0, ground + 1.0, 0.0), big * 1.6)
		gv.effects.play(CombatEffects.Kind.DUST, at + Vector3(0.0, ground + 0.5, 0.0), big * 1.8)
		gv.sounds.play_at("explosion_large", at))
