# godot --path game --headless --fixed-fps 60 --script tests/run.gd -- land_life <land> [cost]
# What lives in a land across the sea: every herd, swarm, giant and den has ground
# that suits it, wakes there, and stands on the ground; the giants can be reached.
extends Node

var level: Level
var region: Land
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
	var args := OS.get_cmdline_user_args()
	var id := args[1] if args.size() > 1 else "sylvaris"
	level = load("res://world/lands/%s/%s.tscn" % [id, id]).instantiate()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	region = level.get_node("Region")
	Foes.forget()
	region.wildlife.forget()
	region.wildlife.set_process(false)
	region.colossus.set_process(false)
	Game.clock_running = false
	await ticks(3)
	var frontier: Frontier = level.get_node("Frontier")
	frontier.set_physics_process(false)
	herds()
	giants()
	if "cost" in args:
		await cost(frontier)
	else:
		await dens(frontier)
		await short_cut(frontier)
	for effects: BlowEffects in level.find_children("*", "BlowEffects", true, false):
		effects.hush()
	print("PASS" if failures == 0 else "FAIL: %d" % failures)
	level.queue_free()
	await ticks(5)
	get_tree().leave(1 if failures else 0)


func herds() -> void:
	var wild := region.wildlife
	check(not wild.herds.is_empty(), "%s has %d herds and %d swarms" % [region.id, wild.herds.size(), wild.swarms.size()])
	for h in wild.herds:
		Game.minutes = 1440.0 + (float(h.row.hours[0]) + 0.5 if h.row.has("hours") else 10.0) * 60.0
		h._learn()
		h._plan()
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		var good := 0
		for i in 20:
			good += int(h.spot(rng) != Vector3.INF)
		var home := region.habitat(h.row.x, h.row.z)
		check(good >= 14, "%s: %d of 20 places suit them (slope %.2f, building %.0f, fresh %.0f, shore %.0f, spots %d)" % [h.row.id, good, home.slope, home.building, home.fresh, home.shore, h._spots.size()])
		h.wake()
		check(h.animals.size() == h.head_count() and h.animals.all(func(a: Animal) -> bool: return absf(a.global_position.y - region.height(a.global_position.x, a.global_position.z)) < 0.3), "%s: all %d on the ground" % [h.row.id, h.head_count()])
		h.sleep()
	for s in wild.swarms:
		if not s.kind.has("string"):
			s._learn()
			check(s._spots.size() >= 12, "%s at (%d, %d): %d places" % [s.row.kind, s.row.x, s.row.z, s._spots.size()])


## Steepest ground, water, and the nearest wall in a circle.
func ground(x: float, z: float, r: float) -> Array:
	var worst := 0.0
	var wet := false
	var walls := 99.0
	for i in 40:
		var p := Vector2(x, z) + Vector2.from_angle(i * 2.4) * r * sqrt(i / 39.0)
		var h := region.habitat(p.x, p.y)
		worst = maxf(worst, h.slope)
		wet = wet or h.water
		walls = minf(walls, h.building)
	return [worst, wet, walls]


func giants() -> void:
	for g in region.colossus.giants:
		var it := ground(g.row.x, g.row.z, maxf(g.row.round[0], g.row.round[1]) + 1.5)
		check(it[0] < 0.5 and not it[1] and it[2] > 1.0, "%s has room (steepest %.2f, wet %s, walls %.0f m)" % [g.row.id, it[0], it[1], it[2]])
		check(not g.row.has("talk") or g.words().size() > 1, "and something to say")


func dens(frontier: Frontier) -> void:
	for d in frontier.dens:
		if d.row.has("camp") or d.row.who.any(func(k: StringName) -> bool: return Bestiary.kind(k).body.contains("people")):
			continue
		var it := ground(d.row.x, d.row.z, 6.0)
		check(it[0] < 0.55 and not it[1] and it[2] > 2.0, "%s has room (steepest %.2f, wet %s, walls %.0f m)" % [d.row.id, it[0], it[1], it[2]])
		var at := Vector3(d.row.x, region.height(d.row.x, d.row.z), d.row.z)
		region.settle(at)
		level.player.global_position = at + Vector3(0, 0.1, 60)
		await ticks(3)
		d.wake()
		await ticks(90)
		var them := d.alive()
		check(them.size() == d.row.who.size(), "%s: %d of %d are at home" % [d.row.id, them.size(), d.row.who.size()])
		for f in them:
			check(absf(f.global_position.y - region.height(f.global_position.x, f.global_position.z)) < 0.6, "%s stands on the ground (%.2f m)" % [f.kind.title, f.global_position.y - region.height(f.global_position.x, f.global_position.z)])
		d.sleep()
		await ticks(3)


## The pause menu's button puts the traveler on dry, open ground, and not in
## the middle of a fight.
func short_cut(frontier: Frontier) -> void:
	frontier.visit()
	await ticks(60)
	var at := level.player.global_position
	var to: Vector2 = Frontier.SHORT_CUTS[region.id][1]
	check(Vector2(at.x, at.z).distance_to(to) < 1.5 and level.player.is_on_floor() and not region.habitat(at.x, at.z).water, "the short cut lands on dry ground")
	check(frontier.dens.all(func(d: FoeDen) -> bool: return d.position.distance_to(at) > 18.0), "and not beside anything dangerous")


## Processor time of everything that lives round the short cut and round each
## herd's home: herds, swarms, giants, and the foes that are awake.
func cost(frontier: Frontier) -> void:
	var camera := Camera3D.new()
	level.add_child(camera)
	camera.make_current()
	var places := {"the short cut": Frontier.SHORT_CUTS[region.id][1]}
	for h in region.wildlife.herds.slice(0, 3):
		places[h.row.id] = Vector2(h.row.x, h.row.z + 14.0)
	Game.minutes = 1440.0 + 17.6 * 60.0
	for place: String in places:
		var at := Vector3(places[place].x, 0, places[place].y)
		at.y = region.height(at.x, at.z)
		region.settle(at)
		level.player.global_position = at + Vector3.UP * 0.1
		camera.global_position = at + Vector3.UP * 2.0
		region.wildlife.tend(camera.global_position, 0.016, true)
		for g in region.colossus.giants:
			g.tend(camera, 0.016, true)
		var foes := 0
		for d in frontier.dens:
			if d.position.distance_to(at) < Frontier.WAKES and not d.awake:
				d.wake()
			foes += d.alive().size()
		await ticks(5)
		var all: Array[int] = []
		for i in 300:
			var from := Time.get_ticks_usec()
			region.wildlife.tend(camera.global_position, 1.0 / 60.0)
			region.colossus.tend(camera, 1.0 / 60.0)
			for d in frontier.dens:
				for f in d.alive():
					f.mind.think(1.0 / 60.0)
			all.append(Time.get_ticks_usec() - from)
			await get_tree().physics_frame
		all.sort()
		check(all[150] < 4000, "%s: %d animals, %d foes; %.2f ms a frame, %.2f ms at worst" % [place, region.wildlife.about(), foes, all[150] / 1000.0, all[296] / 1000.0])
		for d in frontier.dens:
			d.sleep()
