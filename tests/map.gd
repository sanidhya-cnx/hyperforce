extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var e = level.get_node("Enemy")
	var nav = level.get_node("Navigation")
	for i in 50:
		await physics_frame
	var map = e.agent.get_navigation_map()
	var path = NavigationServer3D.map_get_path(map, Vector3(5,0,-5), Vector3(9,0,-5), true)
	assert(path.size() >= 4)
	for i in nav.navigation_mesh.get_polygon_count():
		var center := Vector3.ZERO
		for index in nav.navigation_mesh.get_polygon(i):
			center += nav.navigation_mesh.vertices[index] / 4
		var route = NavigationServer3D.map_get_path(map, Vector3.ZERO, center, true)
		assert(route.size() and route[-1].distance_to(center) < 0.05)
	p.position = Vector3(9,1,-5)
	e.position = Vector3(5.1,1,-5)
	for i in 240:
		await physics_frame
		if p.health.hp < 100:
			break
	assert(p.health.hp == 90)
	p.position = Vector3(14,1,6)
	assert(p.test_move(p.transform, Vector3.RIGHT * 15))
	p.position = Vector3(-3,1,-1)
	assert(p.test_move(p.transform, Vector3.LEFT * 3))
	p.position = Vector3(-2,1,-4.5)
	for i in 3:
		await physics_frame
	Input.action_press("jump")
	for i in 20:
		await physics_frame
	Input.action_release("jump")
	Input.action_press("move_up")
	Input.action_press("move_right")
	for i in 18:
		await physics_frame
	Input.action_release("move_up")
	Input.action_release("move_right")
	for i in 55:
		await physics_frame
	assert(p.is_on_floor() and absf(p.position.y - 1.65) < 0.02)
	print("Map PASS")
	quit()
