# xvfb-run godot --fixed-fps 12 --disable-vsync --script tests/run.gd -- foe_pictures <out_dir> <shot,..> [hour]
# Pictures of hostile creatures where they live. shots: a den's id, "line:a,b"
# is written line:a+b (kinds side by side in the glade), fight:kind (a blow
# exchanged), or pose:kind:clip:seconds[:metres[:turn]] (with the traveler for
# scale). LAND=sylvaris and so on for another land; AT=x,z moves the glade;
# SIZE=1600 makes them wider. Needs a renderer. Not a pass/fail test.
extends "res://tests/test_fight_scene.gd"

var GLADE := Vector2(-430, 46)
var region: Land
var camera := Camera3D.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	out = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var wide := int(OS.get_environment("SIZE")) if OS.has_environment("SIZE") else 960
	get_window().size = Vector2i(wide, wide * 9 / 16)
	if OS.has_environment("AT"):
		var at := OS.get_environment("AT").split_floats(",")
		GLADE = Vector2(at[0], at[1])
	var land := OS.get_environment("LAND")
	market = load("res://world/lands/%s/%s.tscn" % [land, land] if land else "res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	region = market.get_node("Region")
	Game.clock_running = false
	Game.minutes = (float(args[3]) if args.size() > 3 else 15.0) * 60.0
	Progress.forget()
	Foes.forget()
	market.add_child(camera)
	camera.fov = 50
	for shot: String in args[2].split(","):
		var parts := shot.split(":")
		match parts[0]:
			"line": await line(parts[1].split("+"))
			"pose": await pose(parts)
			"fight": await fight(StringName(parts[1]))
			_: await den(shot)
	get_tree().leave()


func stand(at: Vector2, eye: Vector3) -> void:
	var spot := Vector3(at.x, region.height(at.x, at.y) + 0.05, at.y)
	region.settle(spot, eye)
	market.player.global_position = spot
	while not region.settled():
		await get_tree().process_frame
		region.places._collect(9)
	region.settle(spot, eye)


func look(from: Vector3, to: Vector3) -> void:
	camera.global_position = from
	camera.look_at(to)
	camera.make_current()


func line(kinds: PackedStringArray) -> void:
	market.hud.hide()
	var y := region.height(GLADE.x, GLADE.y)
	var eye := Vector3(GLADE.x, y + 1.5, GLADE.y + 3.0 + kinds.size() * 0.75)
	await stand(GLADE + Vector2(0, 30), eye)
	var foes := []
	for i in kinds.size():
		var f := Foe.make(StringName(kinds[i]), "", 7 + i * 3)
		f.region = region
		var x := GLADE.x + (i - (kinds.size() - 1) * 0.5) * 1.35
		f.position = Vector3(x, region.height(x, GLADE.y), GLADE.y)
		market.add_child(f)
		f.figure.rotation.y = PI + 0.25
		f.yaw = f.figure.rotation.y
		f.set_physics_process(false)
		foes.append(f)
	look(eye, Vector3(GLADE.x, y + 0.95, GLADE.y))
	for i in 40:
		await get_tree().physics_frame
		for f: Foe in foes:
			f.figure.set_detail(0)
			f.figure.show_motion(1.0 / 60.0, Vector3.ZERO, "wary", false, false, 1.0)
	await shoot("line_" + "_".join(kinds).left(40))
	for f: Foe in foes:
		f.queue_free()


func den(id: String) -> void:
	market.hud.hide()
	var row: Dictionary = Bestiary.dens(region.id).filter(func(d: Dictionary) -> bool: return d.id == id)[0]
	var c := Vector2(row.x, row.z)
	var y := region.height(c.x, c.y)
	var d: FoeDen = (market.get_node("Frontier") as Frontier).den(id)
	await stand(c + Vector2(0, 34), Vector3(c.x, y + 3, c.y + 20))
	d.wake()
	await wait(1.5)
	for v: Array in [["a", Vector3(3, 3.4, 17)], ["b", Vector3(-15, 2.4, 3)]]:
		var eye := Vector3(c.x + v[1].x, 0, c.y + v[1].z)
		eye.y = maxf(region.height(eye.x, eye.z) + 1.6, y + v[1].y)
		region.settle(Vector3(c.x, y, c.y), eye)
		look(eye, Vector3(c.x, y + 1.0, c.y))
		await wait(0.3)
		await shoot("%s_%s" % [id, v[0]])


func fight(id: StringName) -> void:
	market.hud.show()
	var y := region.height(GLADE.x, GLADE.y)
	await stand(GLADE + Vector2(0, 2.2), Vector3(GLADE.x, y + 2, GLADE.y + 4))
	var player := market.player
	var combat := player.combat
	player.face_towards(Vector3(GLADE.x, y, GLADE.y))
	await wait(0.4)
	combat.raise("longsword")
	await wait(0.6)
	var f := Foe.make(id, "", 7)
	f.region = region
	f.position = Vector3(GLADE.x, y, GLADE.y)
	market.add_child(f)
	f.figure.rotation.y = PI
	f.yaw = PI
	f.mind.told(combat)
	market.camera_rig.yaw = -0.7
	(market.camera_rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()
	f.position = Vector3(GLADE.x, y, GLADE.y + 0.4)
	combat.attack(true)
	await wait(0.62)
	await shoot("fight_%s_hit" % id)
	for i in 400:
		await get_tree().physics_frame
		if f.fighter.state == Fighter.STRIKE and f.fighter.since > float(f.fighter.move.from):
			break
	await shoot("fight_%s_struck" % id)
	f.fighter._lose(9999.0, player, Vector3(0, 0, -1))
	await wait(1.6)
	await shoot("fight_%s_down" % id)
	f.queue_free()
	combat.calm()
	await wait(0.2)


func pose(parts: PackedStringArray) -> void:
	market.hud.hide()
	var id := StringName(parts[1])
	var y := region.height(GLADE.x, GLADE.y)
	var far := float(parts[4]) if parts.size() > 4 else 12.0
	var turn := deg_to_rad(float(parts[5])) if parts.size() > 5 else 0.6
	var tall: float = Bestiary.kind(id).height
	var eye := Vector3(GLADE.x + sin(turn) * far, 0, GLADE.y + cos(turn) * far)
	eye.y = maxf(region.height(eye.x, eye.z) + 1.7, y + tall * 0.25)
	await stand(GLADE + Vector2(0, 2.5 + float(Bestiary.kind(id).radius) * 2.2), eye)
	market.player.face_towards(Vector3(GLADE.x, y, GLADE.y))
	market.player.combat.raise("longsword")
	var f := Foe.make(id, "", 7)
	f.region = region
	f.position = Vector3(GLADE.x, y, GLADE.y)
	market.add_child(f)
	f.figure.rotation.y = PI
	f.yaw = PI
	f.set_physics_process(false)
	f.figure.set_detail(0)
	if f.figure is GiantBody and parts[2] != "sleep":
		f.figure.state = GiantBody.AWAKE
	f.figure.play(parts[2], 0.0)
	look(eye, Vector3(GLADE.x, y + tall * 0.5, GLADE.y))
	for i in int(float(parts[3]) * 60.0):
		f.figure.show_motion(1.0 / 60.0, Vector3.ZERO, "fight", false, true, 1.0)
		if i % 6 == 0:
			await get_tree().physics_frame
	await shoot("pose_%s_%s" % [id, parts[2]])
	f.queue_free()
	await wait(0.1)
