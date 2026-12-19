# godot --headless --fixed-fps 60 --script tests/combat.gd
extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func click() -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func test() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var player = scene.get_node("Player")
	var dummy = scene.get_node("TrainingDummy")
	var health = dummy.get_node("Health")
	await frames(60)
	player.look_at(dummy.global_position)
	click()
	await frames(40)
	assert(health.hp == 100)
	player.position = dummy.position + Vector3.LEFT * 1.1
	player.rotation.y = PI / 2
	click()
	await frames(65)
	assert(health.hp == 100)
	player.rotation.y = -PI / 2
	# Rapid clicks fill three follow-up slots, additional clicks are discarded.
	for i in 5:
		click()
		await frames(1)
	assert(health.hp == 100)
	for expected in [80, 60, 30]:
		await frames(5)
		assert(health.hp == expected and dummy.bar.value == expected)
		assert(dummy.body.rotation.x != 0 and player.get_node("Cyclops").punch > 0)
		await frames(14)
	await frames(65)
	assert(health.hp == 10 and dummy.body.rotation.x == 0)
	click()
	assert(player.get_node("Cyclops").combo == 0)
	click()
	await frames(40)
	assert(not is_instance_valid(dummy))
	print("Combat PASS")
	quit()
