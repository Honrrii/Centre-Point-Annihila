# godot --headless --script tests/run.gd -- market
# Plays the fish-market loop without a window: movement, camera collision,
# the CLAUDE.md interaction test (approach, leave range, trigger twice, reset),
# NPC dialogue and the play-area bounds. Exits non-zero on the first failure.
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
		await get_tree().physics_frame

func place(pos: Vector3, look_at_point = null) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	if look_at_point != null:
		player.face_towards(look_at_point)
	await frames(4)

func _ready() -> void:
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	player = market.player
	await frames(20)

	print("Movement")
	check(player.is_on_floor(), "player starts on the ground")
	var start := player.global_position
	player.scripted_move = Vector3.FORWARD
	await frames(60)
	player.scripted_move = Vector3.ZERO
	var walked := start.z - player.global_position.z
	check(walked > 3.0 and walked < 5.0, "walks about 4.2 m in 1 s (got %.2f)" % walked)
	player.scripted_move = Vector3.FORWARD
	player.scripted_sprint = true
	var before := player.global_position.z
	await frames(60)
	player.scripted_move = Vector3.ZERO
	player.scripted_sprint = false
	check(before - player.global_position.z > 5.5, "sprint is faster than walking (%.2f m)" % (before - player.global_position.z))
	await frames(20)
	var ground_y := player.global_position.y
	player._jump_queued = 0.1
	await frames(14)
	check(player.global_position.y - ground_y > 0.6, "jump leaves the ground (%.2f m)" % (player.global_position.y - ground_y))
	await frames(50)
	check(player.is_on_floor(), "lands again")

	print("Camera")
	var cam: ThirdPersonCamera = market.camera_rig
	await place(Vector3(1, 0, 0))
	cam.yaw = 0.0
	cam.pitch = deg_to_rad(-12)
	await frames(10)
	var on_screen := cam.camera.unproject_position(player.global_position + Vector3.UP)
	var view := cam.camera.get_viewport().get_visible_rect().size
	check(on_screen.x < view.x * 0.5, "character sits left of centre (x=%.0f of %.0f)" % [on_screen.x, view.x])
	check(not cam.is_obstructed(), "open lane: camera at full distance")
	# Back the player against the first cottage's east wall (x = -8 face) and
	# look east, so the camera would sit inside the cottage without collision.
	await place(Vector3(-7.4, 0, 6))
	cam.yaw = -PI / 2
	await frames(10)
	check(cam.is_obstructed(), "wall behind: spring arm shortens")
	var cam_x := cam.camera.global_position.x
	check(cam_x > -8.0, "camera stays out of the cottage (x=%.2f, wall at -8.0)" % cam_x)
	cam.yaw = 0.0

	print("Tintinnel: approach, trigger twice, leave, reset")
	var tin: Tintinnel = market.tintinnel
	var fish := tin.global_position
	await place(Vector3(fish.x, 0, fish.z + 6), fish)
	check(player.sensor.focus != tin.hum_spot, "out of reach: no hum prompt")
	await place(Vector3(fish.x, 0, fish.z + 1.6), fish)
	check(player.sensor.focus == tin.hum_spot, "in reach and facing: hum prompt shown")
	market.interact()
	await frames(80)
	check(Game.has_flag(Tintinnel.FLAG) and tin.reveals == 1, "first hum reveals the thread")
	await frames(140)
	check(tin.thread.visible and tin.thread.reveal_amount() > 0.99, "thread fully drawn")
	market.interact()
	await frames(80)
	check(tin.reveals == 1, "second hum in the same cycle does nothing new")
	await place(Vector3(fish.x, 0, fish.z + 6), fish)
	check(player.sensor.focus != tin.hum_spot, "leaving range clears the prompt")
	check(tin.thread.visible, "thread stays while away")
	Game.reset_scene_state()
	await frames(4)
	check(not Game.has_flag(Tintinnel.FLAG) and not tin.thread.visible and tin.hum_spot.enabled, "reset hides the thread and re-arms the fish")
	check(player.global_position.distance_to(player.spawn.origin) < 0.5, "reset returns the player to the start")
	await place(Vector3(fish.x, 0, fish.z + 1.6), fish)
	market.interact()
	await frames(80)
	check(tin.reveals == 2 and tin.thread.visible, "clue appears again after reset")

	print("NPC dialogue")
	var jo: Npc = market.get_node("Jo")
	await place(jo.global_position + Vector3(0, 0, 1.5), jo.global_position)
	check(player.sensor.focus == jo.talk, "Jo's talk prompt shown")
	market.interact()
	await frames(2)
	var hud: Hud = market.hud
	check(hud.in_dialogue() and hud.line.text == jo.dialogue.lines_after[0], "Jo speaks the after-thread line")
	check(not player.input_enabled and jo.talking, "player held and Jo faces them while talking")
	market.interact()
	await frames(2)
	check(not hud.in_dialogue() and player.input_enabled, "dialogue closes and control returns")
	Game.reset_scene_state()
	await frames(4)
	var mina: Npc = market.get_node("Mina")
	await place(mina.global_position + Vector3(0, 0, 1.4), mina.global_position)
	check(player.sensor.focus == mina.talk, "Mina's talk prompt shown")
	market.interact()
	await frames(2)
	check(hud.line.text == mina.dialogue.lines[0], "Mina's first line before the thread")
	for i in mina.dialogue.lines.size():
		market.interact()
		await frames(2)
	check(not hud.in_dialogue(), "all of Mina's lines advance and close")

	print("Bounds")
	await place(Vector3(4, 0, -10))
	player.scripted_move = Vector3.RIGHT
	await frames(120)
	player.scripted_move = Vector3.ZERO
	check(player.global_position.x < 7.4 and player.is_on_floor(), "lake edge stops the player (x=%.2f)" % player.global_position.x)
	await place(Vector3(10, 0, -36))
	player.scripted_move = Vector3.RIGHT
	await frames(300)
	player.scripted_move = Vector3.ZERO
	check(player.global_position.x > 24 and player.global_position.x < 26.2 and player.is_on_floor(), "pier walkable to its end (x=%.2f)" % player.global_position.x)
	check(player.global_position.distance_to(market.thread_end.global_position) < 3.0, "pier end reaches the thread's end")

	print("PASS market" if failures == 0 else "FAILED %d check(s)" % failures)
	get_tree().leave(1 if failures else 0)
