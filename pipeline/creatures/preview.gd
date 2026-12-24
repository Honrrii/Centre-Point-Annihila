# Pictures of a creature .glb before it is imported into the game. Needs a renderer:
#   xvfb-run godot --script ../pipeline/creatures/preview.gd -- GLB OUT.png SHADER clip@time[@yaw] ...
extends SceneTree

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(a[0], state)
	var model := doc.generate_scene(state)
	root.size = Vector2i(720, 720)
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(model)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(.62, .70, .74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(.62, .68, .85)
	env.environment.ambient_light_energy = .55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.glow_enabled = true
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = Color(1., .9, .74)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.
	world.add_child(sun)
	var mat := ShaderMaterial.new()
	mat.shader = load(a[2])
	mat.set_shader_parameter("surface_colour", load("res://assets/bellhaven/env004/surfaces_colour.webp"))
	mat.set_shader_parameter("surface_relief", load("res://assets/bellhaven/env004/surfaces_relief.webp"))
	for pair: String in OS.get_environment("SET").split(";", false):
		var kv := pair.split("=")
		mat.set_shader_parameter(kv[0], str_to_var(kv[1]))
	var box := AABB()
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
		if not OS.get_environment("ONLY").is_empty():
			m.visible = m.name in OS.get_environment("ONLY").split(",")
		if m.visible:
			box = m.get_aabb() if box.size == Vector3.ZERO else box.merge(m.get_aabb())
			print(m.name, " ", m.get_aabb(), " tris ", m.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * box.size.length() * 6.
	floor_.mesh = plane
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(.36, .38, .28)
	floor_.material_override = g
	world.add_child(floor_)
	var man := MeshInstance3D.new()  # somebody 1.8 m tall, for size
	var cap := CapsuleMesh.new()
	cap.radius = .25
	cap.height = 1.8
	man.mesh = cap
	man.position = Vector3(-box.size.x * .5 - .6, .9, box.size.z * .3)
	man.visible = OS.get_environment("MAN") != "0"
	world.add_child(man)
	var cam := Camera3D.new()
	cam.fov = 32
	world.add_child(cam)
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var shots := a.slice(3)
	var cols := int(OS.get_environment("COLS")) if OS.get_environment("COLS") else mini(shots.size(), 4)
	var sheet := Image.create(720 * cols, 720 * ceili(shots.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in shots.size():
		var s := shots[i].split("@")
		if player and s[0] != "rest":
			player.play(s[0])
			player.advance(0)
			player.seek(float(s[1]), true)
			player.pause()
		var yaw := deg_to_rad(float(s[2]) if s.size() > 2 else 35.)
		var zoom := float(s[3]) if s.size() > 3 else 1.
		var mid := box.get_center()
		if s.size() > 4:
			mid.y = box.position.y + box.size.y * float(s[4])
			mid.z += box.size.z * (float(s[5]) if s.size() > 5 else 0.)
		var away := maxf(box.size.y, Vector2(box.size.x, box.size.z).length() * .8) * 2.15 / zoom
		cam.position = mid + Vector3(sin(yaw), .14, cos(yaw)) * away
		cam.look_at(mid)
		for k in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, 720, 720), Vector2i(720 * (i % cols), 720 * (i / cols)))
	sheet.save_png(a[1])
	quit()
