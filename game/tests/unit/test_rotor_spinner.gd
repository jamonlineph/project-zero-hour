extends TestCase
# Helicopter rotors spin in the view (art pass, RotorSpinner): the Blender
# generator names the hubs rotor_* and puts their pivots at their centers.


func _model(id: String) -> Node3D:
	var scene: PackedScene = load("res://assets/models/units/%s.glb" % id)
	assert_true(scene != null, "no model for %s" % id)
	return scene.instantiate() as Node3D


func test_a_helicopter_has_a_main_and_a_tail_rotor() -> void:
	var heli: Node3D = _model("us_attack_heli")
	var names: Array[String] = []
	for r: Node3D in RotorSpinner.rotors_in(heli):
		names.append(str(r.name))
	assert_true(names.has("rotor_main") and names.has("rotor_tail"), str(names))
	heli.free()


func test_rotors_spin_in_place() -> void:
	var heli: Node3D = _model("us_attack_heli")
	var rotors: Array[Node3D] = RotorSpinner.rotors_in(heli)
	var main: Node3D = heli.find_child("rotor_main", true, false)
	var where: Vector3 = main.position
	assert_true(where.length() > 0.5, "the hub's pivot is at the model's origin, so it would orbit instead of spin")
	var before: Basis = main.transform.basis
	var spinner := RotorSpinner.new(rotors)
	spinner._process(0.1)
	assert_false(main.transform.basis.is_equal_approx(before), "the main rotor didn't turn")
	assert_true(main.position.is_equal_approx(where), "the rotor moved instead of spinning")
	spinner.free()
	heli.free()


func test_ground_vehicles_have_no_rotors() -> void:
	var tank: Node3D = _model("us_mbt")
	assert_true(RotorSpinner.rotors_in(tank).is_empty())
	tank.free()
