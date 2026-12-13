extends Node

@export var enemy_scene: PackedScene
@export_range(1, 12) var minimum := 3
@export_range(1, 12) var maximum := 6
@export_range(0.1, 20) var delay := 3.0
@export_range(2.0, 12.0) var safe_distance := 4.5
@export_range(1.2, 4.0) var spacing := 1.8
@onready var player = $"../Player"
@onready var navigation: NavigationRegion3D = $"../Navigation"
var wave := 1
var remaining := 0
var pending := false
var countdown := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	_register($"../Enemy")
	_refresh()

func _register(enemy: CharacterBody3D) -> void:
	remaining += 1
	enemy.get_node("Health").died.connect(_defeated, CONNECT_ONE_SHOT)

func _defeated() -> void:
	remaining -= 1
	if remaining == 0 and not pending:
		pending = true
		countdown = delay
	_refresh()

func _refresh() -> void:
	$HUD/Label.text = "WAVE %d    •    %d LEFT" % [wave, remaining]

func _physics_process(delta: float) -> void:
	if not pending:
		return
	countdown -= delta
	if countdown > 0.00001 or player.health.hp == 0:
		return
	var count := rng.randi_range(mini(minimum, maximum), maxi(minimum, maximum))
	var positions := _locations(count)
	if positions.size() < count:
		# Never partially spawn a wave on a crowded or unsynchronized map.
		countdown = 0.25
		return
	pending = false
	wave += 1
	for point in positions:
		var enemy := enemy_scene.instantiate() as CharacterBody3D
		enemy.position = navigation.get_parent().to_local(point)
		navigation.get_parent().add_child(enemy)
		_register(enemy)
	_refresh()

func _locations(count: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var map := navigation.get_navigation_map()
	var origin: Vector3 = player.global_position.slide(Vector3.UP)
	var query := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.52
	capsule.height = 1.96
	query.shape = capsule
	for attempt in 300:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, rng.randf_range(0, TAU))
		var radius := rng.randf_range(safe_distance, safe_distance + (2.3 if attempt < 100 else 12.0))
		var point := origin + direction * radius
		if NavigationServer3D.map_get_closest_point(map, point).distance_to(point) > 0.02:
			continue
		var spawn := point + Vector3.UP
		if result.any(func(other: Vector3): return other.distance_to(spawn) < spacing):
			continue
		query.transform = Transform3D(Basis.IDENTITY, spawn)
		if not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			continue
		result.append(spawn)
		if result.size() == count:
			break
	return result
