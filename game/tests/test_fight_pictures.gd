# xvfb-run godot --fixed-fps 30 --script tests/run.gd -- fight_pictures <out_dir> <family[:item[:shield]],..> <clip,..> [liora|<recipe build>] [side|front]
# One strip per move, eight moments each, from the clips themselves. Needs a
# renderer. Not a pass/fail test.
extends Node3D

const SHOTS := 8


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1]
	var clips := args[3].split(",")
	var who := args[4] if args.size() > 4 else "liora"
	var turn := {"side": 62.0, "front": 0.0, "back": 200.0}[args[5] if args.size() > 5 else "side"] as float
	DirAccess.make_dir_recursive_absolute(out)
	_studio()
	var size := Vector2i(330, 350)
	get_window().size = size
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 34
	camera.position = Vector3(0, 1.15, -4.6)
	camera.look_at(Vector3(0, 0.95, 0))
	camera.make_current()
	var holder := Node3D.new()
	holder.rotation_degrees.y = turn
	add_child(holder)
	var player: AnimationPlayer
	var skeleton: Skeleton3D
	var to_figure := Basis.IDENTITY
	if who == "liora":
		var body := LioraBody.new()
		holder.add_child(body)
		body.tree.active = false
		body.feet.active = false
		player = body.find_child("AnimationPlayer", true, false)
		skeleton = body.skeleton
		to_figure = Basis(Vector3.UP, PI)
	else:
		var v := Villager.new()
		v.recipe = VillagerCasting.varied(4, "traveller", who)
		holder.add_child(v)
		v.finish()
		v.feet.active = false
		player = v.animation
		player.add_animation_library("fight", load(PeopleKit.PATH + "combat/%s.res" % v._build.family))
		skeleton = v.skeleton
	var arms := HeldArms.new()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for what in args[2].split(","):  # family, family:item or family:item:shield
		var asked := what.split(":")
		var weapon := asked[0]
		var shield := asked[2] if asked.size() > 2 else ""
		arms.show_on(skeleton, to_figure, weapon, StringName(asked[1] if asked.size() > 1 else ""), StringName(shield))
		var sheet := Image.create(size.x * SHOTS, size.y * clips.size(), false, Image.FORMAT_RGB8)
		for row in clips.size():
			var id := "fight/" + Moves.clip_name(weapon, clips[row], shield != "")
			if not player.has_animation(id):
				continue
			player.play(id)
			var length := player.get_animation(id).length
			for i in SHOTS:
				player.seek(length * i / (SHOTS - 1.0) * 0.999, true)
				await get_tree().process_frame
				if weapon == "bow":
					var u := i / (SHOTS - 1.0)
					arms.draw_string(clampf(u * length / float(Moves.HEAVY.bow.from if clips[row] == "heavy" else Moves.LIGHT.bow[0].from) * 1.4 - 0.4, 0, 1) if clips[row] in Moves.BLOWS and u * length < 0.56 * length else 0.0, true)
				await RenderingServer.frame_post_draw
				var shot := get_viewport().get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, size), Vector2i(size.x * i, size.y * row))
		sheet.save_jpg(out.path_join("%s_%s.jpg" % [weapon, who]), 0.88)
	get_tree().leave()


func _studio() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("55585c")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("9a94b0")
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 160, 0)
	sun.light_color = Color("ffe6c4")
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 12)
	ground.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("6a6a66")
	ground.material_override = m
	add_child(ground)
