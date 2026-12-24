# xvfb-run godot --fixed-fps 30 --script tests/run.gd -- figure <out_dir> [head|body|hands|moves|arms|shapes|decay|all|village [view,view] --quality=medium]
# Studio pictures of the player character on plain grey: portraits matched to
# the four headshots, full figure, one strip per clip, and the decay slider.
# Needs a renderer. Not a pass/fail test.
extends Node3D

var avatar: Avatar
var camera := Camera3D.new()
var out := "/tmp/figure"

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(name_hint: String) -> void:
	await frames(1)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_hint + ".png"))

## Camera on a circle around the figure. 0 is straight at her face.
func look(turn_deg: float, height: float, away: float, fov := 24.0, aim := -1.0) -> void:
	var a := deg_to_rad(turn_deg)
	camera.fov = fov
	camera.position = Vector3(sin(a) * away, height, -cos(a) * away)
	camera.look_at(Vector3(0, aim if aim >= 0.0 else height, 0))

## The same body in Bellhaven, through the game camera.
func village() -> void:
	get_window().size = Vector2i(960, 540)
	var market: Node3D = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	market.hud.controls.visible = false
	var player: PlayerController = market.player
	var cam: ThirdPersonCamera = market.camera_rig
	Game.clock_running = false
	await frames(1)
	var hours := market.get_node("GoldenHours")
	hours.label.visible = false
	var only := OS.get_cmdline_user_args()[3] if OS.get_cmdline_user_args().size() > 3 else ""
	# Name, time of day (GoldenHours preview), place, camera yaw, pitch, how far
	# her body is turned from it.
	for v in [["day_behind", 1, Vector3(0.6, 0, -14), 8.0, -12.0, 0.0],
			["golden_front", 2, Vector3(-0.6, 0, 5.0), 8.0, -4.0, 205.0],
			["golden_lake", 2, Vector3(-2, 0, -27), 150.0, -8.0, 130.0],
			["night_lane", 4, Vector3(0.6, 0, -14), 8.0, -8.0, 150.0],
			["cottage", 1, Vector3.ZERO, 0.0, -8.0, 150.0]]:
		if only and not v[0] in only.split(","):
			continue
		hours.preview = v[1]
		hours.apply_time()
		if v[0] == "cottage":
			market.get_node("LakeSong").discover("door")
			v[2] = player.global_position
		player.global_position = v[2]
		player.velocity = Vector3.ZERO
		cam.yaw = deg_to_rad(v[3])
		cam.pitch = deg_to_rad(v[4])
		cam.global_position = v[2] + Vector3.UP * cam.pivot_height
		player.avatar.rotation.y = deg_to_rad(v[3] + v[5])
		await frames(2)
		await shot("village_" + v[0])
		print("saved ", v[0], " after ", Time.get_ticks_msec() / 1000, " s")

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		out = args[1]
	var what := args[2] if args.size() > 2 else "all"
	DirAccess.make_dir_recursive_absolute(out)
	if what == "village":
		await village()
		get_tree().leave()
		return
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("3c3f42")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("8f8aa8")
	env.environment.ambient_light_energy = 0.65
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	# Warm sun high on her left, as in the headshots, with a cool fill.
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd9a8")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-38, 215, 0)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("b48cb0")
	fill.light_energy = 0.4
	fill.rotation_degrees = Vector3(-12, 140, 0)
	add_child(fill)
	add_child(camera)
	camera.current = true
	avatar = Avatar.new()
	add_child(avatar)
	await frames(20)
	if what in ["head", "all"]:
		get_window().size = Vector2i(720, 800)
		await frames(4)
		for v in [["1_front", 4.0], ["2_left", -76.0], ["3_back_left", -140.0], ["4_back", 180.0], ["5_right", 90.0], ["6_three_quarter", 32.0]]:
			look(v[1], 1.47, 1.75, 19.0, 1.56)
			await shot("head_" + v[0])
	if what in ["body", "all"]:
		get_window().size = Vector2i(720, 1100)
		await frames(4)
		for v in [["1_front", 0.0], ["2_three_quarter", -35.0], ["3_side", -90.0], ["4_back", 180.0]]:
			look(v[1], 1.15, 5.4, 22.0, 0.92)
			await shot("body_" + v[0])
	if what in ["hands", "all"]:
		get_window().size = Vector2i(900, 900)
		await frames(4)
		for v in [["front", 0.0, 0.82, 1.6, 16.0, 0.82], ["side", -80.0, 0.82, 1.6, 16.0, 0.82], ["neck", 0.0, 1.42, 1.2, 14.0, 1.40], ["legs", -30.0, 0.45, 2.4, 20.0, 0.40]]:
			look(v[1], v[2], v[3], v[4], v[5])
			await shot("close_" + v[0])
	if what in ["moves", "all"]:
		get_window().size = Vector2i(420, 560)
		await frames(4)
		look(-70.0, 1.1, 5.4, 24.0, 0.92)
		for v in [["walk", 1.5], ["run", 4.2], ["sprint", 7.2]]:
			for i in 40:
				avatar.animate(1.0 / 30.0, v[1], false)
				await get_tree().process_frame
			for i in 6:
				await shot("%s_%d" % [v[0], i])
				avatar.animate(1.0 / 30.0, v[1], false)
		for i in 40:
			avatar.animate(1.0 / 30.0, 0.0, false)
			await get_tree().process_frame
		avatar.reach()
		for i in 6:
			await shot("reach_%d" % i)
			await frames(5)
		for i in 60:
			avatar.animate(1.0 / 30.0, 0.0, false)
			await get_tree().process_frame
		for i in 6:
			avatar.animate(1.0 / 30.0, 0.0, i < 5)
			await shot("jump_%d" % i)
			for k in 3:
				avatar.animate(1.0 / 30.0, 0.0, i < 5)
				await get_tree().process_frame
	if what == "shapes":  # every face slider at -1 and +1, twelve faces to a strip
		get_window().size = Vector2i(200, 270)
		await frames(4)
		var liora := avatar.figure() as LioraBody
		var strip: Image
		var n := 0
		var ids := liora.shape_ids()
		for id in ids:
			for value: float in [-1.0, 1.0]:
				liora.set_shape(id, value)
				look(32.0, 1.60, 2.2, 9.6)
				await frames(1)
				await RenderingServer.frame_post_draw
				var picture := get_viewport().get_texture().get_image()
				picture.convert(Image.FORMAT_RGB8)
				if strip == null:
					strip = Image.create(2400, 270, false, Image.FORMAT_RGB8)
				strip.blit_rect(picture, Rect2i(0, 0, 200, 270), Vector2i(200 * (n % 12), 0))
				n += 1
				if n % 12 == 0 or n == ids.size() * 2:
					strip.save_png(out.path_join("shapes_%d.png" % ((n - 1) / 12)))
					strip = null
			liora.set_shape(id, 0.0)
		print("sliders: ", ", ".join(ids))
	if what in ["arms", "all"]:
		# Shoulders, sleeves and hands while she moves: every quarter of a
		# stride from the front, the side and the game camera's place behind.
		get_window().size = Vector2i(480, 560)
		await frames(4)
		for v in [["walk", 1.5], ["run", 4.2], ["sprint", 7.2]]:
			for i in 40:
				avatar.animate(1.0 / 30.0, v[1], false)
				await get_tree().process_frame
			for i in 4:
				for side in [["front", 20.0], ["side", -80.0], ["back", 165.0]]:
					look(side[1], 1.35, 3.0, 24.0, 1.12)
					await shot("arms_%s_%s_%d" % [v[0], side[0], i])
				for k in 5:
					avatar.animate(1.0 / 30.0, v[1], false)
					await get_tree().process_frame
	if what in ["decay", "all"]:
		get_window().size = Vector2i(560, 640)
		await frames(4)
		for view in [["decay", 1.55, 1.9, 19.0], ["decay_full", 1.05, 5.4, 22.0]]:
			look(14.0, view[1], view[2], view[3])
			for i in DecayProfile.STAGES.size():
				avatar.decay = DecayProfile.STAGES[i].decay
				await shot("%s_%d" % [view[0], i + 1])
	get_tree().leave()
