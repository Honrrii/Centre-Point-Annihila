# godot --headless --script tests/run.gd -- env004
# ENV-004 (world/bellhaven/env004): the new surroundings change how Bellhaven
# looks and sounds, not how it plays. Checks that ground people use is level and
# solid where it is drawn, nothing new stands in an NPC's way, the graybox still
# collides, and quality, lighting and sound settings do what they say.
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


## Steers along points; returns those it could not reach.
func walk(points: Array) -> PackedStringArray:
	var missed := PackedStringArray()
	for goal: Vector2 in points:
		var left := 600
		while left > 0:
			var to := Vector3(goal.x, 0, goal.y) - player.global_position
			to.y = 0.0
			if to.length() < 0.6:
				break
			player.scripted_move = to.normalized()
			await get_tree().physics_frame
			left -= 1
		if left == 0:
			missed.append("%s (stopped at %s)" % [goal, player.global_position.snapped(Vector3.ONE * 0.1)])
	player.scripted_move = Vector3.ZERO
	return missed


func _ready() -> void:
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	player = market.player
	var around: Surroundings = market.get_node("Surroundings")
	var hours := market.get_node("GoldenHours")
	await frames(20)
	print("Built in %.0f ms" % around.build_ms)

	print("Ground")
	var neighbors: GDScript = load("res://world/bellhaven/neighbors.gd")
	var worst := 0.0
	var blocked := PackedStringArray()
	var space := player.get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.3
	probe.shape = body
	for route: Array in [neighbors.ORREN, neighbors.MISO]:
		for i in route.size() - 1:
			var a: Vector3 = route[i][1]
			var b: Vector3 = route[i + 1][1]
			if a.y < -5 or b.y < -5:
				continue
			for k in 9:
				var p := a.lerp(b, k / 8.0)
				if p.x < 6.0:
					worst = maxf(worst, absf(VillageLand.height(p.x, p.z)))
				probe.transform.origin = p + Vector3.UP * 1.0
				for hit in space.intersect_shape(probe):
					if hit.collider == around.get_node("Solids"):
						blocked.append(str(p.snapped(Vector3.ONE * 0.1)))
	check(worst < 0.1, "NPC routes are level (worst %.3f m)" % worst)
	check(blocked.is_empty(), "nothing new stands on an NPC route %s" % ", ".join(blocked))
	var off := 0.0
	for x in range(-15, 7):
		for z in range(-29, 13):
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x + 0.01, 0.8, z + 0.01), Vector3(x + 0.01, -1, z + 0.01))
			ray.exclude = [player.get_rid()]
			var hit := space.intersect_ray(ray)
			if hit and hit.collider == around.get_node("Solids") and hit.position.y < 0.5 and hit.normal.y > 0.8:
				off = maxf(off, absf(hit.position.y - VillageLand.height(x + 0.01, z + 0.01)))
	check(off < 0.08, "the greens are solid where they are drawn (worst %.3f m)" % off)

	print("Graybox kept")
	var gray := market.get_node("Graybox")
	check(gray.get_child_count() > 100 and market.get_node("Collision").get_child_count() >= 40, "graybox meshes and collision are all still in the scene")
	var showing := PackedStringArray()
	for id in ["Ground", "Terrace0", "Cottage0", "NorthHouseA", "Mill", "FarHill0", "Lane0", "Plaza"]:
		if gray.get_node(id).visible:
			showing.append(id)
	check(showing.is_empty(), "replaced meshes are hidden %s" % ", ".join(showing))
	# With Greater Bellhaven the region draws the lake: same water, longer shore.
	var region := market.get_node_or_null("Region") as GreaterBellhaven
	var lake: bool = gray.get_node("Lake").visible or (region != null and region.land.get_node("Lake").visible)
	check(gray.get_node("SupperTable").visible and lake, "supper table and lake still show")

	print("Walking the new village")
	player.global_position = Vector3(1, 0.1, 7.5)
	await frames(5)
	var missed := await walk([Vector2(1.5, 0), Vector2(4.2, -4.2), Vector2(6.3, -11), Vector2(3, -12), Vector2(-1, -20), Vector2(-3, -23.2), Vector2(-7.4, -23.0),
		Vector2(-3, -24), Vector2(-3, -33), Vector2(0.4, -35.2), Vector2(4.4, -35.8), Vector2(0.2, -39.5), Vector2(0.2, -42.5), Vector2(-3, -44), Vector2(-5.3, -46), Vector2(-5.4, -50)])
	check(missed.is_empty(), "lane, well, washing steps, cottage door, plaza and north lane are all reachable %s" % ", ".join(missed))
	check(player.is_on_floor(), "and the player ends on their feet")
	player.global_position = Vector3(-1.5, 0.1, -14.5)
	await frames(5)
	missed = await walk([Vector2(-4.0, -13.2), Vector2(-5.7, -13.2)])
	check(missed.is_empty(), "the smithy's lean-to can be walked into %s" % ", ".join(missed))

	print("Lighting")
	hours.preview = 4
	hours.apply_time()
	check(float(Looks.painted().get_shader_parameter("glow")) > 0.9 and around.night > 0.9, "windows glow by moonlight")
	check(hours.lamps.size() > Surroundings.LAMPS.size() and hours.lamps[-1].visible, "hearth lights join the lane lamps")
	hours.economy = true
	hours.apply_time()
	check(not hours.env.volumetric_fog_enabled and not hours.env.ssao_enabled, "economy turns off volumetric fog and ambient occlusion")
	hours.economy = false
	hours.preview = 1
	hours.apply_time()
	check(float(Looks.painted().get_shader_parameter("glow")) < 0.1 and around.night < 0.1, "windows are dark at midday")
	hours.preview = -1

	print("Harbor")
	var streamer: RegionStreamer = market.get_node("HarborStreamer")
	for i in 600:
		if streamer.state == RegionStreamer.State.LOADED:
			break
		await get_tree().process_frame
	var cell := streamer.cell
	check(cell != null and not cell.get_node("Boat0").visible and not cell.get_node("Post0").visible, "graybox boats and posts are hidden")
	var moored: Afloat = cell.get_node("Afloat")
	check(moored.get_child_count() == 12 + 24 + 2, "every boat and buoy has a painted stand-in (%d)" % moored.get_child_count())
	var rest := moored.get_child(0).position as Vector3
	await frames(40)
	var drift: float = (moored.get_child(0).position - rest).length()
	check(drift > 0.0 and drift < 0.1, "they ride the water without wandering off")

	print("Inside the cottage")
	var song := market.get_node("LakeSong")
	var far: float = market.camera_rig.camera.far
	check(not song.rooms.visible, "the rooms are not drawn from outside")
	song.travel(song.HOME + Vector3(0, 0, 2.27))
	await frames(20)
	check(song.rooms.visible and not market.get_node("Sun").visible and market.camera_rig.camera.far < 20.0, "indoors the rooms are lit and the village is not drawn")
	check(player.is_on_floor(), "the player stands on the cottage floor")
	missed = await walk([Vector2(1.7, -2.0), Vector2(1.7, 1.5), Vector2(2.9, 1.6), Vector2(0, 2.8)])
	check(missed.is_empty(), "cat, stairs and door can be walked to %s" % ", ".join(missed))
	song.travel(song.LOFT + Vector3(0, 0, 2.22))
	await frames(20)
	missed = await walk([Vector2(-1.4, -2.0), Vector2(0, -2.8), Vector2(0.8, 0), Vector2(1.5, 3.3), Vector2(2.6, 3.3), Vector2(0, 2.9)])
	check(missed.is_empty(), "desk, portrait, chest and way down can be walked to %s" % ", ".join(missed))
	song.travel(Vector3(-7.32, 0, -22.8), -PI / 2)
	await frames(10)
	check(not song.rooms.visible and market.get_node("Sun").visible and is_equal_approx(market.camera_rig.camera.far, far), "outside again, sun and view distance are back")

	print("Quality")
	var quality: Quality = market.get_node("Quality")
	var before := quality.level
	var grass := get_tree().get_nodes_in_group(Flora.GROUP).filter(func(b: Node) -> bool: return b.name.begins_with("grass_tuft"))
	var drawn := []
	for level in 4:
		quality.apply(level)
		var n := 0
		for b: MultiMeshInstance3D in grass:
			n += b.multimesh.visible_instance_count
		drawn.append(n)
	check(drawn[0] < drawn[1] and drawn[1] < drawn[2], "each step up draws more grass %s" % [drawn])
	quality.apply(0)
	check(not hours.volumetric and get_viewport().scaling_3d_scale < 1.0, "Low drops volumetric fog and render scale")
	quality.apply(2)
	check(hours.volumetric and get_viewport().scaling_3d_scale == 1.0, "High brings them back")
	quality.apply(before)

	print("Sound")
	var air: Ambience = market.get_node("Ambience")
	check(air.players.size() == Ambience.BEDS.size() + Ambience.PLACES.size(), "every sound has a player")
	check(air.players.all(func(p: Node) -> bool: return p.stream and p.stream.loop), "every sound is a loop")
	check(Ambience.presence(12, 19, 5.5) == 0.0 and Ambience.presence(0, 19, 5.5) == 1.0 and Ambience.presence(12, 5, 19.5) == 1.0, "crickets by night, birds by day")
	Game.minutes = 12 * 60
	air._settle(10.0)
	check(air._levels[1] > 0.9 and air._levels[2] == 0.0, "noon: birds and no crickets")
	market.get_node("Neighbors").mute = true
	air._settle(10.0)
	check(Array(air._levels).max() == 0.0, "M silences all of it")
	market.get_node("Neighbors").mute = false

	# The door bell may still be ringing; a sound cut off by quitting counts as a leak.
	song.audio.stop()
	await get_tree().create_timer(0.5).timeout
	print("PASS env004" if failures == 0 else "FAILED %d check(s)" % failures)
	get_tree().leave(1 if failures else 0)
