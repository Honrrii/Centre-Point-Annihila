# xvfb-run godot --fixed-fps 4 --disable-vsync --script tests/run.gd -- drawn [place,place] [--quality=high]
# What a frame asks of the graphics card at the places test_cost.gd looks at:
# draw calls, triangles, video memory, and how long a software renderer needs for
# it. APART=1 also takes the land
# apart, part by part; APART=Land,Growth only those parts. Only for comparing two versions on one computer; seconds here say nothing
# about a frame rate. Needs a renderer. Not a pass/fail test.
extends Node

const PLACES := {"market": [Vector2(0, 8), 0.0], "waterfront": [Vector2(-19, 112), 180.0], "artisan": [Vector2(-150, 72), 60.0], "farmland": [Vector2(-160, 306), 20.0],
	"wilds": [Vector2(-226, 70), 60.0], "ruin": [Vector2(-430, 36), 20.0], "upper": [Vector2(-60, -470), 180.0]}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	get_window().size = Vector2i(1280, 720)
	var level: Level = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	var region: Node3D = level.get_node("Region")
	Game.clock_running = false
	Game.minutes = 11.0 * 60.0
	level.hud.hide()
	var eye := Camera3D.new()
	level.add_child(eye)
	eye.fov = 65
	eye.far = level.camera_rig.find_children("*", "Camera3D", true, false)[0].far
	for place: String in (args[1].split(",") if args.size() > 1 and not args[1].begins_with("--") else PLACES.keys()):
		var at: Vector2 = PLACES[place][0]
		var spot := Vector3(at.x, region.height(at.x, at.y) + 0.1, at.y)
		level.player.global_position = spot
		eye.global_position = spot + Vector3.UP * 2.4
		eye.rotation = Vector3(deg_to_rad(-6), deg_to_rad(PLACES[place][1]), 0)
		eye.make_current()
		region.settle(spot, eye.global_position)
		while not region.settled():
			await get_tree().process_frame
			region.places._collect(9)
		region.settle(spot, eye.global_position)
		for i in 12:
			await get_tree().process_frame
		get_tree().paused = true
		RenderingServer.render_loop_enabled = true
		var spans := await _draw(5)
		var info := func(what: int) -> int: return RenderingServer.get_rendering_info(what)
		# The first frames still build their pipelines.
		print("DRAWN %-11s %5d draws   %6.2f M triangles   %4d MB video   %5.2f s a frame   %s" % [place, info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
			info.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, minf(spans[3], spans[4]), spans.map(func(s: float) -> String: return "%.1f" % s)])
		if OS.has_environment("SHOTS"):
			get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS").path_join(place + ".png"))
		if OS.has_environment("APART"):
			await _apart(region, minf(spans[3], spans[4]))
		RenderingServer.render_loop_enabled = false
		get_tree().paused = false
	get_tree().leave()


func _draw(frames: int) -> Array:
	var spans := []
	for i in frames:
		var t := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image()
		spans.append((Time.get_ticks_usec() - t) / 1000000.0)
	return spans


## With APART set: the same frame without one part of the land at a time.
func _apart(region: Node3D, whole: float) -> void:
	var triangles := func() -> float: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6
	var all: float = triangles.call()
	var parts := {}
	for part: Node in region.get_children():
		if part is Node3D:
			parts[String(part.name)] = [part]
	for it: Node in region.get_node("Growth").find_children("*", "GeometryInstance3D", true, false):
		var kind := String(it.name).rstrip("0123456789").split("_")[0]
		parts.get_or_add("Growth/" + kind, []).append(it)
	for it: Node in get_tree().root.find_children("*", "FogVolume", true, false):
		parts.get_or_add("mist", []).append(it)
	var asked := OS.get_environment("APART").split(",")
	for part: String in parts:
		if asked[0] != "1" and not part in asked:
			continue
		var shown: Array = parts[part].filter(func(n: Node) -> bool: return n.is_visible_in_tree())
		if shown.is_empty():
			continue
		for n: Node3D in shown:
			n.visible = false
		var spans := await _draw(3)
		if whole - spans[2] > whole * 0.015 or all - triangles.call() > 0.03:
			print("  without %-28s %5.2f s less   %5.2f M triangles less" % [part, whole - minf(spans[1], spans[2]), all - triangles.call()])
		for n: Node3D in shown:
			n.visible = true
