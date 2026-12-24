# xvfb-run godot --script tests/run.gd -- camp_pictures <out_dir> [den,den] [hour]
# Pictures of the hostile camps with their people in them. Needs a renderer.
extends Node

const VIEWS := {
	"road_ruin": [[Vector3(8.5, 4.2, 15.0), Vector3(-0.5, 0.6, 4.0)]],
	"ruin_camp": [[Vector3(13.0, 6.5, -9.0), Vector3(-1.0, 0.8, 7.0)], [Vector3(-3.4, 2.0, 1.0), Vector3(0.8, 0.9, 7.6)]],
	"hunters_rest": [[Vector3(-5.0, 2.6, -6.5), Vector3(1.0, 0.7, 1.5)]],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var out := args[1]
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	get_window().size = Vector2i(960, 540)
	var level: Level = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	Game.clock_running = false
	Game.minutes = (float(args[3]) if args.size() > 3 else 15.0) * 60.0
	get_viewport().scaling_3d_scale = 0.8
	level.hud.hide()
	var region := level.get_node("Region") as GreaterBellhaven
	var frontier := level.get_node("Frontier") as Frontier
	frontier.set_physics_process(false)
	level.player.process_mode = Node.PROCESS_MODE_DISABLED
	var eye := Camera3D.new()
	level.add_child(eye)
	eye.fov = 58
	for id: String in (args[2].split(",") if args.size() > 2 else VIEWS.keys()):
		var den := frontier.den(id)
		var at := Vector3(den.row.x, region.height(den.row.x, den.row.z), den.row.z)
		eye.global_position = at + Vector3(0, 3, 12)
		eye.look_at(at)
		eye.make_current()
		level.player.global_position = at + Vector3(0, 0, 30)
		region.settle(at, eye.global_position)
		while not region.settled():
			await get_tree().process_frame
			region.places._collect(9)
		region.settle(at, eye.global_position)
		print("settled ", Time.get_ticks_msec() / 1000)
		den.wake()
		if OS.has_environment("NO_FIRE"):
			for f in den.find_children("*", "CampFire", true, false):
				f.free()
		print("awake ", Time.get_ticks_msec() / 1000)
		for i in 90:
			await get_tree().physics_frame
		var n := 0
		for v: Array in VIEWS[id]:
			n += 1
			var from: Vector3 = at + v[0]
			from.y = region.height(from.x, from.z) + v[0].y
			var to: Vector3 = at + v[1]
			to.y = region.height(to.x, to.z) + v[1].y
			eye.global_position = from
			eye.look_at(to)
			for i in 20:
				await get_tree().physics_frame
			print("drawing ", Time.get_ticks_msec() / 1000)
			get_tree().paused = true
			RenderingServer.render_loop_enabled = true
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%s_%d.png" % [id, n]))
			RenderingServer.render_loop_enabled = false
			get_tree().paused = false
			print("picture: ", id, " ", Time.get_ticks_msec() / 1000, " s")
	get_tree().leave()
