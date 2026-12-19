extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var player = level.get_node("Player")
	var melee = player.get_node("Melee")
	var first = level.get_node("Enemy")
	var second = load("res://enemies/enemy.tscn").instantiate()
	second.position = Vector3(10,1,12)
	level.add_child(second)
	for actor in [first, second]:
		actor.set_physics_process(false)
		actor.agent.avoidance_enabled = false
	await frames(45)
	player.position = Vector3.UP
	first.position = Vector3(0,1,1.1)
	second.position = Vector3(0,1,-1.4)
	player.rotation.y = 0
	var start = player.position
	assert(melee.try_attack())
	await frames(5)
	assert(absf(player.rotation.y) > 0.1 and absf(player.rotation.y) < PI)
	await frames(16)
	assert(first.health.hp == 80 and second.health.hp == 100)
	assert(player.position.distance_to(start) < 0.01)
	first.health.take_damage(100)
	assert(melee.try_attack())
	await frames(22)
	assert(second.health.hp == 80)
	# The thin wall at x=7 allows a target within 1.6 units across it.
	player.position = Vector3(6.19,1,-5)
	second.position = Vector3(7.75,1,-5)
	await frames(3)
	player.rotation.y = 0
	assert(melee.nearest(false) == null)
	assert(melee.try_attack())
	await frames(22)
	assert(player.rotation.y == 0 and second.health.hp == 80)
	player.rotation.y = -PI / 2
	assert(melee.try_attack())
	await frames(22)
	assert(second.health.hp == 80)
	print("Targeting PASS")
	quit()
