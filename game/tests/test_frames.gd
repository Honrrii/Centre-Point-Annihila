# godot --rendering-method forward_plus --script tests/run.gd -- frames <view,view> [--quality=low]
# What a picture costs to draw at set places, with the plants the chosen quality really
# draws (the tour always shows them all): draws, triangles, memory and the middle frame time.
# A place is name:x:height:z:yaw:pitch:hour as in the tour. Compare two versions on one
# computer, one after the other; on a software renderer only the ratio means anything.
extends Node

const FRAMES := 7


func _ready() -> void:
	var views: PackedStringArray = OS.get_cmdline_user_args()[1].split(",")
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(480, 270)
	var market: Level = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	market.hud.visible = false
	market.player.input_enabled = false
	Game.clock_running = false
	var camera := Camera3D.new()
	camera.fov = 62.0
	camera.far = 6000.0
	market.add_child(camera)
	for i in 2:
		await get_tree().process_frame
	camera.current = true
	var region: Node = market.get_node("Region")
	for view in views:
		var v := view.split_floats(":")
		var at := Vector3(v[1], region.height(v[1], v[3]) + v[2], v[3])
		Game.minutes = v[6] * 60.0
		market.get_node("GoldenHours").apply_time()
		market.player.global_position = Vector3(at.x, at.y - v[2] + 0.1, at.z)
		region.settle(at)
		camera.global_position = at
		camera.rotation_degrees = Vector3(v[5], -v[4], 0)
		for i in 4:
			await get_tree().process_frame
		var spans: Array[int] = []
		for i in FRAMES:
			var start := Time.get_ticks_usec()
			await get_tree().process_frame
			spans.append(Time.get_ticks_usec() - start)
		spans.sort()
		print("FRAMES %s ms %.0f draws %d tris %d vram %.0f ram %.0f" % [view.get_slice(":", 0), spans[FRAMES / 2] / 1000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, OS.get_static_memory_usage() / 1048576.0])
	market.queue_free()
	get_tree().leave(0)
