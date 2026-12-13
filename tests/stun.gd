extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var e = level.get_node("Enemy")
	var p = level.get_node("Player")
	await create_timer(0.8).timeout
	e.position = Vector3(0,1,1.1)
	e.rotation.y = 0
	for i in 45:
		await physics_frame
		if e.melee.impact_in > 0 and e.melee.impact_in < 0.08:
			break
	assert(e.melee.impact_in > 0)
	e.health.take_damage(20)
	assert(e.state == e.State.STUNNED and e.melee.impact_in == 0)
	for i in 10:
		await physics_frame
	assert(p.health.hp == 100 and e.get_node("Model").rotation.x > 0)
	e.health.take_damage(20)
	for i in 12:
		await physics_frame
	assert(e.state == e.State.STUNNED and p.health.hp == 100)
	for i in 26:
		await physics_frame
	assert(p.health.hp == 90)
	print("Stun PASS")
	quit()
