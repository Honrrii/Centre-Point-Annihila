# godot --fixed-fps 30 --script tests/run.gd -- horizon_pictures <out_dir> [lands] [views] [seconds apart] [frames]
# Pictures of the First Horizon with the player's body on it. Needs a renderer.
#   lands: all, or ids joined by commas.  views: wide, full, title, upper, face, side, feet,
#   land (the painting alone), still (the painting with all movement and air off)
#   With frames > 1 it saves a short sequence, `seconds apart`, for judging motion.
extends Node

## where from, looking at, lens, sharp at, blur
const VIEWS := {
	"wide": [Vector3(0.5, 1.75, 6.4), Vector3(0.6, 1.15, 0), 36.0, 6.4, 0.0],
	"title": [Vector3(0.0, 1.9, 5.6), Vector3(0.0, 1.35, 0), 38.0, 5.6, 0.0],
	"full": [Vector3(0.45, 1.35, 4.4), Vector3(0.45, 0.98, 0), 34.0, 4.4, 0.15],
	"upper": [Vector3(0.2, 1.5, 2.3), Vector3(0.2, 1.32, 0), 30.0, 2.3, 0.4],
	"face": [Vector3(0.1, 1.62, 1.1), Vector3(0.1, 1.60, 0), 26.0, 1.1, 0.7],
	"side": [Vector3(-1.5, 1.2, 4.0), Vector3(0.6, 1.0, 0), 34.0, 4.2, 0.1],
	"land": [Vector3(0, 1.55, 4.4), Vector3(0, 0.9, 0), 40.0, 4.4, 0.0],
	"still": [Vector3(0, 1.55, 4.4), Vector3(0, 0.9, 0), 40.0, 4.4, 0.0],
	"feet": [Vector3(0.5, 0.75, 1.7), Vector3(0.0, 0.08, 0), 30.0, 1.7, 0.2],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var horizon: FirstHorizon = (load("res://world/first_horizon/first_horizon.tscn") as PackedScene).instantiate()
	add_child(horizon)
	var names: Array = args[1].split(",") if args.size() > 1 and args[1] != "all" else horizon.landscapes().map(func(l: HorizonLandscape) -> String: return l.id)
	var views: Array = args[2].split(",") if args.size() > 2 else ["full"]
	var apart := float(args[3]) if args.size() > 3 else 0.0
	var count := int(args[4]) if args.size() > 4 else 1
	horizon.set_quality(int(OS.get_environment("HORIZON_LEVEL")) if OS.has_environment("HORIZON_LEVEL") else 2)
	var camera := Camera3D.new()
	add_child(camera)
	camera.current = true
	horizon.view_camera = camera
	var body := Avatar.new()
	horizon.stand.add_child(body)
	for id: String in names:
		horizon.show_landscape(id, 0.0)
		for view: String in views:
			var v: Array = VIEWS[view]
			body.visible = view != "title"
			horizon.cliff.visible = view not in ["land", "still"]
			horizon.air.visible = horizon.cliff.visible
			if not horizon.cliff.visible:
				body.visible = false
			if view == "still":
				for key in ["cloud_drift", "falls", "sway", "ripple", "glints", "flicker", "mist", "rays", "stars", "aurora", "surf", "underwater"]:
					horizon.backdrop._present.material_override.set_shader_parameter(key, 0.0)
				horizon._clock = 0.0
			camera.fov = v[2]
			camera.global_transform = horizon.clamp_view(v[0], v[1], v[2])
			horizon.set_focus(v[3], v[4])
			for frame in count:
				if frame > 0:
					horizon._clock += apart
				for i in (3 if frame == 0 else 1):
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var name_ := "%s_%s%s.png" % [id, view, "_%03d" % frame if count > 1 else ""]
				get_viewport().get_texture().get_image().save_png(out.path_join(name_))
				print(name_)
	get_tree().leave()
