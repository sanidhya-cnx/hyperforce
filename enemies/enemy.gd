extends CharacterBody3D

enum State { IDLE, PATROL, CHASE, ATTACK, STUNNED, DEAD }

@export_range(0.5, 30) var detection_radius := 4.0
@export var escape_margin := 1.2
@export var patrol_offsets := PackedVector3Array([Vector3(-1, 0, -1), Vector3(1, 0, 1)])
@export var patrol_speed := 1.4
@export var chase_speed := 3.1
@export var idle_time := 0.8

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var melee: MeleeComponent = $Melee
@onready var health: HealthComponent = $Health
@onready var home := global_position
@onready var pause := idle_time
var state := State.IDLE
var target: HealthComponent
var waypoint := 0
var repath := 0.0
var returning := false
var respawning_player: PhysicsBody3D
@export_range(0.05, 1.0) var stun_duration := 0.23
@export var max_stun_chain := 0.65
@export var recovery := 0.48
@export var drag := 15.0
var immune := 0.0
var chain_time := 0.0
var push := Vector3.ZERO
var stun_left := 0.0
var punch_tween: Tween
var recoil: Tween
var stride := 0.0

func _ready() -> void:
	agent.velocity_computed.connect(_move)
	agent.max_speed = maxf(patrol_speed, chase_speed)
	melee.attack_started.connect(_punch)
	health.died.connect(_die)
	$Display/Bar.max_value = health.max_hp
	$Display/Bar.value = health.hp
	health.changed.connect(_health_changed)

func _sense() -> void:
	if returning:
		return
	if is_instance_valid(target):
		if target.hp == 0:
			# A homeward route can cross the spawn point during respawn.
			respawning_player = target.get_parent() as PhysicsBody3D
			if respawning_player:
				add_collision_exception_with(respawning_player)
			target = null
			returning = true
			_enter(State.PATROL)
			return
		if global_position.distance_to(target.global_position) <= detection_radius + escape_margin:
			return
	target = null
	var nearest := detection_radius
	for node in get_tree().get_nodes_in_group(&"player_targets"):
		var candidate := node as HealthComponent
		if not candidate or candidate.hp == 0 or candidate.team == melee.team or candidate.get_world_3d() != get_world_3d():
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance <= nearest:
			nearest = distance
			target = candidate

func _enter(next: State) -> void:
	if state == next:
		return
	state = next
	repath = 0.0
	if state == State.IDLE:
		pause = idle_time

func _physics_process(delta: float) -> void:
	if state == State.DEAD or NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		return
	if state == State.STUNNED:
		chain_time += delta
		stun_left -= delta
		if stun_left > 0 and chain_time < max_stun_chain:
			agent.velocity = Vector3.ZERO
			return
		immune = recovery
		chain_time = 0.0
		_enter(State.PATROL)
	immune = maxf(0, immune - delta)
	_sense()
	if target:
		var distance := global_position.distance_to(target.global_position)
		_enter(State.ATTACK if distance <= melee.reach - 0.08 else State.CHASE)
	elif state == State.CHASE or state == State.ATTACK:
		_enter(State.PATROL)
	var desired := Vector3.ZERO
	repath -= delta
	match state:
		State.IDLE:
			pause -= delta
			if pause <= 0 and not patrol_offsets.is_empty():
				_enter(State.PATROL)
		State.PATROL:
			if returning:
				desired = _navigate(home, chase_speed)
				if global_position.distance_to(home) < 0.28 or agent.is_navigation_finished():
					if is_instance_valid(respawning_player):
						remove_collision_exception_with(respawning_player)
					returning = false
					_enter(State.IDLE)
			elif patrol_offsets.is_empty():
				_enter(State.IDLE)
			else:
				var goal := home + patrol_offsets[waypoint]
				desired = _navigate(goal, patrol_speed)
				if global_position.distance_to(goal) < 0.28 or agent.is_navigation_finished():
					waypoint = (waypoint + 1) % patrol_offsets.size()
					_enter(State.IDLE)
		State.CHASE:
			desired = _navigate(target.global_position, chase_speed)
		State.ATTACK:
			var direction := (target.global_position - global_position).slide(Vector3.UP).normalized()
			_face(direction, delta)
			if -global_basis.z.dot(direction) > 0.95:
				melee.try_attack()
	if not desired.is_zero_approx():
		_face(desired, delta)
	agent.velocity = desired

func _navigate(goal: Vector3, speed: float) -> Vector3:
	goal.y = 0.0
	if repath <= 0:
		agent.target_position = goal
		repath = 0.2
	var offset := agent.get_next_path_position() - global_position
	if agent.is_navigation_finished():
		return Vector3.ZERO
	return offset.slide(Vector3.UP).normalized() * speed

func _face(direction: Vector3, delta: float) -> void:
	rotation.y = rotate_toward(rotation.y, atan2(-direction.x, -direction.z), 9.0 * delta)

func _move(safe_velocity: Vector3) -> void:
	if state == State.DEAD:
		return
	if state == State.STUNNED:
		safe_velocity = Vector3.ZERO
	safe_velocity += push
	push = push.move_toward(Vector3.ZERO, drag * get_physics_process_delta_time())
	velocity.x = safe_velocity.x
	velocity.z = safe_velocity.z
	if not is_on_floor():
		velocity += get_gravity() * get_physics_process_delta_time()
	move_and_slide()

func _process(delta: float) -> void:
	if state == State.DEAD:
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		var bar := $Display/Bar
		bar.position = (camera.unproject_position(global_position + Vector3.UP * 1.3) - bar.size / 2).round()
	stride += delta * velocity.slide(Vector3.UP).length() * 4.0
	$Model.position.y = 0.05 * absf(sin(stride))

func _punch(windup: float) -> void:
	punch_tween = create_tween()
	punch_tween.tween_property($Model/Fist, "position:z", -0.92, windup)
	punch_tween.tween_property($Model/Fist, "position:z", -0.15, 0.22)

func _health_changed(hp: int, _maximum: int) -> void:
	$Display/Bar.value = hp
	push = health.impulse.slide(Vector3.UP)
	if hp > 0 and (immune > 0 or health.stun == 0):
		return
	_react(hp, health.stun, health.reaction)

func shock(impulse: Vector3, duration: float) -> void:
	if health.hp == 0:
		return
	push = impulse
	chain_time = 0
	_react(health.hp, duration, "optic")

func _react(hp: int, duration: float, kind: String) -> void:
	melee.cancel()
	if punch_tween:
		punch_tween.kill()
	$Model/Fist.position.z = -0.15
	if recoil:
		recoil.kill()
	if hp <= 0:
		return
	_enter(State.STUNNED)
	stun_left = stun_duration if duration < 0 else duration
	agent.velocity = Vector3.ZERO
	$Model.rotation = Vector3(0.42, 0.16, 0)
	if kind == "kick":
		$Model.rotation = Vector3(0.34, -0.2, 0.38)
	elif kind == "optic":
		$Model.rotation = Vector3(0.61, 0, -0.1)
	$Model.position.z = 0.18
	recoil = create_tween().set_parallel()
	recoil.tween_property($Model, "rotation", Vector3.ZERO, stun_left)
	recoil.tween_property($Model, "position:z", 0.0, stun_left)

func _die() -> void:
	_enter(State.DEAD)
	melee.cancel()
	agent.avoidance_enabled = false
	$CollisionShape3D.set_deferred("disabled", true)
	$Display.hide()
	var tween := create_tween()
	tween.tween_property($Model, "scale", Vector3.ONE * 0.01, 0.35)
	tween.tween_callback(queue_free)
