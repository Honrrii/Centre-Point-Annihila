# xvfb-run godot --rendering-method forward_plus --fixed-fps 60 --script tests/run.gd -- room_pictures <out_dir> <address,address|all> [width] [hour] [rooms]
# One picture of each room in interiors.json, from the corner farthest from the
# door, and, without `rooms`, one
# through the open door from the street (<address>_door.jpg).
# Needs a renderer (not --headless).
extends Node


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "/tmp/rooms"
	var width := int(args[3]) if args.size() > 3 else 960
	DirAccess.make_dir_recursive_absolute(out)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(width, width * 9 / 16)
	var market: Level = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	market.hud.visible = false
	market.player.input_enabled = false
	market.player.hide()
	market.player.set_physics_process(false)
	Game.clock_running = false
	Game.minutes = (float(args[4]) if args.size() > 4 else 15.0) * 60.0
	var camera := Camera3D.new()
	camera.fov = 88.0
	camera.near = 0.04
	camera.far = 3000.0
	market.add_child(camera)
	await frames(2)
	camera.current = true
	var region: GreaterBellhaven = market.get_node("Region")
	region.weather.call_up("clear", true)
	market.get_node("GoldenHours").apply_time()
	if args.size() > 5 and args[5] == "rooms":  # the land is out of sight: don't draw it or its shadows
		for sun: DirectionalLight3D in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			sun.shadow_enabled = false
		for part: Node3D in [region.land, region.growth, region.colossus, region.life, region.surroundings, market.get_node("Outskirts"), market.get_node("Village") if market.has_node("Village") else region.life]:
			part.hide()
	for h in region.interiors.homes:
		if args.size() > 2 and args[2] != "all" and h.id not in args[2].split(",") or not h.info.has("bounds"):
			continue
		var b: Array = h.info.bounds
		var middle := h.at * Vector3(b[0], b[1] + 0.9, b[2])
		var door: Vector3 = h.at * Vector3(h.info.door[0], h.info.door[1], h.info.door[2])
		var eye := middle
		for x: int in [-1, 1]:
			for z: int in [-1, 1]:
				var corner := h.at * Vector3(b[0] + x * (b[3] - 0.9), b[1] + 2.2, b[2] + z * (b[4] - 0.9))
				if corner.distance_to(door) > eye.distance_to(door):
					eye = corner
		camera.far = 14.0  # the room and nothing else, for speed
		await _shoot(region, camera, h, eye, middle, "%s/%s.jpg" % [out, h.id])
		if args.size() > 5 and args[5] == "rooms":
			continue
		camera.far = 3000.0
		var d := h.doors[0]
		d.want = 1.65
		d.by_player = true
		await _shoot(region, camera, h, d.at * Vector3(0.5, 1.7, 4.2), d.at * Vector3(0, 1.4, -1), "%s/%s_door.jpg" % [out, h.id])
	market.queue_free()
	await frames(3)
	get_tree().leave()


func _shoot(region: GreaterBellhaven, camera: Camera3D, h: RegionInteriors.Home, eye: Vector3, to: Vector3, path: String) -> void:
	region.level.player.global_position = eye - Vector3.UP
	camera.look_at_from_position(eye, to)
	region.settle(eye - Vector3.UP, eye)
	for i in 200:
		if region.places.settled():
			break
		OS.delay_msec(10)
		region.places.tend(eye, eye - Vector3.UP, true)
	region.interiors.tend(eye - Vector3.UP, true)
	region.places.share_light(eye)
	await frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.9)
	print("ROOM %s draws %d tris %d" % [path.get_file(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
