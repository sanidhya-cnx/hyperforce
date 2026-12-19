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
	var cases := {"LLQ":["jab","cross","Q"],"RLQ":["front","uppercut","Q"], "LLL":["jab","cross","uppercut"], "LLR":["jab","cross","roundhouse"],
		"LRL":["jab","side","hook"], "LRR":["jab","knee","heavy"],
		"RRL":["front","spin","left_jab"], "A":["aerial"]}
	for route in cases:
		p.get_node("Optics").quick_left = 0
		moves.clear()
		melee.cancel()
		for key in route:
			p.queue_move(key)
		for frame in 63:
			await physics_frame
		assert(moves == cases[route])
	print("Branches PASS")
	quit()
