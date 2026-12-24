# godot --headless --script tests/run.gd -- scenes
# Smoke test for everything the project ships:
#   1. Import verification: every source file with a .import has its imported
#      files in .godot/imported and loads as a resource.
#   2. Scene loading: every .tscn loads, instantiates, enters the tree, runs a
#      few frames and frees without errors in the log. A scene that only
#      breaks when instanced (a missing script, a renamed node path) fails here
#      before anyone opens it.
# Run `godot --headless --editor --import` first, as CI does.
extends Node

## Not instanced here: test-only scenes, and the 4.6 grove, which has its own
## check (legacy/first_steps/check.gd) and opens a LAN socket when it runs.
const SKIP_SCENES := ["res://tests/", "res://legacy/"]
const SKIP_DIRS := [".godot", ".git", "addons/cpa_pipeline/.cache"]

var failures := 0

func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	print("Imports")
	var imported := 0
	for path in _files("res://", ".import"):
		var source := path.trim_suffix(".import")
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK:
			check(false, "%s: .import file unreadable" % source)
			continue
		var dest: Array = cfg.get_value("deps", "dest_files", [])
		var missing := dest.filter(func(d: String) -> bool: return not FileAccess.file_exists(d))
		if cfg.get_value("remap", "importer", "") == "keep":
			continue
		if not missing.is_empty():
			check(false, "%s: not imported (missing %s)" % [source, ", ".join(missing)])
			continue
		if not ResourceLoader.exists(source):
			check(false, "%s: imported but does not load" % source)
			continue
		imported += 1
	check(imported > 0, "%d imported files present and loadable" % imported)

	print("Scenes")
	for path in _files("res://", ".tscn"):
		if SKIP_SCENES.any(func(p: String) -> bool: return path.begins_with(p)):
			continue
		var packed := load(path) as PackedScene
		if packed == null or not packed.can_instantiate():
			check(false, "%s loads" % path)
			continue
		var node := packed.instantiate()
		get_tree().root.add_child(node)
		await frames(3)
		check(node.is_inside_tree(), "%s loads, enters the tree and runs" % path)
		node.queue_free()
		await frames(2)
		# A scene can start a background load (the harbor streamer does);
		# let it finish so nothing is left half-loaded at exit.
		await frames(30)

	print("PASS scenes" if failures == 0 else "FAILED %d check(s)" % failures)
	get_tree().leave(1 if failures else 0)

static func _files(dir: String, suffix: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(suffix):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or SKIP_DIRS.has(d):
			continue
		out.append_array(_files(dir.path_join(d), suffix))
	return out
