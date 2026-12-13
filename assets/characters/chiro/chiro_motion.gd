extends Node3D

# The GLB is a set of rigid pieces in one shared coordinate system.
# Build pivots in that space before posing the arms out of their T-pose.
@onready var model: Node3D = $Model/world
@onready var player: CharacterBody3D = get_parent()
var chest: Node3D
var head: Node3D
var limbs: Array[Limb] = []
var punch := 0.0
var attack_tween: Tween
var phase := 0.0
var breath := 0.0
var motion := 0.0
var run := 0.0

class Limb:
	var side: int
	var shoulder: Node3D
	var elbow: Node3D
	var hip: Node3D
	var knee: Node3D
	var ankle: Node3D

func _joint(parent: Node3D, pivot: Vector3, pieces: Array) -> Node3D:
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.global_transform = model.global_transform.translated_local(pivot)
	for piece in pieces:
		piece.reparent(joint)
	return joint

func _ready() -> void:
	var face := []
	for piece in model.get_children():
		if str(piece.name) in ["head", "mouth", "smile"] or \
				piece.name.begins_with("hair"):
			face.append(piece)
	var upper := [model.get_node("torso"), model.get_node("neck")]
	for part in ["button1_37", "button1_15", "scarf", "scarf_tip"]:
		upper.append(model.get_node(part))
	for side in [-1, 1]:
		for part in ["eye", "iris", "pupil", "cheek"]:
			face.append(model.get_node(part + str(side)))
	chest = _joint(model, Vector3(0, 1, 0), upper)
	head = _joint(chest, Vector3(0, 1.63, 0), face)
	for side in [-1, 1]:
		var limb := Limb.new()
		limb.side = side
		var suffix := str(side)
		limb.shoulder = _joint(chest, Vector3(0.29 * side, 1.49, 0),
			[model.get_node("shoulder" + suffix), model.get_node("upper_arm" + suffix)])
		limb.elbow = _joint(limb.shoulder, Vector3(0.53 * side, 1.49, 0),
			[model.get_node("gauntlet" + suffix), model.get_node("glove" + suffix)])
		limb.hip = _joint(model, Vector3(0.12 * side, 0.94, 0), [model.get_node("thigh" + suffix)])
		limb.knee = _joint(limb.hip, Vector3(0.19 * side, 0.56, 0), [model.get_node("boot" + suffix)])
		limb.ankle = _joint(limb.knee, Vector3(0.22 * side, 0.16, 0), [model.get_node("foot" + suffix)])
		limbs.append(limb)
	_pose()

func _process(delta: float) -> void:
	var speed := player.get_real_velocity().slide(Vector3.UP).length() if player.is_on_floor() else 0.0
	var blend := 1.0 - exp(-14.0 * delta)
	motion = lerpf(motion, smoothstep(0.0, 1.8, speed), blend)
	run = lerpf(run, smoothstep(2.1, 4.9, speed), blend)
	breath = fmod(breath + delta * 2.6, TAU)
	phase = fmod(phase + delta * TAU * lerpf(1.4, 2.05, run) * motion, TAU)
	_pose()

func _pose() -> void:
	var swing := sin(phase) * motion
	# Lower the hips as the supporting leg swings away from vertical.
	var arc := swing * lerpf(0.42, 0.79, run)
	var reach_loss := 0.78 * (1.0 - cos(arc))
	model.position.y = -reach_loss + 0.13 * run * pow(absf(swing), 4.0)
	chest.position.y = 1.0 + 0.016 * sin(breath) * (1.0 - motion)
	chest.rotation = Vector3(0.14 * run, 0.13 * swing, 0)
	head.rotation = Vector3(-0.09 * run + 0.022 * sin(breath), -0.09 * swing, 0)
	for limb in limbs:
		var stride := swing * limb.side
		var lift := maxf(0.0, cos(phase) * limb.side) * motion
		var bend := lift * lerpf(0.62, 1.25, run)
		var thigh := -arc * limb.side - bend * 0.48
		limb.hip.rotation.x = thigh
		limb.knee.rotation.x = bend
		limb.ankle.rotation.x = -thigh - bend + lift * 0.08
		# Rotate the horizontal arm down, then swing opposite the leg.
		var drop := -limb.side * (1.31 - 0.04 * sin(breath))
		limb.shoulder.basis = Basis(Vector3.RIGHT, stride * (0.46 + run * 0.38) + 0.27 * run) * Basis(Vector3.BACK, drop)
		limb.elbow.rotation.y = -limb.side * (0.18 + motion * 0.18 + run * 0.76)

		if limb.side == -1:
			var extended := Basis(Vector3.UP, PI * 0.5)
			limb.shoulder.basis = limb.shoulder.basis.slerp(extended, punch)
			limb.elbow.rotation.y *= 1.0 - punch
	chest.rotation.x += punch * 0.28

func play_attack(windup: float) -> void:
	if attack_tween:
		attack_tween.kill()
	attack_tween = create_tween()
	attack_tween.tween_property(self, "punch", 1.0, windup).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	attack_tween.tween_property(self, "punch", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
