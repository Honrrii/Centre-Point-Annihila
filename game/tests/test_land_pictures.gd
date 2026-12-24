# xvfb-run -a godot --fixed-fps 12 --disable-vsync --script tests/run.gd -- land_pictures <land> <out_dir> <shot> ...
# Pictures of a land across the sea. A shot is name:x,y,z:x,y,z[:hour], from where
# and at what, each y in metres above the ground or water there; or name:play, as
# the player sees it from the landing. Needs a renderer. Not a pass/fail test.
extends Node

var level: LandLevel
var region: FarLand


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false  # draw only the frames that are kept
	get_window().size = Vector2i(1152, 648)
	Game.clock_running = false
	level = load("res://world/lands/%s/%s.tscn" % [args[1], args[1]]).instantiate()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	region = level.get_node("Region")
	print("built in %d ms" % region.build_ms)
	var camera := Camera3D.new()
	camera.fov = 60
	camera.far = 4000
	level.add_child(camera)
	for shot: String in Array(args.slice(3)).filter(func(a: String) -> bool: return not a.begins_with("--")):
		var p := shot.split(":")
		Game.minutes = (float(p[3]) if p.size() > 3 else 15.0) * 60.0
		if p[1] == "play":
			(level.camera_rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()
			level.hud.show()
			region.step_ashore()
		else:
			level.hud.hide()
			var eye := _at(p[1])
			camera.look_at_from_position(eye, _at(p[2]))
			camera.make_current()
			region.settle(level.player.global_position, eye)
		for i in 240:
			await get_tree().process_frame
			region.places._collect(9)
			if i > 11 and region.settled():
				break
		get_tree().paused = true
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[2].path_join(p[0] + ".png"))
		RenderingServer.render_loop_enabled = false
		get_tree().paused = false
		print("%s: %d draws, %dk triangles" % [p[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().leave()


func _at(words: String) -> Vector3:
	var n := words.split_floats(",")
	return Vector3(n[0], maxf(region.height(n[0], n[2]), float(region.bank.plan.water)) + n[1], n[2])
