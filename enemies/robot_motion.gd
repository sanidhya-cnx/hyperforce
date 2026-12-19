extends Node3D

const CONTACT := 0.32
@onready var actor = get_parent()
@onready var clips: AnimationPlayer = $Armor/AnimationPlayer
var striking := false
var dead := false

func _ready() -> void:
	clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for key in ["Idle", "Guard", "Run"]:
		clips.get_animation(key).loop_mode = Animation.LOOP_LINEAR
	clips.play("Idle")

func _physics_process(delta: float) -> void:
	if dead:
		clips.advance(delta)
		if not clips.is_playing():
			actor.queue_free()
		return
	if striking and not clips.is_playing():
		striking = false
	if not striking and actor.state != actor.State.STUNNED:
		var speed: float = actor.velocity.slide(Vector3.UP).length()
		var next := "Idle"
		if actor.state == actor.State.ATTACK:
			next = "Guard"
		elif speed > 0.1:
			next = "Run"
		if clips.current_animation != next:
			clips.play(next, 0.12)
		clips.speed_scale = clampf(speed / 3.1, 0.45, 1.4) if next == "Run" else 1.0
	clips.advance(delta)

func punch(windup: float) -> void:
	striking = true
	clips.speed_scale = 1.0
	clips.play("Punch", 0.06, CONTACT / windup)

func contact() -> void:
	if striking:
		clips.seek(CONTACT, true)

func cancel_punch() -> void:
	striking = false

func hit(duration: float) -> void:
	clips.speed_scale = 1.0
	clips.play("Hit", 0.04, 0.30 / maxf(duration, 0.08))
	clips.seek(0)

func die() -> void:
	dead = true
	clips.speed_scale = 1.0
	clips.play("Death", 0.055, 1.9)
