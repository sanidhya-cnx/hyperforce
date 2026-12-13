extends CharacterBody3D

@export var speed := 5.0
@export var turn_speed := 12.0

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var camera_basis := get_viewport().get_camera_3d().global_basis
	var right := camera_basis.x
	var down := right.cross(Vector3.UP)
	var direction := right * input.x + down * input.y

	var move_speed := speed * 0.4 if Input.is_key_pressed(KEY_SHIFT) else speed
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	if not direction.is_zero_approx():
		var heading := atan2(-direction.x, -direction.z)
		rotation.y = rotate_toward(rotation.y, heading, turn_speed * delta)
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"melee_attack"):
		$Melee.try_attack()
