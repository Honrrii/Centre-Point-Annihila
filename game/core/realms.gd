## Realm jumps (priority 8 feasibility): loads a whole separate region scene
## on a background thread behind a fade, swaps it in, and keeps the region you
## left in memory so returning is instant. Every jump is timed into Perf's log.
## Seamless walking between neighbouring areas is RegionStreamer's job; this is
## for travel between distant lands, dimensions and realms.
extends CanvasLayer

signal arrived(scene: Node)

const FADE_SECONDS := 0.35

## Regions left behind, newest last. back() returns to the last one.
var stack: Array[Node] = []
var busy := false
var last_report := {}

var _fade := ColorRect.new()
var _label := Label.new()

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade.color = Color.BLACK
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.add_theme_font_size_override("font_size", 26)
	_label.text = "Travelling…"
	_label.visible = false
	add_child(_label)

## Regions waiting in the stack are outside the tree, so free them on quit.
func _exit_tree() -> void:
	for scene in stack:
		if is_instance_valid(scene):
			scene.free()
	stack.clear()

func in_realm() -> bool:
	return not stack.is_empty()

func jump(scene_path: String) -> void:
	if busy:
		return
	busy = true
	var t_start := Time.get_ticks_usec()
	await _fade_to(1.0)
	_label.visible = true
	var t_load := Time.get_ticks_usec()
	# use_sub_threads stays false: with it on, Godot 4.8 leaves a few
	# RefCounted objects behind on every jump (5 on the first, then 4 more on
	# each), which showed up as the ObjectDB leak at shutdown. The scene still
	# loads on a background thread; only its dependencies load one after
	# another on that thread. See docs/ci-and-integration.md.
	var err := ResourceLoader.load_threaded_request(scene_path, "PackedScene", false)
	var worst_frame_ms := 0.0
	var last := Time.get_ticks_usec()
	while err == OK and ResourceLoader.load_threaded_get_status(scene_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst_frame_ms = maxf(worst_frame_ms, (now - last) / 1000.0)
		last = now
	if err != OK or ResourceLoader.load_threaded_get_status(scene_path) != ResourceLoader.THREAD_LOAD_LOADED:
		Game.say("That realm could not be loaded.")
		push_error("Realm load failed: %s" % scene_path)
		_label.visible = false
		await _fade_to(0.0)
		busy = false
		return
	var packed := ResourceLoader.load_threaded_get(scene_path) as PackedScene
	var load_ms := (Time.get_ticks_usec() - t_load) / 1000.0
	var t_swap := Time.get_ticks_usec()
	var scene := packed.instantiate()
	var tree := get_tree()
	var old := tree.current_scene
	if old:
		tree.root.remove_child(old)
		stack.push_back(old)
	tree.root.add_child(scene)
	tree.current_scene = scene
	await tree.process_frame
	var swap_ms := (Time.get_ticks_usec() - t_swap) / 1000.0
	_label.visible = false
	await _fade_to(0.0)
	var total_ms := (Time.get_ticks_usec() - t_start) / 1000.0
	last_report = {"load_ms": load_ms, "swap_ms": swap_ms, "worst_frame_ms": worst_frame_ms, "total_ms": total_ms}
	Perf.record_load("Realm jump to %s: background load %.0f ms, swap %.0f ms, slowest frame while loading %.1f ms, with fades" % [scene.name, load_ms, swap_ms, worst_frame_ms], total_ms)
	busy = false
	arrived.emit(scene)

## Leaves everything behind and starts afresh somewhere: from the opening into the
## world, or back to the opening. `settle` is called on the new scene while the
## screen is still dark. Returns false, with everything as it was, if it fails.
func enter(scene_path: String, settle := Callable(), words := "") -> bool:
	if busy:
		return false
	busy = true
	var began := Time.get_ticks_usec()
	get_tree().paused = false
	await _fade_to(1.0)
	_label.text = words if words else "Travelling…"
	_label.visible = true
	await get_tree().process_frame
	# Scripts, and the shaders they bring, are read here while the screen is dark:
	# Godot 4.8 leaves an object behind for every shader first read on another thread.
	var scripts := []
	for d in ResourceLoader.get_dependencies(scene_path):
		if d.get_slice("::", d.get_slice_count("::") - 1).get_extension() in ["gd", "gdshader"]:
			scripts.append(load(d.get_slice("::", d.get_slice_count("::") - 1)))
	var err := ResourceLoader.load_threaded_request(scene_path, "PackedScene", false)
	while err == OK and ResourceLoader.load_threaded_get_status(scene_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var packed: PackedScene
	if err == OK and ResourceLoader.load_threaded_get_status(scene_path) == ResourceLoader.THREAD_LOAD_LOADED:
		packed = ResourceLoader.load_threaded_get(scene_path) as PackedScene
	if packed == null:
		push_error("Could not enter %s" % scene_path)
		_label.visible = false
		await _fade_to(0.0)
		busy = false
		return false
	var load_ms := (Time.get_ticks_usec() - began) / 1000.0
	var tree := get_tree()
	for old: Node in stack + [tree.current_scene]:
		if is_instance_valid(old):
			if old.is_inside_tree():
				old.get_parent().remove_child(old)
			old.queue_free()
	stack.clear()
	await tree.process_frame  # let go of the last place before building the next
	var scene := packed.instantiate()
	tree.root.add_child(scene)
	tree.current_scene = scene
	if settle.is_valid():
		settle.call(scene)
	for i in 3:
		await tree.process_frame
	var total_ms := (Time.get_ticks_usec() - began) / 1000.0
	last_report = {"load_ms": load_ms, "swap_ms": total_ms - load_ms, "worst_frame_ms": 0.0, "total_ms": total_ms}
	Perf.record_load("Entered %s: load %.0f ms, set up %.0f ms" % [scene.name, load_ms, total_ms - load_ms], total_ms)
	_label.visible = false
	_label.text = "Travelling…"
	await _fade_to(0.0)
	busy = false
	arrived.emit(scene)
	return true

## Returns to the region you came from. It never left memory, so no loading.
func back() -> void:
	if busy or stack.is_empty():
		return
	busy = true
	var t_start := Time.get_ticks_usec()
	await _fade_to(1.0)
	var t_swap := Time.get_ticks_usec()
	var tree := get_tree()
	var current := tree.current_scene
	var previous: Node = stack.pop_back()
	if current:
		tree.root.remove_child(current)
		current.queue_free()
	tree.root.add_child(previous)
	tree.current_scene = previous
	await tree.process_frame
	var swap_ms := (Time.get_ticks_usec() - t_swap) / 1000.0
	await _fade_to(0.0)
	var total_ms := (Time.get_ticks_usec() - t_start) / 1000.0
	last_report = {"load_ms": 0.0, "swap_ms": swap_ms, "worst_frame_ms": 0.0, "total_ms": total_ms}
	Perf.record_load("Return to %s: swap %.0f ms, with fades" % [previous.name, swap_ms], total_ms)
	busy = false
	arrived.emit(previous)

func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alpha, FADE_SECONDS)
	await tween.finished
