# xvfb-run -a godot --rendering-driver opengl3 --script tests/import_capture.gd -- OUTPUT.png
# Renders the Blender test crate beside a 1.8 m player-height post, for visual review.
extends SceneTree

func _initialize():
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(load("res://assets/pipeline_test/import_test_crate.glb").instantiate())
	var post := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 1.8, 0.1)
	post.mesh = box
	post.position = Vector3(1.0, 0.9, 0)
	world.add_child(post)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6, 6)
	ground.mesh = plane
	world.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	world.add_child(sun)
	var camera := Camera3D.new()
	world.add_child(camera)
	await process_frame
	camera.look_at_from_position(Vector3(2.2, 1.6, 2.6), Vector3(0.4, 0.5, 0))
	camera.current = true
	for i in 10:
		await process_frame
	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else "user://import_test.png"
	root.get_texture().get_image().save_png(path)
	print("SAVED ", path)
	quit()
