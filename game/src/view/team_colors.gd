class_name TeamColors
extends RefCounted
## Player colors for the view layer. Models mark recolorable parts with a
## material named "team_color" (docs/04-art-pipeline.md). Eight colors
## (P4-24): players may pick one (a scenario player's "color", a slot 1-8,
## from the skirmish menu); the others take the free slots in player order
## (assign). Without a choice, player n has slot n.

const TEAM_MATERIAL_NAME: String = "team_color"

const DEFAULTS: Dictionary = {
	0: Color(0.75, 0.75, 0.75),   # neutral
	1: Color(0.16, 0.47, 0.95),   # player 1: blue
	2: Color(0.90, 0.24, 0.20),   # player 2: red
	3: Color(0.95, 0.80, 0.20),   # player 3: yellow
	4: Color(0.30, 0.80, 0.40),   # player 4: green
	5: Color(0.96, 0.55, 0.14),   # orange
	6: Color(0.62, 0.36, 0.86),   # purple
	7: Color(0.20, 0.78, 0.80),   # teal
	8: Color(0.93, 0.46, 0.70),   # pink
}
## The slots' names in the skirmish menu (Loc.t'd there).
const NAMES: Array[String] = ["Blue", "Red", "Yellow", "Green", "Orange", "Purple", "Teal", "Pink"]


## Okabe-Ito colors: told apart with the common kinds of color blindness
## (P3-20, the "Colorblind-safe team colors" setting).
const COLORBLIND: Dictionary = {
	0: Color(0.75, 0.75, 0.75),
	1: Color(0.0, 0.45, 0.70),    # blue
	2: Color(0.90, 0.62, 0.0),    # orange
	3: Color(0.80, 0.47, 0.65),   # reddish purple
	4: Color(0.0, 0.62, 0.45),    # bluish green
	5: Color(0.84, 0.37, 0.0),    # vermillion
	6: Color(0.34, 0.71, 0.91),   # sky blue
	7: Color(0.94, 0.89, 0.26),   # yellow
	8: Color(0.92, 0.92, 0.92),   # white
}

## Set from GameSettings.colorblind_colors.
static var colorblind: bool = false


## Each player's color slot for the current match (assign); others use their number.
static var slots: Dictionary[int, int] = {}


static func for_player(player_id: int) -> Color:
	var slot: int = slots.get(player_id, player_id) if player_id != 0 else 0
	return (COLORBLIND if colorblind else DEFAULTS).get(slot, Color.WHITE)


## Sets the match's colors from its scenario players: the slot each chose
## ("color"), then the free slots in player order, own number first.
static func assign(players: Array) -> void:
	slots.clear()
	var used: Dictionary[int, bool] = {}
	for p: Variant in players:
		var d: Dictionary = p
		var slot: int = int(d.get("color", 0))
		if slot >= 1 and slot <= NAMES.size() and not used.has(slot):
			slots[int(d.get("id", 0))] = slot
			used[slot] = true
	for p: Variant in players:
		var id: int = int((p as Dictionary).get("id", 0))
		if id <= 0 or slots.has(id):
			continue
		var slot: int = id if id <= NAMES.size() and not used.has(id) else 0
		for s: int in range(1, NAMES.size() + 1):
			if slot != 0:
				break
			if not used.has(s):
				slot = s
		slots[id] = slot if slot != 0 else id
		used[slots[id]] = true


## Recolors every surface whose material is named "team_color" under `root`.
static func apply(root: Node, color: Color) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i: int in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(i)
			if mat is BaseMaterial3D and mat.resource_name == TEAM_MATERIAL_NAME:
				var tinted := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				tinted.albedo_color = color
				mi.set_surface_override_material(i, tinted)
