extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var e = level.get_node("Enemy")
	e.set_physics_process(false)
	e.agent.avoidance_enabled = false
	var rig = level.get_node("Player/Cyclops")
	rig.combat_radius = 3
	e.position = Vector3(8,1,0)
	await frames(45)
	assert(rig.fighting == 0 and rig.limbs[0].knee.rotation.x > 0.1)
	var wrist = rig._bone("HandR").global_position.y
	e.position = Vector3(2,1,0)
	await frames(18)
	assert(rig.fighting == 1 and rig._bone("HandR").global_position.y > wrist + 0.25)
	e.position = Vector3(8,1,0)
	await frames(115)
	assert(rig.fighting == 1)
	await frames(25)
	assert(rig.fighting == 0)
	print("Stance PASS")
	quit()
