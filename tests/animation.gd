# godot --headless --fixed-fps 60 --script tests/animation.gd
extends SceneTree

var impacts := []

func _initialize() -> void:
	run.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var player = level.get_node("Player")
	var rig = player.get_node("Cyclops")
	var melee = player.get_node("Melee")
	var camera = level.get_node("CameraRig/Camera3D")
	await frames(45)
	player.position = level.get_node("TrainingDummy").position + Vector3.LEFT * 1.1
	player.rotation.y = -PI / 2
	melee.hit.connect(func(_target, _damage):
		assert(rig.punch > 0.99)
		var hand = rig.limbs[1 if rig.combo == 1 else 0].elbow
		var glove = rig.model.to_local(hand.to_global(Vector3(0.28 * signf(hand.position.x), 0, 0)))
		if melee.chain.move == "hook":
			assert(rig.limbs[1].elbow.rotation.y < -1.0)
		elif rig.combo == 2:
			assert(rig.model.to_local(rig.limbs[0].ankle.global_position).z > 0.8)
		else:
			assert(glove.z > 0.65)
		impacts.append(rig.combo)
	)
	for i in 3:
		assert(melee.try_attack())
		await frames(5)
		assert(rig.coil > 0.3 and impacts.size() == i)
		await frames(7)
		assert(impacts.size() == i + 1 and rig.combo == i)
		assert(player.get_node("HitFeedback").get_child_count() == 1)
		await frames(25)
		assert(rig.punch == 0 and camera.h_offset == 0 and camera.v_offset == 0)
	assert(impacts == [0,1,2])
	await frames(50)
	assert(melee.try_attack() and rig.combo == 0)
	await frames(40)
	player.position = Vector3.UP
	Input.action_press("move_up")
	await frames(45)
	var planted := 0
	for i in 50:
		var ankle = rig.limbs[1].ankle
		var previous = ankle.global_position
		var before = rig.phase
		await frames(1)
		if absf(wrapf(before, -0.5, 0.5)) < 0.09:
			assert(previous.distance_to(ankle.global_position) < 0.003)
			assert(absf(ankle.global_position.y - 0.14 * rig.scale.x) < 0.005)
			planted += 1
	assert(planted >= 4)
	Input.action_release("move_up")
	await frames(30)
	assert(rig.motion < 0.01)
	print("Animation PASS")
	quit()
