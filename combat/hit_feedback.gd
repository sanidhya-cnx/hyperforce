extends Node3D

# Camera offsets affect only rendering, leaving the follow rig and movement intact.
func on_hit(target: HealthComponent, _damage: int) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var heavy: bool = $"../Melee".chain.finishing
	var amount := 0.085 if heavy else 0.035
	shake_camera(amount)
	var toward := (global_position - target.global_position).normalized()
	burst_at(target.global_position + toward * 0.4 + Vector3.UP * 0.22, heavy, Color(1.0, 0.8, 0.22) if heavy else Color(1.0, 0.96, 0.72))

func burst_at(point: Vector3, heavy: bool, color: Color) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var burst := Node3D.new()
	add_child(burst)
	burst.top_level = true
	burst.global_position = point
	burst.global_basis = camera.global_basis
	var spark := BoxMesh.new()
	spark.size = Vector3(0.036, 0.18, 0.036)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	spark.material = glow
	var scatter := burst.create_tween().set_parallel()
	var count := 10 if heavy else 6
	for i in count:
		var ray := MeshInstance3D.new()
		ray.mesh = spark
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		burst.add_child(ray)
		ray.rotation.z = TAU * i / count
		ray.position = ray.basis.y * 0.12
		scatter.tween_property(ray, "position", ray.basis.y * (0.62 if heavy else 0.4), 0.16)
		scatter.tween_property(ray, "scale", Vector3.ONE * 0.01, 0.16)
	scatter.chain().tween_callback(burst.queue_free)

func shake_camera(amount: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var shake := camera.create_tween()
	for offset in [Vector2(0.6, 1), Vector2(-0.4, -0.6), Vector2(0.2, 0.25), Vector2.ZERO]:
		shake.tween_property(camera, "h_offset", offset.x * amount, 0.033)
		shake.parallel().tween_property(camera, "v_offset", offset.y * amount, 0.033)
