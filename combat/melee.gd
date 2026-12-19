class_name MeleeComponent
extends Node3D

signal attack_started(windup: float)
signal impact_reached
signal hit(target: HealthComponent, damage: int)

@export var auto_target := false
@export var team := 0
@export_range(0.1, 10) var reach := 1.6
@export_range(1, 1000) var damage := 20
@export_range(0.1, 5) var cooldown := 0.55
@export_range(0.01, 1) var windup := 0.14
@export_range(1, 180) var arc_degrees := 110.0

@export var punch_push := 0.85
@export var kick_push := 1.65
@export var finisher_push := 4.8
@export var finisher_bonus := 10
var remaining := 0.0
var impact_in := 0.0

# Input and character-specific animation stay outside the combat component.
@onready var chain = get_node_or_null("Combo")

func try_attack(key := "L") -> bool:
	if remaining > 0.0:
		return false
	if chain:
		chain.select(key)
	remaining = maxf(cooldown, windup)
	impact_in = windup
	attack_started.emit(windup)
	return true

func _physics_process(delta: float) -> void:
	remaining = maxf(0.0, remaining - delta)
	if impact_in <= 0.0:
		return
	impact_in -= delta
	if impact_in <= 0.0:
		impact_reached.emit()
		_strike()

func _strike() -> void:
	var closest := nearest(true)
	if closest:
		var kick: bool = chain and chain.move in ["front","side","roundhouse","heavy","spin","knee","aerial"]
		var force := kick_push if kick else punch_push
		if chain and chain.finishing:
			force = finisher_push
		var amount := damage + (finisher_bonus if chain and chain.finishing else 0)
		var dealt := mini(closest.hp, amount)
		closest.take_damage(amount, "kick" if kick else "punch", -global_basis.z * force)
		hit.emit(closest, dealt)

# Only mobile opponents pull aim. The dummy remains a directional fallback.
func nearest(require_facing: bool) -> HealthComponent:
	var closest: HealthComponent
	var distance := reach
	var forward := -global_basis.z.normalized()
	for node in get_tree().get_nodes_in_group(&"damage_targets"):
		var target := node as HealthComponent
		if not target or target.team == team or target.hp == 0 or target.get_world_3d() != get_world_3d():
			continue
		var mobile := target.get_parent() is CharacterBody3D
		if not require_facing and not mobile:
			continue
		var offset := target.global_position - global_position
		if offset.length() > reach:
			continue
		if require_facing and forward.dot(offset.normalized()) < cos(deg_to_rad(arc_degrees * 0.5)):
			continue
		var prefer_mobile := auto_target and closest and (closest.get_parent() is CharacterBody3D) != mobile
		if (prefer_mobile and not mobile) or (not prefer_mobile and offset.length() > distance):
			continue
		if not clear_path(target):
			continue
		closest = target
		distance = offset.length()
	return closest

func clear_path(target: HealthComponent) -> bool:
	# Geometry occupies layer 1. Characters use layer 2 and never mask a wall.
	var ray := PhysicsRayQueryParameters3D.create(global_position, target.global_position, 1)
	var body := target.get_parent() as CollisionObject3D
	if body:
		ray.exclude = [body.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func cancel() -> void:
	if chain:
		chain.timeout = 0
	impact_in = 0.0
	remaining = 0.0
