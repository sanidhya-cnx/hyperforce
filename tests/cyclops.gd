extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var rig = p.get_node("Cyclops")
	var skel = rig.skeleton
	assert(skel.get_bone_count() == 16)
	var clips = rig.get_node("Model").find_children("*", "AnimationPlayer")[0]
	for id in ["Idle","Walk","Run","Sprint","Jump","Land","RightPunch","LeftPunch","Finisher","Damage","Death"]:
		assert(clips.has_animation(id))
	for i in 45:
		await physics_frame
	for id in ["VisorBeamOrigin", "LeftHandOrigin", "RightHandOrigin"]:
		var marker = rig.find_child(id, true, false)
		assert(marker is Marker3D)
		assert(marker.global_position.y > p.position.y - 0.35)
	var beam = rig.find_child("VisorBeamOrigin", true, false)
	assert(beam.global_basis.z.normalized().dot(p.global_basis.z) > 0.98)
	p.health.take_damage(10)
	for i in 6:
		await physics_frame
	assert(rig.hurt > 0 and rig.chest.rotation.x < -0.1)
	p.health.take_damage(90)
	for i in 55:
		await physics_frame
	assert(rig.fall == 1 and rig.model.rotation.x < -1.5)
	for i in 85:
		await physics_frame
	assert(p.health.hp == 100 and not rig.dying and rig.fall == 0)
	print("Cyclops PASS")
	quit()
