extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var player = level.get_node("Player")
	var optics = player.get_node("Optics")
	await frames(35)
	key(KEY_SPACE,true)
	await frames(3)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	key(KEY_SPACE,false)
	await frames(7)
	assert(player.velocity.y > 0 and player.get_node("Melee").chain.move == "aerial")
	await frames(78)
	level.get_node("Enemy").position = Vector3(22,1,0)
	key(KEY_E,true)
	Input.action_press("move_right")
	await frames(15)
	assert(optics.mode == "E" and player.velocity.length() < 2.1 and player.velocity.length() > 1)
	assert(-player.global_basis.z.dot(root.get_camera_3d().global_basis.x) > 0.98)
	Input.action_release("move_right")
	key(KEY_E,false)
	assert(optics.mode == "")
	for ability in [KEY_Q,KEY_R]:
		key(ability,true)
		key(ability,false)
		await frames(2)
		assert(optics.mode == ("Q" if ability == KEY_Q else "R"))
		await frames(40)
	player.queue_move("L")
	key(KEY_E,true)
	await frames(8)
	assert(optics.mode == "" and player.get_node("Melee").impact_in > 0)
	await frames(15)
	assert(optics.mode == "E")
	player.queue_move("L")
	await frames(3)
	assert(player.get_node("Melee").impact_in <= 0)
	key(KEY_E,false)
	await frames(2)
	assert(player.get_node("Melee").impact_in > 0 and optics.mode == "")
	print("Controls PASS")
	quit()
