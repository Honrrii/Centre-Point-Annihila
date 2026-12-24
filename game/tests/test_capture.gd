# xvfb-run godot --script tests/run.gd -- capture <out_dir>
# Saves reference screenshots of the market from fixed views. Needs a
# renderer (not --headless). Used for docs/images; not a pass/fail test.
extends Node

var market: Node3D
var player: PlayerController
var cam: ThirdPersonCamera

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(out: String, name_hint: String) -> void:
	await frames(20)
	var img := get_viewport().get_texture().get_image()
	img.save_png(out.path_join(name_hint + ".png"))
	print("saved ", name_hint)

func view(pos: Vector3, yaw_deg: float, pitch_deg := -12.0, body_turn_deg := 0.0) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.avatar.rotation.y = deg_to_rad(yaw_deg + body_turn_deg)
	cam.yaw = deg_to_rad(yaw_deg)
	cam.pitch = deg_to_rad(pitch_deg)
	cam.global_position = pos + Vector3.UP * cam.pivot_height
	await frames(30)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "/tmp/captures"
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1920, 1080)
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	player = market.player
	cam = market.camera_rig
	market.hud.controls.visible = false
	await frames(30)
	Game.clock_running = false
	await view(Vector3(-0.6, 0, 5.0), 8.0)
	await shot(out, "01_supper_table_env003_compare")
	await view(Vector3(0.6, 0, -14), 8.0)
	await shot(out, "02_lane_toward_market")
	var fish: Vector3 = market.tintinnel.global_position
	await view(Vector3(fish.x + 0.6, 0, fish.z + 2.0), 0.0, -18.0)
	await shot(out, "03_stall_before_hum")
	market.interact()
	await frames(220)
	await view(Vector3(fish.x + 1.0, 0, fish.z + 5.5), -70.0, -16.0)
	await shot(out, "04_thread_toward_harbor")
	await view(Vector3(8, 0, -36), -90.0, -10.0)
	await shot(out, "05_pier_thread")
	await view(Vector3(-3, 0, -30), 0.0, -10.0)
	player.avatar.build("quadruped")
	player.avatar.decay = 0.0
	await view(Vector3(-2, 0, -27), 150.0, -14.0, 70.0)
	await shot(out, "06_quadruped_living")
	player.avatar.decay = 1.0
	await shot(out, "07_quadruped_bone")
	player.avatar.build("biped")
	player.avatar.decay = 0.6
	await view(Vector3(-2, 0, -27), 150.0, -14.0, 50.0)
	await shot(out, "08_biped_partly_bone")
	Perf.overlay.visible = true
	player.avatar.decay = 0.0
	await view(Vector3(0.6, 0, -14), 8.0)
	await frames(60)
	await shot(out, "09_perf_overlay")
	Perf.overlay.visible = false
	await view(Vector3(20, 0, -36), -90.0, -8.0)
	await shot(out, "10_harbor_shallows_streamed")
	Realms.jump(Level.REALM_TEST)
	while Realms.busy or get_tree().current_scene == market:
		await get_tree().process_frame
	var realm := get_tree().current_scene
	realm.hud.controls.visible = false
	await frames(40)
	await shot(out, "11_realm_jump_test_space")
	get_tree().leave()
