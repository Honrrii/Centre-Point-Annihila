# godot --headless --script tests/run.gd -- regions
# Regional transition feasibility (priority 8): the harbor cell streams in on
# a background thread near the market and out again far away, and a realm jump
# loads a whole separate region, then returns to the market with its state
# intact. Prints timings; these are from whatever machine runs the test.
extends Node

var market: Node3D
var player: PlayerController
var failures := 0

func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wait_until(cond: Callable, max_frames := 900) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()

func _ready() -> void:
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	player = market.player
	Game.clock_running = false
	await frames(10)

	print("Streaming the harbor shallows")
	var streamer: RegionStreamer = market.get_node("HarborStreamer")
	# The start is 62 m from the cell, inside the 75 m load radius.
	var loaded := await wait_until(func(): return streamer.state == RegionStreamer.State.LOADED)
	check(loaded, "cell streams in near the start (%s)" % str(streamer.last_report))
	check(streamer.cell != null and streamer.cell.get_child_count() > 50, "cell has its scenery")
	# Walk away past the 95 m unload radius (the far end of the hillside).
	player.global_position = Vector3(-50, 7, 8)
	await frames(5)
	check(streamer.state == RegionStreamer.State.UNLOADED and streamer.cell == null, "cell unloads past 95 m")
	player.global_position = Vector3(-30, 4, 0)
	await frames(5)
	check(streamer.state == RegionStreamer.State.UNLOADED, "no reload between the radii (stops flicker)")
	player.global_position = Vector3(5, 0, -36)
	loaded = await wait_until(func(): return streamer.state == RegionStreamer.State.LOADED)
	check(loaded, "cell streams back in on return (%s)" % str(streamer.last_report))

	print("Realm jump and return")
	# Hum to the catch first, so there is market state to keep.
	market.tintinnel._on_hum(player)
	await frames(5)
	player.global_position = Vector3(-3, 0, -34)
	await frames(5)
	Realms.jump(Level.REALM_TEST)
	var arrived := await wait_until(func(): return not Realms.busy and get_tree().current_scene != market, 3000)
	var realm := get_tree().current_scene
	check(arrived and realm.name == "RealmTest", "realm loads and becomes the current scene")
	check(not market.is_inside_tree(), "market leaves the tree but stays in memory")
	var report := Realms.last_report
	print("       realm load %.0f ms, swap %.0f ms, slowest frame while loading %.1f ms, total with fades %.0f ms" % [report.load_ms, report.swap_ms, report.worst_frame_ms, report.total_ms])
	var realm_player: PlayerController = realm.player
	await frames(10)
	check(realm_player.is_on_floor(), "player stands in the realm")
	check(get_viewport().get_camera_3d() == realm.camera_rig.camera, "realm camera is active")
	# Walk to the gate and use it.
	realm_player.face_towards(realm.return_gate.global_position)
	realm_player.global_position = Vector3(0, 0, -4)
	await get_tree().physics_frame
	await get_tree().physics_frame
	realm_player.face_towards(realm.return_gate.global_position)
	await frames(10)
	check(realm_player.sensor.focus == realm.return_gate, "return gate offers its prompt")
	realm.interact()
	var back := await wait_until(func(): return not Realms.busy and get_tree().current_scene == market, 600)
	check(back, "the gate returns to the market")
	report = Realms.last_report
	print("       return swap %.0f ms, total with fades %.0f ms" % [report.swap_ms, report.total_ms])
	await frames(5)
	check(not is_instance_valid(realm) or not realm.is_inside_tree(), "realm is freed")
	check(get_viewport().get_camera_3d() == market.camera_rig.camera, "market camera is active again")
	check(player.global_position.distance_to(Vector3(-3, 0, -34)) < 1.0, "player is where they left")
	check(Game.has_flag(Tintinnel.FLAG) and market.tintinnel.thread.revealed and market.tintinnel.reveals == 1, "market state is intact (thread still showing, revealed once)")

	if failures == 0:
		print("PASS streaming and realm jump")
		get_tree().leave(0)
	else:
		printerr("FAILED ", failures, " check(s)")
		get_tree().leave(1)
