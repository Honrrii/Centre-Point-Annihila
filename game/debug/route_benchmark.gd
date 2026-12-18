## ENV-003 route benchmark (F7, or launch with `-- --route-benchmark`).
##
## Walks the same route every time: a hold at Henry's ENV-003 framing by the
## supper table, then the lane, the fish stall and bell, the boardwalk to the
## harbor, back past the fisherman's cottage and home up the lane. It repeats
## the walk once per pass, changing one thing each time, so the difference
## between a pass and the baseline is the cost of that one thing:
##
##   baseline        midday, everything as Petra built it
##   moonlight       night lighting: lanterns, lit windows, moon (lighting cost)
##   economy         midday with Petra's economy mode (F4)
##   no_vegetation   countryside hidden (what all the plants cost)
##   veg_no_shadows  plants stop casting shadows (their shadow-pass share)
##   veg_cells       plants split into 16 m cells at full detail (same look)
##   veg_cells_lod   cells with Godot's automatic LOD on (changes the look slightly)
##   sky_held        midday with the 0.25 s lighting update paused (frame pacing probe)
##
## Lighting is pinned with Petra's own preview presets in hours.gd, so no second
## lighting system is involved. Every pass is restored before the next one.
## Choose passes with `-- --route-benchmark --passes=baseline,no_vegetation`.
## Reports: user://perf/route_benchmark_<time>.txt and route_frames_<time>.csv.
extends Node

const ALL_PASSES := ["baseline", "moonlight", "economy", "no_vegetation", "veg_no_shadows",
	"veg_cells", "veg_cells_lod", "sky_held"]
const PRESET_MIDDAY := 1  # index into hours.gd TIMES / NAMES
const PRESET_MOONLIGHT := 4
const SETTLE_S := 2.0
const HOLD_S := 4.0
const MAX_ROUTE_S := 90.0
const STUCK_S := 2.5
const CELL_SIZE := 16.0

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
@export var level_path := NodePath("..")
@export var lighting_path := NodePath("../GoldenHours")
@export var vegetation_path := NodePath("../Countryside")

var running := false
var _quit_when_done := false
var _rows: Array[Dictionary] = []  # one per pass
var _frames := PackedStringArray()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--route-benchmark" in args:
		_quit_when_done = true
		var passes := ALL_PASSES.duplicate()
		for a in args:
			if a.begins_with("--passes="):
				passes = Array(a.trim_prefix("--passes=").split(",", false))
		get_tree().create_timer(3.0).timeout.connect(run.bind(passes))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F7 and not running:
		run(ALL_PASSES)


func run(passes: Array) -> void:
	if running:
		return
	running = true
	var level: Level = get_node(level_path)
	var bad := passes.filter(func(p: String) -> bool: return p not in ALL_PASSES)
	if not bad.is_empty():
		push_error("Unknown route benchmark passes: %s" % [bad])
	passes = passes.filter(func(p: String) -> bool: return p in ALL_PASSES)
	_rows.clear()
	_frames = PackedStringArray(["pass,segment,frame_ms,gpu_ms,render_cpu_ms,draw_calls,primitives"])
	var stamp := Perf._stamp()
	var window_before := DisplayServer.window_get_mode()
	var vsync_before := DisplayServer.window_get_vsync_mode()
	var scale_before := get_tree().root.content_scale_mode
	if DisplayServer.get_name() != "headless":
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	level.player.input_enabled = false
	Game.say("Route benchmark: %d passes along the ENV-003 route. Hands off." % passes.size(), 5.0)
	for p: String in passes:
		var undo := _apply(p)
		_rows.append(await _walk(level, p))
		_restore(undo)
	level.player.scripted_move = Vector3.ZERO
	level.player.input_enabled = true
	DisplayServer.window_set_vsync_mode(vsync_before)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(window_before)
		get_tree().root.content_scale_mode = scale_before
	var path := "%s/route_benchmark_%s.txt" % [Perf.LOG_DIR, stamp]
	var csv := "%s/route_frames_%s.csv" % [Perf.LOG_DIR, stamp]
	var text := report(_rows)
	_write(path, text)
	_write(csv, "\n".join(_frames))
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
			"veg_cells":
				ScatterCells.split_all(vegetation, CELL_SIZE, ScatterCells.FULL_DETAIL)
				undo["veg_cells"] = true
			"veg_cells_lod":
				ScatterCells.split_all(vegetation, CELL_SIZE, 1.0)
				undo["veg_cells"] = true
	return undo


func _restore(undo: Dictionary) -> void:
	var lighting := get_node_or_null(lighting_path)
	var vegetation := get_node_or_null(vegetation_path)
	if lighting and undo.has("preview"):
		if undo.has("lighting_process"):
			lighting.process_mode = undo["lighting_process"]
		lighting.preview = undo["preview"]
		lighting.economy = undo["economy"]
		lighting.mist = undo["mist"]
		lighting.apply_time()
	if vegetation:
		if undo.has("veg_visible"):
			vegetation.visible = undo["veg_visible"]
		for c: GeometryInstance3D in undo.get("veg_shadows", {}):
			c.cast_shadow = undo["veg_shadows"][c]
		if undo.has("veg_cells"):
			ScatterCells.restore(vegetation)


# --- The walk -------------------------------------------------------------

func _walk(level: Level, pass_name: String) -> Dictionary:
	var player := level.player
	var cam := level.camera_rig
	Game.reset_scene_state()
	player.scripted_move = Vector3.ZERO
	player.global_position = level.to_global(start_position)
	player.velocity = Vector3.ZERO
	cam.yaw = deg_to_rad(start_yaw_deg)
	cam.pitch = deg_to_rad(start_pitch_deg)
	var settle := 0.0
	while settle < SETTLE_S:
		settle += await _frame()
	var samples := {"frame": PackedFloat32Array(), "gpu": PackedFloat32Array(), "cpu": PackedFloat32Array(),
		"draws": PackedFloat32Array(), "prims": PackedFloat32Array(), "segment": PackedStringArray()}
	var vram_peak := 0
	var t := 0.0
	var index := 0
	var stuck_t := 0.0
	var last_dist := INF
	var skipped := PackedStringArray()
	while t < HOLD_S + MAX_ROUTE_S and index < waypoints.size():
		var segment := "ENV-003 view"
		if t >= HOLD_S:
			segment = segments[index] if index < segments.size() else "Route"
			var goal := level.to_global(waypoints[index])
			var to := goal - player.global_position
			to.y = 0.0
			if to.length() < 1.2:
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
			cam.pitch = lerpf(cam.pitch, deg_to_rad(start_pitch_deg), 0.06)
		var dt := await _frame()
		t += dt
		samples["frame"].append(dt * 1000.0)
		samples["gpu"].append(Perf.gpu_ms())
		samples["cpu"].append(Perf.render_cpu_ms())
		samples["draws"].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		samples["prims"].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		samples["segment"].append(segment)
		vram_peak = maxi(vram_peak, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
		_frames.append("%s,%s,%.3f,%.3f,%.3f,%d,%d" % [pass_name, segment, dt * 1000.0, samples["gpu"][-1],
			samples["cpu"][-1], samples["draws"][-1], samples["prims"][-1]])
	player.scripted_move = Vector3.ZERO
	var row := summarize(samples)
	row["pass"] = pass_name
	row["route_s"] = t
	row["completed"] = index >= waypoints.size()
	row["skipped"] = skipped
	row["vram_mb"] = vram_peak / Perf.MB
	return row


func _frame() -> float:
	var before := Time.get_ticks_usec()
	await get_tree().process_frame
	return (Time.get_ticks_usec() - before) / 1_000_000.0


# --- Numbers --------------------------------------------------------------

## Frame pacing as well as averages: percentiles, stutters (frames over twice
## the median) and how far apart stutters are, which shows a periodic cause.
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
	var at := 0.0
	var last_spike := -1.0
	var gaps := PackedFloat32Array()
	var spikes := 0
	for ms in frame:
		if ms > 2.0 * median and ms > median + 2.0:
			spikes += 1
			if last_spike >= 0.0:
				gaps.append(at - last_spike)
			last_spike = at
		at += ms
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


static func report(rows: Array[Dictionary]) -> String:
	var lines := PackedStringArray([
		"Centre Point Annihila route benchmark: ENV-003 route (supper table hold, lane, fish stall, boardwalk, cottage, lane home).",
		"V-Sync off, fullscreen, 3D at the window size below. Lighting pinned with hours.gd presets. Each pass restored before the next.",
		Perf.system_summary(),
		"",
		"Pass | avg FPS | avg ms | median | 95% | 1% worst | 0.1% worst | max | stutters/min | stutter gap ms | GPU avg | GPU 1% worst | draw calls | primitives | VRAM MB",
		"--- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | ---"])
	var base := {}
	for r in rows:
		if r.get("pass") == "baseline":
			base = r
		if not r.has("avg"):
			lines.append("%s | no frames" % r.get("pass", "?"))
			continue
		lines.append("%s | %.0f | %.2f | %.2f | %.2f | %.2f | %.2f | %.2f | %.1f | %.0f | %.2f | %.2f | %.0f | %.0f | %.0f" % [
			r["pass"], 1000.0 / maxf(r["avg"], 0.001), r["avg"], r["p50"], r["p95"], r["p99"], r["p999"], r["max"],
			r["stutters_per_min"], r["stutter_gap_ms"], r["gpu_avg"], r["gpu_p99"], r["draws"], r["prims"], r["vram_mb"]])
	lines.append("")
	if base.has("avg"):
		lines.append("Compared with baseline (GPU ms; negative means cheaper):")
		for r in rows:
			if r == base or not r.has("avg"):
				continue
			lines.append("  %s: GPU %+.2f ms, frame %+.2f ms, 1%% worst %+.2f ms, primitives %+.0f%%" % [r["pass"],
				r["gpu_avg"] - base["gpu_avg"], r["avg"] - base["avg"], r["p99"] - base["p99"],
				100.0 * (r["prims"] - base["prims"]) / maxf(base["prims"], 1.0)])
		var gap: float = base["stutter_gap_ms"]
		if base["stutters"] >= 4 and gap > 0.0 and absf(fmod(gap + 125.0, 250.0) - 125.0) < 25.0:
			lines.append("  Baseline stutters are about %.0f ms apart, a multiple of the 0.25 s lighting update in hours.gd. Compare with sky_held." % gap)
		lines.append("")
		lines.append("Baseline by segment:")
		for seg: String in base["segments"]:
			var s: Dictionary = base["segments"][seg]
			lines.append("  %s: avg %.2f ms, 1%% worst %.2f ms, GPU %.2f ms, %.0f primitives, %d frames" % [
				seg, s["avg"], s["p99"], s["gpu"], s["prims"], s["frames"]])
	for r in rows:
		if not r.get("completed", true) or not r.get("skipped", []).is_empty():
			lines.append("Note: pass %s %s%s" % [r["pass"], "ran out of time before the last waypoint. " if not r["completed"] else "",
				("skipped blocked waypoints: " + ", ".join(r["skipped"])) if not r["skipped"].is_empty() else ""])
	lines.append("Primitives undercount vegetation: Godot counts one instance per draw for MultiMesh meshes with LODs, so judge vegetation passes by GPU ms.")
	lines.append("Target 1080p/60 = 16.67 ms for the 1% worst frame. Frame log with every frame: route_frames_*.csv beside this file.")
	return "\n".join(lines)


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
