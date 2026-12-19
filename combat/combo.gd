extends Node

@export_range(0.35, 2.0) var window := 0.95
@export var routes := {
	"L":"jab", "LL":"cross", "LLL":"uppercut", "LLR":"roundhouse",
	"LR":"side", "LRL":"hook", "LRR":"heavy",
	"R":"front", "RR":"spin", "RRL":"left_jab", "RL":"uppercut",
	"A":"aerial"
}
@export var alternatives := {"LRR":"knee"}
var path := ""
var timeout := 0.0
var move := ""
var step := 0

func _physics_process(delta: float) -> void:
	timeout -= delta

func select(key: String, next := "") -> void:
	if timeout <= 0 or not routes.has(path + key):
		path = ""
	path += key
	step = path.length() - 1
	timeout = window
	move = routes[path]
	preview(next)

func preview(key: String) -> void:
	if key != "" and alternatives.has(path + key):
		move = alternatives[path + key]
