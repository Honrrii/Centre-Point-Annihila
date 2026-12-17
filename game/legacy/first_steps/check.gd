# godot --headless --script check.gd [-- host|guest]
extends SceneTree

func _initialize():
	var world = load("res://legacy/first_steps/grove.tscn").instantiate()
	root.add_child(world)
	for i in 30:
		await physics_frame
	var args = OS.get_cmdline_user_args()
	if not args.is_empty():
		var party = world.get_node("Party")
		if args[0]=="host":
			party.start_host()
		else:
			party.join("127.0.0.1")
			world.player.position.x = 2
		for i in 240:
			await physics_frame
			if party.ghosts.size()>0:
				break
		assert(party.ghosts.size()>0)
		var expected := 2 if args[0]=="host" else 0
		assert(absf(party.ghosts.values()[0].model.position.x-expected)<0.1)
		print("PASS remote position ",args[0])
		await create_timer(0.6).timeout
		party.disconnect_party()
	else:
		assert(world.player.is_on_floor())
		world.jump_request = true
		for i in 12:
			await physics_frame
		assert(world.player.position.y>0.65)
		for i in 45:
			await physics_frame
		world.roll_request = true
		for i in 21:
			await physics_frame
		assert(world.player.position.z<16 and world.stamina<90)
		world.player.position = Vector3(7,0.08,1.8)
		world.hp = 1
		for i in 5:
			await physics_frame
		assert(world.hp==100 and world.player.position.z>18)
		for p in world.LIGHTS:
			world.player.position = p+Vector3.BACK*1.5
			world.interact()
			world.interact()
		assert(world.collected==3)
		world.player.position = world.SHRINE+Vector3.BACK*1.5
		world.interact()
		assert(world.complete)
		print("PASS locomotion, hazard, respawn, gathering, shrine")
	quit()
