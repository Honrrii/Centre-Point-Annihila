# xvfb-run godot --fixed-fps 12 --disable-vsync --script tests/run.gd -- trade_pictures <out_dir> <shot,..> [hour]
# Pictures of the pack, the shops, what lies in the wilds and shots in the air.
# shots: pack goods buy sell mend spoils bow wand shield find:<id>. Needs a
# renderer. Not a pass/fail test.
extends "res://tests/test_foe_pictures.gd"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	out = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	get_window().size = Vector2i(1280, 720) if args[2].split(",")[0] in ["pack", "goods", "buy", "sell", "mend"] else Vector2i(960, 540)
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	region = market.get_node("Region")
	Game.clock_running = false
	Game.minutes = (float(args[3]) if args.size() > 3 else 15.0) * 60.0
	Foes.forget()
	Progress.forget()
	Progress.xp = 200000
	for id: StringName in Progress.DISCIPLINES:
		Progress.mastery[id] = 110
	Belongings.forget()
	Belongings.fate = 4
	Belongings.coins = 312
	for id: StringName in [&"glacier_longsword", &"crossing_kite", &"yew_longbow", &"moth_kris", &"garnet", &"wolf_pelt", &"burn_salve", &"smoked_trout", &"toll_token", &"steel_ingot", &"old_gear"]:
		Belongings.add(id)
	Belongings.add(&"arrow", 24)
	for uid: String in Belongings.gear:
		Belongings.wear_down(uid, 20.0 * int(uid))
	(market.get_node("Quality") as Quality).apply(0)  # drawn in software: plain settings
	get_viewport().scaling_3d_scale = 0.75
	market.add_child(camera)
	camera.fov = 50
	for shot: String in args[2].split(","):
		print("shot ", shot, " at ", Time.get_ticks_msec() / 1000, " s")
		var parts := shot.split(":")
		match parts[0]:
			"pack", "goods", "buy", "sell", "mend": await screen(parts[0])
			"spoils": await lying()
			"find": await find(parts[1])
			_: await use(parts[0])
	get_tree().leave()


func screen(which: String) -> void:
	market.hud.show()
	get_viewport().disable_3d = true  # the frame is all there is to see
	var at := Vector2(-152, 60)
	await stand(at, Vector3(at.x, 4, at.y + 4))
	look(market.player.global_position + Vector3(2, 2, 4), market.player.global_position + Vector3.UP)
	var panel: ItemsPanel
	if which in ["pack", "goods"]:
		panel = market.hud.get_node("PackPanel")
		panel.appear()
		panel.show_tab(0 if which == "pack" else 1)
		panel.pick(4 if which == "pack" else 1)
	else:
		panel = market.hud.get_node("TradePanel")
		(panel as TradePanel).open(Shop.new("Durra", region.people.shops))
		panel.show_tab(["buy", "sell", "mend"].find(which))
		panel.pick(6 if which == "buy" else 1)
	RenderingServer.render_loop_enabled = false
	for i in 4:
		await get_tree().process_frame
	panel.pick(4 if which == "pack" else 6 if which == "buy" else 1)
	await shoot(which)
	panel.close()
	get_viewport().disable_3d = false


func lying() -> void:
	market.hud.hide()
	var at := GLADE
	var y := region.height(at.x, at.y)
	await stand(at + Vector2(0, 9), Vector3(at.x, y + 2, at.y + 3))
	Belongings.piles["foe:x"] = {"coins": 9, "items": {"cinder_flamberge": 1}, "table": "guard", "day": 0}
	Belongings.piles["foe:y"] = {"coins": 9, "items": {"arrow": 3}, "table": "guard", "day": 0}
	Belongings.looted["chest:open"] = true
	var things: Array[Node3D] = [LootChest.new(&"open", &"guard"), LootChest.new(&"shut", &"guard"), LootChest.new(&"bag", &"guard", "satchel"), LootChest.new(&"stones", &"guard", "stone"), LootPile.new("foe:x"), LootPile.new("foe:y")]
	for i in things.size():
		var x := at.x + (i - 2.5) * 0.95
		things[i].position = Vector3(x, region.height(x, at.y), at.y)
		market.add_child(things[i])
	look(Vector3(at.x - 1.0, y + 1.5, at.y + 3.4), Vector3(at.x, y + 0.2, at.y))
	await wait(0.3)
	await shoot("spoils")
	for t in things:
		t.queue_free()


func find(id: String) -> void:
	market.hud.hide()
	for f: Array in Spoils.FINDS:
		if String(f[0]) == id:
			var face := Vector2.from_angle(PI / 2 - deg_to_rad(f[5]))
			var from := Vector2(f[3], f[4]) + face * 5.0
			var y := region.height(f[3], f[4])
			var eye := Vector3(from.x, region.height(from.x, from.y) + 1.7, from.y)
			await stand(Vector2(f[3], f[4]) + face * 14.0, eye)
			(market.get_node("Spoils") as Spoils).tend()
			look(eye, Vector3(f[3], y + 0.4, f[4]))
			await wait(0.3)
			await shoot("find_" + id)


func use(what: String) -> void:
	market.hud.hide()
	var at := GLADE
	var y := region.height(at.x, at.y)
	await stand(at, Vector3(at.x + 2.5, y + 1.6, at.y + 2.5))
	var player := market.player
	player.avatar.rotation.y = 0.0
	market.camera_rig.yaw = 0.0
	var foe := Foe.make(&"bone_walker", "", 3)
	foe.region = region
	foe.position = Vector3(at.x, region.height(at.x, at.y - 8.0), at.y - 8.0)
	market.add_child(foe)
	foe.set_physics_process(false)
	await wait(0.4)
	var id: StringName = {"bow": &"yew_longbow", "wand": &"choir_staff", "shield": &"watch_shortsword"}[what]
	Progress.mastery[&"focus"] = 1200
	if Belongings.count(id) == 0:
		Belongings.add(id)
	for uid: String in Belongings.gear:
		if Belongings.id_of(uid) == id:
			player.combat.wield(uid)
		if what == "shield" and Belongings.id_of(uid) == &"crossing_kite":
			Belongings.hang(uid)
	look(Vector3(at.x + 2.1, y + 1.7, at.y + 2.0), Vector3(at.x - 0.2, y + 1.15, at.y - 1.6))
	await wait(0.6)
	if what == "shield":
		player.combat.hold_guard = true
		await wait(0.5)
		await shoot("shield_guard")
	else:
		player.combat.attack(true)
		await wait(1.05 if what == "bow" else 0.6)
		await shoot(what + "_a")
		await wait(0.28 if what == "bow" else 0.45)
		await shoot(what + "_b")
	player.combat.hold_guard = false
	player.combat.calm()
	foe.queue_free()
