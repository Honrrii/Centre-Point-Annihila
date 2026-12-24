# godot --headless --fixed-fps 60 --script tests/run.gd -- wild [part]
# parts: homes herds alarm hunt swarms giants talk ways count cost
# The peaceful animals and giants. homes: every home suits its kind and is clear
# of people. herds: they stay in place, on the ground, and keep the hours.
# alarm: they leave when pressed, birds land again, hunters scare them.
# hunt: a pack left alone brings one down, and the loss is counted. swarms:
# fish stay in water. giants: they walk, wait for people, wake and sleep again.
# talk: one kneels to be spoken with and lets you go again. ways: a company
# keeps its hour at dusk, the curious come to see, skimmers keep to the water.
# count: what is killed stays gone for a while, through saving; no leftovers. cost: processor
# time a frame of all of them at the busiest places (drawing isn't in it).
extends Node

var market: Level
var player: PlayerController
var region: GreaterBellhaven
var wild: Wildlife
var failures := 0


func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	player = market.player
	region = market.get_node("Region")
	wild = region.wildlife
	wild.forget()
	Foes.forget()
	Progress.forget()
	Game.clock_running = false
	await ticks(3)
	market.get_node("Frontier").clear()
	market.get_node("Frontier").set_physics_process(false)
	var args := OS.get_cmdline_user_args()
	var part := args[1] if args.size() > 1 else ""
	for p in ["homes", "herds", "alarm", "hunt", "swarms", "giants", "talk", "ways", "count", "cost"]:
		if part in ["", p]:
			print(p)
			await call(p)
	for effects: BlowEffects in market.find_children("*", "BlowEffects", true, false):
		effects.hush()
	print("PASS" if failures == 0 else "FAIL: %d" % failures)
	market.queue_free()
	await ticks(5)
	get_tree().leave(1 if failures else 0)


func _put(at: Vector2) -> void:
	player.global_position = Vector3(at.x, region.height(at.x, at.y) + 0.1, at.y)
	player.velocity = Vector3.ZERO


## Make one herd, whatever the camera sees, and let nothing else wake.
func _only(id: String, hour := 10.0) -> Herd:
	wild.set_process(false)
	Game.minutes = 3 * 1440.0 + hour * 60.0
	for h in wild.herds:
		h.sleep()
	await ticks(2)
	var h := wild.herd(id)
	h.wake()
	return h


func _run(h: Herd, seconds: float, each := Callable()) -> void:
	for i in int(seconds * 60.0):
		await get_tree().physics_frame
		h.tend(1.0 / 60.0, player.global_position)
		if each.is_valid():
			each.call()


# ----------------------------------------------------------------------------------------------------

func homes() -> void:
	_put(Vector2(0, 3))
	for h in wild.herds:
		h._learn()
		h._plan()
		var good := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in 20:
			good += int(h.spot(rng) != Vector3.INF)
		var home := region.habitat(h.row.x, h.row.z)
		check(good >= 16, "%s: %d of 20 places suit them (slope %.2f, building %.0f, road %.0f, forest %.2f, spots %d%s)" % [h.row.id, good, home.slope, home.building, home.road, home.forest, h._spots.size(), ", water %s" % h._water if h.row.get("drinks") else ""])
	for s in wild.swarms:
		if s.kind.has("string"):
			continue
		s._learn()
		check(s._spots.size() >= 12, "%s at (%d, %d): %d places" % [s.row.kind, s.row.x, s.row.z, s._spots.size()])
	var trunks := PackedVector2Array()
	for kind: String in ["oak", "maple", "birch", "pine", "willow"]:
		for buffer: PackedFloat32Array in region.bank.flora[kind].values():
			for i in range(0, buffer.size(), 16):
				trunks.append(Vector2(buffer[i + 3], buffer[i + 11]))
	for d: Dictionary in Bestiary.dens():
		if d.who[0] in [&"shard_sentinel", &"hollow_grove"]:
			var near := INF
			for t in trunks:
				near = minf(near, t.distance_to(Vector2(d.x, d.z)))
			var walls: float = region.habitat(d.x, d.z).building
			check(near > 9.0 and walls > 10.0, "%s has room to stand up (trunk %.1f m, walls %.1f m)" % [d.id, near, walls])
	for g in region.colossus.giants:
		var r: Array = g.row.round
		var worst := 0.0
		var wet := false
		for i in 24:
			var p := Vector2(g.row.x, g.row.z) + Vector2(cos(TAU * i / 24.0) * maxf(r[0], 3.0), sin(TAU * i / 24.0) * maxf(r[1], 3.0))
			var h := region.habitat(p.x, p.y)
			worst = maxf(worst, h.slope)
			wet = wet or h.water or h.building < 2.0
		var trunk := INF
		for i in 24:
			var at := Vector2(g.row.x, g.row.z) + Vector2(cos(TAU * i / 24.0) * r[0], sin(TAU * i / 24.0) * r[1])
			for t in trunks:
				trunk = minf(trunk, at.distance_to(t))
		check(worst < 0.5 and not wet and trunk > 6.0, "%s stands on open ground (steepest %.2f, nearest trunk %.1f m)" % [g.row.id, worst, trunk])


func herds() -> void:
	for id: String in ["valley_deer", "terrace_lampbacks", "south_hares", "pond_herons", "clearing_rooks", "pond_frogs", "stream_fernbacks"]:
		var h := await _only(id)
		_put(Vector2(h.row.x + h.row.roam + 45.0, h.row.z))
		var worst := {off = 0.0, jump = 0.0, wet = 0, clips = {}, moved = 0.0}
		var last := {}
		var first := {}
		for a in h.animals:
			first[a] = a.global_position
		await _run(h, 40.0, func() -> void:
			for a in h.animals:
				var at := a.global_position
				if a.state != Animal.FLY:
					worst.off = maxf(worst.off, absf(at.y - region.height(at.x, at.z)))
				if last.has(a):
					worst.jump = maxf(worst.jump, at.distance_to(last[a]))
				last[a] = at
				worst.wet += int(a.state != Animal.FLY and not h.suits(at))
				worst.clips[a.model.clip] = true
				worst.moved = maxf(worst.moved, at.distance_to(first[a])))
		check(h.animals.size() == h.head_count() and worst.off < 0.05 and worst.jump < 0.3 and worst.moved > 0.5, "%s: all %d there, on the ground (%.2f), never jumping (%.2f m), and about (%.1f m)" % [id, h.animals.size(), worst.off, worst.jump, worst.moved])
		check(worst.wet == 0, "%s keep to ground that suits them (%d)" % [id, worst.wet])
		check(worst.clips.size() >= 3, "%s do several things: %s" % [id, ", ".join(worst.clips.keys())])
	var deer := await _only("valley_deer", 23.0)
	await _run(deer, 1.0)
	check(deer.resting, "deer sleep at night")
	await _run(deer, 60.0)
	check(deer.animals.filter(func(a: Animal) -> bool: return a.model.clip == "lie").size() >= 5, "and lie down in cover")
	deer = await _only("north_deer", 12.0)
	check(deer.drinking and deer._water != Vector2.INF, "they go to the water at noon")
	check(not wild.herd("orchard_hedgehogs").about(12.0) and wild.herd("orchard_hedgehogs").about(23.0), "hedgehogs come out at night")


func alarm() -> void:
	for id: String in ["valley_deer", "south_hares", "clearing_rooks", "oak_grouse", "pond_herons", "terrace_lampbacks", "stream_fernbacks", "pond_frogs"]:
		var h := await _only(id)
		_put(Vector2(h.row.x + 200.0, h.row.z))
		await _run(h, 2.0)
		var a := h.animals[0]
		var start := a.global_position
		_put(Vector2(start.x + minf(1.5, float(a.kind.spook) * 0.35), start.z))
		var seen := {}
		await _run(h, 5.0, func() -> void: seen[a.state] = true)
		var gone := a.global_position.distance_to(player.global_position)
		match String(a.kind.startle):
			"curls": check(seen.has(Animal.CLOSED) and gone < 4.0, "%s close up and stay" % id)
			"walks": check(not seen.has(Animal.FLEE) and gone > 2.0, "%s move off without hurry (%.1f m)" % [id, gone])
			"flies": check(seen.has(Animal.FLY) and gone > 9.0, "%s fly up (%.1f m)" % [id, gone])
			_: check(seen.has(Animal.FLEE) and gone > minf(8.0, float(a.kind.far) * 0.4), "%s run (%.1f m)" % [id, gone])
		_put(Vector2(h.row.x + 220.0, h.row.z))
		await _run(h, 22.0)
		check(h.animals.all(func(b: Animal) -> bool: return b.calm() or b.state == Animal.WARY), "%s calm down again" % id)
	# A hunter does the same, and is worth more to flee.
	var h := await _only("terrace_lampbacks")
	_put(Vector2(h.row.x + 200.0, h.row.z))
	await _run(h, 1.0)
	var a := h.animals[0]
	var boar := Foe.make(&"boar", "test/0", 7)
	if boar:
		market.add_child(boar)
		boar.set_physics_process(false)
		boar.global_position = a.global_position + Vector3(6, 0, 0)
		wild.hunters.assign([boar])
		await _run(h, 1.0)
		check(h.animals.any(func(b: Animal) -> bool: return b.state == Animal.FLEE), "even lampbacks run from a boar")
		wild.hunters.clear()
		boar.queue_free()
	await ticks(2)


func swarms() -> void:
	wild.set_process(false)
	for s in wild.swarms:
		var eye := Vector3(s.row.x, region.height(s.row.x, s.row.z) + 2.0, s.row.z)
		_put(Vector2(s.row.x, s.row.z) + Vector2(3, 0))
		var hour := 22.0 if s.row.kind in ["firefly", "glow_moth"] else 12.0
		Game.minutes = 1440.0 + hour * 60.0
		var out := 0
		var jump := 0.0
		var last := {}
		for i in 600:
			s.tend(1.0 / 30.0, eye, hour, true)
			if not s.visible:
				break
			for n in s.multimesh.instance_count:
				var at := s.places[n]
				if s.kind.get("swims", false):
					var ground := region.height(at.x, at.z)
					var top := ground + region.water_over(Vector3(at.x, ground, at.z))
					out += int(at.y > top - 0.03 or at.y < ground)
				else:
					out += int(at.y < region.height(at.x, at.z))
				if last.has(n):
					jump = maxf(jump, at.distance_to(last[n]))
				last[n] = at
		check(s.visible and out == 0 and jump < 0.9, "%s: in their element (%d out), never jumping (%.2f m)" % [s.name, out, jump])
	var moths := wild.swarms.filter(func(s: Swarm) -> bool: return s.row.kind == "glow_moth")[0] as Swarm
	moths.tend(0.03, Vector3(moths.row.x, 30, moths.row.z), 12.0, true)
	check(not moths.visible, "moths are not out by day")


func giants() -> void:
	Game.minutes = 1440.0 + 600.0
	var walker := region.colossus.giant("stone_warden")
	region.colossus.set_process(false)
	var camera := Camera3D.new()
	market.add_child(camera)
	# Find a moment in the middle of a walk.
	while not walker.stance(Game.minutes * Game.seconds_per_minute)[2]:
		Game.minutes += 0.5
	var now := walker.stance(Game.minutes * Game.seconds_per_minute)
	camera.global_position = now[0] + Vector3(20, 3, 0)
	_put(Vector2(now[0].x + 30, now[0].z))
	walker.tend(camera, 0.1, true)
	check(walker.model != null and walker.legs.size() >= 2, "the stone warden is there when you come near")
	await ticks(2)
	check(walker.model.clip == "walk", "and walks")
	var ahead := Vector3(-sin(now[1]), 0, -cos(now[1]))
	_put(Vector2(now[0].x + ahead.x * 6.0, now[0].z + ahead.z * 6.0))
	var stood := walker.global_position
	for i in 120:
		Game.minutes += 1.0 / 60.0 / Game.seconds_per_minute
		walker.tend(camera, 1.0 / 60.0)
		await get_tree().physics_frame
	check(walker.global_position.distance_to(stood) < 0.3 and walker.model.clip != "walk", "it waits for somebody in its way (%.2f m, %s)" % [walker.global_position.distance_to(stood), walker.model.clip])
	camera.global_position = Vector3(0, 3, 0)
	walker.tend(camera, 0.1)
	check(walker.model == null, "and costs nothing from the village")
	var sleeper := region.colossus.giant("old_gate")
	_put(Vector2(sleeper.row.x + 8.0, sleeper.row.z))
	camera.global_position = player.global_position
	sleeper.tend(camera, 0.1, true)
	check(sleeper.state == WildGiant.ASLEEP and sleeper.model.clip == "sleep", "the old gate sleeps")
	var states := {}
	for i in 60 * 20:
		sleeper.tend(camera, 1.0 / 60.0)
		states[sleeper.state] = true
	check(states.has(WildGiant.WAKING) and sleeper.state == WildGiant.UP, "wakes for company")
	_put(Vector2(sleeper.row.x + 90.0, sleeper.row.z))
	for i in 60 * 45:
		sleeper.tend(camera, 1.0 / 60.0)
	check(sleeper.state == WildGiant.ASLEEP, "and goes back to sleep (state %d)" % sleeper.state)
	var bell := region.colossus.giant("hour_keeper")
	Game.minutes = 1440.0 + 659.0
	camera.global_position = Vector3(bell.row.x + 20.0, 40, bell.row.z)
	bell.tend(camera, 0.1, true)
	Game.minutes += 2.0
	bell.tend(camera, 0.1)
	check(bell.model.clip == "toll", "the bell keeper rings the hour")
	for g in region.colossus.giants:
		if g.model:
			g._unmake()
	camera.queue_free()
	await ticks(2)



func talk() -> void:
	var from := region.colossus.giant("hour_keeper").row
	var g := WildGiant.new()
	g.setup({id = "test_talker", kind = "hedge_shepherd", x = from.x, z = from.z, habit = "walks", round = [5, 4], leg = 0.9, weight = 1.0, does = "tend",
		talk = {title = "Somebody", first = ["One.", "Two."], again = [["Three."], ["Four."]], toward = [0, 0]}}, region)
	market.add_child(g)
	var camera := Camera3D.new()
	market.add_child(camera)
	Game.minutes = 1440.0 + 600.0
	while g.stance(Game.minutes * Game.seconds_per_minute)[2]:
		Game.minutes += 0.05
	var at: Vector3 = g.stance(Game.minutes * Game.seconds_per_minute)[0]
	_put(Vector2(at.x + 5.0, at.z))
	camera.global_position = player.global_position + Vector3.UP * 2.0
	g.tend(camera, 0.1, true)
	for i in 240:
		g.tend(camera, 1.0 / 60.0)
	check(g.model.clip == "tend", "at its stops it does its work (%s)" % g.model.clip)
	var hud := market.hud
	for time in 3:
		await ticks(90)
		check(g._ear != null and g._ear.enabled, "it can be spoken with")
		g._ear.interact(player)
		check(not player.input_enabled and g.model.clip == "kneel", "it kneels first, and you wait")
		for i in 900:
			g.tend(camera, 1.0 / 60.0)
			if hud.in_dialogue():
				break
		check(hud.in_dialogue() and hud.line.text == ["One.", "Three.", "Four."][time], "then it says something new: %s" % hud.line.text)
		while hud.in_dialogue():
			hud.advance_dialogue()
		g.tend(camera, 1.0 / 60.0)
		check(player.input_enabled and g.model.clip == "rise", "lets you go, and gets up")
		var pointed := false
		for i in 1500:
			g.tend(camera, 1.0 / 60.0)
			pointed = pointed or g.model.clip == "point"
			if g._said == WildGiant.SILENT:
				break
		check(pointed and g._said == WildGiant.SILENT, "shows the way, and goes back to its work")
	region.memory.met.erase("giant/test_talker")
	g.queue_free()
	camera.queue_free()
	await ticks(2)


func ways() -> void:
	_put(Vector2(0, 3))
	# The bell herd, at dusk.
	var h := await _only("south_campanella", 17.7)
	h._plan()
	check(h.keeping, "at dusk the bell herd keeps its hour")
	await _run(h, 50.0)
	var worst := 0.0
	for a in h.animals:
		worst = maxf(worst, h.astray(a))
	check(worst < 1.0, "all of them stand where the town was (%.1f m off)" % worst)
	check(h.animals.all(func(a: Animal) -> bool: return a.blow_side() == Sides.NEUTRAL and a._solid != null), "nothing hunts them, and nobody walks through them")
	h.sleep()
	# Something small comes to see who is standing there.
	h = await _only("south_campanella", 10.0)
	var calf: Animal = h.animals.filter(func(a: Animal) -> bool: return a.id == "campanella_calf")[0]
	_put(Vector2(calf.global_position.x + 7.0, calf.global_position.z))
	var closest := [99.0]
	await _run(h, 45.0, func() -> void:
		player.velocity = Vector3.ZERO
		closest[0] = minf(closest[0], calf.global_position.distance_to(player.global_position)))
	check(closest[0] < 4.0, "the calf comes to look at somebody who stands still (%.1f m)" % closest[0])
	_put(Vector2(0, 3))
	# Two skies.
	h = await _only("lake_skimmers", 10.0)
	var s := h.animals[0]
	var over := [0.0, 0]
	for go in 6:
		var to := h.spot(h._rng)
		if to == Vector3.INF:
			continue
		s.take_off(to)
		await _run(h, 9.0, func() -> void:
			if s.state == Animal.FLY and region.water_over(Vector3(s.global_position.x, region.height(s.global_position.x, s.global_position.z), s.global_position.z)) > 0.3:
				over[0] = maxf(over[0], s.global_position.y - s._floor(s.global_position.x, s.global_position.z))
				over[1] += 1)
	check(over[1] > 30 and over[0] < 0.6, "skimmers fly along the water (%d looks, highest %.2f m)" % [over[1], over[0]])
	h.sleep()


func count() -> void:
	var h := await _only("south_hares")
	var a := h.animals[0]
	_put(Vector2(a.global_position.x + 1.0, a.global_position.z))
	var answer := a.take_blow({damage = 50.0, by = player})
	check(answer == "hit" and a.state == Animal.DEAD, "a hare can be killed")
	check(not a.blow_open(), "once")
	var back := Wildlife.new()
	check(back.from_dict(JSON.parse_string(JSON.stringify(wild.to_dict()))) and back.gone.has("south_hares"), "the loss goes through saving")
	back.free()
	h.sleep()
	await ticks(2)
	h.wake()
	check(h.animals.size() == 2, "and it is not there next time (%d)" % h.animals.size())
	h.sleep()
	Game.minutes += 3 * 1440.0
	h.wake()
	check(h.animals.size() == 3, "days later there are three again")
	h.sleep()
	check(wild.about() == 0, "nothing left behind")
	var before := 0
	for d in 60:
		Game.minutes += 1440.0
		wild._pass_time()
	for o in wild.herds:
		for n in range(1, o.head_count() + 1):
			before += int(wild.is_lost(o.row.id, n))
	check(before > 0 and before < 20, "hunters take a few where nobody looks (%d missing)" % before)
	wild.forget()


func cost() -> void:
	var camera := Camera3D.new()
	market.add_child(camera)
	camera.make_current()
	wild.set_process(false)
	region.colossus.set_process(false)
	for place: Array in [["south-western valley", Vector2(-440, 190)], ["clearing of the giant", Vector2(-420, 40)], ["pond", Vector2(-346, -100)], ["village", Vector2(0, 0)]]:
		for hour: float in [10.0, 22.0]:
			Game.minutes = 1440.0 + hour * 60.0
			_put(place[1])
			camera.global_position = player.global_position + Vector3.UP * 2.0
			for h in wild.herds:
				h.sleep()
			wild.tend(camera.global_position, 0.016, true)
			for g in region.colossus.giants:
				g.tend(camera, 0.016, true)
			await ticks(3)
			var all: Array[int] = []
			for i in 400:
				var from := Time.get_ticks_usec()
				wild.tend(camera.global_position, 1.0 / 60.0)
				region.colossus.tend(camera, 1.0 / 60.0)
				all.append(Time.get_ticks_usec() - from)
				await get_tree().physics_frame
			all.sort()
			print("       %s at %d: %d animals, %d swarms, %d giants; %.2f ms a frame, %.2f ms at worst" % [place[0], hour, wild.about(), wild.swarms.filter(func(s: Swarm) -> bool: return s.visible).size(),
				region.colossus.giants.filter(func(g: WildGiant) -> bool: return g.model != null).size(), all[200] / 1000.0, all[395] / 1000.0])
			check(all[200] < 4000, "%s at %d stays under 4 ms" % [place[0], hour])
	camera.queue_free()


func hunt() -> void:
	var h := await _only("valley_deer")
	_put(Vector2(h.row.x + 90.0, h.row.z))
	var pack: Array[Foe] = []
	for i in 3:
		var f := Foe.make(&"rake", "test/%d" % i, 7 + i)
		f.region = region
		var x := h.centre.x + 14.0 + i * 2.0
		f.position = Vector3(x, region.height(x, h.centre.y), h.centre.y)
		market.add_child(f)
		pack.append(f)
	wild.hunters.assign(pack)
	var ran := {}
	var fell := false
	for i in 60 * 60:
		await get_tree().physics_frame
		h.tend(1.0 / 60.0, player.global_position)
		for a in h.animals:
			if a.state == Animal.FLEE:
				ran[a] = true
			fell = fell or a.state == Animal.DEAD
		if fell and i % 60 == 0:
			break
	print("       hurt: ", h.animals.map(func(a: Animal) -> float: return a.health), " pack: ", pack.map(func(f: Foe) -> Array: return [f.mind.mode, roundi(f.global_position.distance_to(h.animals[0].global_position)), f.mind.target]))
	check(ran.size() >= 4, "the herd runs from a pack (%d of them)" % ran.size())
	check(fell and wild.gone.has("valley_deer"), "and the pack brings one down")
	wild.hunters.clear()
	for f in pack:
		f.queue_free()
	wild.forget()
	await ticks(2)
