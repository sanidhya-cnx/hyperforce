extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func space(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var rig = p.get_node("Cyclops")
	for i in 50:
		await physics_frame
	space(true)
	for i in 22:
		await physics_frame
	assert(p.position.y > 2 and rig.limbs[0].knee.rotation.x > 0.6)
	space(false)
	await physics_frame
	var before = p.velocity.y
	space(true)
	for i in 3:
		await physics_frame
	assert(p.velocity.y < before)
	for i in 60:
		await physics_frame
		if p.is_on_floor():
			break
	assert(p.is_on_floor() and rig.landing > 0)
	for i in 20:
		await physics_frame
	assert(p.is_on_floor() and rig.landing == 0)
	space(false)
	print("Jump PASS")
	quit()
