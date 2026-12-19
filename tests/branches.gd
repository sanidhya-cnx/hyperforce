extends SceneTree

func _initialize() -> void:
	test.call_deferred()

var moves := []
func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var melee = p.get_node("Melee")
	var rig = p.get_node("Cyclops")
	melee.impact_reached.connect(func():
		moves.append(melee.chain.move)
		assert(rig.punch > 0.99)
		for joint in rig.controls:
			assert(joint.transform.is_finite() and is_equal_approx(joint.basis.determinant(), 1.0))
	)
	p.get_node("Optics").fired.connect(func(key): moves.append(key))
	for route in melee.chain.sequences + [melee.chain.sequences[0]]:
		moves.clear()
		for key in route:
			p.queue_move("L")
		for frame in route.size() * 20:
			await physics_frame
		assert(moves == route)
	moves.clear()
	for key in ["L","L","Q"]:
		p.queue_move(key)
	for frame in 60:
		await physics_frame
	assert(moves == ["hook","knee","Q"])
	print("Branches PASS")
	quit()
