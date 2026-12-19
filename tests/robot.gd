extends SceneTree

func _initialize() -> void:
	var robot = load("res://assets/enemies/armored_robot.glb").instantiate()
	root.add_child(robot)
	var rig = robot.find_children("*","Skeleton3D")[0]
	var shell = robot.find_children("*","MeshInstance3D")[0]
	assert(rig.get_bone_count() == 26)
	assert(shell.mesh.get_surface_count() == 6 and shell.skin != null)
	assert(shell.mesh.get_faces().size() < 60000)
	for bone in ["Head","ArmR","HandR","Digit3L","BootR","ShinL"]:
		assert(rig.find_bone(bone) >= 0)
	assert(absf(shell.get_aabb().size.y - 2) < 0.08)
	print("Robot PASS ",shell.mesh.get_faces().size()/3," triangles")
	quit()
