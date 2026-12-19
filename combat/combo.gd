extends Node

@export_range(0.35, 2.0) var window := 0.95
@export var sequences := [
	["jab", "cross", "roundhouse"],
	["hook", "knee", "side"],
	["front", "cross", "uppercut"],
	["jab", "hook", "spin"],
	["left_jab", "front", "cross", "heavy"]
]
var index := -1
var timeout := 0.0
var move := ""
var step := 0
var finishing := false

func _physics_process(delta: float) -> void:
	timeout -= delta

func select(key: String) -> void:
	if key == "A":
		step = 0
		move = "aerial"
		finishing = false
		timeout = 0
		return
	if timeout <= 0 or finishing or index < 0:
		index = (index + 1) % sequences.size()
		step = 0
	else:
		step += 1
	timeout = window
	move = sequences[index][step]
	finishing = step == sequences[index].size() - 1
