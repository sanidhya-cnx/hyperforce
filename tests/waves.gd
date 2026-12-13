extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var level = load("res://main.tscn").instantiate()
	root.add_child(level)
	var waves = level.get_node("Waves")
	waves.rng.seed = 124
	var sizes := {}
	for i in 45:
		await physics_frame
	assert(waves.wave == 1 and waves.remaining == 1)
	for round_id in 6:
		for enemy in level.get_children():
			if enemy.has_node("NavigationAgent3D"):
				enemy.health.take_damage(100)
				enemy.health.take_damage(100)
		assert(waves.remaining == 0 and waves.pending)
		for i in 179:
			await physics_frame
		assert(waves.wave == round_id + 1)
		for i in 3:
			await physics_frame
		assert(waves.wave == round_id + 2 and not waves.pending)
		assert(waves.remaining >= 3 and waves.remaining <= 6)
		sizes[waves.remaining] = true
		var seen := []
		for enemy in level.get_children():
			if enemy.has_node("NavigationAgent3D"):
				assert(enemy.position.distance_to(waves.player.position) >= waves.safe_distance)
				var floor_point = enemy.position.slide(Vector3.UP)
				assert(NavigationServer3D.map_get_closest_point(enemy.agent.get_navigation_map(), floor_point).distance_to(floor_point) < 0.03)
				for other in seen:
					assert(other.distance_to(enemy.position) >= waves.spacing - 0.01)
				seen.append(enemy.position)
		assert(seen.size() == waves.remaining)
	assert(sizes.size() > 1)
	print("Waves PASS ", sizes.keys())
	quit()
