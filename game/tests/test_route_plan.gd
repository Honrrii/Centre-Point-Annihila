# godot --headless --script tests/run.gd -- route_plan
# Checks the route benchmark's pass order and report without walking the route.
extends Node

const Bench := preload("res://debug/route_benchmark.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", what)


func _ready() -> void:
	var all: Array = Bench.ALL_PASSES
	var a := Bench.plan(all, 42)
	check(a == Bench.plan(all, 42), "same seed gives the same order")
	check(a != Bench.plan(all, 43) or a != Bench.plan(all, 44), "other seeds change the order")
	check(a.size() == 1 + 2 * (all.size() - 1), "baseline + each pass followed by baseline (%d)" % a.size())
	for i in a.size():
		check((a[i] == "baseline") == (i % 2 == 0), "baseline at every even slot (%d %s)" % [i, a[i]])
	for p in all:
		check(p in a, "%s is in the run" % p)
	check(Bench.plan(["economy", "sky_held"], 1, 1, true) == ["baseline", "economy", "baseline", "sky_held", "baseline"], "fixed order keeps the given order")
	check(Bench.plan(["baseline"], 1, 3) == ["baseline", "baseline", "baseline", "baseline"], "baseline-only rounds repeat baseline")
	check(Bench.plan(["economy"], 5, 2).size() == 5, "two rounds of one pass")

	# Report from made-up rows: baseline drifts by 1 ms, economy sits between.
	var display := Perf.display_state()
	for k in ["window", "window_mode", "render_target", "render_3d", "vsync", "refresh_hz", "screen_scale"]:
		check(display.has(k), "display_state has %s" % k)
	var counters := Perf.state_counters()
	for k in ["ram_mb", "vram_mb", "objects", "resources", "nodes", "orphans", "tweens"]:
		check(counters.has(k), "state_counters has %s" % k)
	var rows: Array[Dictionary] = []
	var seq := ["baseline", "economy", "baseline"]
	for i in seq.size():
		var frames := PackedFloat32Array()
		for f in 600:
			frames.append(4.0 + i * 0.5 + (10.0 if f % 100 == 0 else 0.0))
		var segs := PackedStringArray()
		segs.resize(frames.size())
		segs.fill("Lane home")
		var row := Bench.summarize({"frame": frames, "gpu": frames, "cpu": frames, "draws": frames,
			"prims": frames, "segment": segs})
		row.merge({"pass": seq[i], "index": i + 1, "start_min": i * 0.5, "completed": true, "skipped": PackedStringArray(),
			"vram_mb": 100.0, "display": display, "start": counters, "end": counters})
		rows.append(row)
	var text := Bench.report(rows, {"seed": 42, "rounds": 1, "fixed_order": false, "sequence": seq,
		"display": display, "overlay": false, "minutes": 1.5})
	check(text.contains("Order: baseline, economy, baseline"), "report lists the order")
	check(text.contains("seed 42"), "report logs the seed")
	check(text.contains("First to last baseline"), "report shows baseline drift")
	check(text.contains("#2 economy: GPU +0.00 ms, frame +0.00 ms"), "economy compared with the baselines either side")
	check(text.contains("frames over 16.67"), "report counts frames over budget")
	check(not text.contains("hours.gd. Compare"), "report makes no claim about the lighting update")
	check(rows[0]["over_target"] == 0, "no frame over 16.67 ms in the made-up baseline")
	print("PASS route plan" if failures == 0 else "FAILED %d check(s)" % failures)
	get_tree().leave(1 if failures else 0)
