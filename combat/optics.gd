extends Node3D

signal hit(target: HealthComponent, damage: int)
signal fired(mode: String)

@export var energy_max := 100.0
@export var drain := 25.0
@export var regeneration := 14.0
@export var move_factor := 0.38
@export var tick_damage := 8
@export_range(0.05,1.0) var tick_interval := 0.2
@onready var energy := energy_max
var tick := 0.0
@export var tracking_speed := 11.0
var held := false
var depleted := false
@export var ultimate_damage := 85
@export var ultimate_force := 9.0
@export var ultimate_radius := 2.1
@export var shock_radius := 5.5
@export var shock_force := 14.0
@export var shock_stun := 0.44
@export var ultimate_windup := 0.54
@export var ultimate_cooldown := 10.0
var ultimate_left := 0.0
var light := OmniLight3D.new()
@export var reach := 16.0
@export var quick_damage := 45
@export var quick_cooldown := 2.0
@export var quick_windup := 0.12
@export var quick_force := 5.0
@onready var player = get_parent()
@onready var rig = $"../Cyclops"
@onready var visor: Marker3D = rig.find_child("VisorBeamOrigin", true, false)
var mode := ""
var charge := 0.0
var quick_left := 0.0
var target: HealthComponent
var endpoint := Vector3.ZERO
var flare := MeshInstance3D.new()
var sound := AudioStreamPlayer.new()
var beam: Node3D

func _ready() -> void:
	visor.add_child(light)
	light.light_color = Color.RED
	light.omni_range = 5
	light.light_energy = 0
	visor.add_child(flare)
	var lens := BoxMesh.new()
	lens.size = Vector3(0.32, 0.039, 0.055)
	lens.material = _red(Color(1, 0.025, 0.01))
	flare.mesh = lens
	flare.hide()
	add_child(sound)
	var clip := AudioStreamWAV.new()
	clip.mix_rate = 22050
	var samples := PackedByteArray()
	for i in 4800:
		var t := i / 4800.0
		samples.append(int(128 + 55 * sin(TAU * (210 - 95*t) * t) * (1-t)**2))
	clip.data = samples
	sound.stream = clip

func _red(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = Color(0.45,0,0)
	if color.a < 1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func _wall(start: Vector3, end: Vector3, body: CollisionObject3D = null) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(start, end, 1)
	if body:
		ray.exclude = [body.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray)

func _valid(h: HealthComponent) -> bool:
	return h.hp > 0 and h.team != player.health.team and h.get_world_3d() == get_world_3d()

func _nearest() -> HealthComponent:
	var best: HealthComponent
	var distance := reach
	for h: HealthComponent in get_tree().get_nodes_in_group("damage_targets"):
		if not _valid(h) or not h.get_parent() is CharacterBody3D:
			continue
		var d := visor.global_position.distance_to(h.global_position)
		if d < distance and _wall(visor.global_position, h.global_position).is_empty():
			best = h
			distance = d
	return best

func begin(key: String) -> bool:
	if mode != "" or (ultimate_left > 0 if key == "R" else quick_left > 0):
		return false
	mode = key
	if key == "R":
		charge = ultimate_windup
		ultimate_left = ultimate_cooldown
	else:
		charge = quick_windup
		quick_left = quick_cooldown
	target = _nearest()
	flare.show()
	return true

func channel(active: bool) -> void:
	held = active
	if not held:
		depleted = false
		if mode == "E":
			stop()

func stop() -> void:
	if mode == "E" and is_instance_valid(beam):
		beam.queue_free()
		beam = null
	mode = ""
	light.light_energy = 0
	flare.hide()
	target = null

func _physics_process(delta: float) -> void:
	ultimate_left = maxf(0, ultimate_left - delta)
	quick_left = maxf(0, quick_left - delta)
	if mode == "" and held and not depleted and player.health.hp and $"../Melee".remaining <= 0 and energy > 0:
		$"../Melee".chain.timeout = 0
		mode = "E"
		flare.show()
		flare.scale.y = 1.8
		tick = 0
		beam = null
	if mode == "E":
		energy = maxf(0, energy - drain * delta)
		tick -= delta
		_cast(_track(delta), 0.19, tick_damage if tick <= 0 else 0, 0.3, true)
		if tick <= 0:
			tick += tick_interval
		if energy <= 0:
			depleted = true
			stop()
		return
	energy = minf(energy_max, energy + regeneration * delta)
	if mode == "":
		return
	if is_instance_valid(target) and _valid(target):
		var offset: Vector3 = target.global_position - player.global_position
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-offset.x,-offset.z), minf(1,delta/maxf(charge,delta)))
	else:
		target = null
	charge -= delta
	var ultimate := mode == "R"
	var power := 1 - maxf(charge,0) / (ultimate_windup if ultimate else quick_windup)
	flare.scale.y = 1 + 2 * power
	light.light_energy = power * (7 if ultimate else 1)
	if charge <= 0:
		var direction := -global_basis.z
		if target:
			direction = visor.global_position.direction_to(target.global_position)
		if ultimate:
			# Keep a piercing shot above the floor beyond its first target.
			if target and absf(target.global_position.y - global_position.y) < 0.6:
				direction = -global_basis.z
			_cast(direction, ultimate_radius, ultimate_damage, ultimate_force, true)
			_shockwave()
			$"../HitFeedback".shake_camera(0.15)
		else:
			_cast(direction, 0.11, quick_damage, quick_force, false)
		sound.pitch_scale = 0.56 if ultimate else 1.0
		if DisplayServer.get_name() != "headless":
			sound.play()
		fired.emit(mode)
		stop()

func _track(delta: float) -> Vector3:
	if not is_instance_valid(target) or not _valid(target) or visor.global_position.distance_to(target.global_position) > reach or not _wall(visor.global_position, target.global_position).is_empty():
		target = _nearest()
	if not target:
		return -global_basis.z
	var offset: Vector3 = target.global_position - global_position
	var heading := atan2(-offset.x, -offset.z)
	player.rotation.y = rotate_toward(player.rotation.y, heading, tracking_speed * delta)
	var aim := target.global_position + Vector3.UP * 0.58
	var direction := visor.global_position.direction_to(aim)
	var yaw := wrapf(atan2(-direction.x, -direction.z) - float(player.rotation.y), -PI, PI)
	var pitch := asin(clampf(direction.y, -1, 1))
	rig.look_offset = Vector2(clampf(yaw,-0.38,0.38), clampf(-pitch,-0.3,0.3))
	# Sweep the same ray for rendering and damage as the body turns.
	var forward := -global_basis.z
	if absf(yaw) > 0.38:
		return forward.rotated(Vector3.UP, signf(yaw)*0.38) * cos(pitch) + Vector3.UP * sin(pitch)
	return direction

func _cast(direction: Vector3, radius: float, damage: int, force: float, pierce: bool) -> void:
	var start := visor.global_position
	var wall := _wall(start, start + direction * reach)
	endpoint = wall.get("position", start + direction * reach)
	var length := start.distance_to(endpoint)
	if damage == 0:
		_draw_beam(start, radius)
		return
	var victims: Array[HealthComponent] = []
	for h: HealthComponent in get_tree().get_nodes_in_group("damage_targets"):
		if not _valid(h):
			continue
		var center := h.global_position
		var along := direction.dot(center - start)
		var point := start + direction * along
		var gap := point - center
		gap.y -= clampf(gap.y, -0.59, 0.59)
		var dummy: bool = wall.get("collider") == h.get_parent()
		if not dummy and (along < 0 or along > length or gap.length() > radius + 0.39):
			continue
		if not _wall(start, center, h.get_parent()).is_empty():
			continue
		if not pierce:
			if dummy and length < start.distance_to(endpoint) - 0.001:
				continue
			victims.clear()
			length = minf(length, along)
		victims.append(h)
	endpoint = start + direction * length
	_draw_beam(start, radius)
	for h in victims:
		var dealt := mini(h.hp, damage)
		h.take_damage(damage, "optic", direction.slide(Vector3.UP).normalized() * force)
		hit.emit(h, dealt)
		$"../HitFeedback".burst_at(h.global_position, true, Color.RED)
	if not wall.is_empty() and victims.is_empty():
		$"../HitFeedback".burst_at(endpoint, false, Color.RED)

func _draw_beam(start: Vector3, radius: float) -> void:
	if start.distance_squared_to(endpoint) < 0.0001:
		if mode == "E" and is_instance_valid(beam):
			beam.hide()
		return
	if mode == "E" and is_instance_valid(beam):
		beam.show()
		beam.global_position = (start + endpoint) / 2
		beam.look_at(endpoint)
		for ray in beam.get_children():
			ray.scale.z = start.distance_to(endpoint)
		return
	beam = Node3D.new()
	add_child(beam)
	beam.top_level = true
	beam.global_position = (start + endpoint) / 2
	beam.look_at(endpoint)
	for size in [1.7, 1.0, 0.42]:
		var ray := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = _red(Color(1,0,0,0.25) if size > 1 else (Color(1,0,0,0.56) if size == 1 else Color(1,0.65,0.53)))
		ray.mesh = mesh
		ray.scale = Vector3(radius * size * (2.0 if mode == "R" else 1.55), radius * size * 0.7, start.distance_to(endpoint))
		ray.sorting_offset = 1.0 if size == 1.7 else 0.0
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.add_child(ray)
	if mode == "E":
		return
	if mode == "R":
		var flash := OmniLight3D.new()
		beam.add_child(flash)
		flash.light_color = Color.RED
		flash.omni_range = 8
		flash.light_energy = 9
		flash.create_tween().tween_property(flash,"light_energy",0,0.25)
	var fade := beam.create_tween()
	fade.tween_property(beam, "scale", Vector3(0.01,0.01,1), 0.31 if mode == "R" else 0.17)
	fade.tween_callback(beam.queue_free)

func _shockwave() -> void:
	for h: HealthComponent in get_tree().get_nodes_in_group("damage_targets"):
		if not _valid(h) or not h.get_parent().has_method("shock"):
			continue
		var offset := h.global_position - global_position
		if offset.length() > shock_radius or not _wall(global_position, h.global_position).is_empty():
			continue
		var strength := shock_force * (1.0 - 0.7 * offset.length() / shock_radius)
		h.get_parent().shock(offset.slide(Vector3.UP).normalized() * strength, shock_stun)
		$"../HitFeedback".burst_at(h.global_position, false, Color.RED)
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.93
	mesh.outer_radius = 1.0
	mesh.material = _red(Color(1,0.08,0.03,0.85))
	ring.mesh = mesh
	add_child(ring)
	ring.top_level = true
	ring.global_position = global_position - Vector3.UP * 0.8
	ring.scale = Vector3.ONE * 0.2
	var tween := ring.create_tween()
	tween.tween_property(ring,"scale",Vector3(shock_radius,2,shock_radius),0.28)
	tween.tween_property(ring,"transparency",1.0,0.12)
	tween.tween_callback(ring.queue_free)
