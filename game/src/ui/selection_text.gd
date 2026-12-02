class_name SelectionText
extends RefCounted
## The selection panel's text (split out of Hud on 2026-11-27): one entity's name,
## health, rank, queue and garrison, or a count per type for a group.


## The selection's picture (its build icon, rendered in Blender) when every
## selected entity is of one type, else null (P4-21).
static func portrait(world: SimWorld, selected: Array[int]) -> Texture2D:
	if selected.is_empty() or world.content == null:
		return null
	var first: SimEntity = world.get_entity(selected[0])
	if first == null:
		return null
	for id: int in selected:
		var e: SimEntity = world.get_entity(id)
		if e == null or e.def_id != first.def_id:
			return null
	var unit: UnitDef = world.content.get_unit(first.def_id)
	var building: BuildingDef = world.content.get_building(first.def_id) if unit == null else null
	var path: String = unit.icon_path if unit != null else (building.icon_path if building != null else "")
	return load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null


static func describe(world: SimWorld, selected: Array[int]) -> String:
	if selected.is_empty():
		return ""
	if selected.size() == 1:
		var e: SimEntity = world.get_entity(selected[0])
		if e == null:
			return ""
		var text: String = Loc.t("%s   %d / %d hp") % [name_of(world, e.def_id), e.hp, e.max_hp]
		if e.vet_rank > 0:
			text += "   veteran " + "*".repeat(e.vet_rank)
		if e.building != null:
			if not e.building.built:
				text += Loc.t("   building %d%%") % ((100 * e.building.progress) / maxi(1, e.building.total))
			elif not e.building.queue.is_empty():
				var def: UnitDef = world.content.get_unit(e.building.queue[0])
				var pct: int = (100 * e.building.queue_progress) / maxi(1, def.build_ticks if def != null else 1)
				text += Loc.t("\nQueue: %s (%d%%)%s") % [name_of(world, e.building.queue[0]), pct,
					Loc.t(" + %d more") % (e.building.queue.size() - 1) if e.building.queue.size() > 1 else ""]
		if e.interop:
			text += "   mixed group: faster reload"
		if e.gatherer != null and e.gatherer.carried > 0:
			text += Loc.t("   carrying %d") % e.gatherer.carried
		if e.supply != null:
			text = Loc.t("Supply site   %d credits left") % e.supply.remaining
		if e.garrison != null:
			text += Loc.t("\nInside: %d / %d") % [e.garrison.occupants.size(), e.garrison.capacity]
		if e.building != null and e.building.bridge:
			text += Loc.t("\nCollapsed: builders can repair it (open again at %d%%)") % BridgeSystem.REOPEN_PERCENT \
				if e.building.collapsed else "\nAttack order (A, then click it) to destroy it"
		if e.building != null and e.building.capture_ticks > 0:
			var b: SimBuilding = e.building
			text += "\n%s" % ("Neutral: infantry can capture it" if e.player_id == 0 else "Captured")
			if b.capture_player != 0:
				text += Loc.t("   capturing %d%%") % ((100 * b.capture_progress) / b.capture_ticks)
		return text
	var counts: Dictionary[String, int] = {}
	for id: int in selected:
		var e: SimEntity = world.get_entity(id)
		if e != null:
			counts[e.def_id] = counts.get(e.def_id, 0) + 1
	var parts: PackedStringArray = []
	for def_id: String in counts:
		parts.append("%dx %s" % [counts[def_id], name_of(world, def_id)])
	var mixed: int = 0
	for id: int in selected:
		var e: SimEntity = world.get_entity(id)
		if e != null and e.interop:
			mixed += 1
	return Loc.t("%d selected: %s%s") % [selected.size(), ", ".join(parts),
		Loc.t("\n%d in mixed groups: faster reload") % mixed if mixed > 0 else ""]


static func name_of(world: SimWorld, def_id: String) -> String:
	if world.content == null:
		return def_id
	var u: UnitDef = world.content.get_unit(def_id)
	if u != null:
		return Loc.t(u.name)   # P3-18
	var b: BuildingDef = world.content.get_building(def_id)
	return Loc.t(b.name) if b != null else def_id
