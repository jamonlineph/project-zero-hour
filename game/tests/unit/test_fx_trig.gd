extends TestCase
# Fixed-point angles (P1-01). Reference values are from Python's math module:
# round(sin(a * 2pi / 4096) * 65536).


func test_known_sine_values() -> void:
	var expected: Dictionary = {
		0: 0, 512: 46341, 1024: 65536, 1536: 46341, 2048: 0,
		2560: -46341, 3072: -65536, 3584: -46341, 4096: 0,
		341: 32739, 100: 10014, 3000: -65137,
	}
	for angle: int in expected:
		assert_eq(Fx.sin_a(angle), expected[angle], "sin_a(%d)" % angle)


func test_cosine_and_wrapping() -> void:
	assert_eq(Fx.cos_a(0), Fx.ONE)
	assert_eq(Fx.cos_a(2048), -Fx.ONE)
	assert_eq(Fx.sin_a(-1024), -Fx.ONE)
	assert_eq(Fx.sin_a(4096 + 1024), Fx.ONE)
	assert_eq(Fx.wrap_angle(-1), 4095)


func test_pythagorean_identity() -> void:
	for angle: int in range(0, 4096, 7):
		var s: int = Fx.sin_a(angle)
		var c: int = Fx.cos_a(angle)
		var sum: int = Fx.mul(s, s) + Fx.mul(c, c)
		assert_true(absi(sum - Fx.ONE) <= 3, "sin^2+cos^2 at %d = %d" % [angle, sum])


func test_atan2_cardinal_and_diagonal_directions() -> void:
	assert_eq(Fx.atan2_a(0, 1), 0)
	assert_eq(Fx.atan2_a(1, 1), 512)
	assert_eq(Fx.atan2_a(1, 0), 1024)
	assert_eq(Fx.atan2_a(1, -1), 1536)
	assert_eq(Fx.atan2_a(0, -1), 2048)
	assert_eq(Fx.atan2_a(-1, -1), 2560)
	assert_eq(Fx.atan2_a(-1, 0), 3072)
	assert_eq(Fx.atan2_a(-1, 1), 3584)
	assert_eq(Fx.atan2_a(0, 0), 0)


func test_atan2_round_trip_every_angle() -> void:
	# Pointing a long vector in every one of the 4096 directions must give the
	# same angle back, within one unit.
	var r: int = Fx.from_int(200)
	var worst: int = 0
	for angle: int in Fx.ANGLE_FULL:
		var x: int = Fx.mul(Fx.cos_a(angle), r)
		var y: int = Fx.mul(Fx.sin_a(angle), r)
		var back: int = Fx.atan2_a(y, x)
		worst = maxi(worst, absi(Fx.angle_diff(angle, back)))
	assert_true(worst <= 1, "worst atan2 error %d units" % worst)


func test_atan2_with_python_references() -> void:
	# round(atan2(dy, dx) * 4096 / 2pi) mod 4096
	var cases: Array = [[3, 4, 419], [4, 3, 605], [-5, 12, 3839], [7, -24, 1863], [-1, -1000, 2049], [250, 1, 1021]]
	for c: Array in cases:
		var got: int = Fx.atan2_a(c[0], c[1])
		assert_true(absi(Fx.angle_diff(c[2], got)) <= 1, "atan2(%d, %d) = %d, expected about %d" % [c[0], c[1], got, c[2]])


func test_angle_diff_takes_short_way() -> void:
	assert_eq(Fx.angle_diff(100, 300), 200)
	assert_eq(Fx.angle_diff(4000, 100), 196)
	assert_eq(Fx.angle_diff(100, 4000), -196)
	assert_eq(Fx.angle_diff(0, 2048), 2048)


func test_degrees() -> void:
	assert_eq(Fx.angle_from_degrees(90), 1024)
	assert_eq(Fx.angle_from_degrees(-90), 3072)
	assert_eq(Fx.angle_from_degrees(360), 0)


## The octant angle the way atan2_a found it before P4-02: a 9-step binary
## search for the largest theta with sin(theta) * big <= cos(theta) * small.
func _reference_octant(small: int, big: int) -> int:
	var lo: int = 0
	var hi: int = 512
	while lo < hi:
		var mid: int = (lo + hi + 1) >> 1
		if TrigTable.SINE_QUARTER[mid] * big <= TrigTable.SINE_QUARTER[Fx.ANGLE_QUARTER - mid] * small:
			lo = mid
		else:
			hi = mid - 1
	return lo


## The whole of atan2_a as it was before P4-02, around _reference_octant.
func _reference_atan2(dy: int, dx: int) -> int:
	if dx == 0 and dy == 0:
		return 0
	var ax: int = absi(dx)
	var ay: int = absi(dy)
	var small: int = mini(ax, ay)
	var big: int = maxi(ax, ay)
	var theta: int = _reference_octant(small, big)
	if theta < 512:
		var err_lo: int = small * TrigTable.SINE_QUARTER[Fx.ANGLE_QUARTER - theta] - big * TrigTable.SINE_QUARTER[theta]
		var err_hi: int = big * TrigTable.SINE_QUARTER[theta + 1] - small * TrigTable.SINE_QUARTER[Fx.ANGLE_QUARTER - theta - 1]
		if err_hi < err_lo:
			theta += 1
	if ay > ax:
		theta = Fx.ANGLE_QUARTER - theta
	if dx < 0:
		theta = Fx.ANGLE_HALF - theta
	if dy < 0:
		theta = Fx.ANGLE_FULL - theta
	return theta & Fx.ANGLE_MASK


## P4-02: atan2_a starts from a table guess instead of the binary search, and
## must give exactly the old answer: random vectors of every size and
## direction, tiny ones, and exact diagonals and axes.
func test_atan2_table_guess_matches_the_binary_search() -> void:
	var rng := SimRng.new(4242)
	for i: int in 20000:
		var scale: int = 1 << rng.range_int(26)
		var dx: int = rng.range_int(2 * scale + 1) - scale
		var dy: int = rng.range_int(2 * scale + 1) - scale
		if Fx.atan2_a(dy, dx) != _reference_atan2(dy, dx):
			assert_eq(Fx.atan2_a(dy, dx), _reference_atan2(dy, dx), "atan2_a differs for (%d, %d)" % [dy, dx])
			return
	for v: Array in [[0, 1], [1, 1], [1, 2], [2, 3], [1023, 1024], [1, 1000000], [65535, 65536], [-7, 3], [5, -5], [-1, -1]]:
		assert_eq(Fx.atan2_a(v[0], v[1]), _reference_atan2(v[0], v[1]), "atan2_a differs for %s" % str(v))
