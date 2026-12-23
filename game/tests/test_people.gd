# xvfb-run godot --fixed-fps 30 --script tests/run.gd -- people <out_dir> <what> [names]
# Studio pictures of the townspeople kit. Needs a renderer; not a pass/fail test.
#   crowd [species] [seed]      twelve varied people
#   trades                      one of each occupation at work
#   heads <id,id>               portraits: front, three-quarter, side, rear
#   face <head>                one face: open, blinking, talking
#   clips <build,head> <clip,clip>
extends Node3D

var camera := Camera3D.new()
var out := "/tmp/people"

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(id: String) -> void:
	await frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(id + ".png"))

func studio() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("4a4d50")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("8f8aa8")
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	for l in [[Vector3(-32, 150, 0), Color("fff0d8"), 0.9, true], [Vector3(-12, -40, 0), Color("8fb0e8"), 0.35, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		sun.shadow_enabled = l[3]
		add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	(floor_mesh.mesh as PlaneMesh).size = Vector2(60, 60)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("55585a")
	floor_mesh.material_override = m
	add_child(floor_mesh)
	add_child(camera)
	camera.make_current()

func place(r: VillagerRecipe, at: Vector3, turn := 0.0) -> Villager:
	var v := Villager.new()
	v.recipe = r
	add_child(v)
	v.position = at
	v.rotation_degrees.y = turn
	v.finish()
	return v

func look(from: Vector3, to: Vector3, fov := 24.0) -> void:
	camera.fov = fov
	camera.position = from
	camera.look_at(to)

func pose(v: Villager, clip: String, t: float) -> void:
	v.play(clip)
	v.animate(0.01)
	v.animate(0.4)
	v.animation.seek(t, true)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		out = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	studio()
	var what := args[2] if args.size() > 2 else "crowd"
	var extra := args[3] if args.size() > 3 else ""
	match what:
		"crowd":
			var kinds := extra.split(",") if extra else PackedStringArray(["human"])
			var first := args[4].to_int() if args.size() > 4 else 1
			var trades := VillagerCasting.TRADES.keys()
			for i in 12:
				var v := place(VillagerCasting.varied(first + i, trades[i % trades.size()], kinds[i % kinds.size()]), Vector3((i % 6 - 2.5) * 1.15, 0, (i / 6) * -1.9 + 1.0), 0)
				pose(v, "idle", i * 0.2)
			look(Vector3(0, 2.2, -11), Vector3(0, 0.95, 0), 20)
			await shot("crowd")
			look(Vector3(0, 2.2, 11), Vector3(0, 0.95, 0), 20)
			await shot("crowd_back")
		"trades":
			var i := 0
			for id: String in VillagerCasting.TRADES:
				var v := place(VillagerCasting.varied(40 + i, id, "human"), Vector3((i % 5 - 2) * 1.5, 0, (i / 5) * -1.9 + 1.0), 25)
				pose(v, VillagerCasting.activity_for(id), 0.5)
				i += 1
			look(Vector3(0, 2.2, -11), Vector3(0, 0.95, 0), 20)
			await shot("trades")
		"face":  # <head>: one face large, then blinking, then talking
			var r := VillagerCasting.varied(3, "resident", PeopleKit.shared().heads[extra].kin)
			r.head = extra
			var v := place(r, Vector3.ZERO, 20)
			v.play("idle")
			v.animate(0.1)
			var at := v.skeleton.global_transform * v.skeleton.get_bone_global_pose(v._bones.head).origin
			look(at + Vector3(0, 0.05, -3), at + Vector3(0, 0.05, 0), 12)
			await shot("face")
			v._blink = -0.07
			v._small_motions(0.0)
			await shot("face_blink")
			v.skeleton.set_bone_pose_rotation(v._bones.jaw, Quaternion(Vector3.RIGHT, -float(v._head.jaw_turn)))
			await shot("face_talk")
		"heads":
			var ids := extra.split(",")
			var y := 0
			for id in ids:
				var r := VillagerRecipe.new()
				for s in 60:
					for kin: String in VillagerCasting.SPECIES:
						var c := VillagerCasting.varied(s, "resident", kin)
						if c.head == id:
							r = c
				for k in 4:
					place(r, Vector3(-k * 0.52, 0, y * 6.0), [0, 40, 90, 180][k]).play("idle")
				var top := PeopleKit.shape("builds", r.build).joints[PeopleKit.shared().bones.find("head")].y as float
				look(Vector3(-0.78, top + 0.10, y * 6.0 - 4.4), Vector3(-0.78, top + 0.06, y * 6.0), 17)
				await shot("head_" + id)
				y += 1
	get_tree().quit()
