# godot --headless --script tests/import_check.gd
# Checks that the Blender test crate imports at real scale with collision and its texture.
extends SceneTree

const ASSET := "res://assets/pipeline_test/import_test_crate.glb"
const SIZE := Vector3(1.0, 0.5, 0.6)  # metres in Godot axes: width, height, depth
const TOLERANCE := 0.01

func _initialize():
	var packed: PackedScene = load(ASSET)
	assert(packed != null, "asset did not import")
	var crate: Node3D = packed.instantiate()
	root.add_child(crate)
	await physics_frame
	await physics_frame

	var meshes := crate.find_children("*", "MeshInstance3D", true, false)
	assert(meshes.size() == 1, "expected one visible mesh, found %d" % meshes.size())
	var mesh: MeshInstance3D = meshes[0]
	var box := mesh.global_transform * mesh.get_aabb()
	print("mesh ", mesh.name, " size ", box.size, " min ", box.position)
	assert(box.size.is_equal_approx(SIZE) or (box.size - SIZE).abs().length() < TOLERANCE, "wrong size")
	assert(absf(box.position.y) < TOLERANCE, "origin is not at the base")
	assert(absf(box.get_center().x) < TOLERANCE and absf(box.get_center().z) < TOLERANCE, "origin is not centred")

	var material := mesh.get_active_material(0) as BaseMaterial3D
	assert(material != null and material.albedo_texture != null, "base colour texture missing")
	print("material ", material.resource_name, " texture ", material.albedo_texture.get_size())

	var bodies := crate.find_children("*", "StaticBody3D", true, false)
	assert(bodies.size() == 1, "expected one collision body from -convcolonly")
	var shapes := bodies[0].find_children("*", "CollisionShape3D", true, false)
	assert(shapes.size() == 1 and shapes[0].shape is ConvexPolygonShape3D, "convex collision shape missing")
	print("collision ", bodies[0].name, " shape ", shapes[0].shape.get_class())

	var query := PhysicsRayQueryParameters3D.create(Vector3(0, 2, 0), Vector3(0, -1, 0))
	var hit := root.get_world_3d().direct_space_state.intersect_ray(query)
	assert(not hit.is_empty(), "ray missed the crate")
	assert(absf(hit.position.y - SIZE.y) < TOLERANCE, "collision top is not at the crate top")
	print("ray hit top at y=", snappedf(hit.position.y, 0.001))

	print("PASS import scale, origin, texture, collision")
	quit()
