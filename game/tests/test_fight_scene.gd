# xvfb-run godot --fixed-fps 12 --script tests/run.gd -- fight_scene <out_dir> [yard|bout|panel]
# Pictures of the training yard and of a bout in the real scene. Needs a
# renderer. Not a pass/fail test.
extends Node

var market: Level
var out := ""


func shoot(id: String) -> void:
	print("picture: ", id, "  ", Time.get_ticks_msec() / 1000, " s")
	if DisplayServer.get_name() == "headless":
		return
	# Drawing in software is slow, so only these frames are drawn at all.
	get_tree().paused = true
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(id + ".png"))
	RenderingServer.render_loop_enabled = false
	get_tree().paused = false


func wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await get_tree().physics_frame


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[1]
	var part := args[2] if args.size() > 2 else "yard"
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	get_window().size = Vector2i(960, 540)
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	Game.clock_running = false
	var yard: TrainingYard = market.get_node("TrainingYard")
	var player := market.player
	var combat := player.combat
	get_viewport().scaling_3d_scale = 0.8
	yard.visit()
	await wait(0.3)
	if part == "yard":
		await shoot("yard_arrive")
		market.hud.hide()
		var c := Camera3D.new()
		market.add_child(c)
		c.fov = 55
		c.make_current()
		for v: Array in [["yard_wide", Vector3(9, 6.5, 13), Vector3(-0.5, 0.6, 0)], ["yard_posts", Vector3(-4.6, 1.7, 10.8), Vector3(-8.2, 0.9, 6.2)], ["yard_rack", Vector3(3.6, 1.6, 5.4), Vector3(4.2, 0.75, 8.2)], ["yard_partner", Vector3(2.2, 1.6, -4.6), Vector3(0, 1.0, -7.3)]]:
			c.global_position = yard.to_global(v[1])
			c.look_at(yard.to_global(v[2]))
			await shoot(v[0])
	elif part == "panel":
		Progress.xp = 300
		Progress.mastery = {&"longsword": 121, &"bow": 34, &"fists": 12, &"spear": 1600, &"shield": 27}
		(market.hud.get_node("SkillsPanel") as SkillsPanel).open()
		(market.hud.get_node("SkillsPanel") as SkillsPanel).plan_point(&"vitality")
		await shoot("skills")
	else:
		combat.raise("longsword")
		await wait(0.6)
		var p := yard.partners[2]
		yard.start(p)
		player.global_position = yard.to_global(Vector3(0, 0.05, 2.6))
		player.face_towards(yard.global_position)
		while p.mode != SparringPartner.SPARRING:
			await get_tree().physics_frame
		var spot := p.global_position
		player.global_position = spot + Vector3(-1.0, 0.0, 1.5)
		market.camera_rig.yaw = -0.9
		await wait(0.15)
		combat.attack(false)
		await wait(0.30)
		await shoot("bout_strike")
		await wait(0.45)
		combat.attack(true)
		await wait(0.60)
		await shoot("bout_heavy")
		await wait(0.8)
		combat.hold_guard = true
		var t := 0.0
		while p.fighter.state != Fighter.STRIKE and t < 6.0:
			t += 1.0 / 60.0
			await get_tree().physics_frame
			if p._warned > 0.0 and t > 0.0 and not has_meta("warned"):
				set_meta("warned", true)
				await shoot("bout_warning")
		await wait(0.33)
		await shoot("bout_guard")
	get_tree().leave()
