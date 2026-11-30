class_name SmartOrder
extends RefCounted
## The right-click / tap order (split out of SelectionController in P4-09).
## UI only: every result is a SimCommand sent through the runner.

## Right-click / tap on a point for the selection. In order of preference:
## attack a visible enemy there; send gatherers to a supply site; send
## builders to finish or repair one of our buildings; send infantry into a
## building they can garrison (P3-05); set the rally point when only
## buildings are selected; otherwise move. Infantry capture a neutral or
## enemy capturable building instead of attacking it (P3-08a). With Shift
## (or the Queue toggle) moves and attacks join each unit's route (P4-09).
static func at(sel: SelectionController, screen_pos: Vector2) -> void:
	var prize: int = sel.pick_entity(screen_pos, func(e: SimEntity) -> bool:
		return e.building != null and e.building.capture_ticks > 0 and e.player_id != sel.local_player_id)
	if prize != 0 and sel.selected_any(func(e: SimEntity) -> bool: return e.armor_class == "infantry"):
		sel.runner.submit(SimCommand.make_capture(sel.selected, prize))
		return
	var enemy: int = sel.pick_unit(screen_pos, false)
	if enemy != 0:
		sel.order_attack(enemy)
		return
	var shelter: int = sel.pick_entity(screen_pos, func(e: SimEntity) -> bool:
		return e.garrison != null and e.garrison.has_room() and (e.player_id == 0 or e.player_id == sel.local_player_id))
	if shelter != 0 and sel.selected_any(func(e: SimEntity) -> bool: return e.armor_class == "infantry"):
		sel.runner.submit(SimCommand.make_garrison(sel.selected, shelter))
		return
	var site: int = sel.pick_entity(screen_pos, func(e: SimEntity) -> bool: return e.supply != null)
	if site != 0 and sel.selected_any(func(e: SimEntity) -> bool: return e.gatherer != null):
		sel.runner.submit(SimCommand.make_gather(sel.selected, site))
		return
	var own_building: int = sel.pick_entity(screen_pos, func(e: SimEntity) -> bool:   # or a damaged bridge (P3-11)
		return e.building != null and (e.player_id == sel.local_player_id or (e.building.bridge and e.hp < e.max_hp)))
	if own_building != 0 and sel.selected_any(func(e: SimEntity) -> bool: return e.builder != null):
		sel.runner.submit(SimCommand.make_repair(sel.selected, own_building))
		return
	if not sel.selected.is_empty() and not sel.selected_any(func(e: SimEntity) -> bool: return e.mover != null):
		sel.order_rally(screen_pos)
		return
	sel.order_move(screen_pos)
