# godot --headless --fixed-fps 60 --script tests/enemy.gd
extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func test() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var p = scene.get_node("Player")
	var e = scene.get_node("Enemy")
	await frames(20)
	assert(e.state == e.State.IDLE)
	await frames(60)
	assert(e.state == e.State.PATROL and e.position.distance_to(e.home) > 0.2)
	await frames(140)
	assert(e.waypoint == 1 and e.position.x > e.home.x)
	p.position = e.position + Vector3.RIGHT * 3
	await frames(10)
	assert(e.state == e.State.CHASE)
	p.position = Vector3(10,1,0)
	await frames(5)
	assert(e.state == e.State.PATROL)
	# Force a route through the dummy's position.
	e.position = Vector3(0.5,1,-2.3)
	p.position = Vector3(4.1,1,-2.3)
	for i in 240:
		await physics_frame
		if p.health.hp < 100:
			break
	assert(e.state == e.State.ATTACK and p.health.hp == 90)
	assert(p.get_node("HUD/Bar").value == 90)
	for i in 700:
		await physics_frame
		if p.health.hp == 0:
			break
	assert(p.health.hp == 0 and p.get_node("Cyclops").dying)
	await frames(155)
	assert(p.health.hp == 100 and p.position.distance_to(Vector3(p.spawn.origin.x, 1, p.spawn.origin.z)) < 0.1)
	assert(p.get_node("Cyclops").visible)
	await frames(70)
	assert(not e.returning)
	e.position = p.position + Vector3.RIGHT
	p.rotation.y = -PI / 2
	for i in 5:
		assert(p.get_node("Melee").try_attack())
		await frames(12 if i == 4 else 36)
	assert(e.state == e.State.DEAD)
	await frames(30)
	assert(not is_instance_valid(e))
	print("AI PASS")
	quit()
