extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var robot = load("res://assets/enemies/armored_robot.glb").instantiate()
	root.add_child(robot)
	var rig = robot.find_children("*","Skeleton3D")[0]
	var shell = robot.find_children("*","MeshInstance3D")[0]
	assert(rig.get_bone_count() == 26)
	assert(shell.mesh.get_surface_count() == 7 and shell.skin != null)
	assert(shell.mesh.get_faces().size() < 60000)
	for bone in ["Head","ArmR","HandR","Digit3L","BootR","ShinL"]:
		assert(rig.find_bone(bone) >= 0)
	assert(absf(shell.get_aabb().size.y - 2) < 0.08)
	var clips = robot.find_children("*","AnimationPlayer")[0]
	for clip in ["Idle","Guard","Run","Punch","Hit","Death","Project"]:
		assert(clips.has_animation(clip))
		assert(clips.get_animation(clip).length > 0.25)
	var wrist = rig.find_bone("HandR")
	clips.play("Punch")
	clips.pause()
	clips.seek(0.16,true)
	await process_frame
	await process_frame
	var draw = rig.get_bone_global_pose(wrist).origin
	clips.seek(0.32,true)
	await process_frame
	await process_frame
	var impact = rig.get_bone_global_pose(wrist).origin
	print(draw,impact)
	assert(impact.z > draw.z + 0.3)
	print("Robot PASS ",shell.mesh.get_faces().size()/3," triangles")
	quit()
