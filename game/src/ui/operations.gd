class_name Operations
extends RefCounted
## Operations (P4-04b): short campaigns of scripted missions, listed in
## game/data/operations.json; each mission is a scenario with a "mission"
## block. Progress is how many missions of each operation are won, saved in
## user://operations.json. UI side only.

const DATA_PATH: String = "res://data/operations.json"
const SAVE_PATH: String = "user://operations.json"

## Where progress is kept (tests point it elsewhere).
static var save_path: String = SAVE_PATH


static func all() -> Array:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) if FileAccess.file_exists(DATA_PATH) else null
	return (d as Dictionary).get("operations", []) if d is Dictionary else []


## How many missions of an operation are won.
static func won(op_id: String) -> int:
	return int(_load().get(op_id, 0))


## Called when the player wins mission `step` (0-based) of an operation: it
## counts only if it was the next one.
static func record_win(op_id: String, step: int) -> void:
	var d: Dictionary = _load()
	if step == int(d.get(op_id, 0)):
		d[op_id] = step + 1
		var f := FileAccess.open(save_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(d))


static func reset(op_id: String) -> void:
	var d: Dictionary = _load()
	d.erase(op_id)
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


static func _load() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	return d if d is Dictionary else {}


## The scenario for mission `step` of an operation, tagged so the end of the
## match can record a win.
static func scenario(content: ContentDb, op: Dictionary, step: int) -> Dictionary:
	var sc: Dictionary = (content.scenarios.get(str((op["missions"] as Array)[step]), {}) as Dictionary).duplicate(true)
	sc["operation"] = op["id"]
	sc["operation_step"] = step
	return sc
