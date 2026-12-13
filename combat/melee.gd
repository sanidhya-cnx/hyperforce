class_name MeleeComponent
extends Node3D

signal attack_started(windup: float)
signal impact_reached
signal hit(target: HealthComponent, damage: int)

@export var team := 0
@export_range(0.1, 10) var reach := 1.6
@export_range(1, 1000) var damage := 20
@export_range(0.1, 5) var cooldown := 0.55
@export_range(0.01, 1) var windup := 0.14
@export_range(1, 180) var arc_degrees := 110.0

var remaining := 0.0
var impact_in := 0.0

# Input and character-specific animation stay outside the combat component.
func try_attack() -> bool:
	if remaining > 0.0:
		return false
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
	var closest: HealthComponent
	var distance := reach
	var forward := -global_basis.z.normalized()
	for node in get_tree().get_nodes_in_group(&"damage_targets"):
		var target := node as HealthComponent
		if not target or target.team == team or target.hp == 0 or target.get_world_3d() != get_world_3d():
			continue
		var offset := target.global_position - global_position
		if offset.length() > distance or forward.dot(offset.normalized()) < cos(deg_to_rad(arc_degrees * 0.5)):
			continue
		closest = target
		distance = offset.length()
	if closest:
		closest.take_damage(damage)
		hit.emit(closest, damage)

func cancel() -> void:
	impact_in = 0.0
	remaining = 0.0
