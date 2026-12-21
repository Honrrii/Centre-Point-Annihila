# godot --headless --script tests/run.gd -- outskirts
# North Road (world/bellhaven/outskirts): the land meets the village where it
# should, Petra's trees keep their footing, water runs downhill, and a player
# can walk out over the crossing, up to the lookout, down to the beach and back
# into the market, without leaving the walkable area.
extends Node

var market: Node3D
var player: PlayerController
var road: NorthRoad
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

func place(pos: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	await frames(6)

## Steer along points like the route benchmark does; returns the points it
## could not reach (a trunk, a wall or a slope in the way).
func walk(points: Array, seconds_each := 12.0) -> PackedStringArray:
	var missed := PackedStringArray()
	for i in points.size():
		var goal: Vector3 = points[i]
		var t := 0.0
		while t < seconds_each:
			var to := goal - player.global_position
			to.y = 0.0
			if to.length() < 1.0:
				break
			player.scripted_move = to.normalized()
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		if t >= seconds_each:
			missed.append("point %d %s (stopped at %s)" % [i, goal, player.global_position.snapped(Vector3.ONE * 0.1)])
	player.scripted_move = Vector3.ZERO
	await frames(10)
	return missed

func _ready() -> void:
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	player = market.player
	road = market.get_node("Outskirts") as NorthRoad
	await frames(20)
	print("Built in %.0f ms: %d terrain triangles, %d trees, %d small plants and rocks in %d batches" % [
		road.build_ms, road.terrain_triangles, road.tree_count, road.plant_count - road.tree_count, road.plant_batches.size()])

	print("Seam and footing")
	var worst := 0.0
	for x in range(-71, 7):
		worst = maxf(worst, absf(road.height(x, NorthRoad.SEAM_Z) - NorthRoad.seam_profile(x)))
	check(worst < 0.02, "land meets the village ground and terrace tops at the seam (worst %.3f m)" % worst)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/bellhaven/grove.json"))
	var off := 0.0
	var count := 0
	for id in ["HoneyOak", "RiverBirch", "EmberMaple", "Sedge", "Chimecup", "Bank", "Litter"]:
		for row: Array in data[id]:
			if row[2] < NorthRoad.SEAM_Z and row[0] < 7.0:
				off = maxf(off, absf(road.height(row[0], row[2]) - row[1]))
				count += 1
	check(count > 0 and off < 0.15, "Petra's %d plants north of the seam keep their footing (worst %.3f m)" % [count, off])
	var hall_off := 0.0
	for x in range(-46, -33):
		for z in range(-61, -54):
			hall_off = maxf(hall_off, absf(road.height(x, z) - 6.4))
	check(hall_off < 0.3, "the hilltop hall stands on its plateau (worst %.2f m)" % hall_off)

	check(road.moved_trees == 1, "the one birch standing on the stone crossing is moved beside it (moved %d)" % road.moved_trees)

	print("Water and road")
	var uphill := 0
	for i in range(1, road._brook_profile.size()):
		if road._brook_profile[i] > road._brook_profile[i - 1] + 0.0001:
			uphill += 1
	check(uphill == 0, "the brook never runs uphill")
	var bed_below := true
	var length := NorthRoad._length(NorthRoad.BROOK)
	for s in range(0, int(length), 2):
		var p := NorthRoad._point_at(NorthRoad.BROOK, float(s))
		if road.height(p.x, p.y) > NorthRoad._sample_profile(NorthRoad.BROOK, road._brook_profile, s) - 0.05:
			bed_below = false
	check(bed_below, "the brook bed sits below the water line along its whole length")
	var grade := 0.0
	for i in range(1, road._road_profile.size()):
		grade = maxf(grade, absf(road._road_profile[i] - road._road_profile[i - 1]))
	check(grade < tan(deg_to_rad(30.0)), "the road never climbs steeper than 30 degrees (steepest %.0f)" % rad_to_deg(atan(grade)))
	check(absf(road.height(LAKE_SHORE_TEST.x, LAKE_SHORE_TEST.y) - NorthRoad.WATER_Y) < 0.05, "the beach meets the lake at the shoreline foam (x 7.93)")

	print("Walk: market, crossing, road, lookout")
	await place(Vector3(-5.2, 0, -44.5))
	var missed := await walk([Vector3(-5.3, 0, -49.5), Vector3(-6, 0, -56), Vector3(-6, 0, -66), Vector3(-8.3, 0, -77),
		Vector3(-13.5, 0, -83), Vector3(-14.8, 0, -90), Vector3(-15.5, 0, -97), Vector3(-18.5, 0, -103.5),
		Vector3(-24.5, 0, -104.5), Vector3(-28.2, 0, -100.5), Vector3(-27.5, 0, -98)])
	check(missed.is_empty(), "walks from the plaza over the crossing to the lookout%s" % ("" if missed.is_empty() else ": missed " + ", ".join(missed)))
	check(player.is_on_floor() and absf(player.global_position.y - road._lookout_y) < 0.5, "stands on the lookout (y %.2f, lookout %.2f)" % [player.global_position.y, road._lookout_y])
	var eye := player.global_position + Vector3.UP * 1.6
	var space := player.get_world_3d().direct_space_state
	var view := PhysicsRayQueryParameters3D.create(eye, Vector3(-3, 2.5, -38))
	view.exclude = [player.get_rid()]
	var hit := space.intersect_ray(view)
	check(hit.is_empty() or (hit["position"] as Vector3).z > -52.0, "the lookout sees down to the town (first hit %s)" % (hit.get("position", "none")))

	print("Walk: down to the fork and the beach")
	missed = await walk([Vector3(-24.5, 0, -104.5), Vector3(-18.5, 0, -103.5), Vector3(-15.5, 0, -97), Vector3(-14.8, 0, -90),
		Vector3(-13.5, 0, -83), Vector3(-8.5, 0, -77), Vector3(-6, 0, -70.5), Vector3(-2.5, 0, -74.5), Vector3(1.5, 0, -78.5),
		Vector3(5.2, 0, -80.5)])
	check(missed.is_empty(), "walks back down and out to the beach%s" % ("" if missed.is_empty() else ": missed " + ", ".join(missed)))
	player.scripted_move = Vector3.RIGHT
	await frames(150)
	player.scripted_move = Vector3.ZERO
	check(player.global_position.x < 7.6 and player.global_position.x > 6.0 and player.is_on_floor(), "the lake stops the player at the waterline (x %.2f)" % player.global_position.x)

	print("Bounds")
	await place(Vector3(-60, road.height(-60, -80) + 0.5, -80))
	player.scripted_move = Vector3.LEFT
	await frames(150)
	check(player.global_position.x > NorthRoad.WALK_MIN.x - 0.6, "west edge holds (x %.2f)" % player.global_position.x)
	await place(Vector3(-20, road.height(-20, -114) + 0.5, -114))
	player.scripted_move = Vector3.FORWARD
	await frames(150)
	check(player.global_position.z > NorthRoad.WALK_MIN.y - 0.6, "north edge holds (z %.2f)" % player.global_position.z)
	await place(Vector3(-30, road.height(-30, -57) + 0.5, -57))
	player.scripted_move = Vector3.BACK
	await frames(150)
	check(player.global_position.z < NorthRoad.SEAM_Z, "the terrace tops stay out of reach from the hills (z %.2f)" % player.global_position.z)
	await place(Vector3(-12, 0.3, -57))
	player.scripted_move = Vector3.BACK
	await frames(150)
	check(player.global_position.z < NorthRoad.SEAM_Z, "the village wall holds beside the crossing (z %.2f)" % player.global_position.z)
	player.scripted_move = Vector3.ZERO

	print("Walk home")
	await place(Vector3(-6, road.height(-6, -66) + 0.3, -66))
	missed = await walk([Vector3(-6, 0, -58), Vector3(-5.3, 0, -50.5), Vector3(-5, 0, -44), Vector3(-4, 0, -40)])
	check(missed.is_empty() and player.is_on_floor() and absf(player.global_position.y) < 0.2, "walks back over the crossing to the plaza%s" % ("" if missed.is_empty() else ": missed " + ", ".join(missed)))

	print("PASS outskirts" if failures == 0 else "FAILED %d check(s)" % failures)
	get_tree().quit(1 if failures else 0)

const LAKE_SHORE_TEST := Vector2(NorthRoad.LAKE_X, -90.0)
