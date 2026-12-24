# godot --headless --script tests/run.gd -- characters
# Body-type and undead-decay feasibility spike (priority 7). For each body
# plan: collision capsule, camera height, walking speed, jump height and
# interaction reach, plus the shared pack socket and the decay slider.
# Speed, jump and reach must match across bodies (PROJECT_VISION.md).
extends Node

var market: Node3D
var player: PlayerController
var failures := 0
var results := {}

func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func place(pos: Vector3, look_at_point = null) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	if look_at_point != null:
		player.face_towards(look_at_point)
	await frames(6)

func measure(plan: String) -> Dictionary:
	player.avatar.build(plan)
	await frames(4)
	var r := {}
	var capsule := (player.get_node("Shape") as CollisionShape3D).shape as CapsuleShape3D
	r.radius = capsule.radius
	r.height = capsule.height
	r.pivot = market.camera_rig.pivot_height
	await place(Vector3(1, 0, 7.5))
	await frames(10)
	var start := player.global_position
	player.scripted_move = Vector3.FORWARD
	await frames(60)
	player.scripted_move = Vector3.ZERO
	r.walk = start.z - player.global_position.z
	await frames(30)
	var ground := player.global_position.y
	var peak := ground
	player._jump_queued = 0.1
	for i in 40:
		await frames(1)
		peak = maxf(peak, player.global_position.y)
	r.jump = peak - ground
	await frames(30)
	# Reach: stand about 1.9 m from the catch, facing it.
	var fish: Vector3 = market.tintinnel.global_position
	await place(Vector3(fish.x + 0.2, 0, fish.z + 1.9), fish)
	await frames(6)
	r.reaches_fish = player.sensor.focus != null and player.sensor.focus.get_parent() == market.tintinnel
	await place(Vector3(fish.x + 0.2, 0, fish.z + 4.5), fish)
	await frames(6)
	r.out_of_reach = player.sensor.focus == null or player.sensor.focus.get_parent() != market.tintinnel
	r.socket = player.avatar.find_child("SocketBack", true, false) != null
	r.pack = player.avatar.find_child("TravelPack", true, false) != null
	return r

func _ready() -> void:
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	player = market.player
	Game.clock_running = false
	await frames(20)

	for plan in Avatar.PLANS:
		print("Body plan: ", plan)
		var r := await measure(plan)
		results[plan] = r
		var want: Array = Avatar.PLANS[plan]
		check(is_equal_approx(r.radius, want[0]) and is_equal_approx(r.height, want[1]),
			"capsule %.2f m radius, %.2f m tall" % [r.radius, r.height])
		check(absf(r.pivot - r.height * 0.86) < 0.01, "camera pivot follows body height (%.2f m)" % r.pivot)
		check(r.reaches_fish, "can reach the Tintinnel from about 1.9 m")
		check(r.out_of_reach, "loses the prompt at about 4.5 m")
		check(r.socket and r.pack, "travel pack sits on the shared back socket")
		print("       walk %.2f m in 1 s, jump %.2f m" % [r.walk, r.jump])

	print("Same abilities on every body")
	var b: Dictionary = results["biped"]
	var q: Dictionary = results["quadruped"]
	check(absf(b.walk - q.walk) < 0.15, "walking distance matches (%.2f vs %.2f m)" % [b.walk, q.walk])
	check(absf(b.jump - q.jump) < 0.05, "jump height matches (%.2f vs %.2f m)" % [b.jump, q.jump])
	check(q.pivot < b.pivot, "quadruped camera sits lower (%.2f vs %.2f m)" % [q.pivot, b.pivot])

	print("Undead decay slider")
	var avatar := player.avatar
	for value in [0.0, 0.5, 1.0]:
		avatar.decay = value
		var all_set := true
		for m in avatar._materials:
			if not is_equal_approx(m.get_shader_parameter("decay"), value):
				all_set = false
		check(all_set and avatar._materials.size() > 3, "decay %.1f reaches all %d body materials" % [value, avatar._materials.size()])
	avatar.decay = 0.7
	avatar.build("biped")
	check(is_equal_approx(avatar.decay, 0.7), "switching body keeps the decay setting")
	var panel: CharacterPanel = market.character_panel
	panel.open()
	panel._on_decay(35.0)
	check(is_equal_approx(avatar.decay, 0.35), "character panel slider drives decay")
	for i in panel._plans.item_count:
		if panel._plans.get_item_metadata(i) == "quadruped":
			panel._on_plan(i)
	await frames(4)
	check(avatar.plan == "quadruped" and is_equal_approx(avatar.decay, 0.35), "character panel switches body, keeps decay")
	panel.close()

	print("Liora")
	avatar.decay = 0.0
	avatar.build("biped")
	await place(Vector3(1, 0, 7.5))
	var liora := avatar.find_child("Liora", true, false) as LioraBody
	check(liora != null, "the upright body is Liora")
	var clips := liora.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var missing: Array[String] = []
	for clip in ["idle", "walk", "run", "sprint", "jump_start", "fall", "land", "interact"]:
		if not clips.has_animation(clip):
			missing.append(clip)
	check(missing.is_empty(), "every clip is there (missing: %s)" % [missing])
	var face := liora.find_child("Head", true, false) as MeshInstance3D
	var shapes_ok := true
	for shape in ["blink", "smile", "brow_up", "gaunt"]:
		shapes_ok = shapes_ok and face.find_blend_shape_by_name(shape) >= 0
	check(shapes_ok, "blink, smile, brow and gaunt face shapes are there")
	var foot := liora.skeleton.find_bone("foot_l")
	var lowest := INF
	var highest := -INF
	player.scripted_move = Vector3.FORWARD
	for i in 60:
		await frames(1)
		var y := liora.skeleton.get_bone_global_pose(foot).origin.y
		lowest = minf(lowest, y)
		highest = maxf(highest, y)
	player.scripted_move = Vector3.ZERO
	check(highest - lowest > 0.12, "feet lift when she runs (%.2f m)" % (highest - lowest))
	await frames(40)
	var catch_at: Vector3 = market.tintinnel.global_position
	await place(Vector3(catch_at.x + 0.2, 0, catch_at.z + 1.9), catch_at)
	await frames(6)
	check(player.sensor.try_interact(), "she can use the Tintinnel")
	await frames(6)
	check(liora.tree["parameters/reach/active"], "using it plays the reach")

	if failures == 0:
		print("PASS body types and decay (", Avatar.PLANS.size(), " plans)")
		get_tree().leave(0)
	else:
		printerr("FAILED ", failures, " check(s)")
		get_tree().leave(1)
