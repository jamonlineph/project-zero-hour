class_name MapHistory
extends RefCounted
## Undo and redo for the map editor (P3-16): snapshots of the map (its
## map.json) taken before each edit that changes something. A new edit
## clears what could be redone. Keeps the last MAX_STEPS edits.

const MAX_STEPS: int = 50

var _undo: Array[String] = []   ## JSON snapshots, oldest first
var _redo: Array[String] = []


## The map as it is now, to hand to `record` after an edit.
static func snapshot(doc: MapDoc) -> String:
	return JSON.stringify(doc.to_json(), "", false)


## Call after an edit with the snapshot taken before it. Does nothing if the
## edit changed nothing (a fifth start, erasing empty ground).
func record(before: String, doc: MapDoc) -> void:
	if before == snapshot(doc):
		return
	_undo.append(before)
	if _undo.size() > MAX_STEPS:
		_undo.pop_front()
	_redo.clear()


func can_undo() -> bool:
	return not _undo.is_empty()


func can_redo() -> bool:
	return not _redo.is_empty()


## The map before the last edit, or null if there is nothing to undo.
## `doc` is the map as it is now (kept for redo).
func undo(doc: MapDoc) -> MapDoc:
	if _undo.is_empty():
		return null
	_redo.append(snapshot(doc))
	return _restore(_undo.pop_back(), doc)


## The map again as it was before the last undo, or null.
func redo(doc: MapDoc) -> MapDoc:
	if _redo.is_empty():
		return null
	_undo.append(snapshot(doc))
	return _restore(_redo.pop_back(), doc)


func clear() -> void:
	_undo.clear()
	_redo.clear()


## The snapshot as a map, keeping editor settings that aren't part of it.
static func _restore(json: String, doc: MapDoc) -> MapDoc:
	var restored: MapDoc = MapDoc.from_json(JSON.parse_string(json))
	restored.mirror = doc.mirror
	return restored
