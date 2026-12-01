class_name ControlGroups
extends RefCounted
## Control groups 1–9 (P1-23): Ctrl+N stores the selection, N recalls it,
## Shift+N adds the group to the selection, and pressing N twice quickly
## jumps the camera to the group. Ctrl+A selects the whole army (P4-09,
## army_ids()). Pure logic, so it is easy to test; the SelectionController
## feeds it key presses and reads the results.

const DOUBLE_TAP_MS: int = 350

var _groups: Dictionary[int, Array] = {}
var _last_group: int = 0
var _last_ms: int = -100000


## Stores `ids` as group n (1–9), replacing what was there.
func assign(n: int, ids: Array[int]) -> void:
	var copy: Array[int] = ids.duplicate()
	copy.sort()
	_groups[n] = copy


## Group n without entities that no longer exist in `world`.
func members(n: int, world: SimWorld) -> Array[int]:
	var out: Array[int] = []
	for id: int in _groups.get(n, []):
		if world.entities.has(id):
			out.append(id)
	return out


## Records a recall of group n at time now_ms and reports whether it was a
## double tap (the same group within DOUBLE_TAP_MS), which jumps the camera.
func recall(n: int, now_ms: int) -> bool:
	var double: bool = n == _last_group and now_ms - _last_ms <= DOUBLE_TAP_MS
	_last_group = n
	_last_ms = now_ms
	return double


func has_group(n: int) -> bool:
	return not (_groups.get(n, []) as Array).is_empty()


## Average ground position of the group's living members, in meters
## (Godot x/z), or null if none are left.
func center(n: int, world: SimWorld) -> Variant:
	var ids: Array[int] = members(n, world)
	if ids.is_empty():
		return null
	var sx: float = 0.0
	var sz: float = 0.0
	for id: int in ids:
		var e: SimEntity = world.entities[id]
		sx += Fx.to_float(e.x)
		sz += Fx.to_float(e.y)
	return Vector3(sx / ids.size(), 0.0, sz / ids.size())


## Handles a number-key press for `selection`. Returns true if it used it.
func handle_key(key: InputEventKey, selection: SelectionController) -> bool:
	if not key.pressed or key.echo:
		return false
	var ctrl: bool = key.ctrl_pressed or key.meta_pressed
	if key.physical_keycode == KEY_A and ctrl:
		selection.select_ids(army_ids(selection.runner.world, selection.local_player_id), key.shift_pressed)
		return true
	if key.physical_keycode == KEY_Q and ctrl:   # the army on screen (P4-22)
		selection.select_ids(on_screen(selection, army_ids(selection.runner.world, selection.local_player_id)), key.shift_pressed)
		return true
	if key.physical_keycode == KEY_W and ctrl:   # every unit of the selected types, map-wide (P4-22)
		selection.select_ids(same_types(selection.runner.world, selection.local_player_id, selection.selected))
		return true
	if key.physical_keycode == KEY_F and ctrl and not selection.selected.is_empty():   # follow (P4-22)
		selection.rts_camera.follow_target = selection.game_view.get_view(selection.selected[0])
		return true
	var n: int = group_for_key(key.physical_keycode)
	if n == 0:
		return false
	use_group(n, key.ctrl_pressed or key.meta_pressed, key.shift_pressed, selection, Time.get_ticks_msec())
	return true


## Ctrl: store the selection as group n. Shift: add group n to the selection.
## Neither: select group n, and jump the camera to it on a double tap.
func use_group(n: int, store: bool, add: bool, selection: SelectionController, now_ms: int) -> void:
	var world: SimWorld = selection.runner.world
	if store:
		assign(n, selection.selected)
		return
	var ids: Array[int] = members(n, world)
	if ids.is_empty():
		return
	selection.select_ids(ids, add)
	if recall(n, now_ms) and not add:
		var c: Variant = center(n, world)
		if c != null:
			selection.rts_camera.focus_on(c)


## 1–9 for the number keys (top row and keypad), 0 for anything else.
static func group_for_key(keycode: Key) -> int:
	if keycode >= KEY_1 and keycode <= KEY_9:
		return keycode - KEY_0
	if keycode >= KEY_KP_1 and keycode <= KEY_KP_9:
		return keycode - KEY_KP_0
	return 0


## Every combat unit `player` has on the map (P4-09: Ctrl+A or the touch
## bar's Army button): armed units that move, not inside a building, not
## timed or launched (strikes, decoys' sensors). Builders and trucks stay out.
static func army_ids(world: SimWorld, player: int) -> Array[int]:
	var out: Array[int] = []
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.player_id == player and not e.dead and e.mover != null and not e.weapons.is_empty() \
				and e.inside_id == 0 and e.ttl == 0 and not e.sensor and e.strike == null:
			out.append(id)
	return out


## The ids among `ids` whose views are on the screen.
static func on_screen(selection: SelectionController, ids: Array[int]) -> Array[int]:
	var out: Array[int] = []
	var cam: Camera3D = selection.rts_camera.camera
	var rect: Rect2 = selection.get_viewport().get_visible_rect() if selection.is_inside_tree() else Rect2()
	for id: int in ids:
		var v: UnitView = selection.game_view.get_view(id)
		if v == null or not v.visible or cam == null or cam.is_position_behind(v.global_position):
			continue
		if rect.has_point(cam.unproject_position(v.global_position)):
			out.append(id)
	return out


## Every unit of the player's of the same types as `selected` (buildings
## aren't included), in id order.
static func same_types(world: SimWorld, player: int, selected: Array[int]) -> Array[int]:
	var types: Dictionary[String, bool] = {}
	for id: int in selected:
		var e: SimEntity = world.get_entity(id)
		if e != null and e.building == null:
			types[e.def_id] = true
	var out: Array[int] = []
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.player_id == player and not e.dead and e.inside_id == 0 and types.has(e.def_id):
			out.append(id)
	return out

