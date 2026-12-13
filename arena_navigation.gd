extends NavigationRegion3D

# Flat arena: build four connected faces around the dummy, without a runtime bake.
func _ready() -> void:
	var dummy := $"../TrainingDummy" as StaticBody3D
	var shape := dummy.get_node("CollisionShape3D").shape as CylinderShape3D
	_build(dummy.position, shape.radius + 0.55)
	dummy.tree_exiting.connect(_build.bind(Vector3.ZERO, 0.0))

func _build(center: Vector3, clearance: float) -> void:
	var floor_shape := $"../Ground/CollisionShape3D".shape as BoxShape3D
	var extent := floor_shape.size * 0.5 - Vector3(0.6, 0, 0.6)
	var mesh := NavigationMesh.new()
	var points := PackedVector3Array()
	var corners := [Vector3(-1,0,-1), Vector3(1,0,-1), Vector3(1,0,1), Vector3(-1,0,1)]
	for corner in corners:
		points.append(corner * extent)
	if clearance > 0:
		for corner in corners:
			points.append(Vector3(center.x, 0, center.z) + corner * clearance)
	mesh.vertices = points
	if clearance > 0:
		for i in 4:
			var next := (i + 1) % 4
			mesh.add_polygon(PackedInt32Array([i, next, next + 4, i + 4]))
	else:
		mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	navigation_mesh = mesh
