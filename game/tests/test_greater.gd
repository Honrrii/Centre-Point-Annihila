## Greater Bellhaven: the gates, the walks, the residents, shops, weather and
## saving. Run with --fixed-fps 60 so the walking takes seconds, not minutes.
extends Node

const COUNTS := {"human": 19, "elf": 14, "dwarf": 12, "lynx": 10, "otter": 9, "strixis": 8, "wolf": 8, "deer": 7, "cattle": 6, "bear": 5, "dragonborn": 5,
	"estuary": 6, "orc": 1, "goblin": 1, "mushroom": 1, "ram": 1, "construct": 2}
var failures := 0
var checks := 0
var market: Level
var region: GreaterBellhaven


func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("ok    ", what)
	else:
		failures += 1
		printerr("FAIL  ", what)


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var wanted := OS.get_cmdline_user_args()
	var only := wanted[1] if wanted.size() > 1 and not wanted[1].begins_with("--") else ""
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	await ticks(3)
	region = market.get_node("Region")
	Game.clock_running = false
	for part: String in ["residents", "talk", "shops", "weather", "saving", "doors", "south", "north", "city", "water", "rivers", "land", "giant", "grounded", "steady"]:
		if only == "" or only == part:
			print("-- ", part)
			await call("_" + part)
	print("%d checks, %d failed" % [checks, failures])
	market.queue_free()
	await ticks(3)
	get_tree().leave(1 if failures else 0)


# --- People ---------------------------------------------------------------------------------

func _residents() -> void:
	var people := region.people
	check(people.people.size() == 115, "115 residents, 120 with the five villagers")
	var count := {}
	for r in people.people:
		count[r.data.species] = count.get(r.data.species, 0) + 1
	check(count == COUNTS, "species as approved: %s" % str(count))
	var tied := people.people.all(func(r: RegionPeople.Resident) -> bool: return not r.data.ties.is_empty() and r.data.lines.size() == 2 and not r.data.traits.is_empty())
	check(tied, "everyone has ties, traits and two lines of their own")
	var jumps := 0
	var buried := 0
	var crowded := {}
	var worst := ""
	for r in people.people:
		people.locate(r, 0.0)
		var last := r.at
		for m in range(0, 1440, 2):
			people.locate(r, m)
			# Two minutes are four seconds; nobody covers more than their pace allows.
			if last.distance_to(r.at) > 4.0 * r.data.pace + 1.3:
				jumps += 1
				worst = "%s at %d: %.1f m" % [r.data.name, m, last.distance_to(r.at)]
			last = r.at
			if r.at.y < region.height(r.at.x, r.at.z) - 0.35:
				buried += 1
				worst = "%s below ground at %d" % [r.data.name, m]
			if r.speed == 0.0 and not r.hidden:
				var key := "%d/%d" % [m, r.place]
				crowded[key] = crowded.get(key, 0) + 1
	check(jumps == 0, "nobody jumps between places (%d) %s" % [jumps, worst])
	check(buried == 0, "nobody walks below the ground (%d) %s" % [buried, worst])
	var shared := crowded.values().filter(func(n: int) -> bool: return n > 1).size()
	check(shared == 0, "no two people share a place (%d moments)" % shared)
	Game.minutes = 11 * 60.0
	people.look_up()
	var out := people.people.filter(func(r: RegionPeople.Resident) -> bool: return not r.hidden).size()
	check(out > 95, "at eleven %d residents are up and about" % out)
	Game.minutes = 1440 + 180.0
	people.look_up()
	var asleep := people.people.filter(func(r: RegionPeople.Resident) -> bool: return people.home_of(r) != "").size()
	check(asleep >= 112, "at three in the morning %d are home" % asleep)
	Game.minutes = 11 * 60.0


func _stand(at: Vector3) -> void:
	market.player.global_position = at
	market.player.velocity = Vector3.ZERO
	region.settle(at)
	await ticks(4)


func _talk() -> void:
	Game.minutes = 11 * 60.0
	var harl: RegionPeople.Resident = region.people.by_name["Harl"]
	region.people.look_up()
	await _stand(harl.at + Vector3(-1.2, 0.1, 0.4))
	region.people.gather(harl.at, true)
	check(harl.body != null and harl.body.is_built, "Harl has a body when you stand at the stall")
	var bodies := region.people.people.filter(func(r: RegionPeople.Resident) -> bool: return r.body != null).size()
	check(bodies >= 8 and bodies <= RegionPeople.BODIES * 1.2, "%d residents have bodies on the waterfront" % bodies)
	harl.talk.interact(market.player)
	check(market.hud.in_dialogue() and market.hud.line.text == harl.data.lines[0], "Harl speaks a first line")
	while market.hud.in_dialogue():
		market.hud.advance_dialogue()
	check(market.player.input_enabled and region.memory.met["Harl"] == 1, "the talk ends and is remembered")
	check(region.people.words(harl)[0] == harl.data.lines[1], "the second talk continues")
	region.memory.met["Harl"] = 2
	check(region.people.words(harl)[0].begins_with("If you're looking for"), "later talks say where others are: " + region.people.words(harl)[0])
	region.people.gather(Vector3(-400, 0, -500), true)
	await ticks(2)
	check(harl.body == null, "bodies go when nobody is near")


func _shops() -> void:
	var shops := region.people.shops
	Game.minutes = 9 * 60.0
	region.people.look_up()
	var known := RegionShops.GOODS.keys().all(func(n: String) -> bool: return region.people.by_name.has(n))
	check(known, "every counter has its keeper")
	var early := shops.stock("Fenna", "seed loaves")
	check(early > 0 and shops.take("Fenna", "seed loaves") and shops.stock("Fenna", "seed loaves") == early - 1, "taking a loaf leaves one fewer (%d)" % early)
	Game.minutes = 13 * 60.0 + 30.0
	check(shops.stock("Fenna", "seed loaves") < early, "shelves empty through the day")
	check(not shops.take("Fenna", "seed loaves", 9999), "nobody can take what is not there")
	shops.taken.clear()
	Game.minutes = 11 * 60.0


func _weather() -> void:
	var weather := region.weather
	var hours := region.hours
	Game.minutes = 12 * 60.0
	weather.call_up("clear", true)
	hours.apply_time()
	var sun: float = hours.sun.light_energy
	var fog: float = hours.env.fog_density
	check(range(4).all(func(i: int) -> bool: return RegionWeather.forecast(i) == "clear"), "the first day is clear")
	var kinds := {}
	for i in 200:
		kinds[RegionWeather.forecast(i)] = kinds.get(RegionWeather.forecast(i), 0) + 1
	check(kinds.size() == 4, "all four kinds come round: %s" % str(kinds))
	weather.call_up("rain", true)
	hours.apply_time()
	check(hours.sun.light_energy < sun * 0.4 and hours.env.fog_density > fog, "rain dims the sun and closes the view")
	await ticks(3)
	check(weather.rain.emitting, "rain falls")
	weather.call_up("fog", true)
	hours.apply_time()
	check(hours.env.fog_density > 0.015, "fog is thick")
	weather.call_up("clear", true)
	hours.apply_time()
	check(is_equal_approx(hours.sun.light_energy, sun) and is_equal_approx(hours.env.fog_density, fog), "and a clear sky is exactly as before")
	weather.call_up("", true)


func _saving() -> void:
	var path := "user://test_greater_save.json"
	var spot := Vector3(-152, 9.1, 62)
	await _stand(spot)
	Game.minutes = 3 * 1440 + 700.0
	region.memory.met = {"Cobble": 3}
	region.weather.call_up("rain", true)
	check(region.memory.save(path), "the moment is saved")
	await _stand(Vector3(-19, 1.0, 110))
	Game.minutes = 100.0
	region.memory.met = {}
	region.weather.call_up("clear", true)
	check(region.memory.restore(path), "and restored")
	await ticks(4)
	check(market.player.global_position.distance_to(spot) < 0.8 and is_equal_approx(Game.minutes, 3 * 1440 + 700.0), "place and hour come back")
	check(int(region.memory.met.get("Cobble", 0)) == 3 and region.weather.called == "rain", "so do acquaintances and the weather")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("not a save")
	file.close()
	check(not region.memory.restore(path) and market.player.global_position.distance_to(spot) < 1.0, "a broken save changes nothing")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	region.weather.call_up("", true)
	region.memory.met = {}
	Game.minutes = 11 * 60.0


# --- Walks ------------------------------------------------------------------------------------

## Walks the player along points; returns how close they came to the end.
func _walk(points: Array, limit := 90.0) -> float:
	var player := market.player
	player.input_enabled = false
	# People would rightly stop the walker; this is about the ground.
	region.people.process_mode = Node.PROCESS_MODE_DISABLED
	for r in region.people.people:
		if r.body:
			region.people._disembody(r)
	var left := int(limit * 60)
	for p: Vector3 in points:
		while left > 0:
			var to := p - player.global_position
			to.y = 0.0
			if to.length() < 0.5:
				break
			player.scripted_move = to.normalized()
			await get_tree().physics_frame
			left -= 1
	player.scripted_move = Vector3.ZERO
	player.input_enabled = true
	region.people.process_mode = Node.PROCESS_MODE_INHERIT
	var end: Vector3 = points[-1]
	return Vector2(player.global_position.x - end.x, player.global_position.z - end.z).length()


func _blocker() -> String:
	var hit := market.player.get_last_slide_collision()
	return str(hit.get_collider().name) + " " + str(hit.get_normal().snappedf(0.1)) if hit else "nothing"


func _doors() -> void:
	# Residents' own walks lead through real doorways to real counters.
	for who: String in ["Hilde", "Fenna", "Durra", "Aldous", "Ilario"]:
		var r: RegionPeople.Resident = region.people.by_name[who]
		var way: PackedVector3Array = region.people._walk(int(r.day[1][2]))[0]
		var points := Array(way)
		if int(r.day[1][2]) < 0:
			points.reverse()
		# The last stretch, from the street to the counter.
		var tail := points.slice(maxi(0, points.size() - 9), points.size() - 1)
		await _stand(tail[0] + Vector3.UP * 0.15)
		var gap := await _walk(tail, 30.0)
		check(gap < 0.7, "%s can be followed to work (%.1f m short, from %s, stopped at %s, blocked by %s)" % [who, gap, tail[0].snappedf(0.1), market.player.global_position.snappedf(0.1), _blocker()])


func _south() -> void:
	market.player.global_position = Vector3(0.2, 0.3, 14.0)
	region.settle(market.player.global_position)
	await ticks(5)
	var gap := await _walk([Vector3(0.6, 0, 18), Vector3(2.4, 0, 26), Vector3(1, 0, 34), Vector3(-2, 0, 42), Vector3(-9, 0, 52), Vector3(-15, 0, 62), Vector3(-19, 0, 74), Vector3(-19, 0, 100)])
	check(gap < 0.6, "village to waterfront on foot (%.1f m short)" % gap)
	gap = await _walk([Vector3(-18, 0, 97.8), Vector3(2, 0, 97.8), Vector3(24, 0, 97.8)])
	check(gap < 0.6 and market.player.global_position.y > 0.7, "out along the first pier (%.1f m short, y %.1f)" % [gap, market.player.global_position.y])


func _north() -> void:
	market.player.global_position = Vector3(-13.5, 6.0, -117.0)
	region.settle(market.player.global_position)
	var land: float = region.height(-13.5, -117.0)
	market.player.global_position.y = land + 0.3
	await ticks(5)
	var road: Array = [Vector3(-12, 0, -130), Vector3(-12, 0, -138), Vector3(-14, 0, -152), Vector3(-34, 0, -166), Vector3(-62, 0, -176), Vector3(-72, 0, -192), Vector3(-56, 0, -206), Vector3(-28, 0, -212), Vector3(-22, 0, -228), Vector3(-36, 0, -246), Vector3(-40, 0, -276), Vector3(-40, 0, -326), Vector3(-40, 0, -372), Vector3(-42, 0, -392)]
	var gap := await _walk(road, 160.0)
	check(gap < 0.7 and market.player.global_position.y > 36.0, "North Road, bridge and city gate (%.1f m short, at %s)" % [gap, str(market.player.global_position.round())])


func _city() -> void:
	await _stand(Vector3(-62, 38.2, -420))
	var gap := await _walk([Vector3(-62, 0, -452), Vector3(-56, 0, -470), Vector3(-54, 0, -494), Vector3(-62, 0, -502), Vector3(-62, 0, -536), Vector3(-57, 0, -562), Vector3(-62, 0, -580), Vector3(-62, 0, -622), Vector3(-62, 0, -640)])
	check(gap < 0.7 and market.player.global_position.y > 75.0, "three stairs up to the bell (%.1f m short, y %.1f, %s)" % [gap, market.player.global_position.y, _blocker()])


func _water() -> void:
	await _stand(Vector3(8, 1.2, 182))
	await _walk([Vector3(60, 0, 176)], 25.0)
	check(market.player.global_position.y > -1.8, "the lake turns a wader back (y %.1f)" % market.player.global_position.y)


## Every river has a source and an end, runs downhill in a bed of its own, and
## can be waded only where it is shallow.
func _rivers() -> void:
	var plan := region.bank.plan
	var pools: Array = plan.tarns.map(func(t: Array) -> Vector3: return Vector3(t[0], t[1], t[2]))
	var runs := {"stream": plan.stream}
	for id: String in plan.rivers:
		runs[id] = plan.rivers[id].points
	var lost: Array[String] = []
	var climbs: Array[String] = []
	var dry: Array[String] = []
	var spills: Array[String] = []
	var buried: Array[String] = []
	for id: String in runs:
		var run: Array = runs[id]
		var half: float = plan.rivers[id].half if id != "stream" else 1.75
		var top := Vector3(run[0][0], run[0][1], run[0][2])
		var from_pool := pools.any(func(p: Vector3) -> bool: return p.distance_to(top) < 2.0)
		var from_lake: bool = absf(top.y - plan.water) < 0.1 and region.habitat(top.x, top.z).shore < 3.0
		if not (from_pool or from_lake or _meets(top, runs, id, 0)):
			lost.append(id + " has no source")
		var foot := Vector3(run[-1][0], run[-1][1], run[-1][2])
		var leaves := not Rect2(region.bank.area).grow(-4.0).has_point(Vector2(foot.x, foot.z))
		var into_gorge := region.height(foot.x + 14.0, foot.z) < float(plan.water)
		var into_brook := id == "stream" and Rect2(region.bank.core).grow(3.0).has_point(Vector2(foot.x, foot.z))
		if not (leaves or into_gorge or into_brook or _meets(foot, runs, id, -1)):
			lost.append(id + " has no end")
		for i in range(1, run.size()):
			var p := Vector3(run[i][0], run[i][1], run[i][2])
			var before := Vector3(run[i - 1][0], run[i - 1][1], run[i - 1][2])
			var spot := "%s %.0f, %.0f" % [id, p.x, p.z]
			if p.y > before.y + 0.011:
				climbs.append(spot)
			var falling: bool = id != "stream" and run[i][3] == 1.0
			var ground := region.height(p.x, p.z)
			if falling:
				if ground > p.y + 0.3:
					buried.append(spot)
			elif ground > p.y - 0.12:
				dry.append(spot)
			# Banks hold the water, but for the lips and feet of falls and its pools.
			var near_fall := false
			for k in range(maxi(i - 9, 0), mini(i + 10, run.size())):
				near_fall = near_fall or (id != "stream" and run[k][3] == 1.0) or absf(run[k][1] - p.y) > 1.2
			if near_fall or i < 4 or i > run.size() - 12 or _near_other(p, runs, id):
				continue
			var side := (p - before).cross(Vector3.UP).normalized()
			for s: float in [-1.0, 1.0]:
				var held := false
				for reach: float in [1.0, 2.0, 3.5, 5.0]:
					var q := p + side * s * (half + reach)
					held = held or region.height(q.x, q.z) > p.y - 0.02
				if not held:
					spills.append(spot)
	check(lost.is_empty(), "every river has a source and an end %s" % [lost])
	check(climbs.is_empty(), "water never runs uphill %s" % [climbs.slice(0, 5)])
	check(dry.is_empty(), "every bed lies below its water %s" % [dry.slice(0, 5)])
	check(buried.is_empty(), "falls clear the rock behind them %s" % [buried.slice(0, 5)])
	check(spills.is_empty(), "banks hold the water in (%d) %s" % [spills.size(), spills.slice(0, 5)])
	var ford: Array = plan.ford
	var here := region.habitat(ford[0], ford[1])
	check(here.water and here.depth < GreaterBellhaven.FORD, "the ford can be waded (%.2f m)" % here.depth)
	await _stand(Vector3(ford[0] - 16.0, region.height(ford[0] - 16.0, ford[1]) + 0.3, ford[1]))
	var gap := await _walk([Vector3(ford[0], 0, ford[1]), Vector3(ford[0] + 16.0, 0, ford[1])])
	check(gap < 1.0, "and walked across (%.1f m short, %s)" % [gap, _blocker()])
	await _stand(Vector3(214, region.height(214, 400) + 0.3, 400))
	await _walk([Vector3(236, 0, 400)], 12.0)
	var over := region.water_over(market.player.global_position)
	check(over < GreaterBellhaven.FORD + 0.1, "deeper water turns a wader back (%.2f m)" % over)
	var bank := region.bank_near(236, 400)
	check(bank != Vector2.INF and not region.habitat(bank.x, bank.y).water, "and a dry bank is found from the middle of it")


func _meets(at: Vector3, runs: Dictionary, but: String, end: int) -> bool:
	for id: String in runs:
		if id != but:
			for p: Array in runs[id]:
				if Vector2(p[0] - at.x, p[2] - at.z).length() < 4.0 and (p[1] < at.y + 0.6 if end < 0 else p[1] > at.y - 0.6):
					return true
	return false


func _near_other(at: Vector3, runs: Dictionary, but: String) -> bool:
	for id: String in runs:
		if id != but:
			for p: Array in runs[id]:
				if Vector2(p[0] - at.x, p[2] - at.z).length() < 16.0:
					return true
	var pond: Array = region.bank.plan.pond
	return Vector2(at.x - pond[0], at.z - pond[2]).length() < float(pond[3]) + 8.0 or region.habitat(at.x, at.z).shore < 6.0


## The land joins up: no gap to the far hills, no road under water, no plant
## before a door, nobody and nothing given a place that is deep or sheer.
func _land() -> void:
	var bank := region.bank
	var g := bank.far_grid
	var n := int(g.w)
	var open: Array[String] = []
	for i in bank.far_heights.size():
		var x := g.x + (i % (n + 1)) * g.z
		var z := g.y + (i / (n + 1)) * g.z
		var edge := Rect2(bank.area)
		var on_edge := (x == edge.position.x or x == edge.end.x) and z >= edge.position.y and z <= edge.end.y or (z == edge.position.y or z == edge.end.y) and x >= edge.position.x and x <= edge.end.x
		if on_edge and absf(bank.far_heights[i] - bank.height(x, z)) > 3.0:
			open.append("%.0f, %.0f: %.1f" % [x, z, bank.far_heights[i] - bank.height(x, z)])
	check(open.is_empty(), "the far land meets the region's edge %s" % [open.slice(0, 5)])
	var bad: Array[String] = []
	for id: String in bank.plan.roads:
		var road: Array = bank.plan.roads[id]
		for i in road.size():
			var p: Array = road[i]
			var here := region.habitat(p[0], p[2])
			if here.depth > GreaterBellhaven.FORD and absf(float(p[1]) - here.height) < 1.0:
				bad.append("%s %.0f, %.0f" % [id, p[0], p[2]])
	check(bad.is_empty(), "no road runs under water %s" % [bad.slice(0, 5)])
	bad.clear()
	for b: Array in bank.buildings:
		if b[2] == "land" or not bank.kit.has(b[0]):
			continue
		var size: Array = bank.kit[b[0]].size
		var middle: Array = bank.kit[b[0]].centre
		var back: Transform3D = (b[1] as Transform3D).affine_inverse()
		var front := AABB(Vector3(middle[0] - 1.25, -9, middle[2] + size[2] / 2.0), Vector3(2.5, 30, 4.0))
		for kind: String in bank.flora:
			for z in range(-1, 2):
				for x in range(-1, 2):
					var cell := Vector2i(floori(b[1].origin.x / 32.0) + x, floori(b[1].origin.z / 32.0) + z)
					var rows: PackedFloat32Array = bank.flora[kind].get(cell, PackedFloat32Array())
					for i in range(0, rows.size(), 16):
						if front.has_point(back * Vector3(rows[i + 3], rows[i + 7], rows[i + 11])):
							bad.append("%s before %s at %.0f, %.0f" % [kind, b[0], b[1].origin.x, b[1].origin.z])
	check(bad.is_empty(), "four metres before every building are clear %s" % [bad.slice(0, 5)])
	bad.clear()
	for r in region.people.people:
		for hour in range(0, 24, 3):
			region.people.locate(r, hour * 60)
			if not r.hidden and region.water_over(r.at) > 0.5:
				bad.append("%s at %d:00" % [r.data.name, hour])
	check(bad.is_empty(), "nobody's day leads into the water %s" % [bad.slice(0, 5)])
	bad.clear()
	for kind: String in ["oak", "maple", "pine", "birch", "willow", "fern", "shrub_green", "mushrooms", "hollow_log"]:
		for cell: Vector2i in bank.flora.get(kind, {}):
			var rows: PackedFloat32Array = bank.flora[kind][cell]
			for i in range(0, rows.size(), 16):
				var at := Vector3(rows[i + 3], region.height(rows[i + 3], rows[i + 11]), rows[i + 11])
				if region.water_over(at) > 0.1 and region.habitat(at.x, at.z).fresh < 0.0:
					bad.append("%s %.0f, %.0f" % [kind, at.x, at.z])
	check(bad.is_empty(), "nothing of the land grows in the water (%d) %s" % [bad.size(), bad.slice(0, 5)])


## Going back and forth between districts must not pile anything up.
func _giant() -> void:
	var giant := region.colossus.giants[0]
	var steep := 0.0
	var last: Vector3 = giant.stance(0.0)[0]
	var leap := 0.0
	for i in range(1, 1200):
		var at: Vector3 = giant.stance(i * 0.5)[0]
		leap = maxf(leap, at.distance_to(last))
		steep = maxf(steep, absf(at.y - last.y))
		last = at
	check(leap < 1.1 and steep < 0.4, "the walking giant never jumps (%.2f m a step, %.2f up)" % [leap, steep])
	var camera := Camera3D.new()
	market.add_child(camera)
	camera.global_position = giant.stance(Game.minutes * Game.seconds_per_minute)[0] + Vector3(20, 3, 0)
	giant.tend(camera, 0.1, true)
	check(giant.model != null and float(giant.model.facts.height) > 8.0, "it is there when you come near")
	camera.global_position = Vector3(0, 3, 0)
	giant.tend(camera, 0.1)
	check(giant.model == null, "and costs nothing from the village")
	camera.queue_free()


## Nothing may show daylight under it, stand on a stair or grow out of a road.
func _grounded() -> void:
	var bank: RegionBank = region.bank
	var hanging := 0
	var counted := 0
	var worst := ["", 0.0, Vector3.ZERO]
	var on_stairs: Array[String] = []
	for kind: String in bank.flora:
		if not Footing.RULES.has(kind):
			continue
		for cell: Vector2i in bank.flora[kind]:
			var b: PackedFloat32Array = bank.flora[kind][cell]
			for i in range(0, b.size(), 16):
				var at := Footing.place(b, i)
				var gap := Footing.gap(kind, at, region.height)
				counted += 1
				if gap > 0.05:
					hanging += 1
					print("hanging: ", kind, " ", at.origin, " ", snappedf(gap, 0.01))
				if gap > worst[1]:
					worst = [kind, gap, at.origin]
				for z: float in [-437.0, -518.0, -607.0]:  # the three flights up the city
					if absf(at.origin.x + 62.0) < 8.0 and absf(at.origin.z - z) < 20.0:
						on_stairs.append("%s %s" % [kind, at.origin])
	check(hanging == 0, "%d trees and stones of the region stand in their ground (worst %s)" % [counted, worst])
	check(on_stairs.is_empty(), "nothing grows on the stairs to Upper Bellhaven %s" % [on_stairs])
	var buried: Array[String] = []
	for flight: Array in [[-423.0, 26.0, 38.0, 11.0], [-504.0, 28.0, 49.0, 13.0], [-593.0, 27.0, 62.0, 14.0]]:
		var half: float = (flight[1] - 3.0) / 2.0  # foot z, run, foot y, rise; a 3 m landing halfway
		for i in range(1, int(flight[1] * 4.0)):
			var along := i / 4.0
			var up: float = flight[2] + flight[3] * 0.5 * (clampf(along / half, 0.0, 1.0) + clampf((along - half - 3.0) / half, 0.0, 1.0))
			for x: float in [-66.5, -62.0, -57.5]:
				if region.height(x, flight[0] - along) > up + 0.02:
					buried.append("%s %.1f" % [x, flight[0] - along])
	check(buried.is_empty(), "no turf breaks through the stairs to Upper Bellhaven %s" % [buried])
	hanging = 0
	counted = 0
	worst = ["", 0.0, Vector3.ZERO]
	var seen := {}
	for batch: MultiMeshInstance3D in get_tree().get_nodes_in_group(Flora.GROUP):
		var kind := Footing.kind_of(batch)
		if region.is_ancestor_of(batch) or not Footing.RULES.has(kind):
			continue
		var b := batch.multimesh.buffer
		for i in range(0, b.size(), 16):
			var at := Footing.place(b, i)
			if seen.has([kind, at.origin]) or not Rect2(bank.core).has_point(Vector2(at.origin.x, at.origin.z)):
				continue
			seen[[kind, at.origin]] = true
			var gap := Footing.gap(kind, at, region.height)
			counted += 1
			if gap > 0.05:
				hanging += 1
				print("hanging: ", kind, " ", at.origin, " ", snappedf(gap, 0.01))
			if gap > worst[1]:
				worst = [kind, gap, at.origin]
	check(hanging == 0 and counted > 50, "%d trees and stones of the old village and the North Road too (worst %s)" % [counted, worst])


func _steady() -> void:
	var counts: Array[int] = []
	for i in 6:
		for at: Vector3 in [Vector3(-152, 9, 70), Vector3(-19, 0.9, 110), Vector3(-62, 49, -470)]:
			await _stand(at)
			while not region.settled():
				region.settle(at)
				await get_tree().process_frame
			await ticks(3)
		counts.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
	check(counts[5] <= counts[2] + 60, "touring the districts leaves nothing behind %s" % str(counts))
