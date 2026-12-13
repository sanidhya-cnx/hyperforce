class_name HealthComponent
extends Node3D

signal changed(hp: int, maximum: int)
signal died

@export_range(1, 100000) var max_hp := 100
@export var team := 1
@onready var hp := max_hp

func _ready() -> void:
	add_to_group(&"damage_targets")

func take_damage(amount: int) -> void:
	if hp == 0 or amount <= 0:
		return
	hp = maxi(0, hp - amount)
	changed.emit(hp, max_hp)
	if hp == 0:
		died.emit()

func restore() -> void:
	hp = max_hp
	changed.emit(hp, max_hp)
