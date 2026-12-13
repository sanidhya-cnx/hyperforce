extends CharacterBody3D

@export_range(2.0, 10.0) var jump_speed := 6.4
@export var speed := 5.0
@export var acceleration := 90.0
@export var turn_speed := 12.0

@export_range(0.1, 1.0) var buffer_seconds := 0.7
var buffered_clicks: Array[float] = []

@export var respawn_delay := 2.0
@onready var spawn := global_transform
@onready var health: HealthComponent = $Health

func _ready() -> void:
	health.died.connect(_die)
	health.changed.connect(_update_hud)
	_update_hud(health.hp, health.max_hp)

func _update_hud(hp: int, maximum: int) -> void:
	$HUD/Bar.max_value = maximum
	$HUD/Bar.value = hp
	$HUD/Label.text = "CHIRO   %d / %d" % [hp, maximum] if hp else "Respawning…"

func _die() -> void:
	velocity = Vector3.ZERO
	buffered_clicks.clear()
	$Melee.cancel()
	$Chiro.reset_motion()
	$Chiro.hide()
	$CollisionShape3D.set_deferred("disabled", true)
	await get_tree().create_timer(respawn_delay).timeout
	global_transform = spawn
	reset_physics_interpolation()
	$CollisionShape3D.set_deferred("disabled", false)
	$Chiro.show()
	health.restore()

func _physics_process(delta: float) -> void:
	if health.hp == 0:
		return
	if global_position.y < -8.0:
		health.take_damage(health.hp)
		return
	for i in range(buffered_clicks.size() - 1, -1, -1):
		buffered_clicks[i] -= delta
		if buffered_clicks[i] <= 0:
			buffered_clicks.remove_at(i)
	if not buffered_clicks.is_empty() and $Melee.try_attack():
		buffered_clicks.pop_front()
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var camera_basis := get_viewport().get_camera_3d().global_basis
	var right := camera_basis.x
	var down := right.cross(Vector3.UP)
	var direction := right * input.x + down * input.y

	var move_speed := speed * 0.4 if Input.is_key_pressed(KEY_SHIFT) else speed
	var horizontal := Vector2(velocity.x, velocity.z)
	if input.is_zero_approx():
		horizontal = horizontal.move_toward(Vector2.ZERO, acceleration * delta)
	else:
		var pace := move_toward(horizontal.length(), input.length() * move_speed, acceleration * delta)
		horizontal = Vector2(direction.x, direction.z).normalized() * pace
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	if is_on_floor() and Input.is_action_just_pressed(&"jump"):
		velocity.y = jump_speed
	elif not is_on_floor():
		velocity += get_gravity() * delta
	var aim: HealthComponent
	if $Melee.auto_target and $Melee.impact_in > 0.0:
		aim = $Melee.nearest(false)
	if aim:
		var toward := (aim.global_position - global_position).slide(Vector3.UP)
		if not toward.is_zero_approx():
			var heading := atan2(-toward.x, -toward.z)
			# Close the remaining angle over the remaining windup, even for a 180° turn.
			rotation.y = lerp_angle(rotation.y, heading, minf(1.0, delta / $Melee.impact_in))
	elif not direction.is_zero_approx():
		var heading := atan2(-direction.x, -direction.z)
		rotation.y = rotate_toward(rotation.y, heading, turn_speed * delta)
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if health.hp > 0 and event.is_action_pressed(&"melee_attack"):
		if buffered_clicks.size() < 2 and not $Melee.try_attack():
			buffered_clicks.append(buffer_seconds)
