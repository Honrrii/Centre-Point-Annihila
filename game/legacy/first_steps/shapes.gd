extends Node3D

# Shared primitive library. Batch static scenery by mesh and material.
var meshes := {}
var batches := {}

func geometry(kind: String, tint: String) -> PrimitiveMesh:
	var key := kind + tint
	if meshes.has(key):
		return meshes[key]
	var mesh: PrimitiveMesh
	if kind == "box":
		mesh = BoxMesh.new()
	elif kind == "orb":
		var ball := SphereMesh.new()
		ball.radial_segments = 8
		ball.rings = 4
		mesh = ball
	else:
		var column := CylinderMesh.new()
		column.radial_segments = 7
		column.height = 1
		column.top_radius = 0 if kind == "cone" else 0.36
		mesh = column
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint.trim_prefix("*"))
	if tint.begins_with("*"):
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	meshes[key] = mesh
	return mesh

func part(parent: Node3D, kind: String, pos: Vector3, size: Vector3, tint: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	parent.add_child(item)
	item.mesh = geometry(kind, tint)
	item.position = pos
	item.scale = size
	return item

func stamp(kind: String, pos: Vector3, size: Vector3, tint: String, tilt := 0.0):
	var mesh := geometry(kind, tint)
	if not batches.has(mesh):
		batches[mesh] = []
	var basis := Basis(Vector3.FORWARD, tilt) * Basis.from_scale(size)
	batches[mesh].append(Transform3D(basis, pos))

func bake():
	for mesh in batches:
		var node := MultiMeshInstance3D.new()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = batches[mesh].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, batches[mesh][i])
		node.multimesh = batch
		add_child(node)
	batches.clear()

func solid(parent: CollisionObject3D, pos: Vector3, size: Vector3):
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	parent.add_child(node)
	node.shape = shape
	node.position = pos
