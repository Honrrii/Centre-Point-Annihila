## Perf: performance overlay (F1), a per-second CSV log, load-time records and
## a fixed 30-second benchmark (F9, or launch with `-- --benchmark`).
## Logs go to user://perf/ (F8 opens the folder). On Windows that is
## %APPDATA%\Godot\app_userdata\Centre Point Annihila - Prototype\perf
extends CanvasLayer

const LOG_DIR := "user://perf"
const BENCHMARK_SECONDS := 30.0
const MB := 1048576.0

var overlay := Label.new()
var frame_times: PackedFloat32Array = []  # ms, rolling window
var session_log: FileAccess
var session_path := ""
var loads: Array[String] = []
## Graphics level in use, for the overlay. The level's own settings node sets it.
var graphics := ""
var _second := 0.0
var _boot_ms := 0
var _first_frame_ms := -1
var _bench_active := false
var _bench_samples: PackedFloat32Array = []
var _bench_gpu: PackedFloat32Array = []
var _bench_cpu: PackedFloat32Array = []
var _bench_elapsed := 0.0
var _bench_quit := false
var _vsync_before := DisplayServer.VSYNC_ENABLED
var _window_mode_before := DisplayServer.WINDOW_MODE_WINDOWED
var _scale_mode_before := Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
var _peak_static := 0
var _peak_video := 0

signal benchmark_started
signal benchmark_finished(report_path: String)

func _ready() -> void:
	_boot_ms = Time.get_ticks_msec()
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	overlay.add_theme_font_size_override("font_size", 17)
	overlay.add_theme_color_override("font_color", Color("e8ffe8"))
	overlay.add_theme_color_override("font_outline_color", Color.BLACK)
	overlay.add_theme_constant_override("outline_size", 6)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	overlay.offset_left = -20
	overlay.offset_top = 20
	overlay.offset_right = -20
	overlay.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	bg.set_content_margin_all(10)
	bg.set_corner_radius_all(6)
	overlay.add_theme_stylebox_override("normal", bg)
	overlay.visible = false
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var headless := DisplayServer.get_name() == "headless"
	if not headless:
		_open_session_log()
	if "--benchmark" in OS.get_cmdline_user_args():
		_bench_quit = true
		# Let the first scene settle before measuring.
		get_tree().create_timer(3.0).timeout.connect(start_benchmark)
	if not headless:
		print(system_summary())

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("perf_overlay"):
		overlay.visible = not overlay.visible
	elif event.is_action_pressed("perf_open_logs"):
		OS.shell_open(ProjectSettings.globalize_path(LOG_DIR))
	elif event.is_action_pressed("perf_benchmark") and not _bench_active:
		start_benchmark()
	elif event.is_action_pressed("toggle_fullscreen"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

# --- What the machine is --------------------------------------------------

func adapter() -> String:
	return "%s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()]

## True when the adapter looks like a discrete GPU. On Henry's laptop the
## RX 6800M should be in use, not the integrated "AMD Radeon(TM) Graphics".
func on_discrete_gpu() -> bool:
	return RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU

func system_summary(with_display := true) -> String:
	var mem := OS.get_memory_info()
	var lines := PackedStringArray([
		"Godot %s" % Engine.get_version_info().string,
		"OS %s %s, CPU %s (%d threads)" % [OS.get_name(), OS.get_version(), OS.get_processor_name(), OS.get_processor_count()],
		"GPU %s, %s, discrete=%s" % [adapter(), RenderingServer.get_video_adapter_api_version(), on_discrete_gpu()],
		"Renderer %s on %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()],
		"System RAM %.1f GB total, %.1f GB available at start" % [mem.get("physical", 0) / 1073741824.0, mem.get("available", 0) / 1073741824.0],
	])
	if with_display:
		lines.append(display_text(display_state()))
	lines.append("Free disk where logs are written: %.1f GB" % (_disk_free() / 1073741824.0))
	return "\n".join(lines)

## What the window and renderer are doing right now. Benchmarks read this while
## they run: they put the window and V-Sync back before writing the report, so
## a reading taken afterwards describes the restored window, not the test.
##   window        the OS window in physical pixels
##   canvas        the 2D layout size after stretch (1920x1080 in this project)
##   render_target the root viewport's own size: what 3D is drawn at before
##                 3D scaling. With content scale VIEWPORT it is the canvas; with
##                 CANVAS_ITEMS it follows the window.
##   render_3d     render_target times the 3D resolution scale
func display_state() -> Dictionary:
	var root := get_tree().root
	var screen := DisplayServer.window_get_current_screen()
	var target := Vector2i.ZERO
	var tex := root.get_texture()
	if tex:
		target = Vector2i(tex.get_size())
	var hz := DisplayServer.screen_get_refresh_rate(screen)
	if is_nan(hz):
		hz = -1.0  # unknown (a virtual display); -1 is what Godot returns for "can't tell"
	return {
		"window": DisplayServer.window_get_size(),
		"window_mode": _window_mode_name(DisplayServer.window_get_mode()),
		"content_scale": ["disabled", "canvas_items", "viewport"][root.content_scale_mode],
		"canvas": Vector2i(root.get_visible_rect().size),
		"render_target": target,
		"render_3d": Vector2i((Vector2(target) * root.scaling_3d_scale).round()),
		"scaling_3d": root.scaling_3d_scale,
		"msaa_3d": root.msaa_3d,
		"vsync": _vsync_name(DisplayServer.window_get_vsync_mode()),
		"max_fps": Engine.max_fps,
		"screen": DisplayServer.screen_get_size(screen),
		"refresh_hz": hz,
		"screen_scale": DisplayServer.screen_get_scale(screen),
		"dpi": DisplayServer.screen_get_dpi(screen),
	}

static func display_text(d: Dictionary) -> String:
	return "Window %dx%d %s, content scale %s, canvas %dx%d, 3D drawn at %dx%d (render target %dx%d x %.2f), MSAA 3D %d, V-Sync %s, max FPS %s, screen %dx%d at %.0f Hz, scale %.2f, %d dpi" % [
		d.window.x, d.window.y, d.window_mode, d.content_scale, d.canvas.x, d.canvas.y,
		d.render_3d.x, d.render_3d.y, d.render_target.x, d.render_target.y, d.scaling_3d, d.msaa_3d,
		d.vsync, "unlimited" if d.max_fps == 0 else str(d.max_fps), d.screen.x, d.screen.y, d.refresh_hz, d.screen_scale, d.dpi]

## Counters that would show something building up between benchmark passes.
func state_counters() -> Dictionary:
	return {
		"ram_mb": OS.get_static_memory_usage() / MB,
		"vram_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB,
		"texture_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / MB,
		"buffer_mb": Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / MB,
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"tweens": get_tree().get_processed_tweens().size(),
	}

static func _window_mode_name(mode: int) -> String:
	return {DisplayServer.WINDOW_MODE_WINDOWED: "windowed", DisplayServer.WINDOW_MODE_MINIMIZED: "minimized",
		DisplayServer.WINDOW_MODE_MAXIMIZED: "maximized", DisplayServer.WINDOW_MODE_FULLSCREEN: "fullscreen (borderless)",
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN: "exclusive fullscreen"}.get(mode, "mode %d" % mode)

static func _vsync_name(mode: int) -> String:
	return {DisplayServer.VSYNC_DISABLED: "off", DisplayServer.VSYNC_ENABLED: "on",
		DisplayServer.VSYNC_ADAPTIVE: "adaptive", DisplayServer.VSYNC_MAILBOX: "mailbox"}.get(mode, "mode %d" % mode)

func _disk_free() -> int:
	var dir := DirAccess.open(LOG_DIR)
	return dir.get_space_left() if dir else -1

# --- Per-frame sampling ---------------------------------------------------

func gpu_ms() -> float:
	return RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())

func render_cpu_ms() -> float:
	return RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid())

func _process(delta: float) -> void:
	if _first_frame_ms < 0:
		_first_frame_ms = Time.get_ticks_msec()
		record_load("Engine start to first frame", _first_frame_ms)
	var ms := delta * 1000.0
	frame_times.append(ms)
	if frame_times.size() > 240:
		frame_times.remove_at(0)
	_peak_static = maxi(_peak_static, OS.get_static_memory_usage())
	_peak_video = maxi(_peak_video, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
	# The first second of a benchmark is skipped: the switch to fullscreen
	# and V-Sync off shows up as a few slow frames that aren't the scene.
	if _bench_active:
		if _bench_elapsed >= 1.0:
			_bench_samples.append(ms)
			_bench_gpu.append(gpu_ms())
			_bench_cpu.append(render_cpu_ms())
		_bench_elapsed += delta
		if _bench_elapsed >= BENCHMARK_SECONDS + 1.0:
			finish_benchmark()
	_second += delta
	if _second >= 1.0:
		_second = 0.0
		_log_row()
	if overlay.visible:
		overlay.text = overlay_text()

static func stats(samples: PackedFloat32Array) -> Dictionary:
	if samples.is_empty():
		return {"avg": 0.0, "p99": 0.0, "max": 0.0, "low1_fps": 0.0}
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	for s in sorted:
		total += s
	var p99: float = sorted[mini(sorted.size() - 1, int(sorted.size() * 0.99))]
	return {"avg": total / sorted.size(), "p99": p99, "max": sorted[-1], "low1_fps": 1000.0 / maxf(p99, 0.001)}

func overlay_text() -> String:
	var s := stats(frame_times)
	var mem := OS.get_memory_info()
	var gpu_note := "" if on_discrete_gpu() else "   ⚠ NOT the discrete GPU"
	return "\n".join([
		"%d FPS   frame %.2f ms avg   %.2f ms 1%% worst   %.2f ms max" % [Engine.get_frames_per_second(), s.avg, s.p99, s.max],
		"GPU %.2f ms   render CPU %.2f ms   process %.2f ms   physics %.2f ms" % [gpu_ms(), render_cpu_ms(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0],
		"VRAM %.0f MB (textures %.0f, buffers %.0f)" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / MB, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / MB],
		"RAM engine %.0f MB (peak %.0f)   system free %.1f GB" % [OS.get_static_memory_usage() / MB, _peak_static / MB, mem.get("available", 0) / 1073741824.0],
		"Draw calls %d   objects %d   primitives %dk" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000)],
		"%s%s" % [adapter(), gpu_note],
		"%s · %s · %dx%d%s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(), get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y, " · " + graphics if graphics else ""],
		"Last load: %s" % (loads[-1] if not loads.is_empty() else "none"),
		"F9 30 s benchmark   F8 open logs" + ("   · BENCHMARK RUNNING %.0f s" % (BENCHMARK_SECONDS + 1.0 - _bench_elapsed) if _bench_active else ""),
	])

# --- Logs -----------------------------------------------------------------

func _stamp() -> String:
	return Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")

func _open_session_log() -> void:
	session_path = "%s/session_%s.csv" % [LOG_DIR, _stamp()]
	session_log = FileAccess.open(session_path, FileAccess.WRITE)
	if session_log == null:
		push_warning("Perf: cannot write %s" % session_path)
		return
	session_log.store_line("# " + system_summary().replace("\n", " | "))
	session_log.store_line("seconds,fps,frame_avg_ms,frame_1pct_worst_ms,frame_max_ms,gpu_ms,render_cpu_ms,engine_ram_mb,system_free_mb,vram_mb,texture_mb,buffer_mb,draw_calls,primitives,scene")

func _log_row() -> void:
	if session_log == null:
		return
	var s := stats(frame_times)
	var mem := OS.get_memory_info()
	var scene: String = String(get_tree().current_scene.name) if get_tree().current_scene else ""
	session_log.store_line("%.0f,%d,%.2f,%.2f,%.2f,%.2f,%.2f,%.0f,%.0f,%.0f,%.0f,%.0f,%d,%d,%s" % [
		Time.get_ticks_msec() / 1000.0, Engine.get_frames_per_second(), s.avg, s.p99, s.max, gpu_ms(), render_cpu_ms(),
		OS.get_static_memory_usage() / MB, mem.get("available", 0) / MB,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / MB,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / MB,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), scene])
	session_log.flush()

## Region and scene loaders report their timings here.
func record_load(what: String, ms: float) -> void:
	var entry := "%s %.0f ms" % [what, ms]
	loads.append(entry)
	print("LOAD ", entry)
	if session_log:
		session_log.store_line("# load: " + entry)

# --- Benchmark ------------------------------------------------------------

## Runs the same 30-second walk through the market with V-Sync off, so
## numbers before and after a change are comparable. It goes fullscreen and
## renders the 3D view at exactly 1920x1080 (the 1080p target) whatever the
## laptop panel's own resolution, then puts the window back.
func start_benchmark() -> void:
	if _bench_active:
		return
	var root := get_tree().root
	_scale_mode_before = root.content_scale_mode
	_window_mode_before = DisplayServer.window_get_mode()
	if DisplayServer.get_name() != "headless":
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_bench_samples.clear()
	_bench_gpu.clear()
	_bench_cpu.clear()
	_bench_elapsed = 0.0
	_vsync_before = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_bench_active = true
	benchmark_started.emit()

func finish_benchmark() -> void:
	_bench_active = false
	var frame := stats(_bench_samples)
	var gpu := stats(_bench_gpu)
	var cpu := stats(_bench_cpu)
	var path := "%s/benchmark_%s.txt" % [LOG_DIR, _stamp()]
	var report := "\n".join([
		"Centre Point Annihila prototype benchmark: market walk, %d s measured after 1 s settling, V-Sync off, fullscreen, 3D at 1920x1080" % BENCHMARK_SECONDS,
		system_summary(),
		"Frames: %d" % _bench_samples.size(),
		"Frame time ms: avg %.2f, 1%% worst %.2f, max %.2f  (avg %.0f FPS, 1%% low %.0f FPS)" % [frame.avg, frame.p99, frame.max, 1000.0 / maxf(frame.avg, 0.001), frame.low1_fps],
		"GPU time ms: avg %.2f, 1%% worst %.2f, max %.2f" % [gpu.avg, gpu.p99, gpu.max],
		"Render CPU ms: avg %.2f, 1%% worst %.2f" % [cpu.avg, cpu.p99],
		"Target 1080p/60 = 16.67 ms. %s" % ("PASS" if frame.p99 <= 16.67 else "MISS (1% worst above 16.67 ms)"),
		"Engine RAM peak %.0f MB, VRAM peak %.0f MB" % [_peak_static / MB, _peak_video / MB],
		"Loads: " + ", ".join(loads),
	])
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(report + "\n")
		file.close()
	print(report)
	print("Benchmark report: ", ProjectSettings.globalize_path(path))
	DisplayServer.window_set_vsync_mode(_vsync_before)
	if DisplayServer.get_name() != "headless":
		get_tree().root.content_scale_mode = _scale_mode_before
		DisplayServer.window_set_mode(_window_mode_before)
	benchmark_finished.emit(path)
	if _bench_quit:
		get_tree().quit()

func benchmark_running() -> bool:
	return _bench_active

func benchmark_progress() -> float:
	return clampf(_bench_elapsed / (BENCHMARK_SECONDS + 1.0), 0.0, 1.0)
