# xvfb-run godot --rendering-method forward_plus --script tests/run.gd -- armory_pictures <out.jpg> [id,id,..|all] [columns]
# Every weapon in the Armory side by side at one scale a row, for review. Needs
# a renderer. Not a pass/fail test.
extends Node3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = []
	if args.size() < 3 or args[2] == "all":
		for m in (load("res://combat/weapon_shapes.gd") as GDScript).get_script_method_list():
			if m.args.is_empty() and m.name.begins_with("_") and m.name not in ["_init", "_finish", "_sheet"]:
				ids.append((m.name as String).substr(1))
	else:
		ids = Array(args[2].split(","))
	var columns := int(args[3]) if args.size() > 3 else 12
	var cell := Vector2i(230, 420)
	var rows := ceili(ids.size() / float(columns))
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = cell
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("4a4b50")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("a8a4bc")
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -60, 0)
	sun.light_color = Color("ffe6c4")
	sun.light_energy = 1.3
	add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	camera.make_current()
	var it := MeshInstance3D.new()
	add_child(it)
	var tag := Label.new()
	tag.position = Vector2(8, 392)
	tag.add_theme_font_size_override("font_size", 15)
	add_child(tag)
	var sheet := Image.create(cell.x * columns, cell.y * rows, false, Image.FORMAT_RGB8)
	for i in ids.size():
		it.mesh = WeaponArt.mesh(ids[i])
		var box := it.mesh.get_aabb()
		var mid := box.get_center()
		camera.position = mid + Vector3(-3, 0.5, -0.9)
		camera.look_at(mid)
		camera.size = maxf(box.size.y * 1.12, box.size.z * 2.1)
		tag.text = "%s  %d" % [ids[i], it.mesh.surface_get_array_len(0) / 3]
		for k in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, cell), Vector2i(i % columns, i / columns) * cell)
	sheet.save_jpg(args[1], 0.9)
	get_tree().leave()
