extends TestCase
# Map dressing (P4-19): rock obstacles drawn as boulders and stepped mesas
# over exactly what blocks, and towns dressed with power poles, parked and
# wrecked cars, and yard fences, kept off roads, houses and bases.

var _content: ContentDb


func _db() -> ContentDb:
	if _content == null:
		_content = ContentDb.new()
		assert_true(_content.load_all(), ", ".join(_content.errors))
	return _content


func _fog(m: MapDef) -> FogOfWar:
	var fog := FogOfWar.new()
	fog.setup(SimWorld.from_map(1, m), 1)
	return fog


func _transforms(dressing: DressingView, kind: String) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	out.assign(dressing.spots.get(kind, []))
	return out


func test_rocks_and_mesas_stand_on_every_obstacle() -> void:
	for id: String in ["old_frontier", "desert_crossroads"]:
		var m: MapDef = _db().get_map(id)
		var fog: FogOfWar = _fog(m)
		var features := MapFeaturesView.new()
		features.build(m, fog, m.height_at_m)
		var spots: Array[Transform3D] = features.rock_spots
		assert_true(features.rock_count > 0, "%s has no rocks" % id)
		assert_true(features.get_node_or_null("Boulders0") != null)
		for o: PackedInt32Array in m.obstacles_m:
			var covered: bool = false
			for t: Transform3D in spots:
				covered = covered or Rect2(o[0], o[1], o[2], o[3]).has_point(Vector2(t.origin.x, t.origin.z))
			assert_true(covered, "%s: an obstacle at %s isn't drawn" % [id, o])
		features.free()
		fog.free()


func test_boulders_are_lumpy_and_sit_on_the_ground() -> void:
	var mesh: Mesh = RockMeshes.boulder(0)
	var aabb: AABB = mesh.get_aabb()
	assert_true(absf(aabb.position.y) < 0.05, "a boulder doesn't sit on the ground")
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low: float = INF
	var high: float = 0.0
	for v: Vector3 in verts:
		if v.y > 0.3:
			var r: float = Vector2(v.x, v.z).length() / maxf(0.01, sqrt(maxf(0.0, 0.25 - pow(v.y - 0.18, 2.0))))
			low = minf(low, r)
			high = maxf(high, r)
	assert_true(high - low > 0.2, "boulders are smooth balls")
	assert_true(RockMeshes.boulder(0) == RockMeshes.boulder(RockMeshes.VARIANTS), "boulder shapes aren't shared")


func test_towns_get_poles_cars_and_fences() -> void:
	for id: String in ["riverside", "old_town"]:
		var m: MapDef = _db().get_map(id)
		var fog: FogOfWar = _fog(m)
		var dressing := DressingView.new()
		dressing.build(m, fog, m.height_at_m)
		for kind: String in ["Poles", "Wires", "Cars", "Fences"]:
			assert_true(dressing.counts.get(kind, 0) > 0, "%s has no %s" % [id, kind])
		for kind: String in ["Poles", "Cars"]:
			for t: Transform3D in _transforms(dressing, kind):
				var p := Vector2(t.origin.x, t.origin.z)
				for s: Vector2i in m.start_positions:
					assert_true(p.distance_to(Vector2(s)) >= DressingView.BASE_CLEAR_M, "%s: %s in a base" % [id, kind])
				for h: PackedInt32Array in m.civilian_buildings_m:
					assert_false(Rect2(h[0], h[1], h[2], h[3]).has_point(p), "%s: %s inside a house" % [id, kind])
		for t: Transform3D in _transforms(dressing, "Poles"):
			assert_false(PropsView.on_road(m, Vector2(t.origin.x, t.origin.z), 0.0), "%s: a pole on the road" % id)
		dressing.free()
		fog.free()


func test_dressing_is_the_same_every_time() -> void:
	var m: MapDef = _db().get_map("old_town")
	var a := DressingView.new()
	a.build(m, null, m.height_at_m)
	var b := DressingView.new()
	b.build(m, null, m.height_at_m)
	assert_eq(a.counts, b.counts)
	assert_eq(_transforms(a, "Cars")[0], _transforms(b, "Cars")[0])
	a.free()
	b.free()
