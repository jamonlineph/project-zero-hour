class_name UnitHints
extends RefCounted
## The "strong against / weak to" line in a unit's build tooltip (P4-09, a
## genre staple), worked out from the damage table so it stays true when the
## numbers change. UI only.

## A weapon at least this effective (percent) counts as strong against a class.
const STRONG: int = 100
## Damage types at least this effective against the unit count as a threat.
const THREAT: int = 100


## Display names of the armor classes, in the damage table's order.
static func class_name_of(armor_class: String) -> String:
	match armor_class:
		"infantry":
			return Loc.t("infantry")
		"light_vehicle":
			return Loc.t("light vehicles")
		"heavy_armor":
			return Loc.t("tanks")
		"aircraft":
			return Loc.t("aircraft")
		"drone":
			return Loc.t("drones")
		"structure":
			return Loc.t("buildings")
	return armor_class


## Plain names of the damage types, as threats.
static func threat_name(damage_type: String) -> String:
	match damage_type:
		"small_arms":
			return Loc.t("rifles and machine guns")
		"autocannon":
			return Loc.t("autocannons")
		"anti_tank":
			return Loc.t("anti-tank weapons")
		"high_explosive":
			return Loc.t("artillery and explosives")
		"anti_air":
			return Loc.t("air defense")
		"counter_drone":
			return Loc.t("counter-drone weapons")
		"thermobaric":
			return Loc.t("thermobaric weapons")
	return ""


## The armor classes `def`'s weapons hit hard, in the damage table's order.
static func strong_against(content: ContentDb, def: UnitDef) -> Array[String]:
	var out: Array[String] = []
	var matrix: DamageMatrix = content.damage_matrix
	for armor: String in matrix.armor_classes:
		for w: WeaponDef in def.weapons:
			if w != null and DamageMatrix.can_target(w.targets, armor) and matrix.percent(w.damage_type, armor) >= STRONG:
				out.append(armor)
				break
	return out


## The damage types that hurt `def` most (at least THREAT percent), worst first.
static func weak_to(content: ContentDb, def: UnitDef) -> Array[String]:
	var found: Array[Array] = []   # [percent, order, damage type]
	var matrix: DamageMatrix = content.damage_matrix
	var types: Array[String] = ["small_arms", "autocannon", "anti_tank", "high_explosive", "anti_air", "counter_drone", "thermobaric"]
	for i: int in types.size():
		var p: int = matrix.percent(types[i], def.armor_class)
		if p >= THREAT:
			found.append([p, i, types[i]])
	found.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
	var out: Array[String] = []
	for f: Array in found:
		out.append(str(f[2]))
	return out


## "Strong against: tanks, buildings. Weak to: anti-tank weapons." or "" for
## an unarmed unit with no clear threat.
static func text(content: ContentDb, def: UnitDef) -> String:
	var parts: Array[String] = []
	var strong: Array[String] = []
	for a: String in strong_against(content, def):
		strong.append(class_name_of(a))
	if not strong.is_empty():
		parts.append(Loc.t("Strong against: %s.") % ", ".join(strong))
	var weak: Array[String] = []
	for t: String in weak_to(content, def):
		weak.append(threat_name(t))
	if not weak.is_empty():
		parts.append(Loc.t("Weak to: %s.") % ", ".join(weak))
	return " ".join(parts)
