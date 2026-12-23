## ENV-003 route benchmark (F7, or launch with `-- --route-benchmark`).
##
## Walks the same route every time: a hold at Henry's ENV-003 framing by the
## supper table, then the lane, the fish stall and bell, the boardwalk to the
## harbor, back past the fisherman's cottage and home up the lane. Each pass
## changes one thing:
##
##   baseline        midday, everything as Petra built it
##   moonlight       night lighting: lanterns, lit windows, moon
##   economy         midday with Petra's economy mode (F4)
##   no_vegetation   countryside hidden
##   veg_no_shadows  plants stop casting shadows
##   quality_low, quality_medium, quality_ultra
##                   env004/quality.gd levels; every other pass runs at High
##   no_volumetric   High without volumetric fog
##   sky_held        midday with hours.gd's 0.25 s lighting update paused
##   no_outskirts    North Road (world/bellhaven/outskirts) hidden: the village
##                   as it was before the surroundings, for comparison
##
## no_vegetation and veg_no_shadows cover North Road's plants as well as the
## village's, so they still mean "all vegetation".
##
## Routes: F7 walks the ENV-003 route above. Shift+F7, or `--route=north_road`,
## walks North Road instead: from the plaza over the stone crossing, up the
## road to the lookout, back down to the fork and out to the beach. Same
## passes, same order rules, same report.
##
## Greater Bellhaven has six more (REGION_ROUTES): waterfront, commercial,
## interiors, elevated, nature and farmland. Ctrl+F7, or
## `--route=greater`, walks all six at midday in clear weather, two passes
## each, about twelve minutes, and writes one report per route. `--route=nature`
## and so on walks one of them with whatever passes are asked for.
##
## Run order: baseline first, then every other pass in a seeded random order,
## each followed by baseline again. Repeated baselines show whether the game
## slows down over the run (heat, memory, something left behind by a pass), and
## each pass is compared with the baselines on either side of it, so drift
## doesn't get counted as the cost of a pass.
##
## Options after `--`:
##   --passes=a,b      passes to run (baseline brackets them whether listed or not)
##   --seed=N          pass order seed; F7 and runs without it pick one and log it
##   --rounds=N        repeat the shuffled set N times (default 1)
##   --fixed-order     keep the order given in --passes
##   --route=NAME      env003 (default), north_road, greater or one REGION_ROUTES name
## `--passes=baseline --rounds=6` runs baseline seven times: a pure drift test.
##
## While it runs the game clock is paused (so the noon bell and the day don't
## move under it), lighting is pinned with Petra's presets in hours.gd, and
## every pass is restored before the next.
## Reports: user://perf/route_benchmark_<time>.txt and route_frames_<time>.csv.
## The CSV is written as frames happen, so the log itself doesn't grow in memory.
extends Node

const ALL_PASSES := ["baseline", "moonlight", "economy", "no_vegetation", "veg_no_shadows",
	"quality_low", "quality_medium", "quality_ultra", "no_volumetric", "sky_held", "no_outskirts"]
const ROUTES := ["env003", "north_road"]
## Walked over the map residents use; laid by pipeline/region/benchmark_routes.py.
const REGION_ROUTES := ["waterfront", "commercial", "interiors", "elevated", "nature", "farmland"]
const REGION_FILE := "res://world/bellhaven/region/baked/benchmark_routes.json"
const REGION_NOON := 750.0  # minutes: shops open, most people out
const PRESET_MIDDAY := 1  # index into hours.gd TIMES / NAMES
const PRESET_MOONLIGHT := 4
const SETTLE_S := 2.0
const HOLD_S := 4.0
const MAX_ROUTE_S := 90.0
const STUCK_S := 2.5
const TARGET_MS := 1000.0 / 60.0
const CSV_HEADER := "run_pass,pass,run_s,segment,frame_ms,gpu_ms,render_cpu_ms,draw_calls,primitives"

## ENV-003: close view over the right shoulder at the supper table, looking
## down the lane toward the stall and bell, waterfront open on the right.
@export var start_position := Vector3(-0.6, 0, 5.0)
@export var start_yaw_deg := 8.0
@export var start_pitch_deg := -12.0
## Waypoints after the hold, each with the segment it belongs to.
@export var waypoints := PackedVector3Array([
	Vector3(0.6, 0, -14), Vector3(-1, 0, -26),
	Vector3(-2.2, 0, -34.5),
	Vector3(4, 0, -36), Vector3(12, 0, -36), Vector3(20, 0, -36),
	Vector3(8, 0, -36), Vector3(-3, 0, -30), Vector3(-6, 0, -22),
	Vector3(-1, 0, -10), Vector3(0, 0, 2)])
@export var segments := PackedStringArray([
	"Lane to the market", "Lane to the market",
	"Fish stall and bell",
	"Boardwalk to the harbor", "Boardwalk to the harbor", "Boardwalk to the harbor",
	"Back past the cottage", "Back past the cottage", "Back past the cottage",
	"Lane home", "Lane home"])
## North Road: a hold at the plaza looking north through the gap to the
## crossing and the hills, then out along the road and back to the beach.
@export var north_start_position := Vector3(-5.2, 0, -44.0)
@export var north_start_yaw_deg := 0.0
@export var north_start_pitch_deg := -8.0
@export var north_waypoints := PackedVector3Array([
	Vector3(-5.3, 0, -49.5), Vector3(-6, 0, -56), Vector3(-6, 0, -66),
	Vector3(-8.3, 0, -77), Vector3(-13.5, 0, -83),
	Vector3(-14.8, 0, -90), Vector3(-15.5, 0, -97), Vector3(-18.5, 0, -103.5), Vector3(-24.5, 0, -104.5),
	Vector3(-28.2, 0, -100.5), Vector3(-27.5, 0, -98),
	Vector3(-24.5, 0, -104.5), Vector3(-18.5, 0, -103.5), Vector3(-15.5, 0, -97), Vector3(-14.8, 0, -90),
	Vector3(-13.5, 0, -83), Vector3(-8.5, 0, -77), Vector3(-6, 0, -70.5),
	Vector3(-2.5, 0, -74.5), Vector3(1.5, 0, -78.5), Vector3(5.2, 0, -80.5)])
@export var north_segments := PackedStringArray([
	"Lane to the crossing", "Over the crossing", "Over the crossing",
	"Road to the woods", "Road to the woods",
	"Climb to the lookout", "Climb to the lookout", "Climb to the lookout", "Climb to the lookout",
	"Lookout", "Lookout",
	"Down from the lookout", "Down from the lookout", "Down from the lookout", "Down from the lookout",
	"Down from the lookout", "Down from the lookout", "Down from the lookout",
	"Shore road", "Shore road", "Shore road"])
@export var level_path := NodePath("..")
@export var lighting_path := NodePath("../GoldenHours")
@export var vegetation_path := NodePath("../Countryside")
@export var outskirts_path := NodePath("../Outskirts")
@export var quality_path := NodePath("../Quality")
@export var region_path := NodePath("../Region")

var running := false
var _quit_when_done := false
var _rows: Array[Dictionary] = []  # one per pass, in run order
var _csv: FileAccess
var _run_start_us := 0
var _route := "env003"
var _region_points := PackedVector3Array()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--route-benchmark" in args:
		_quit_when_done = true
		var passes := ALL_PASSES.duplicate()
		var order_seed := -1
		var rounds := 1
		var fixed := false
		var route := "env003"
		for a in args:
			if a.begins_with("--passes="):
				passes = Array(a.trim_prefix("--passes=").split(",", false))
			elif a.begins_with("--seed="):
				order_seed = a.trim_prefix("--seed=").to_int()
			elif a.begins_with("--rounds="):
				rounds = maxi(1, a.trim_prefix("--rounds=").to_int())
			elif a == "--fixed-order":
				fixed = true
			elif a.begins_with("--route="):
				route = a.trim_prefix("--route=")
		if route == "greater":
			get_tree().create_timer(3.0).timeout.connect(run_greater)
		else:
			get_tree().create_timer(3.0).timeout.connect(run.bind(passes, order_seed, rounds, fixed, route))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F7 and not running:
		if event.ctrl_pressed:
			run_greater()
		else:
			run(ALL_PASSES, -1, 1, false, "north_road" if event.shift_pressed else "env003")


## Every Greater Bellhaven route once, for a first reading of the whole region.
func run_greater() -> void:
	if get_node_or_null(region_path) == null:
		push_error("Greater Bellhaven is not loaded")
		return
	var quit := _quit_when_done
	_quit_when_done = false
	for route: String in REGION_ROUTES:
		await run(["baseline"], 0, 1, true, route)
	if quit:
		get_tree().quit()


## The order passes run in: baseline, then each other pass followed by baseline.
static func plan(passes: Array, order_seed: int, rounds := 1, fixed_order := false) -> Array:
	var configs := passes.filter(func(p: String) -> bool: return p != "baseline")
	var rng := RandomNumberGenerator.new()
	rng.seed = order_seed
	var seq := ["baseline"]
	for r in rounds:
		var order := configs.duplicate()
		if not fixed_order:
			for i in range(order.size() - 1, 0, -1):  # Fisher-Yates with our own seeded generator
				var j := rng.randi_range(0, i)
				var swap = order[i]
				order[i] = order[j]
				order[j] = swap
		if order.is_empty():
			seq.append("baseline")
		for p in order:
			seq.append(p)
			seq.append("baseline")
	return seq


func run(passes: Array, order_seed := -1, rounds := 1, fixed_order := false, route := "env003") -> void:
	if running:
		return
	var region := get_node_or_null(region_path) as GreaterBellhaven
	if route not in ROUTES + REGION_ROUTES or (route in REGION_ROUTES and region == null) or (route == "north_road" and get_node_or_null(outskirts_path) == null):
		push_error("Unknown or missing route %s; walking env003" % route)
		route = "env003"
	_route = route
	running = true
	var minutes_before := Game.minutes
	var weather_before := ""
	if region:
		weather_before = region.weather.called
		region.weather.call_up("clear", true)
	if route in REGION_ROUTES:
		Game.minutes = floorf(Game.minutes / 1440.0) * 1440.0 + REGION_NOON
		_region_points.clear()
		for q: Array in JSON.parse_string(FileAccess.get_file_as_string(REGION_FILE))[route]:
			_region_points.append(Vector3(q[0], q[1], q[2]))
	var level: Level = get_node(level_path)
	var bad := passes.filter(func(p: String) -> bool: return p not in ALL_PASSES)
	if not bad.is_empty():
		push_error("Unknown route benchmark passes: %s" % [bad])
	passes = passes.filter(func(p: String) -> bool: return p in ALL_PASSES)
	if order_seed < 0:
		order_seed = randi() % 100000
	var sequence := plan(passes, order_seed, rounds, fixed_order)
	_rows.clear()
	var stamp := Perf._stamp()
	var tag := "" if route == "env003" else route + "_"
	var path := "%s/route_benchmark_%s%s.txt" % [Perf.LOG_DIR, tag, stamp]
	var csv_path := "%s/route_frames_%s%s.csv" % [Perf.LOG_DIR, tag, stamp]
	_csv = FileAccess.open(csv_path, FileAccess.WRITE)
	if _csv:
		_csv.store_line(CSV_HEADER)
	var window_before := DisplayServer.window_get_mode()
	var vsync_before := DisplayServer.window_get_vsync_mode()
	var scale_before := get_tree().root.content_scale_mode
	var clock_before := Game.clock_running
	if DisplayServer.get_name() != "headless":
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Game.clock_running = false
	level.player.input_enabled = false
	Game.say("Route benchmark: %d passes along the %s route. Hands off." % [sequence.size(), {"north_road": "North Road", "env003": "ENV-003"}.get(route, route)], 5.0)
	for i in 30:  # let the switch to fullscreen land before reading what we got
		await get_tree().process_frame
	var run_info := {"route": route, "seed": order_seed, "rounds": rounds, "fixed_order": fixed_order, "sequence": sequence,
		"display": Perf.display_state(), "overlay": Perf.overlay.visible, "counters": Perf.state_counters()}
	_run_start_us = Time.get_ticks_usec()
	for i in sequence.size():
		var p: String = sequence[i]
		var undo := _apply(p)
		var row := await _walk(level, p, i)
		_restore(undo)
		_rows.append(row)
	run_info["minutes"] = (Time.get_ticks_usec() - _run_start_us) / 60_000_000.0
	level.player.scripted_move = Vector3.ZERO
	level.player.input_enabled = true
	Game.clock_running = clock_before
	Game.minutes = minutes_before
	if region:
		region.weather.call_up(weather_before, true)
	DisplayServer.window_set_vsync_mode(vsync_before)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(window_before)
		get_tree().root.content_scale_mode = scale_before
	if _csv:
		_csv.close()
		_csv = null
	var text := report(_rows, run_info)
	_write(path, text)
	print(text)
	print("Route benchmark report: ", ProjectSettings.globalize_path(path))
	Game.say("Route benchmark saved: %s  (F8 opens the folder)" % path.get_file(), 8.0)
	running = false
	if _quit_when_done:
		get_tree().quit()


# --- Passes ---------------------------------------------------------------

func _apply(pass_name: String) -> Dictionary:
	var undo := {}
	var lighting := get_node_or_null(lighting_path)
	var vegetation := get_node_or_null(vegetation_path)
	var outskirts := get_node_or_null(outskirts_path)
	if outskirts:
		match pass_name:
			"no_outskirts":
				undo["outskirts_visible"] = outskirts.visible
				outskirts.visible = false
			"no_vegetation":
				var plants := outskirts.get_node_or_null("Plants") as Node3D
				if plants:
					undo["outskirts_plants"] = plants.visible
					plants.visible = false
			"veg_no_shadows":
				var casts := {}
				for c in outskirts.get("plant_batches"):
					casts[c] = c.cast_shadow
					c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				undo["outskirts_shadows"] = casts
	if lighting:
		undo["preview"] = lighting.preview
		undo["economy"] = lighting.economy
		undo["mist"] = lighting.mist
		lighting.preview = PRESET_MOONLIGHT if pass_name == "moonlight" else PRESET_MIDDAY
		lighting.economy = pass_name == "economy"
		lighting.mist = false
		lighting.apply_time()
		if pass_name == "sky_held":
			undo["lighting_process"] = lighting.process_mode
			lighting.process_mode = Node.PROCESS_MODE_DISABLED
	var quality := get_node_or_null(quality_path) as Quality
	if quality:
		# Passes are comparable only at one level, whatever the player has chosen.
		undo["quality"] = quality.level
		quality.apply(["quality_low", "quality_medium", "", "quality_ultra"].find(pass_name) if pass_name.begins_with("quality_") else 2)
		if pass_name == "no_volumetric":
			lighting.volumetric = false
			lighting.apply_time()
	if vegetation:
		match pass_name:
			"no_vegetation":
				undo["veg_visible"] = vegetation.visible
				vegetation.visible = false
			"veg_no_shadows":
				var casts := {}
				for c in vegetation.get_children():
					if c is GeometryInstance3D:
						casts[c] = c.cast_shadow
						c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				undo["veg_shadows"] = casts
	return undo


func _restore(undo: Dictionary) -> void:
	var lighting := get_node_or_null(lighting_path)
	var vegetation := get_node_or_null(vegetation_path)
	var outskirts := get_node_or_null(outskirts_path)
	if outskirts:
		if undo.has("outskirts_visible"):
			outskirts.visible = undo["outskirts_visible"]
		if undo.has("outskirts_plants"):
			(outskirts.get_node("Plants") as Node3D).visible = undo["outskirts_plants"]
		for c: GeometryInstance3D in undo.get("outskirts_shadows", {}):
			c.cast_shadow = undo["outskirts_shadows"][c]
	if lighting and undo.has("preview"):
		if undo.has("lighting_process"):
			lighting.process_mode = undo["lighting_process"]
		lighting.preview = undo["preview"]
		lighting.economy = undo["economy"]
		lighting.mist = undo["mist"]
		lighting.apply_time()
	if undo.has("quality"):
		(get_node(quality_path) as Quality).apply(undo["quality"])
	if vegetation:
		if undo.has("veg_visible"):
			vegetation.visible = undo["veg_visible"]
		for c: GeometryInstance3D in undo.get("veg_shadows", {}):
			c.cast_shadow = undo["veg_shadows"][c]


# --- The walk -------------------------------------------------------------

func _walk(level: Level, pass_name: String, run_index: int) -> Dictionary:
	var player := level.player
	var cam := level.camera_rig
	var north := _route == "north_road"
	var regional := _route in REGION_ROUTES
	var points := north_waypoints if north else waypoints
	var names := north_segments if north else segments
	var pitch_deg := north_start_pitch_deg if north else start_pitch_deg
	var from := north_start_position if north else start_position
	var yaw_deg := north_start_yaw_deg if north else start_yaw_deg
	var limit := MAX_ROUTE_S
	var reach := 0.45 if regional else 1.2  # doorways need the closer turn
	if regional:
		points = _region_points
		names = PackedStringArray()
		from = points[0] + Vector3.UP * 0.1
		var ahead := points[mini(8, points.size() - 1)] - from
		yaw_deg = rad_to_deg(atan2(-ahead.x, -ahead.z))
		var far := 0.0
		for i in range(1, points.size()):
			names.append("%s, %s" % [_route, ["first third", "middle third", "last third"][mini(2, i * 3 / points.size())]])
			far += points[i].distance_to(points[i - 1])
		names.append(names[-1])
		limit = maxf(limit, far / player.walk_speed * 1.6)
		(get_node(region_path) as GreaterBellhaven).settle(from, from + Vector3.UP * 2.0)
	Game.reset_scene_state()
	player.scripted_move = Vector3.ZERO
	player.global_position = level.to_global(from)
	player.velocity = Vector3.ZERO
	cam.yaw = deg_to_rad(yaw_deg)
	cam.pitch = deg_to_rad(pitch_deg)
	var settle := 0.0
	while settle < SETTLE_S:
		settle += await _frame()
	# Read after settling, so freed cells from the last pass are really gone.
	var display := Perf.display_state()
	var start_counters := Perf.state_counters()
	var start_min := (Time.get_ticks_usec() - _run_start_us) / 60_000_000.0
	var samples := {"frame": PackedFloat32Array(), "gpu": PackedFloat32Array(), "cpu": PackedFloat32Array(),
		"draws": PackedFloat32Array(), "prims": PackedFloat32Array(),
		"segment": PackedStringArray()}
	var vram_peak := 0
	var t := 0.0
	var index := 0
	var stuck_t := 0.0
	var last_dist := INF
	var skipped := PackedStringArray()
	while t < HOLD_S + limit and index < points.size():
		var segment := "North Road gate view" if north else (_route + ", standing" if regional else "ENV-003 view")
		if t >= HOLD_S:
			segment = names[index] if index < names.size() else "Route"
			var goal := level.to_global(points[index])
			var to := goal - player.global_position
			to.y = 0.0
			if to.length() < reach:
				index += 1
				stuck_t = 0.0
				last_dist = INF
				continue
			if to.length() < last_dist - 0.05:
				last_dist = to.length()
				stuck_t = 0.0
			else:
				stuck_t += samples["frame"][-1] / 1000.0 if not samples["frame"].is_empty() else 0.0
				if stuck_t > STUCK_S:  # a trunk or wall in the way: skip, and say so
					skipped.append("%s waypoint %d" % [segment, index])
					index += 1
					stuck_t = 0.0
					last_dist = INF
					continue
			player.scripted_move = to.normalized()
			cam.yaw = lerp_angle(cam.yaw, atan2(-to.x, -to.z), 0.06)
			cam.pitch = lerpf(cam.pitch, deg_to_rad(pitch_deg), 0.06)
		var dt := await _frame()
		t += dt
		var gpu := Perf.gpu_ms()
		var cpu := Perf.render_cpu_ms()
		var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		samples["frame"].append(dt * 1000.0)
		samples["gpu"].append(gpu)
		samples["cpu"].append(cpu)
		samples["draws"].append(draws)
		samples["prims"].append(prims)
		samples["segment"].append(segment)
		vram_peak = maxi(vram_peak, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
		if _csv:
			_csv.store_line("%d,%s,%.3f,%s,%.3f,%.3f,%.3f,%d,%d" % [run_index + 1, pass_name,
				(Time.get_ticks_usec() - _run_start_us) / 1_000_000.0, segment, dt * 1000.0, gpu, cpu,
				draws, prims])
	player.scripted_move = Vector3.ZERO
	var row := summarize(samples)
	row["pass"] = pass_name
	row["index"] = run_index + 1
	row["start_min"] = start_min
	row["route_s"] = t
	row["completed"] = index >= points.size()
	row["skipped"] = skipped
	row["vram_mb"] = vram_peak / Perf.MB
	row["display"] = display
	row["start"] = start_counters
	row["end"] = Perf.state_counters()
	return row


func _frame() -> float:
	var before := Time.get_ticks_usec()
	await get_tree().process_frame
	return (Time.get_ticks_usec() - before) / 1_000_000.0


# --- Numbers --------------------------------------------------------------

## Frame pacing as well as averages: percentiles, frames over the 60 FPS
## budget, and stutters (frames over twice the median and 2 ms above it).
static func summarize(s: Dictionary) -> Dictionary:
	var frame: PackedFloat32Array = s["frame"]
	var row := {"frames": frame.size()}
	if frame.is_empty():
		return row
	var sorted := frame.duplicate()
	sorted.sort()
	var median := _pct(sorted, 0.5)
	row["avg"] = _mean(frame)
	row["p50"] = median
	row["p95"] = _pct(sorted, 0.95)
	row["p99"] = _pct(sorted, 0.99)
	row["p999"] = _pct(sorted, 0.999)
	row["max"] = sorted[-1]
	var gpu: PackedFloat32Array = s["gpu"].duplicate()
	row["gpu_avg"] = _mean(gpu)
	gpu.sort()
	row["gpu_p99"] = _pct(gpu, 0.99)
	row["cpu_avg"] = _mean(s["cpu"])
	row["draws"] = _mean(s["draws"])
	row["prims"] = _mean(s["prims"])
	var over := 0
	var at := 0.0
	var last_spike := -1.0
	var gaps := PackedFloat32Array()
	var spikes := 0
	for ms in frame:
		if ms > TARGET_MS:
			over += 1
		if ms > 2.0 * median and ms > median + 2.0:
			spikes += 1
			if last_spike >= 0.0:
				gaps.append(at - last_spike)
			last_spike = at
		at += ms
	row["over_target"] = over
	row["stutters"] = spikes
	row["stutters_per_min"] = spikes / maxf(at / 60000.0, 0.001)
	gaps.sort()
	row["stutter_gap_ms"] = _pct(gaps, 0.5) if not gaps.is_empty() else 0.0
	var by_segment := {}
	for i in frame.size():
		var seg: String = s["segment"][i]
		if not by_segment.has(seg):
			by_segment[seg] = {"frame": PackedFloat32Array(), "gpu": PackedFloat32Array(), "prims": PackedFloat32Array()}
		by_segment[seg]["frame"].append(frame[i])
		by_segment[seg]["gpu"].append(s["gpu"][i])
		by_segment[seg]["prims"].append(s["prims"][i])
	var segs := {}
	for seg: String in by_segment:
		var f: PackedFloat32Array = by_segment[seg]["frame"].duplicate()
		f.sort()
		segs[seg] = {"avg": _mean(f), "p99": _pct(f, 0.99), "gpu": _mean(by_segment[seg]["gpu"]),
			"prims": _mean(by_segment[seg]["prims"]), "frames": f.size()}
	row["segments"] = segs
	return row


static func report(rows: Array[Dictionary], info: Dictionary) -> String:
	var d0: Dictionary = info["display"]
	var lines := PackedStringArray([
		("Centre Point Annihila route benchmark: North Road route (plaza hold looking north, stone crossing, road, climb to the lookout, back down, shore road to the beach)."
			if info.get("route", "env003") == "north_road" else
			"Centre Point Annihila route benchmark: ENV-003 route (supper table hold, lane, fish stall, boardwalk, cottage, lane home)."),
		"Run: seed %d, %s order, %d round(s), %d passes in %.1f minutes. Baseline runs first and again after every other pass." % [
			info["seed"], "fixed" if info["fixed_order"] else "random", info["rounds"], rows.size(), info.get("minutes", 0.0)],
		"Order: " + ", ".join(PackedStringArray(info["sequence"])),
		"Requested: fullscreen, V-Sync off, content scale viewport (3D drawn at the 1920x1080 canvas, not the window). Game clock paused. Lighting pinned with hours.gd presets. Each pass restored before the next.",
		"Actual during the run: " + Perf.display_text(d0),
		"Performance overlay (F1) %s during the run." % ("on" if info.get("overlay", false) else "off"),
		Perf.system_summary(false),
	])
	for w in display_warnings(rows, d0):
		lines.append("Check: " + w)
	lines.append("")
	lines.append("Frame times, in run order (ms unless noted):")
	lines.append("# | Pass | start min | avg FPS | avg | median | 95% | 1% worst | 0.1% worst | max | frames over 16.67 | stutters/min | stutter gap | GPU avg | GPU 1% worst | render CPU | draw calls | primitives")
	lines.append("--- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | ---")
	for r in rows:
		if not r.has("avg"):
			lines.append("%d | %s | no frames" % [r.get("index", 0), r.get("pass", "?")])
			continue
		lines.append("%d | %s | %.1f | %.0f | %.2f | %.2f | %.2f | %.2f | %.2f | %.2f | %d | %.1f | %.0f | %.2f | %.2f | %.2f | %.0f | %.0f" % [
			r["index"], r["pass"], r["start_min"], 1000.0 / maxf(r["avg"], 0.001), r["avg"], r["p50"], r["p95"], r["p99"],
			r["p999"], r["max"], r["over_target"], r["stutters_per_min"], r["stutter_gap_ms"], r["gpu_avg"], r["gpu_p99"],
			r["cpu_avg"], r["draws"], r["prims"]])
	lines.append("")
	lines.append("State at the start and end of each pass (anything that keeps rising across baselines is building up):")
	lines.append("# | Pass | engine RAM MB | VRAM MB | texture MB | buffer MB | objects | resources | nodes | orphan nodes | tweens")
	lines.append("--- | --- | --- | --- | --- | --- | --- | --- | --- | --- | ---")
	for r in rows:
		if not r.has("start"):
			continue
		var a: Dictionary = r["start"]
		var b: Dictionary = r["end"]
		lines.append("%d | %s | %.1f → %.1f | %.0f → %.0f | %.0f → %.0f | %.0f → %.0f | %d → %d | %d → %d | %d → %d | %d → %d | %d → %d" % [
			r["index"], r["pass"], a.ram_mb, b.ram_mb, a.vram_mb, b.vram_mb, a.texture_mb, b.texture_mb,
			a.buffer_mb, b.buffer_mb, a.objects, b.objects, a.resources, b.resources, a.nodes, b.nodes,
			a.orphans, b.orphans, a.tweens, b.tweens])
	lines.append("")
	var bases := rows.filter(func(r: Dictionary) -> bool: return r.get("pass") == "baseline" and r.has("avg"))
	if not bases.is_empty():
		lines.append("Baseline repeats (the same pass each time; differences between them are drift, not a setting):")
		for b in bases:
			lines.append("  #%d at %.1f min: avg %.2f ms, 1%% worst %.2f, GPU %.2f, render CPU %.2f, draw calls %.0f, engine RAM %.1f MB, VRAM %.0f MB" % [
				b["index"], b["start_min"], b["avg"], b["p99"], b["gpu_avg"], b["cpu_avg"], b["draws"],
				b["start"].ram_mb, b["start"].vram_mb])
		if bases.size() >= 2:
			var f: Dictionary = bases[0]
			var l: Dictionary = bases[-1]
			lines.append("  First to last baseline, %.1f min apart: frame %+.2f ms, 1%% worst %+.2f ms, GPU %+.2f ms, render CPU %+.2f ms, draw calls %+.0f, engine RAM %+.1f MB, VRAM %+.0f MB, objects %+d, resources %+d, nodes %+d" % [
				l["start_min"] - f["start_min"], l["avg"] - f["avg"], l["p99"] - f["p99"], l["gpu_avg"] - f["gpu_avg"],
				l["cpu_avg"] - f["cpu_avg"], l["draws"] - f["draws"], l["start"].ram_mb - f["start"].ram_mb,
				l["start"].vram_mb - f["start"].vram_mb, l["start"].objects - f["start"].objects,
				l["start"].resources - f["start"].resources, l["start"].nodes - f["start"].nodes])
		lines.append("")
		lines.append("Each pass against the baselines either side of it (negative means cheaper):")
		for i in rows.size():
			var r: Dictionary = rows[i]
			if r.get("pass") == "baseline" or not r.has("avg"):
				continue
			var near := []
			for j in [i - 1, i + 1]:
				if j >= 0 and j < rows.size() and rows[j].get("pass") == "baseline" and rows[j].has("avg"):
					near.append(rows[j])
			if near.is_empty():
				continue
			var ref := _average_rows(near)
			var spread: float = absf(near[0]["avg"] - near[-1]["avg"])
			lines.append("  #%d %s: GPU %+.2f ms, frame %+.2f ms, 1%% worst %+.2f ms, render CPU %+.2f ms, primitives %+.0f%%  (baselines either side differ by %.2f ms)" % [
				r["index"], r["pass"], r["gpu_avg"] - ref["gpu_avg"], r["avg"] - ref["avg"], r["p99"] - ref["p99"],
				r["cpu_avg"] - ref["cpu_avg"], 100.0 * (r["prims"] - ref["prims"]) / maxf(ref["prims"], 1.0), spread])
		lines.append("")
		var first: Dictionary = bases[0]
		var last: Dictionary = bases[-1]
		lines.append("Baseline by segment, first repeat / last repeat:")
		for seg: String in first["segments"]:
			var s: Dictionary = first["segments"][seg]
			var e: Dictionary = last["segments"].get(seg, s)
			lines.append("  %s: avg %.2f / %.2f ms, 1%% worst %.2f / %.2f ms, GPU %.2f / %.2f ms, %.0f primitives" % [
				seg, s["avg"], e["avg"], s["p99"], e["p99"], s["gpu"], e["gpu"], s["prims"]])
	for r in rows:
		if not r.get("completed", true) or not r.get("skipped", []).is_empty():
			lines.append("Note: pass #%d %s %s%s" % [r["index"], r["pass"], "ran out of time before the last waypoint. " if not r["completed"] else "",
				("skipped blocked waypoints: " + ", ".join(r["skipped"])) if not r["skipped"].is_empty() else ""])
	lines.append("Stutter gap is the median time between stutters. It is a measurement, not a cause.")
	lines.append("Godot can't read CPU or GPU clocks or temperatures. If repeated baselines slow down steadily whatever order the passes ran in, heat or background load fits that better than any one pass.")
	lines.append("Primitives undercount vegetation: Godot counts one instance per draw for MultiMesh meshes with LODs, so judge vegetation passes by GPU ms.")
	lines.append("Target 1080p/60 = 16.67 ms for the 1% worst frame. Every frame, with time into the run: route_frames_*.csv beside this file.")
	return "\n".join(lines)


## Things about the screen that would make the numbers mean something else.
static func display_warnings(rows: Array[Dictionary], d0: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if d0["vsync"] != "off":
		out.append("V-Sync reads %s, not off." % d0["vsync"])
	if d0["max_fps"] != 0:
		out.append("Engine max FPS is %d, which caps the frame rate." % d0["max_fps"])
	var hz: float = d0["refresh_hz"]
	for r in rows:
		var d: Dictionary = r.get("display", d0)
		var changed := PackedStringArray()
		for k in ["window", "window_mode", "render_3d", "vsync", "refresh_hz"]:
			if d.get(k) != d0.get(k):
				changed.append("%s %s" % [k, d.get(k)])
		if not changed.is_empty():
			out.append("pass #%d %s ran with %s." % [r["index"], r["pass"], ", ".join(changed)])
		if hz > 0.0 and r.has("p50") and absf(r["p50"] - 1000.0 / hz) < 0.03 * 1000.0 / hz:
			out.append("pass #%d %s has its median frame at the screen's %.0f Hz. Something outside the game may be syncing frames (for example the AMD driver's Wait for Vertical Refresh or FreeSync settings)." % [r["index"], r["pass"], hz])
	return out


static func _average_rows(rs: Array) -> Dictionary:
	var out := {}
	for k in ["avg", "p99", "gpu_avg", "cpu_avg", "prims"]:
		var total := 0.0
		for r in rs:
			total += r[k]
		out[k] = total / rs.size()
	return out


static func _mean(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	var total := 0.0
	for v in a:
		total += v
	return total / a.size()


static func _pct(sorted: PackedFloat32Array, q: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[clampi(int(ceil(q * sorted.size())) - 1, 0, sorted.size() - 1)]


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(text + "\n")
