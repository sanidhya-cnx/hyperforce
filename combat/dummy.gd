extends StaticBody3D

@onready var health: HealthComponent = $Health
@onready var bar: ProgressBar = $Display/Bar
@onready var body: Node3D = $Body
var flash: Tween
var hit_color := StandardMaterial3D.new()

func _ready() -> void:
	hit_color.albedo_color = Color(1, 0.19, 0.11)
	hit_color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bar.max_value = health.max_hp
	bar.value = health.hp
	health.changed.connect(_on_damage)
	health.died.connect(queue_free)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var anchor := global_position + Vector3.UP * 1.35
	bar.visible = not camera.is_position_behind(anchor)
	bar.position = (camera.unproject_position(anchor) - bar.size * 0.5).round()

func _on_damage(hp: int, maximum: int) -> void:
	bar.max_value = maximum
	bar.value = hp
	if flash:
		flash.kill()
	body.rotation.x = -0.22
	flash = create_tween().set_parallel()
	flash.tween_property(body, "rotation:x", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tint(hit_color)
	flash.tween_callback(_tint.bind(null)).set_delay(0.15)

func _tint(material: Material) -> void:
	for part in body.get_children():
		if part is MeshInstance3D:
			part.material_override = material
