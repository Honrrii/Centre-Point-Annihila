# xvfb-run godot --rendering-method forward_plus --fixed-fps 60 --script tests/run.gd -- tour <out_dir> <view,view|all> [width] [--no-region]
# Pictures from set places in Greater Bellhaven, for comparing and reviewing.
# Needs a renderer (not --headless); on a software renderer allow ~10 s a view.
extends Node

## name -> [eye x, height above ground, z, yaw (0 looks north), pitch, hour]
const VIEWS := {
	"village": [-0.6, 1.9, 5.0, 8.0, -8.0, 17.4],
	"south_gate": [1.0, 2.2, 8.0, 180.0, -6.0, 16.5],
	"waterfront": [-17.0, 2.6, 88.0, 200.0, -4.0, 17.4],
	"waterfront_lake": [30.0, 3.2, 128.0, 82.0, -3.0, 17.6],
	"waterfront_high": [-22.0, 24.0, 70.0, 205.0, -20.0, 17.2],
	"market_hall": [-10.0, 1.9, 118.0, -90.0, -2.0, 13.0],
	"quarter": [-128.0, 2.4, 73.0, 88.0, -1.0, 11.5],
	"quarter_high": [-120.0, 20.0, 100.0, 62.0, -20.0, 17.0],
	"farm": [-150.0, 14.0, 300.0, 98.0, -10.0, 17.2],
	"bridge": [30.0, 6.0, -292.0, 62.0, 10.0, 16.8],
	"bridge_deck": [-40.0, 2.2, -286.0, 0.0, 2.0, 16.0],
	"upper_gate": [-41.0, 2.4, -380.0, 8.0, 8.0, 15.5],
	"upper_plaza": [-62.0, 2.6, -458.0, 0.0, 6.0, 15.0],
	"upper_high": [40.0, 60.0, -330.0, 38.0, -12.0, 17.2],
	"bell": [-62.0, 2.2, -575.0, 0.0, 22.0, 10.0],
	"skyline": [60.0, 3.0, 100.0, 12.0, 4.0, 17.5],
	"wilds": [-262.0, 2.4, -148.0, 160.0, -4.0, 9.5],
	"ruins": [-300.0, 3.0, -28.0, 60.0, 0.0, 9.5],
	"giant": [-430.0, 3.0, 62.0, 120.0, 2.0, 9.0],
	"pond": [-326.0, 3.0, -104.0, 40.0, -8.0, 10.0],
}


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "/tmp/tour"
	var wanted: Array = VIEWS.keys() if args.size() < 3 or args[2] == "all" else Array(args[2].split(","))
	var width := int(args[3]) if args.size() > 3 and args[3].is_valid_int() else 960
	DirAccess.make_dir_recursive_absolute(out)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(width, width * 9 / 16)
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
	await frames(2)
	camera.current = true
	# Full plant density and draw distance even when the rest is on Low for speed.
	Flora.set_quality(get_tree(), 1.0, 1.0)
	var region: Node = market.get_node_or_null("Region")
	for id: String in wanted:
		var v: Array = VIEWS[id] if VIEWS.has(id) else Array(id.split(":")).slice(1).map(func(s: String) -> float: return float(s))
		var ground: float = region.height(v[0], v[2]) if region else 0.0
		var at := Vector3(v[0], maxf(ground, -0.55) + v[1], v[2])
		Game.minutes = v[5] * 60.0
		market.player.global_position = at + Vector3(0, 0, 0)
		market.player.hide()
		market.player.set_physics_process(false)
		camera.global_position = at
		camera.rotation = Vector3(deg_to_rad(v[4]), deg_to_rad(v[3]), 0)
		if region:
			region.weather.call_up(RegionWeather.KINDS[int(v[6])] if v.size() > 6 else "clear", true)
			market.get_node("GoldenHours").apply_time()
			region.settle(at)
			region.colossus.tend(camera, 0.1, true)
			for i in 200:
				if region.places.settled():
					break
				OS.delay_msec(10)
				region.places.tend(at, at, true)
		await frames(1)
		market.get_node("GoldenHours").apply_time()
		await frames(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, id.get_slice(":", 0)], 0.92)
		print("TOUR %s draws %d tris %d" % [id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	market.queue_free()
	await frames(3)
	get_tree().leave()
