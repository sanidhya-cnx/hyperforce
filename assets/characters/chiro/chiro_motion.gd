extends Node3D

# The GLB is a set of rigid pieces in one shared coordinate system.
# Build pivots in that space before posing the arms out of their T-pose.
@onready var model: Node3D = $Model/world
@onready var player: CharacterBody3D = get_parent()
var chest: Node3D
var head: Node3D
var limbs: Array[Limb] = []
var punch := 0.0
var coil := 0.0
var guard := 0.0
var combo := -1
@export_range(0.3, 3.0) var combo_reset := 0.95
var combo_timeout := 0.0
var pelvis: Node3D
@onready var clips: AnimationPlayer = $AnimationPlayer
var phase := 0.0
var breath := 0.0
var airtime := 0.0
var landing := 0.0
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
	pelvis = _joint(model, Vector3(0, 0.94, 0), [model.get_node("hips")])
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

# AnimationPlayer is advanced manually on the same ticks as MeleeComponent.
const CONTACT := 0.14
const STRIKES := [&"right", &"left", &"finish"]

func play_attack(windup: float) -> void:
	combo = (combo + 1) % 3 if combo_timeout > 0.0 else 0
	combo_timeout = combo_reset
	clips.play(STRIKES[combo], 0.045, CONTACT / windup)
	clips.advance(0.0)

func reset_motion() -> void:
	clips.stop()
	combo_timeout = 0.0
	punch = 0.0
	guard = 0.0
	coil = 0.0
	airtime = 0.0
	landing = 0.0
	motion = 0.0
	run = 0.0
	phase = 0.0

func _physics_process(delta: float) -> void:
	if not visible:
		return
	if clips.is_playing():
		clips.advance(delta)
	combo_timeout -= delta
	if player.is_on_floor():
		if airtime > 0.1:
			landing = 1.0
		airtime = 0.0
	else:
		airtime += delta
	landing = move_toward(landing, 0.0, 4.5 * delta)
	var travel := player.get_position_delta().slide(Vector3.UP).length() if player.is_on_floor() else 0.0
	var speed := travel / delta
	motion = lerpf(motion, smoothstep(0.0, 1.8, speed), 1.0 - exp(-22.0 * delta))
	run = lerpf(run, smoothstep(2.0, 5.0, speed), 1.0 - exp(-15.0 * delta))
	breath = fmod(breath + delta * 2.6, TAU)
	phase = fmod(phase + travel / (scale.x * _cycle_length()), 1.0)
	_pose()

func _cycle_length() -> float:
	return lerpf(1.78, 2.95, run)

func _pose() -> void:
	var swing := sin(phase * TAU) * motion
	var side := 1.0 if combo == 1 else -1.0
	var power := 1.0 if combo == 2 else 0.0
	var twist := side * (0.46 * coil - (0.48 + power * 0.24) * punch)
	var contact := lerpf(0.225, 0.133, run)
	var step_time := absf(wrapf(phase + 0.25, 0.0, 0.5) - 0.25)
	var arc := minf(step_time, contact) * _cycle_length()
	var flight := smoothstep(contact, 0.25, step_time)
	# Lower the hips enough for a planted foot to reach without scaling bones.
	var sink := 0.78 - sqrt(0.78 * 0.78 - arc * arc)
	model.position.y = -motion * (sink + 0.022) * (1.0 - flight) - 0.085 * coil - 0.13 * sin(PI * landing)
	pelvis.rotation.y = -0.12 * swing + 0.52 * twist
	chest.position.y = 1.0 + 0.015 * sin(breath) * (1.0 - motion)
	chest.rotation = Vector3(0.19 * run + (0.24 + 0.13 * power) * punch - 0.1 * coil,
		0.19 * swing * (1.0 - guard) + twist, 0.044 * swing + side * 0.1 * coil)
	head.rotation = Vector3(-0.65 * chest.rotation.x + 0.022 * sin(breath), -0.72 * chest.rotation.y, 0)
	for limb in limbs:
		var t := wrapf(phase + (0.5 if limb.side < 0 else 0.0), -contact, 1.0 - contact)
		_leg(limb, t, contact)
		_arm(limb, -swing * limb.side, limb.side == side)
		if airtime > 0:
			var tuck := smoothstep(0, 0.16, airtime) * smoothstep(-6.0, -1.0, player.velocity.y)
			limb.hip.rotation.x -= (0.64 + 0.4 * limb.side) * tuck
			limb.knee.rotation.x += 1.16 * tuck
			limb.ankle.rotation.x -= 0.24 * tuck
			limb.shoulder.rotate_z(0.48 * limb.side * tuck * (1.0 - guard))

func _leg(limb: Limb, t: float, contact: float) -> void:
	# During stance the ankle travels backward by the distance the body moved.
	var z := -t * _cycle_length()
	var lift := 0.0
	if t > contact:
		var u := (t - contact) / (1.0 - 2.0 * contact)
		z += smoothstep(0.0, 1.0, u) * _cycle_length()
		lift = sin(PI * u) * lerpf(0.16, 0.36, run)
		# Keep the toe clear during the airborne part of a running stride.
		lift = maxf(lift, 0.78 - sqrt(maxf(0.0, 0.78 ** 2 - z * z)) + model.position.y)
	z *= motion
	lift *= motion
	var down := 0.78 + model.position.y - lift
	# Two-link inverse kinematics in the model's YZ plane.
	var bend := acos(clampf((down * down + z * z - 0.38 ** 2 - 0.4 ** 2) / (2.0 * 0.38 * 0.4), -1.0, 1.0))
	var thigh := -atan2(z, down) - atan2(0.4 * sin(bend), 0.38 + 0.4 * cos(bend))
	limb.hip.rotation.x = thigh
	limb.knee.rotation.x = bend
	limb.ankle.rotation.x = -thigh - bend + lift * 0.6

func _arm(limb: Limb, stride: float, striking: bool) -> void:
	var drop := -limb.side * (1.3 - 0.025 * sin(breath))
	var swing := stride * (0.48 + 0.28 * run) + run * 0.34
	var bend := 0.18 + motion * 0.28 + run * (0.78 - 0.19 * stride)
	var shoulder := Basis(Vector3.RIGHT, swing) * Basis(Vector3.BACK, drop)
	var ready_angle := 0.54 * coil if striking else -0.36
	var ready_arm := Basis(Vector3.RIGHT, ready_angle) * Basis(Vector3.BACK, -limb.side * 1.25)
	shoulder = shoulder.slerp(ready_arm, guard)
	bend = lerpf(bend, 1.43, guard)
	if striking:
		# Counter the torso twist so the extended glove still travels forward.
		var extended := chest.basis.inverse() * Basis(Vector3.UP, -limb.side * 1.78)
		shoulder = shoulder.slerp(extended, punch)
		bend = lerpf(bend, 0.12, punch)
	limb.shoulder.basis = shoulder
	limb.elbow.rotation.y = -limb.side * bend

func sample_contact() -> void:
	# Land exactly on the key even when windup falls between physics ticks.
	clips.seek(CONTACT, true)
	_pose()
