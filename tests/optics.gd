extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var o = p.get_node("Optics")
	var e = level.get_node("Enemy")
	e.set_physics_process(false)
	e.agent.avoidance_enabled = false
	await frames(35)
	e.position = Vector3(0,1,5)
	p.rotation.y = 0
	p.queue_move("Q")
	assert(o.target == e.health)
	await frames(10)
	var hud = p.get_node("HUD")
	assert(hud.counter == 1 and "s" in hud.slots[0].text)
	assert(p.find_children("*","Label3D",true,false).size() > 0)
	assert(e.health.hp == 55 and e.push.z > 0 and not o.begin("Q"))
	await frames(112)
	assert(hud.counter == 0)
	p.position = Vector3(6,1,-5)
	e.position = Vector3(8,1,-5)
	p.rotation.y = -PI/2
	await frames(3)
	assert(o.begin("Q") and o.target == null)
	await frames(12)
	assert(e.health.hp == 55 and o.endpoint.x < 7.1)
	p.position = Vector3.UP
	p.rotation.y = 0
	e.position = Vector3(0,1,-3)
	var second = load("res://enemies/enemy.tscn").instantiate()
	second.position = Vector3(0,1,-6)
	level.add_child(second)
	second.set_physics_process(false)
	second.agent.avoidance_enabled = false
	await frames(50)
	o.channel(true)
	await frames(28)
	assert(hud.counter == 6 and hud.energy.value < 90)
	assert(e.health.hp == 31 and second.health.hp == 76 and o.energy < 90)
	assert(p.get_node("Cyclops").touch == 1)
	o.channel(false)
	await frames(15)
	assert(second.health.hp == 76 and o.mode == "" and o.energy > 90)
	o.energy = 1
	o.channel(true)
	await frames(8)
	assert(o.mode == "" and o.depleted)
	o.channel(false)
	e.health.restore()
	second.health.restore()
	second.position = Vector3(-1.1,1,-4.5)
	p.queue_move("R_special")
	await frames(18)
	assert(e.health.hp == 100 and o.light.light_energy > 1)
	await frames(18)
	assert(e.health.hp == 15 and second.health.hp == 15)
	assert(e.push.length() > 8 and not o.begin("R") and o.ultimate_left > 29)
	await frames(24)
	assert(root.get_camera_3d().h_offset == 0)
	print("Optics PASS")
	quit()
