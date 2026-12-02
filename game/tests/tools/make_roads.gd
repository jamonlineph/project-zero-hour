extends SceneTree
## Plans the skirmish maps' roads (P4-17, RoadPlanner) and writes them as
## {map_id: [[width_m, x1, y1, ...], ...]} to the --out= file; tools/gen_roads.sh
## then puts them into each map.json as "roads_m".
## Run: godot --headless --path game --script res://tests/tools/make_roads.gd -- --out=<file>


func _initialize() -> void:
	var out_path: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
	var content := ContentDb.new()
	if out_path == "" or not content.load_all():
		printerr("make_roads: needs --out=<file> and loadable content ", ", ".join(content.errors))
		quit(1)
		return
	var result: Dictionary = {}
	var ids: Array = content.maps.keys()
	ids.sort()
	for id: Variant in ids:
		var def: MapDef = content.maps[id]
		if def.skirmish:
			result[id] = RoadPlanner.plan(content, def)
			print("make_roads: %s: %d roads" % [id, (result[id] as Array).size()])
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(result))
	f.close()
	quit(0)
