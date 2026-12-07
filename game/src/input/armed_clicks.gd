class_name ArmedClicks
extends RefCounted
## The click or tap that completes a pending order (split out of
## SelectionController in P3-25): attack-move, patrol, commander power, unit
## or building ability (P3-02f, P3-03), spoof and guard. UI only: every
## result is a SimCommand sent through the runner.
## Also the call to a computer ally (P3-23b): armed in power_armed as ALLY_CALL.

const ALLY_CALL: String = "@ally"
## Force-fire on the ground (P4-09): armed in power_armed too, by the "Fire
## at" button; Ctrl+right-click does it at once (ground_fire()).
const GROUND_FIRE: String = "@ground"


## Runs the pending order at `screen_pos`. Returns true if one was pending.
static func handle(sel: SelectionController, screen_pos: Vector2) -> bool:
	if sel.attack_move_armed:
		# Attack on a standing bridge or a map barrier targets it: the one way to
		# blow one (P3-11, P3-23c).
		var bridge: int = sel.pick_entity(screen_pos, func(e: SimEntity) -> bool: return BridgeSystem.order_target(e))
		if bridge != 0:
			sel.attack_move_armed = false
			sel.order_attack(bridge)
		else:
			sel.order_attack_move(screen_pos)
		return true
	if sel.patrol_armed:
		sel.order_patrol(screen_pos)
		return true
	if sel.power_armed != "":
		var power: String = sel.power_armed
		sel.power_armed = ""
		var at: Variant = sel.rts_camera.screen_to_ground(screen_pos)
		if at != null:
			var x: int = Fx.from_float((at as Vector3).x)
			var y: int = Fx.from_float((at as Vector3).z)
			if power == GROUND_FIRE:
				sel.runner.submit(SimCommand.make_attack_ground(sel.selected, x, y))
				sel.game_view.show_move_marker(at)
			else:
				sel.runner.submit(SimCommand.make_ally_call(x, y) if power == ALLY_CALL else SimCommand.make_use_power(power, x, y))
		return true
	if sel.ability_armed != "":
		_ability(sel, screen_pos)
		return true
	if sel.spoof_armed:
		sel.spoof_armed = false
		var ground: Variant = sel.rts_camera.screen_to_ground(screen_pos)
		if ground != null and not sel.selected.is_empty():
			var p: Vector3 = ground
			sel.runner.submit(SimCommand.make_spoof(sel.selected, Fx.from_float(p.x), Fx.from_float(p.z)))
		return true
	if sel.guard_armed:
		sel.guard_armed = false
		var ward: int = sel.pick_own_entity(screen_pos)
		if ward != 0:
			sel.order_guard(ward)
		return true
	return false


## An armed ability: the ground point and, if there is one under the
## pointer, the enemy building there (for "disable").
static func _ability(sel: SelectionController, screen_pos: Vector2) -> void:
	var ability: String = sel.ability_armed
	sel.ability_armed = ""
	var ground: Variant = sel.rts_camera.screen_to_ground(screen_pos)
	if ground == null or sel.selected.is_empty():
		return
	var target: int = sel.pick_entity(screen_pos, func(e: SimEntity) -> bool:
		return e.building != null and e.player_id != sel.local_player_id and e.player_id != 0)
	var p: Vector3 = ground
	sel.runner.submit(SimCommand.make_use_ability(sel.selected, ability, Fx.from_float(p.x), Fx.from_float(p.z), target))


## The selection's area weapons shell the ground point under the pointer
## (Ctrl+right-click, P4-09).
static func ground_fire(sel: SelectionController, screen_pos: Vector2) -> void:
	var at: Variant = sel.rts_camera.screen_to_ground(screen_pos)
	if at == null or sel.selected.is_empty():
		return
	var p: Vector3 = at
	sel.runner.submit(SimCommand.make_attack_ground(sel.selected, Fx.from_float(p.x), Fx.from_float(p.z)))
	sel.game_view.show_move_marker(p)
