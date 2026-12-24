## The Living Landscape: what is walked on is what is drawn, rock and wood stand in
## the ground and out of the way, the wild paths can be walked by any body, and
## every graphics setting works by itself. `-- landscape [part]`, --fixed-fps 60.
extends Node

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
	for part: String in ["ground", "rocks", "woods", "paths", "air", "settings"]:
		if only == "" or only == part:
			print("-- ", part)
			await call("_" + part)
	print("%d checks, %d failed" % [checks, failures])
	market.queue_free()
	await ticks(3)
	get_tree().leave(1 if failures else 0)


func _stand(at: Vector3) -> void:
	market.player.global_position = at
	market.player.velocity = Vector3.ZERO
	region.settle(at)
	await ticks(3)


func _down(at: Vector2, from := 60.0) -> Dictionary:
	var y := region.height(at.x, at.y)
	return market.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, y + from, at.y), Vector3(at.x, y - 4.0, at.y)))


## Feet meet the picture: the ground's solid, its height and its maps agree.
func _ground() -> void:
	var bank := region.bank
	var worst := 0.0
	var holes := 0
	var tried := 0
	market.player.set_physics_process(false)
	for spot: Vector2 in [Vector2(-262, -148), Vector2(-430, 46), Vector2(-150, 300), Vector2(-400, -190), Vector2(210, 236), Vector2(-60, -250), Vector2(-500, 292), Vector2(-240, 20)]:
		await _stand(Vector3(spot.x, region.height(spot.x, spot.y) + 0.2, spot.y))
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(spot)
		for i in 60:
			var at := spot + Vector2(dice.randf_range(-24, 24), dice.randf_range(-24, 24))
			var hit := _down(at, 0.6)
			if hit.is_empty():
				holes += int(region.places.inside_of.is_empty())
			elif String(hit.collider.name).begins_with("Solid") or hit.collider.get_parent() == region.land or region.land.solids.values().has(hit.collider):
				tried += 1
				worst = maxf(worst, absf(hit.position.y - region.height(at.x, at.y)))
	check(holes == 0, "no hole in the ground at %d places (%d)" % [480, holes])
	check(tried > 150 and worst < 0.03, "%d places are as solid as they look (%.3f m off at most)" % [tried, worst])
	# One pit or needle among smooth neighbours is a fault, a cliff is not.
	var w := bank.area.size.x + 1
	var spikes := 0
	var where := ""
	for z in range(2, bank.area.size.y - 2, 2):
		for x in range(2, w - 2, 2):
			var a := z * w + x
			var h := bank.heights[a]
			var ring := [bank.heights[a - 2], bank.heights[a + 2], bank.heights[a - 2 * w], bank.heights[a + 2 * w]]
			if h - ring.max() > 2.5 or ring.min() - h > 2.5:
				spikes += 1
				where = "%d, %d" % [x + bank.area.position.x, z + bank.area.position.y]
	check(spikes < 40, "the land has no needles or pits (%d, last at %s)" % [spikes, where])
	check(bank.normals.get_format() == Image.FORMAT_RGBAH and bank.normals.has_mipmaps() and bank.cover_c != null and bank.far_normals != null, "its maps are the finer kind")
	# Where two detail levels meet, both have the same edge once the finer has melted.
	var reach := RegionLand.reaches()
	check(reach.x > 0.0 and reach.y > reach.x and reach.z > reach.y, "detail falls off in order %s" % reach)
	market.player.set_physics_process(true)


func _rock_rows() -> Array:
	var out := []
	for kind: String in region.bank.rocks:
		var r: PackedFloat32Array = region.bank.rocks[kind]
		for i in range(0, r.size(), 12):
			out.append([kind, Transform3D(Vector3(r[i], r[i + 4], r[i + 8]), Vector3(r[i + 1], r[i + 5], r[i + 9]), Vector3(r[i + 2], r[i + 6], r[i + 10]), Vector3(r[i + 3], r[i + 7], r[i + 11]))])
	return out


func _rocks() -> void:
	var all := _rock_rows()
	check(all.size() > 800 and region.rocks.count == all.size(), "%d rock pieces stand in the land" % all.size())
	var floating := []
	var buried := 0
	var blocking := []
	var dens := []
	var points := {}
	for row: Array in all:
		var kind: String = row[0]
		var at: Transform3D = row[1]
		if not points.has(kind):
			points[kind] = (load(RegionRocks.PIECE % (kind + "_solid")) as ConcavePolygonShape3D).get_faces()
		var low := INF
		var lowest_gap := -INF
		var shows := -INF
		var faces: PackedVector3Array = points[kind]
		var bottom := INF
		for i in range(0, faces.size(), 3):
			bottom = minf(bottom, faces[i].y)
		for i in range(0, faces.size(), 2):
			var p := at * faces[i]
			var over := p.y - region.height(p.x, p.z)
			shows = maxf(shows, over)
			if faces[i].y < bottom + 0.5:
				lowest_gap = maxf(lowest_gap, over)
			low = minf(low, over)
			if over > -0.2 and over < 2.4 and not kind.begins_with("stones") and region.habitat(p.x, p.z).road < 0.4:
				var word := "%s at %d, %d" % [kind, at.origin.x, at.origin.z]
				if word not in blocking:
					blocking.append(word)
		if lowest_gap > 0.4:
			floating.append("%s at %d, %d by %.1f" % [kind, at.origin.x, at.origin.z, lowest_gap])
		buried += int(shows < 0.25)
		for d in market.get_node("Frontier").dens:
			if Vector2(d.row.x - at.origin.x, d.row.z - at.origin.z).length() < 6.0:
				dens.append("%s by %s" % [kind, d.row.id])
	check(floating.is_empty(), "none hangs in the air (%d) %s" % [floating.size(), floating.slice(0, 5)])
	check(buried < all.size() / 20, "nearly all show above the ground (%d do not)" % buried)
	check(blocking.is_empty(), "none stands in a road %s" % [blocking.slice(0, 5)])
	check(dens.is_empty(), "none crowds a den %s" % [dens.slice(0, 5)])
	# What is drawn is what stops you.
	for id: String in ["ledge_a", "spire_a", "slab_a"]:
		var near := all.filter(func(r: Array) -> bool: return r[0] == id)
		var at: Vector3 = near[0][1].origin
		await _stand(Vector3(at.x + 12.0, region.height(at.x, at.z) + 40.0, at.z))
		region.rocks.tend(Vector3(at.x, at.y, at.z), true)
		await ticks(2)
		var top := Vector3.DOWN * INF
		for p: Vector3 in points[id]:
			var q: Vector3 = near[0][1] * p
			top = q if q.y > top.y else top
		var hit := market.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(top + Vector3(0, 2, 0), top - Vector3(0, 1, 0)))
		check(not hit.is_empty() and hit.collider.get_parent() == region.rocks and absf(hit.position.y - top.y) < 0.3, "%s can be stood on (%s)" % [id, hit.collider.name if hit else "nothing"])


func _woods() -> void:
	var flora := region.bank.flora
	var count := func(kind: String) -> int:
		var n := 0
		for b: PackedFloat32Array in flora.get(kind, {}).values():
			n += b.size() / 16
		return n
	for row: Array in [["oak_ancient", 40], ["trunk_fallen", 60], ["snag", 30], ["sapling_maple", 150], ["fern_great", 1500], ["bracken", 800], ["branches", 1000], ["roots", 300], ["stones_moss", 400], ["path_stones", 80]]:
		var n: int = count.call(row[0])
		check(n >= row[1], "%d %s" % [n, row[0]])
	# Old and young stand in one wood.
	var small := 0
	var tall := 0
	for b: PackedFloat32Array in flora.oak.values():
		for i in range(0, b.size(), 16):
			small += int(b[i + 5] < 0.8)
			tall += int(b[i + 5] > 1.25)
	check(small > 60 and tall > 60, "oaks of every age (%d small, %d tall)" % [small, tall])
	var wrong := []
	for kind: String in ["oak_ancient", "trunk_fallen", "snag", "fern_great", "roots", "sapling_maple", "sapling_birch"]:
		var base := Footing.base(kind) if Footing.RULES.has(kind) else PackedVector3Array()
		for b: PackedFloat32Array in flora[kind].values():
			for i in range(0, b.size(), 16):
				var x := b[i + 3]
				var z := b[i + 11]
				var here := region.habitat(x, z)
				if here.water or here.road < 0.6 or here.building < 0.0 or absf(b[i + 7] - here.height) > 1.4:
					wrong.append("%s at %d, %d" % [kind, x, z])
				for p in base:
					var q := Vector3(b[i] * p.x + b[i + 1] * p.y + b[i + 2] * p.z + x, b[i + 4] * p.x + b[i + 5] * p.y + b[i + 6] * p.z + b[i + 7], b[i + 8] * p.x + b[i + 9] * p.y + b[i + 10] * p.z + z)
					if q.y - region.height(q.x, q.z) > 0.12:
						wrong.append("%s hangs at %d, %d" % [kind, x, z])
						break
	check(wrong.is_empty(), "all of it on dry ground, off roads and out of walls (%d) %s" % [wrong.size(), wrong.slice(0, 5)])


## The wild paths, end to end, by the traveler as the test was started (TRAVELER=...).
func _paths() -> void:
	var player := market.player
	player.input_enabled = false
	region.people.process_mode = Node.PROCESS_MODE_DISABLED
	market.get_node("Frontier").process_mode = Node.PROCESS_MODE_DISABLED
	region.wildlife.process_mode = Node.PROCESS_MODE_DISABLED
	for road: String in ["wilds_ruins", "giants_path", "wilds_cave", "wilds_south"]:
		var line: Array = region.bank.plan.roads[road]
		var first := Vector3(line[2][0], 0, line[2][2])
		first.y = region.height(first.x, first.z) + 0.2
		await _stand(first)
		var stuck := ""
		var steps := 0
		for i in range(3, line.size() - 2, 2):
			var to := Vector2(line[i][0], line[i][2])
			var left := 240
			while left > 0:
				var gap := to - Vector2(player.global_position.x, player.global_position.z)
				if gap.length() < 0.8:
					break
				player.scripted_move = Vector3(gap.x, 0, gap.y).normalized()
				await get_tree().physics_frame
				left -= 1
				steps += 1
			if left == 0:
				var hit := player.get_last_slide_collision()
				stuck = "%d, %d by %s" % [to.x, to.y, hit.get_collider().name if hit else "nothing"]
				break
		check(stuck == "", "%s can be walked from end to end, %d s%s" % [road, steps / 60, " (stopped at %s)" % stuck if stuck else ""])
	player.scripted_move = Vector3.ZERO
	player.input_enabled = true
	region.people.process_mode = Node.PROCESS_MODE_INHERIT
	market.get_node("Frontier").process_mode = Node.PROCESS_MODE_INHERIT
	region.wildlife.process_mode = Node.PROCESS_MODE_INHERIT


func _air() -> void:
	var hours: Node3D = market.get_node("GoldenHours")
	await _stand(Vector3(-400, region.height(-400, -27) + 0.2, -27))
	var thick := {}
	for hour: float in [6.5, 13.0, 19.5]:
		Game.minutes = hour * 60.0
		region.weather.call_up("clear", true)
		hours.apply_time()
		region.mist.follow(market.player.global_position)
		thick[hour] = float(region.mist._look.get_shader_parameter("thick"))
	check(thick[6.5] > thick[13.0] * 2.0 and thick[19.5] > thick[13.0] and thick[13.0] < 0.25, "mist by morning and evening, thin at noon %s" % thick)
	Game.minutes = 9 * 60.0
	hours.apply_time()
	region.mist._at = Vector3.INF
	region.mist.follow(market.player.global_position)
	check(region.mist.beams.visible and region.mist.beams.multimesh.visible_instance_count > 4, "sunbeams in the wood (%d)" % region.mist.beams.multimesh.visible_instance_count)
	region.weather.call_up("rain", true)
	hours.apply_time()
	region.mist.follow(market.player.global_position)
	check(not region.mist.beams.visible, "none in the rain")
	region.weather.call_up("clear", true)


func _settings() -> void:
	var quality: Quality = market.get_node("Quality")
	var kept := FileAccess.get_file_as_bytes(Quality.SAVE) if FileAccess.file_exists(Quality.SAVE) else PackedByteArray()
	quality.apply(2)
	var before := quality.numbers()
	for part: String in Quality.PARTS:
		quality.choose_part(part, 0)
		var now := quality.numbers()
		var other := before.keys().filter(func(k: String) -> bool: return now[k] != before[k] and k not in Quality.PARTS[part][1])
		var changed: bool = Quality.PARTS[part][1].any(func(k: String) -> bool: return now[k] != before[k])
		check(changed and other.is_empty(), "%s changes by itself" % Quality.PARTS[part][0])
		quality.choose_part(part, 2)
	check(quality.own.is_empty() and quality.numbers() == before, "and goes back")
	quality.choose_part("land", 3)
	check(RegionLand.detail == 1.5, "land detail reaches the land")
	quality.choose_part("motion", 0)
	check(Quality.motion == 0.0, "the wind can be stilled")
	var file := ConfigFile.new()
	check(file.load(Quality.SAVE) == OK and file.get_value("parts", "land") == 3 and file.get_value("graphics", "quality") == 2, "both are remembered")
	market.hud.pause()
	quality._open()
	check(quality._panel.visible and quality._panel.is_visible_in_tree(), "the panel opens from the pause menu")
	market.hud.resume()
	check(not quality._panel.visible and market.hud.pause_panel.modulate.a == 1.0, "and leaves with it")
	quality.apply(2)
	if kept.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Quality.SAVE))
	else:
		FileAccess.open(Quality.SAVE, FileAccess.WRITE).store_buffer(kept)
