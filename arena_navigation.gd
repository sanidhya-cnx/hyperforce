extends NavigationRegion3D

# All dimensions are in arena space. Raised objects remain jumpable by Chiro.
@export_range(0.5, 1.0) var clearance := 0.65
@export var crate_positions := PackedVector2Array([
	Vector2(-5, -1), Vector2(1, -6), Vector2(5, 1), Vector2(-1, 6),
	Vector2(-10, -8), Vector2(12, -9), Vector2(9, 11), Vector2(-11, 10)])
@export var platforms := PackedVector2Array([Vector2(-2, -6), Vector2(2, 6), Vector2(-12, 1), Vector2(12, -1)])
@export var walls := PackedVector2Array([Vector2(-7, 5), Vector2(7, -5), Vector2(-5, -11), Vector2(5, 11)])

var blocks: Array[Rect2] = []
var extent: float
const STONE := Color("42566a")
const TRIM := Color("92bac2")
const GOLD := Color("ffbd54")

func _ready() -> void:
	var floor_shape := $"../Ground/CollisionShape3D".shape as BoxShape3D
	extent = floor_shape.size.x * 0.5
	for side in [-1, 1]:
		_block(Vector2(side * extent, 0), Vector3(0.6, 2.8, extent * 2), STONE, false)
		_block(Vector2(0, side * extent), Vector3(extent * 2, 2.8, 0.6), STONE, false)
	for center in walls:
		var size := Vector3(0.6, 2.3, 4) if abs(center.x) > 6 else Vector3(4, 2.3, 0.6)
		var wall := _block(center, size, STONE)
		_box(wall, Vector3(0, 1.08, 0), Vector3(size.x, 0.14, size.z), TRIM)
	for center in platforms:
		var platform := _block(center, Vector3(2.6, 0.65, 1.25), STONE)
		_box(platform, Vector3(0, 0.27, 0), Vector3(2.61, 0.12, 1.26), TRIM)
		for x in [-1.05, 1.05]:
			_box(platform, Vector3(x, 0.335, 0), Vector3(0.12, 0.02, 1.22), GOLD)
	for center in crate_positions:
		var crate := _block(center, Vector3.ONE * 1.15, Color("b76939"))
		for sign_x in [-1, 1]:
			_box(crate, Vector3(0.44 * sign_x, 0, 0), Vector3(0.1, 1.17, 1.17), Color("643d30"))
			_box(crate, Vector3(0, 0.44 * sign_x, 0), Vector3(1.17, 0.1, 1.17), GOLD)
	for center in [Vector2(-8, -6), Vector2(8, 6), Vector2(-4, 10), Vector2(4, -10)]:
		var beacon := _block(center, Vector3(0.68, 2.2, 0.68), STONE)
		_box(beacon, Vector3(0, 0.83, 0), Vector3(0.7, 0.36, 0.7), GOLD)
	var dummy := $"../TrainingDummy" as StaticBody3D
	var radius := (dummy.get_node("CollisionShape3D").shape as CylinderShape3D).radius
	blocks.append(Rect2(Vector2(dummy.position.x, dummy.position.z), Vector2.ZERO).grow(radius))
	_build()
	dummy.tree_exiting.connect(_remove_dummy)

func _remove_dummy() -> void:
	blocks.pop_back()
	_build()

func _block(center: Vector2, size: Vector3, color: Color, interior := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = Vector3(center.x, size.y / 2, center.y)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	_box(body, Vector3.ZERO, size, color)
	if interior:
		var footprint := Vector2(size.x, size.z)
		blocks.append(Rect2(center - footprint / 2, footprint))
	return body

func _box(parent: Node3D, offset: Vector3, size: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box.size = size
	box.material = material
	instance.mesh = box
	instance.position = offset
	parent.add_child(instance)

# Split only at obstacle edges. Shared vertices connect the walkable rectangles.
func _build() -> void:
	var limit := extent - 0.3 - clearance
	var xs := [-limit, limit]
	var zs := xs.duplicate()
	var excluded: Array[Rect2] = []
	for block in blocks:
		var rect := block.grow(clearance)
		excluded.append(rect)
		for edge in [rect.position, rect.end]:
			var x := snappedf(edge.x, 0.05)
			var z := snappedf(edge.y, 0.05)
			if x not in xs:
				xs.append(x)
			if z not in zs:
				zs.append(z)
	xs.sort()
	zs.sort()
	var mesh := NavigationMesh.new()
	var vertices := PackedVector3Array()
	for z in zs:
		for x in xs:
			vertices.append(Vector3(x, 0, z))
	mesh.vertices = vertices
	var width := xs.size()
	for j in zs.size() - 1:
		for i in width - 1:
			var center := Vector2(xs[i] + xs[i+1], zs[j] + zs[j+1]) / 2
			if excluded.any(func(rect: Rect2): return rect.has_point(center)):
				continue
			var k := j * width + i
			mesh.add_polygon(PackedInt32Array([k, k+1, k+width+1, k+width]))
	navigation_mesh = mesh
