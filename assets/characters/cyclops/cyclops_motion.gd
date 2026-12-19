extends Node3D

# Pose controls mirror the bind hierarchy. Rotations stay local to each bone.
@onready var skeleton: Skeleton3D = $Model/Cyclops/Skeleton3D
var model: Node3D
var controls: Array[Node3D] = []
var brace := 0.0
var look_offset := Vector2.ZERO
var gaze := Vector2.ZERO
var touch := 0.0
var hurt := 0.0
var dying := false
var fall := 0.0
var sprint := 0.0
var full_speed_time := 0.0
@onready var player: CharacterBody3D = get_parent()
var chest: Node3D
var head: Node3D
var limbs: Array[Limb] = []
var punch := 0.0
var coil := 0.0
var guard := 0.0
var combo := -1
@onready var chain = $"../Melee/Combo"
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

func _ready() -> void:
	for index in skeleton.get_bone_count():
		var joint := Node3D.new()
		joint.name = skeleton.get_bone_name(index)
		var parent := skeleton.get_bone_parent(index)
		if parent < 0:
			add_child(joint)
		else:
			controls[parent].add_child(joint)
		joint.transform = skeleton.get_bone_rest(index)
		controls.append(joint)
	model = _bone("Root")
	chest = _bone("Chest")
	head = _bone("Head")
	pelvis = _bone("Pelvis")
	for side in [-1, 1]:
		var suffix := "R" if side < 0 else "L"
		var limb := Limb.new()
		limb.side = side
		limb.shoulder = _bone("Arm" + suffix)
		limb.elbow = _bone("Elbow" + suffix)
		limb.hip = _bone("Thigh" + suffix)
		limb.knee = _bone("Knee" + suffix)
		limb.ankle = _bone("Foot" + suffix)
		limbs.append(limb)
	_attach("VisorBeamOrigin", "Head", Vector3(0, 0.167, 0.2))
	_attach("LeftHandOrigin", "HandL", Vector3(0.15, 0, 0))
	_attach("RightHandOrigin", "HandR", Vector3(-0.15, 0, 0))
	player.get_node("Health").changed.connect(_damage)
	_pose()

func _bone(id: String) -> Node3D:
	return controls[skeleton.find_bone(id)]

func _attach(id: String, bone: String, offset: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = id
	_bone(bone).add_child(marker)
	marker.position = offset
	marker.rotation.y = PI

func _damage(hp: int, maximum: int) -> void:
	if hp < maximum:
		hurt = 1.0

func die() -> void:
	reset_motion()
	dying = true

# AnimationPlayer is advanced manually on the same ticks as MeleeComponent.
const CONTACT := 0.14
const STRIKES := [&"right", &"left", &"finish"]

var previous_pose: Array[Quaternion] = []
var blend_time := 0.0
var grounded := 1.0

func play_attack(windup: float) -> void:
	# Blend the outgoing limb pose as well as the AnimationPlayer curves.
	previous_pose.clear()
	for joint in controls:
		previous_pose.append(joint.quaternion)
	blend_time = minf(0.06, windup * 0.5)
	combo = chain.step
	clips.play(STRIKES[2 if chain.finishing else combo % 2], 0.045, CONTACT / windup)
	clips.advance(0.0)

func reset_motion() -> void:
	clips.stop()
	blend_time = 0.0
	gaze = Vector2.ZERO
	look_offset = Vector2.ZERO
	fighting = 0
	alert = 0
	brace = 0.0
	touch = 0.0
	hurt = 0.0
	dying = false
	fall = 0.0
	sprint = 0.0
	full_speed_time = 0.0
	combo = -1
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
	if dying:
		fall = minf(1.0, fall + delta / 0.72)
		_pose()
		return
	blend_time = maxf(0, blend_time - delta)
	grounded = move_toward(grounded, 1.0 if player.is_on_floor() else 0.0, delta * 9)
	brace = move_toward(brace, 1.0 if $"../Optics".mode == "R" else 0.0, delta * 4)
	touch = move_toward(touch, 1.0 if $"../Optics".mode in ["E","R"] else 0.0, delta * 8)
	gaze = gaze.move_toward(look_offset, delta * 4.0)
	look_offset = Vector2.ZERO
	_stance(delta)
	hurt = move_toward(hurt, 0.0, delta * 4.3)
	if clips.is_playing():
		clips.advance(delta)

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
	full_speed_time = full_speed_time + delta if speed >= 4.9 else 0.0
	sprint = lerpf(sprint, smoothstep(0.18, 0.4, full_speed_time), 1.0 - exp(-19.0 * delta))
	run = lerpf(run, smoothstep(2.0, 4.1, speed), 1.0 - exp(-15.0 * delta))
	breath = fmod(breath + delta * 2.6, TAU * 2)
	phase = fmod(phase + travel / (scale.x * _cycle_length()), 1.0)
	_pose()

func _cycle_length() -> float:
	return lerpf(1.96, 2.86, run) + 0.36 * sprint

@export var combat_radius := 5.0
@export var stance_delay := 2.0
var fighting := 0.0
var alert := 0.0

func _stance(delta: float) -> void:
	alert = maxf(0, alert - delta)
	for h: HealthComponent in get_tree().get_nodes_in_group("damage_targets"):
		if h.hp and h.team != player.health.team and h.get_parent() is CharacterBody3D and h.get_world_3d() == get_world_3d():
			if global_position.distance_to(h.global_position) <= combat_radius:
				alert = stance_delay
				break
	fighting = move_toward(fighting, 1.0 if alert > 0 else 0.0, delta * 4)

var idle := 0.0

func _pose() -> void:
	idle = (1.0 - motion) * (1.0 - guard) * (1.0 - maxf(touch, brace))
	idle *= grounded
	if dying:
		idle = 0
	var shift := sin(breath * 0.5) * idle
	model.position.x = 0.018 * shift
	var swing := sin(phase * TAU) * motion
	var side := 1.0 if chain.move in ["cross", "left_jab", "hook", "side", "knee"] else -1.0
	var power := 1.0 if chain.finishing else 0.0
	var twist := side * (0.46 * coil - (0.48 + power * 0.24) * punch)
	var contact := lerpf(0.225, 0.133, run)
	var step_time := absf(wrapf(phase + 0.25, 0.0, 0.5) - 0.25)
	var arc := minf(step_time, contact) * _cycle_length()
	var flight := smoothstep(contact, 0.25, step_time)
	# Lower the hips enough for a planted foot to reach without scaling bones.
	var sink := 1.10 - sqrt(1.10 * 1.10 - arc * arc)
	model.position.y = -motion * (sink + 0.022) * (1.0 - flight) - 0.085 * coil - 0.13 * sin(PI * landing)
	model.position.y -= (0.018 + fighting * (0.062 + 0.008*sin(breath*2))) * idle
	model.position.y -= 0.11 * brace
	pelvis.rotation.y = -0.12 * swing + 0.52 * twist
	chest.position.y = 1.42 + 0.015 * sin(breath) * (1.0 - motion)
	chest.rotation = Vector3(0.13 * run + 0.09 * sprint + (0.24 + 0.13 * power) * punch - 0.1 * coil,
		0.19 * swing * (1.0 - guard) + twist, 0.044 * swing + side * 0.1 * coil)
	chest.rotation.y += fighting * idle * (0.29 + 0.042*sin(breath))
	chest.rotation.x += fighting * idle * 0.13
	chest.rotation.z -= 0.028 * shift
	chest.rotation.x += 0.23 * brace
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

	head.rotation += Vector3(gaze.y, gaze.x, 0)
	_strike_pose(side)
	if touch > 0:
		_touch_visor()
	var recoil := sin(hurt * PI)
	chest.rotation.x -= recoil * 0.28
	chest.rotation.z += recoil * 0.12
	head.rotation.x -= recoil * 0.14
	var collapse := smoothstep(0.1, 1.0, fall)
	model.rotation.x = -collapse * 1.54
	model.position.y += 0.215 * collapse
	if dying:
		chest.rotation.x += sin(PI * fall) * 0.45
		for limb in limbs:
			limb.knee.rotation.x += sin(PI * fall) * 0.88
			limb.shoulder.rotate_z(limb.side * collapse * 0.43)
	for i in controls.size():
		if blend_time > 0:
			controls[i].quaternion = controls[i].quaternion.slerp(previous_pose[i], smoothstep(0,0.06,blend_time))
		skeleton.set_bone_pose_position(i, controls[i].position)
		skeleton.set_bone_pose_rotation(i, controls[i].quaternion)

func _leg(limb: Limb, t: float, contact: float) -> void:
	# During stance the ankle travels backward by the distance the body moved.
	var z := -t * _cycle_length()
	var lift := 0.0
	if t > contact:
		var u := (t - contact) / (1.0 - 2.0 * contact)
		z += smoothstep(0.0, 1.0, u) * _cycle_length()
		lift = sin(PI * u) * lerpf(0.16, 0.36, run)
		# Keep the toe clear during the airborne part of a running stride.
		lift = maxf(lift, 1.10 - sqrt(maxf(0.0, 1.10 ** 2 - z * z)) + model.position.y)
	z *= motion
	lift *= motion
	var down := 1.10 + model.position.y - lift
	# Two-link inverse kinematics in the model's YZ plane.
	var bend := acos(clampf((down * down + z * z - 0.56 ** 2 - 0.54 ** 2) / (2.0 * 0.56 * 0.54), -1.0, 1.0))
	var thigh := -atan2(z, down) - atan2(0.54 * sin(bend), 0.56 + 0.54 * cos(bend))
	limb.hip.rotation.x = thigh
	limb.knee.rotation.x = bend
	limb.ankle.rotation.x = -thigh - bend + lift * 0.6

func _arm(limb: Limb, stride: float, striking: bool) -> void:
	var drop := -limb.side * (1.38 - 0.025 * sin(breath))
	var swing := stride * (0.48 + 0.28 * run) + run * 0.34
	var bend := 0.18 + motion * 0.28 + run * (0.78 - 0.19 * stride)
	var shoulder := Basis(Vector3.RIGHT, swing) * Basis(Vector3.BACK, drop)
	shoulder = shoulder.slerp(Basis(Vector3.RIGHT, 0.13 + limb.side * 0.055) * Basis(Vector3.BACK, -limb.side * (1.28 + 0.025*sin(breath))), idle)
	bend += 0.23 * idle
	var defense := fighting * idle
	var raised := Basis(Vector3.RIGHT, -0.71 + 0.13*limb.side) * Basis(Vector3.BACK, -1.35*limb.side)
	shoulder = shoulder.slerp(raised, defense)
	bend = lerpf(bend, 1.72, defense)
	var ready_angle := 0.54 * coil if striking else -0.36
	var ready_arm := Basis(Vector3.RIGHT, ready_angle) * Basis(Vector3.BACK, -limb.side * 1.25)
	shoulder = shoulder.slerp(ready_arm, guard)
	bend = lerpf(bend, 1.43, guard)
	if striking and chain.move in ["jab", "left_jab", "cross", "uppercut", "hook"]:
		# Counter the torso twist so the extended glove still travels forward.
		var extended := chest.basis.inverse() * Basis(Vector3.UP, -limb.side * 1.78)
		var flex := 0.12
		if chain.move == "uppercut":
			extended = chest.basis.inverse() * Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.UP, -limb.side * 1.32)
			flex = 0.76
		elif chain.move == "hook":
			extended = chest.basis.inverse() * Basis(Vector3.UP, -limb.side * (0.62 + punch * 0.68))
			flex = 1.28
		shoulder = shoulder.slerp(extended, punch)
		bend = lerpf(bend, flex, punch)
	limb.shoulder.basis = shoulder
	limb.elbow.rotation.y = -limb.side * bend

func sample_contact() -> void:
	# Land exactly on the key even when windup falls between physics ticks.
	blend_time = 0.0
	clips.seek(CONTACT, true)
	_pose()

func _strike_pose(side: float) -> void:
	var move: String = chain.move
	model.rotation.y = 0
	for limb in limbs:
		limb.hip.rotation.z = 0.065 * limb.side * idle - model.position.x / 1.1
		limb.ankle.rotation.z = -limb.hip.rotation.z
		limb.hip.rotation.y = 0
	if move == "uppercut":
		model.position.y -= 0.06 * coil
		chest.rotation.x -= 0.46 * punch
	if move == "hook":
		chest.rotation.y -= side * 0.38 * punch
	if move not in ["front","side","spin","roundhouse","heavy","knee","aerial"] or guard <= 0:
		return
	var leg := limbs[0 if side < 0 else 1]
	var chamber := minf(1.0, coil + punch)
	var sweep := move in ["roundhouse","spin","side","heavy"]
	var lift := 1.86 if sweep else 1.62
	if move == "aerial":
		lift = 0.89
	if move == "spin":
		model.rotation.y = TAU * smoothstep(0, CONTACT, clips.current_animation_position)
	chest.rotation.x -= 0.65 * punch
	chest.rotation.z += side * 0.27 * chamber
	head.rotation.x += 0.53 * punch
	head.rotation.z -= side * 0.17 * chamber
	pelvis.rotation.y = side * chamber * (0.55 if sweep else 0.14)
	leg.hip.rotation.y = -pelvis.rotation.y * punch
	if move == "roundhouse":
		leg.hip.rotation.y += side * 0.88 * chamber * (1.0 - punch)
	if move == "heavy":
		chest.rotation.z += side * 0.21 * punch
		lift += 0.18
	leg.hip.rotation.x = lerpf(leg.hip.rotation.x, -lerpf(1.25, lift, punch), chamber)
	leg.hip.rotation.z = side * (0.65 if sweep else 0.14) * chamber * (1.0 - punch)
	leg.knee.rotation.x = lerpf(leg.knee.rotation.x, lerpf(1.94, 1.86 if move == "knee" else 0.15, punch), chamber)
	leg.ankle.rotation.x = lerpf(leg.ankle.rotation.x, -0.18, chamber)

# Place the wrist beside the visor with a two-link solve in chest space.
func _touch_visor() -> void:
	var limb := limbs[0]
	var goal := head.transform * Vector3(-0.20, 0.13, 0.11) - limb.shoulder.position
	var a := limb.elbow.position.length()
	var b := _bone("HandR").position.length()
	var d := clampf(goal.length(), absf(a-b)+0.001, a+b-0.001)
	var axis := goal.normalized()
	var pole := Vector3(-1,-1,0.55).slide(axis).normalized()
	var angle := acos(clampf((a*a+d*d-b*b)/(2*a*d),-1,1))
	var upper := axis*cos(angle) + pole*sin(angle)
	var lower := (goal - upper*a).normalized()
	var normal := upper.cross(lower).normalized()
	var pose := Basis(-upper, normal, (-upper).cross(normal))
	limb.shoulder.basis = limb.shoulder.basis.slerp(pose, touch)
	limb.elbow.rotation.y = lerpf(limb.elbow.rotation.y, upper.angle_to(lower), touch)
