## The lands across the sea: the chart, sailing between them, what is kept, the
## map, and a walk with the real player from the landing to every place in each.
##   tests/run.gd -- lands <atlas|voyage|moment|map|edge|stands|folk|walk_aster|walk_sylvaris|walk_varkhul>
extends Node

const MOMENT := "user://test_lands_moment.json"
const STEP := 1.0  # metres between the squares the walker plans on
const STEEP := 1.0  # metres risen on a metre that the traveler still climbs
const FAR := ["aster_quay", "sylvaris", "varkhul"]

var failures := 0
var level: Level
var region: Land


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
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.clock_running = false
	Game.minutes = 11 * 60.0
	Foes.forget()
	World.forget()
	var part := OS.get_cmdline_user_args()[1]
	match part:
		"atlas":
			_atlas()
		"voyage":
			await _voyage()
		"moment":
			await _moment()
		"map":
			await _map()
		"edge":
			await _edge()
		"stands":
			await _stands()
		"folk":
			await _folk()
		"walk_aster":
			await _walks("aster_quay")
		"walk_sylvaris":
			await _walks("sylvaris")
		"walk_varkhul":
			await _walks("varkhul")
		_:
			check(false, "there is no part called " + part)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MOMENT))
	World.forget()
	print("PASS" if failures == 0 else "FAIL: %d" % failures)
	if is_instance_valid(get_tree().current_scene) and get_tree().current_scene is Level:
		for effects: BlowEffects in get_tree().current_scene.find_children("*", "BlowEffects", true, false):
			effects.hush()
		get_tree().current_scene.queue_free()
	await ticks(5)
	get_tree().leave(1 if failures else 0)


func _land(id: String) -> void:
	level = load(World.scene_of(id)).instantiate()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	_take_over()
	await ticks(3)


func _take_over() -> void:
	level = get_tree().current_scene
	region = level.get_node("Region")
	var frontier := level.get_node_or_null("Frontier")
	if frontier:
		frontier.process_mode = Node.PROCESS_MODE_DISABLED


# --- The chart ----------------------------------------------------------------------------

func _atlas() -> void:
	var names := {}
	for l: Dictionary in World.lands:
		names[l.name] = l
	check(names.size() == World.lands.size() and names.size() >= 32, "%d lands on the chart, no name twice" % names.size())
	for id: String in World.open:
		var o: Dictionary = World.open[id]
		check(names.has(o.chart), "%s belongs to a charted land, %s" % [id, o.chart])
		check(ResourceLoader.exists(o.scene) and ResourceLoader.exists("res://world/lands/%s/map.webp" % id), "%s has its scene and its map" % id)
		check(Rect2(Vector2.ZERO, World.chart_size).has_point(Vector2(o.mark[0], o.mark[1])), "%s has its mark on the chart" % id)
		check(not World.ships_from(id).is_empty(), "a ship leaves %s" % id)
	for r: Array in World.routes:
		check(World.is_open(r[0]) and World.is_open(r[1]) and r[2] > 0.0, "%s to %s: both ends can be walked" % [r[0], r[1]])
		for end: Array in [[r[0], r[3][0]], [r[1], r[3][-1]]]:
			var m: Array = World.open[end[0]].mark
			check(Vector2(m[0], m[1]).distance_to(Vector2(end[1][0], end[1][1])) < 24.0, "the course starts and ends at the mark of %s" % end[0])
	check(World.lands.filter(func(l: Dictionary) -> bool: return World.is_named(l)).size() == 8, "only the eight great lands are named before anything is heard")
	check(World.hear_of("Quietreach") and World.is_named(names["Quietreach"]) and not World.hear_of("Quietreach"), "a lesser land is named once heard of")
	check(not World.hear_of("Atlantis"), "and only if it exists")
	check(World.land_of({}) == World.HOME and World.land_of({"land": "nowhere"}) == World.HOME and World.land_of({"land": "sylvaris"}) == &"sylvaris", "a saved moment without a land means Bellhaven")
	World.walk(&"sylvaris", Vector3(5, 0, -40))
	World.find(&"sylvaris", "a test")
	World.mark(&"varkhul", Vector2(3, 4), "here")
	var d: Dictionary = JSON.parse_string(JSON.stringify(World.to_dict()))
	var before := World.explored.duplicate(true)
	World.forget()
	check(World.from_dict(d) and World.explored == before and World.has_found(&"sylvaris", "a test") and World.markers.size() == 1 and World.markers[0].word == "here", "what was learned survives the file")
	check(not World.from_dict({"version": 99}) and World.from_dict({"version": 1, "markers": [3, {"land": "nowhere"}], "explored": {"sylvaris": "x"}, "known": [], "found": 4}) and World.markers.is_empty(), "a damaged file is taken in without harm")


# --- Sailing --------------------------------------------------------------------------------

func _voyage() -> void:
	await _land("bellhaven")
	region.memory.met = {"Cobble": 3}
	check(not await World.sail(&"nowhere"), "nobody sails to a land that is not there")
	var harbor: Harbor = get_tree().get_first_node_in_group(&"harbor")
	level.player.global_position = harbor.global_position + Vector3(-1.2, 0.3, 0.4)
	region.settle(level.player.global_position)
	await ticks(20)
	check(level.player.global_position.distance_to(harbor.global_position) < 2.5 and absf(level.player.global_position.y - harbor.global_position.y) < 0.6, "one can stand at the ship's bell in Bellhaven, %s by %s" % [level.player.global_position, harbor.global_position])
	harbor.open_board()
	await get_tree().process_frame
	check(harbor.board != null and get_tree().paused, "ringing shows where ships go")
	harbor.board.close()
	await get_tree().process_frame
	check(harbor.board == null and not get_tree().paused, "and one may stay ashore")
	var objects := 0
	var memory := 0.0
	var trip := ["aster_quay", "sylvaris", "aster_quay", "varkhul", "aster_quay", "bellhaven", "aster_quay", "sylvaris", "aster_quay", "varkhul", "aster_quay", "bellhaven"]
	for i in trip.size():
		var to: String = trip[i]
		var from := String(World.here)
		var old: WeakRef = weakref(level)
		var hours: float = World.ships_from(from).filter(func(s: Array) -> bool: return s[0] == StringName(to))[0][1]
		var clock := Game.minutes
		var ok := await World.sail(to)
		check(ok and World.here == StringName(to) and get_tree().current_scene.scene_file_path == World.scene_of(to), "%s to %s in %d ms (reading %d, building and settling %d)" % [from, to, World.last_voyage.ms, World.last_voyage.report.load_ms, World.last_voyage.report.total_ms - World.last_voyage.report.load_ms])
		check(old.get_ref() == null, "%s was let go" % from)
		check(is_equal_approx(Game.minutes, clock + hours * 60.0), "%d hours have passed" % hours)
		_take_over()
		await ticks(30)
		check(level.player.input_enabled and level.player.is_on_floor() and region.water_over(level.player.global_position) < 0.3, "the traveler stands dry on the landing and may walk: %s, floor %s, water %.1f" % [level.player.global_position, level.player.is_on_floor(), region.water_over(level.player.global_position)])
		if to == "bellhaven":
			check(int(region.memory.met.get("Cobble", 0)) == 3, "Bellhaven remembers its people")
			var o := int(Performance.get_monitor(Performance.OBJECT_COUNT))
			var m := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
			if objects:
				check(o - objects < 400 and m - memory < 24.0, "a second round leaves nothing behind: %+d objects, %+.1f MB (of %d, %.0f MB)" % [o - objects, m - memory, o, m])
			objects = o
			memory = m
	check(World.known.size() == 4, "four lands are known now")


# --- Moments kept elsewhere --------------------------------------------------------------------

func _moment() -> void:
	await _land("bellhaven")
	region.memory.met = {"Cobble": 2}
	await World.sail(&"aster_quay")
	_take_over()
	await ticks(10)
	var d: Array = region.memory.districts()[1]
	var spot := Placement.spot(region, d[1], d[2])
	level.player.global_position = spot
	region.settle(spot)
	await ticks(60)
	check(World.has_found(&"aster_quay", d[0]), "%s is noted when one comes there" % d[0])
	var there := level.player.global_position
	Game.minutes = 5 * 1440 + 600.0
	check(region.memory.save(MOMENT), "a moment is kept in Aster Quay")
	await World.sail(&"bellhaven")
	_take_over()
	region.memory.met = {"Cobble": 9}
	await ticks(5)
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MOMENT))
	check(file.get("land") == "aster_quay" and int(file.met.get("Cobble", 0)) == 2, "it says which land, and what Bellhaven remembered then")
	check(await World.go_to_moment(file), "going back to it from Bellhaven opens Aster Quay")
	_take_over()
	await ticks(20)
	check(World.here == &"aster_quay" and level.player.global_position.distance_to(there) < 1.0 and absf(Game.minutes - (5 * 1440 + 600.0)) < 1.0, "same place, same hour")
	await World.sail(&"bellhaven")
	_take_over()
	await ticks(5)
	check(int(region.memory.met.get("Cobble", 0)) == 2, "and Bellhaven is as it was in that moment")
	file.erase("land")
	file.at = [-19.0, 1.2, 110.0] if file.has("at") else null
	check(World.scene_for(file) == World.scene_of(World.HOME), "a moment from before there were ships opens Bellhaven")


# --- The map ------------------------------------------------------------------------------------

func _press(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame


func _drawn(map: WorldMap) -> Dictionary:
	map._sheet.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	if map.last_drawn.is_empty():  # nothing is painted without a screen
		map._sheet.draw.emit()
	return map.last_drawn


func _map() -> void:
	await _land("sylvaris")
	await ticks(90)
	var map: WorldMap = level.hud.get_node("WorldMap")
	check(not map.visible and map._ground == null, "the map stays folded, and out of memory, until asked for")
	await _press("map")
	check(map.visible and get_tree().paused, "N unfolds it and the world waits")
	check(map._ground != null and map._chart != null and map._paper != null, "land, chart and paper are there")
	var here := Vector2(level.player.global_position.x, level.player.global_position.z)
	check(map.to_map(map.to_screen(here)).distance_to(here) < 0.01, "screen and ground agree")
	var paper := map._paper.get_image()
	var area := region.bank.area
	var over := func(p: Vector2) -> float: return paper.get_pixelv(Vector2i((p - Vector2(area.position)) / WorldMap.FOG_STEP)).a
	check(over.call(here) < 0.1 and over.call(Vector2(250, -250)) > 0.95, "clear where one stands, covered where nobody has been")
	var d: Array = region.memory.districts()[-1]
	check(not World.has_found(region.id, d[0]), "%s is not known yet" % d[0])
	# Farther and farther: the whole land, then the chart; and back.
	for i in 30:
		if map.on_chart:
			break
		map.zoom(0.8, map._sheet.size * 0.5)
	check(map.on_chart, "past the whole land comes the world chart")
	var mark: Array = World.open["sylvaris"].mark
	for i in 40:
		if not map.on_chart:
			break
		map.zoom(1.25, map.to_screen(Vector2(mark[0], mark[1])))
	check(not map.on_chart, "and near enough over the land, the land again")
	var m := map.put_down(here + Vector2(0, -20))
	check(m.size() == 4 and World.markers.size() == 1, "a marker is put down")
	map.choose(m)
	map._word.text = "good fishing"
	map._word.text_changed.emit("good fishing")
	check(World.markers[0].word == "good fishing", "and written on")
	check(map.marker_at(map.to_screen(Vector2(m.x, m.z)) + Vector2(0, -12)) == m, "and found again by a click")
	map._take_off()
	check(World.markers.is_empty() and map.chosen.is_empty(), "and taken off")
	for i in World.MOST_MARKERS + 5:
		map.put_down(here)
	check(World.markers.size() == World.MOST_MARKERS, "there is an end to markers")
	check(map.put_down(Vector2(9999, 0)).is_empty(), "none lie off the map")
	World.markers.clear()
	await _press("map")
	check(not map.visible and not get_tree().paused, "N folds it away and the world goes on")
	level.player.input_enabled = false
	await _press("map")
	check(not map.visible, "it can't be opened while the traveler is held")
	level.player.input_enabled = true
	await _press("map")
	await _press("pause")
	check(not map.visible and not level.hud.is_paused(), "Esc folds the map and opens nothing else")
	# Nothing hostile is ever on it, whatever has been seen.
	var words := FileAccess.get_file_as_string("res://ui/world_map.gd")
	check(not words.contains("Foes") and not words.contains("dens(") and not words.contains("treasures("), "the map never asks about camps, bosses or treasure")


# --- The edge, and what stands about ----------------------------------------------------------------

func _edge() -> void:
	for id: String in FAR:
		await _land(id)
		var area := Rect2(region.bank.area)
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var p := area.get_center() + way * (area.size.x * 0.5 + 30.0)
			level.player.global_position = Vector3(p.x, 60, p.y)
			level.player.velocity = Vector3.ZERO
			await ticks(3)
			var at := level.player.global_position
			check(area.has_point(Vector2(at.x, at.z)) and at.y >= region.height(at.x, at.z) - 0.1, "%s keeps the traveler on charted ground, %s" % [id, way])
		get_tree().current_scene = null
		level.queue_free()
		await ticks(3)
	await _land("aster_quay")


func _stands() -> void:
	for id: String in FAR:
		await _land(id)
		var bank := region.bank
		_find_spans()
		var worst := {}
		var counted := 0
		for batch: Dictionary in region.places.batches:
			var info: Dictionary = bank.kit.get(batch.piece, {})
			if not info.has("size"):
				continue
			for at: Transform3D in batch.places:
				counted += 1
				# How far the middle of its foot hangs over the ground or the sea bed.
				var foot := at * Vector3(info.centre[0], info.centre[1] - info.size[1] * 0.5, info.centre[2])
				var gap := foot.y - region.height(foot.x, foot.z)
				if foot.y < -3.0 or not bank.area.has_point(Vector2i(int(foot.x), int(foot.z))) or _carried(foot):
					continue  # in the sea, on the skyline, or on a bridge or pier
				if gap > 0.25 and gap > worst.get(batch.piece, [0.0])[0]:
					worst[batch.piece] = [gap, foot]
		print("      ", worst)
		check(worst.is_empty(), "%s: %d things stand on something" % [id, counted])
		get_tree().current_scene = null
		level.queue_free()
		await ticks(3)
	await _land("aster_quay")


# --- Walks --------------------------------------------------------------------------------------------

var _grid: AStarGrid2D
var _spans: Array[Transform3D] = []  # bridges and piers, which carry one over what lies below


func _carried(p: Vector3) -> bool:
	return _spans.any(func(s: Transform3D) -> bool: return AABB(Vector3.ONE * -0.5, Vector3.ONE).has_point(s * Vector3(p.x, 0, p.z)))


func _find_spans() -> void:
	_spans.clear()
	for batch: Dictionary in region.places.batches:
		var piece := String(batch.piece)
		if piece.contains("bridge") or piece.contains("pier") or piece.contains("mole") or piece == "sylva_log":
			var info: Dictionary = region.bank.kit[piece]
			for at: Transform3D in batch.places:
				_spans.append((at * Transform3D(Basis.from_scale(Vector3(info.size[0] if piece.contains("pier") or piece.contains("mole") else 1.8, 1000, 6.0 if piece.contains("mole") else info.size[2] + 4.0)), Vector3(0, 0, info.centre[2]))).affine_inverse())


func _plan_ground() -> void:
	var area := region.bank.area
	_find_spans()
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, area.size / int(STEP))
	_grid.cell_size = Vector2.ONE * STEP
	_grid.offset = Vector2(area.position)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for j in _grid.region.size.y:
		for i in _grid.region.size.x:
			var p := _grid.get_point_position(Vector2i(i, j))
			if _carried(Vector3(p.x, 0, p.y)):
				continue
			var y := region.height(p.x, p.y)
			var rise := maxf(absf(region.height(p.x + 1.0, p.y) - y), absf(y - region.height(p.x - 1.0, p.y)))
			var run := maxf(absf(region.height(p.x, p.y + 1.0) - y), absf(y - region.height(p.x, p.y - 1.0)))
			var slope := Vector2(rise, run).length()
			if slope > STEEP or region.water_over(Vector3(p.x, y, p.y)) > 0.4:
				_grid.set_point_solid(Vector2i(i, j))
			else:
				_grid.set_point_weight_scale(Vector2i(i, j), 1.0 + slope * 3.0 + clampf(region._living("road", p.x, p.y), 0.0, 6.0) * 0.25)


	for run: Dictionary in region.bank.plan.get("lava", []):
		for i in range(1, run.points.size()):
			var a := Vector2(run.points[i - 1][0], run.points[i - 1][2])
			var b := Vector2(run.points[i][0], run.points[i][2])
			for k in ceili(a.distance_to(b) / 0.5) + 1:
				var p := a.move_toward(b, k * 0.5)
				var r := ceili(run.half + 1.0)
				for dz in range(-r, r + 1):
					for dx in range(-r, r + 1):
						var c := _cell(Vector3(p.x + dx, 0, p.y + dz))
						var at := _grid.get_point_position(c) if _grid.is_in_boundsv(c) else Vector2.INF
						if at.distance_to(p) < run.half + 0.8 and not _carried(Vector3(at.x, 0, at.y)):
							_grid.set_point_solid(c)


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(((Vector2(p.x, p.z) - Vector2(region.bank.area.position)) / STEP).round())


## Walks there like somebody who knows the land but not what stands in the way:
## what stops them is noted, and they look for a way round. Returns metres left.
func _go(to: Vector3, close: float) -> float:
	var player := level.player
	var left := func() -> float: return Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length()
	for attempt in 60:
		var here := _cell(player.global_position)
		for off: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if _grid.is_in_boundsv(here + off):
				_grid.set_point_solid(here + off, false)
		var path := _grid.get_id_path(_cell(player.global_position), _cell(to), true)
		if path.size() < 2:
			break
		var i := 1
		var still := 0
		var on_this := 0
		var last := player.global_position
		while i < path.size() and left.call() > close:
			var p := _grid.get_point_position(path[i])
			var way := Vector3(p.x - player.global_position.x, 0, p.y - player.global_position.z)
			if way.length() < 0.6:
				i += 1
				on_this = 0
				continue
			player.scripted_move = way.normalized()
			await get_tree().physics_frame
			still += 1
			on_this += 1
			if on_this > 90:
				break
			if still == 40:
				if player.global_position.distance_to(last) < 0.7:
					break
				still = 0
				last = player.global_position
		if left.call() <= close:
			break
		if i >= path.size():  # as near as the plan came; look again from here
			await ticks(5)
			continue
		if OS.has_environment("SHOW"):
			print("      held up at %s by %s" % [player.global_position, _against()])
		for k in range(i, mini(i + 4, path.size())):
			_grid.set_point_weight_scale(path[k], _grid.get_point_weight_scale(path[k]) + 40.0)
		player.scripted_move = Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
		await ticks(20)
	player.scripted_move = Vector3.ZERO
	return left.call()


func _against() -> Array:
	var out := []
	for i in level.player.get_slide_collision_count():
		var c := level.player.get_slide_collision(i)
		out.append("%s facing %s" % [c.get_collider().name, c.get_normal().snappedf(0.01)])
	return out


## Where the walker gave up, and at what.
func _say_why(g: Array) -> void:
	var player := level.player
	var at := player.global_position
	var h := region.habitat(at.x, at.z)
	var near := []
	for turn in 8:
		var way := Vector2.from_angle(turn * TAU / 8.0) * 1.5
		near.append("%.1f" % (region.height(at.x + way.x, at.z + way.y) - at.y))
	var path := _grid.get_id_path(_cell(at), _cell(Vector3(g[1], 0, g[2])), true)
	print("      stopped at %s, ground %.2f, slope %.2f, water %.2f, around %s, floor %s; the plan has %d steps and ends at %s" % [at, h.height, h.slope, h.depth, " ".join(near), player.is_on_floor(), path.size(), _grid.get_point_position(path[-1]) if path else Vector2.INF])
	print("        against ", _against())


func _walks(id: String) -> void:
	seed(7)
	await _land(id)
	region.wildlife.process_mode = Node.PROCESS_MODE_DISABLED
	region.colossus.process_mode = Node.PROCESS_MODE_DISABLED
	level.player.combat.fighter.mortal = false
	var began := Time.get_ticks_msec()
	_plan_ground()
	print("      planned in %d ms, %d bridges and piers" % [Time.get_ticks_msec() - began, _spans.size()])
	region.step_ashore()
	await ticks(20)
	level.player.input_enabled = false
	Engine.time_scale = 1.0
	var goals := []
	for d: Array in region.memory.districts():
		goals.append([d[0], d[1], d[2], maxf(3.0, d[3] * 0.4)])
	for f: Array in region.memory.finds():
		goals.append([f[0], f[1], f[2], f[3] * 0.85])
	for r: Array in region.rests():
		goals.append([r[0], r[1], r[2], 2.0])
	for t: Array in region.treasures():
		goals.append(["the hidden %s of %s" % [t[2], t[0]], t[3], t[4], 2.2])
	for note in region.get_children():
		if note is LandNote:
			goals.append(["the sign %s" % note.name, note.global_position.x, note.global_position.z, 2.4])
	goals.append(["the ship's bell, to leave again", region.harbor_at().x, region.harbor_at().z, 2.0])
	goals = goals.filter(func(g: Array) -> bool: return g[3] > 0.0)
	var walked := 0
	while goals:
		var at := level.player.global_position
		var home: Array = goals[-1]
		var rest := goals.slice(0, -1)
		rest.sort_custom(func(a: Array, b: Array) -> bool: return Vector2(a[1] - at.x, a[2] - at.z).length() < Vector2(b[1] - at.x, b[2] - at.z).length())
		var g: Array = rest[0] if rest else home
		goals.erase(g)
		var t := Engine.get_physics_frames()
		var off := await _go(Vector3(g[1], 0, g[2]), g[3])
		walked += Engine.get_physics_frames() - t
		check(off <= g[3] + 0.3, "on foot to %s, %.1f m short, %d s" % [g[0], off, (Engine.get_physics_frames() - t) / 60])
		if off > g[3] + 0.3:
			_say_why(g)
	await ticks(40)
	for row: Array in region.memory.districts() + region.memory.finds():
		check(World.has_found(region.id, row[0]), "%s is on the map now" % row[0])
	var seen: int = World.explored[id].size()
	print("      %d minutes on foot, %d of %d squares of the map uncovered" % [walked / 3600, seen, region.bank.area.get_area() / 1024])


# --- People about ---------------------------------------------------------------------------------------

func _folk() -> void:
	await _land("aster_quay")
	var folk: LandFolk = (region as FarLand).folk
	check(folk.people.size() >= 18, "%d people about in Aster Quay" % folk.people.size())
	Game.minutes = 10.0 * 60.0
	for s in folk.people:
		if not folk.out_now(s):
			continue
		level.player.global_position = s.home + Vector3(3, 0.5, 3)
		region.settle(level.player.global_position)
		await ticks(2)
		folk.gather(level.player.global_position, true)
		await ticks(3)
		if s.body == null:
			check(false, "%s at %d, %d has a body" % [s.row[4], s.row[0], s.row[1]])
			continue
		var at := s.body.global_position
		var shape := PhysicsShapeQueryParameters3D.new()
		shape.shape = CapsuleShape3D.new()
		shape.shape.radius = 0.22
		shape.shape.height = 1.2
		shape.transform.origin = at + Vector3.UP * 1.1
		shape.collision_mask = 1
		var into := level.get_world_3d().direct_space_state.intersect_shape(shape)
		check(at.y > 0.5 and into.is_empty(), "the %s (%s) stands clear and dry at %s%s" % [s.row[4], s.row[5], at.snappedf(0.1), " in " + str(into[0].collider.name) if into else ""])
	var walker: LandFolk.Someone = folk.people.filter(func(s: LandFolk.Someone) -> bool: return folk.strolls(s))[0]
	level.player.global_position = walker.at + Vector3(0, 0.5, 8)
	await ticks(30)
	var before := walker.at
	await ticks(240)
	check(walker.at.distance_to(before) > 2.0, "somebody passes by, %.1f m in four seconds" % walker.at.distance_to(before))
	Game.minutes = 3.0 * 60.0
	folk.gather(level.player.global_position, true)
	await ticks(3)
	check(folk.people.filter(func(s: LandFolk.Someone) -> bool: return s.body != null).size() <= 1, "at night the quays are left to the keeper of the light")
