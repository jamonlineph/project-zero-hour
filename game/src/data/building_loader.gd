class_name BuildingLoader
extends RefCounted
## Loads building JSON into ContentDb (split out of ContentDb on 2026-11-28,
## when superweapons, P3-03, added limits, rank requirements and abilities).


static func load_building(db: ContentDb, path: String) -> void:
	var parsed: Variant = db.read_json(path)
	if not parsed is Dictionary:
		db.errors.append("%s: expected a JSON object" % path)
		return
	var src: Dictionary = parsed
	var b := BuildingDef.new()
	b.id = db.req_string(src, "id", path)
	b.faction = db.req_string(src, "faction", path)
	b.name = db.req_string(src, "name", path)
	b.armor_class = str(src.get("armor_class", "structure"))
	b.max_hp = db.req_int(src, "max_hp", path, 1)
	b.cost = db.req_int(src, "cost", path, 0)
	var fp: Variant = src.get("footprint_cells", [])
	if fp is Array and (fp as Array).size() == 2:
		b.footprint_w = maxi(1, int(fp[0]))
		b.footprint_h = maxi(1, int(fp[1]))
	else:
		db.errors.append("%s: 'footprint_cells' must be [w, h]" % path)
	b.build_ticks = ContentDb.ms_to_ticks(db.req_int(src, "build_time_ms", path, 1))
	b.power = int(src.get("power", 0))
	if src.has("vision_cm"):
		b.vision = Fx.from_ratio(db.req_int(src, "vision_cm", path, 0), 100)
	b.requires = db.string_list(src, "requires", path)
	b.produces = db.string_list(src, "produces", path)
	b.dropoff = bool(src.get("dropoff", false))
	b.free_unit = str(src.get("free_unit", ""))
	b.garrison_capacity = int(src.get("garrison_capacity", 0))
	for weapon_id: Variant in src.get("weapons", []):
		var w: WeaponDef = db.get_weapon(str(weapon_id))
		if w == null:
			db.errors.append("%s: unknown weapon '%s'" % [path, str(weapon_id)])
		else:
			b.weapons.append(w)
	b.capture_ticks = ContentDb.ms_to_ticks(int(src.get("capture_s", 0)) * 1000) if int(src.get("capture_s", 0)) > 0 else 0
	b.income = int(src.get("income_per_10s", 0))
	if src.get("income_bonus", null) is Dictionary:
		b.income_bonus_unlock = str((src["income_bonus"] as Dictionary).get("unlock", ""))
		b.income_bonus_percent = int((src["income_bonus"] as Dictionary).get("percent", 0))
	if src.has("heal_aura") and src["heal_aura"] is Dictionary:
		var ha: Dictionary = src["heal_aura"]
		b.heal_radius = Fx.from_ratio(int(ha.get("radius_cm", 0)), 100)
		b.heal_percent_per_s = int(ha.get("percent_per_s", 0))
		b.heal_classes = db.string_list(ha, "classes", path)
	b.spotter = bool(src.get("spotter", false))
	b.walkable = bool(src.get("walkable", false))
	b.blocks_vehicles = bool(src.get("blocks_vehicles", false))
	var jam: Variant = src.get("jammer", null)
	if jam is Dictionary:
		b.jam_radius = Fx.from_ratio(db.req_int(jam, "radius_cm", path, 1), 100)
		b.jam_strength = maxi(1, int((jam as Dictionary).get("strength", 1)))
	b.bridge = bool(src.get("bridge", false))
	b.stealth = bool(src.get("stealth", false))
	if src.get("mine", null) is Dictionary:
		var mine: Dictionary = src["mine"]
		b.mine_damage = int(mine.get("damage", 0))
		b.mine_damage_type = str(mine.get("damage_type", "anti_tank"))
		b.mine_trigger = Fx.from_ratio(int(mine.get("trigger_cm", 200)), 100)
		b.mine_splash = Fx.from_ratio(int(mine.get("splash_cm", 0)), 100)
	b.vehicle_build_bonus_percent = int(src.get("vehicle_build_bonus_percent", 0))
	b.procurement_percent = int(src.get("procurement_percent", 0))
	if b.procurement_percent > 0:
		b.delivery_ticks = ContentDb.ms_to_ticks(db.req_int(src, "delivery_s", path, 1) * 1000)
		b.delivery_strike = db.req_string(src, "delivery_strike", path)
	b.limit = int(src.get("limit", 0))
	b.requires_rank = int(src.get("requires_rank", 1))
	for a: Variant in src.get("abilities", []):
		var ad: AbilityDef = UnitLoader.parse_ability(db, a, path)
		if ad != null:
			b.abilities.append(ad)
	var visual: Variant = src.get("visual", {})
	if visual is Dictionary:
		b.model_path = str((visual as Dictionary).get("model", ""))
		b.icon_path = str((visual as Dictionary).get("icon", ""))
	if path.get_file().get_basename() != b.id:
		db.errors.append("%s: file name must match id '%s'" % [path, b.id])
	if (db.buildings.has(b.id) and not db.overriding) or db.units.has(b.id):   # mods may replace (P3-17)
		db.errors.append("%s: duplicate id '%s'" % [path, b.id])
	db.buildings[b.id] = b
