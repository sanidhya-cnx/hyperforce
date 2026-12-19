class_name HealthComponent
extends Node3D

signal changed(hp: int, maximum: int)
signal died

@export_range(1, 100000) var max_hp := 100
@export var team := 1
@onready var hp := max_hp

func _ready() -> void:
	add_to_group(&"damage_targets")

var reaction := "punch"
var impulse := Vector3.ZERO
var stun := -1.0

func take_damage(amount: int, kind := "punch", push := Vector3.ZERO, duration := -1.0) -> void:
	if hp == 0 or amount <= 0:
		return
	reaction = kind
	impulse = push
	stun = duration
	hp = maxi(0, hp - amount)
	changed.emit(hp, max_hp)
	if hp == 0:
		died.emit()

func restore() -> void:
	hp = max_hp
	changed.emit(hp, max_hp)
