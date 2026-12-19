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
	assert(e.state == e.State.ATTACK and e.melee.impact_in <= 0 and p.health.hp == 100)
	for i in 75:
		await physics_frame
		if e.melee.impact_in > 0 and e.melee.impact_in < 0.08:
			break
	assert(e.melee.impact_in > 0)
	p.position = Vector3(0,1,-2)
	for i in 6:
		await physics_frame
	assert(e.melee.impact_in <= 0 and p.health.hp == 100)
	p.position = Vector3.UP
	e.position = Vector3(0,1,1.1)
	var raised := false
	for i in 120:
		await physics_frame
		if e.motion.clips.current_animation == "Punch" and e.motion.clips.current_animation_position >= 0.12:
			raised = true
		if e.melee.impact_in > 0 and e.melee.impact_in < 0.08:
			break
	assert(raised and e.melee.impact_in > 0)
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
	while e.immune > 0:
		await physics_frame
	for kind in ["punch","kick","optic"]:
		e.health.take_damage(1, kind, Vector3.RIGHT * 2)
		assert(e.push.x == 2)
		assert(e.state == e.State.STUNNED)
	for i in 43:
		e.health.take_damage(1)
		await physics_frame
	assert(e.immune > 0 and e.state != e.State.STUNNED)
	print("Stun PASS")
	quit()
