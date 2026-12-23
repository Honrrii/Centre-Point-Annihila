## Seamless region streaming (priority 8 feasibility). Loads one neighbouring
## cell on a background thread when the player comes within load_radius of this
## node, adds it to the world, and frees it again past unload_radius. The gap
## between the two radii stops a cell flickering in and out at the edge.
## Each load is timed into Perf's log, including how long adding it to the
## world blocked the main thread (the part that can cause a visible hitch).
class_name RegionStreamer
extends Node3D

enum State { UNLOADED, LOADING, LOADED }

@export_file("*.tscn") var cell_path := ""
@export var target_path: NodePath
@export var load_radius := 75.0
@export var unload_radius := 95.0

var state := State.UNLOADED
var cell: Node3D
var last_report := {}

var _target: Node3D
var _t_request := 0

func _ready() -> void:
	_target = get_node_or_null(target_path) as Node3D

func _process(_delta: float) -> void:
	if _target == null or cell_path.is_empty():
		return
	var distance := _flat_distance()
	match state:
		State.UNLOADED:
			if distance < load_radius:
				_request()
		State.LOADING:
			_poll()
		State.LOADED:
			if distance > unload_radius:
				_unload()

func _flat_distance() -> float:
	var d := _target.global_position - global_position
	d.y = 0.0
	return d.length()

func _request() -> void:
	# No sub-threads, as in Realms.jump: they leak a few objects per load.
	if ResourceLoader.load_threaded_request(cell_path, "PackedScene", false) != OK:
		push_error("Region request failed: %s" % cell_path)
		set_process(false)
		return
	_t_request = Time.get_ticks_usec()
	state = State.LOADING

func _exit_tree() -> void:
	# Leaving mid-load: collect the request, or the engine reports it as a leak.
	if state == State.LOADING:
		ResourceLoader.load_threaded_get(cell_path)
		state = State.UNLOADED

func _poll() -> void:
	match ResourceLoader.load_threaded_get_status(cell_path):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		ResourceLoader.THREAD_LOAD_LOADED:
			var load_ms := (Time.get_ticks_usec() - _t_request) / 1000.0
			var packed := ResourceLoader.load_threaded_get(cell_path) as PackedScene
			var t_add := Time.get_ticks_usec()
			cell = packed.instantiate() as Node3D
			add_child(cell)
			var add_ms := (Time.get_ticks_usec() - t_add) / 1000.0
			state = State.LOADED
			last_report = {"load_ms": load_ms, "add_ms": add_ms}
			Perf.record_load("Stream in %s: background load %.0f ms, main-thread add %.1f ms" % [cell.name, load_ms, add_ms], load_ms + add_ms)
		_:
			push_error("Region load failed: %s" % cell_path)
			state = State.UNLOADED
			set_process(false)

func _unload() -> void:
	if cell:
		cell.queue_free()
		cell = null
	state = State.UNLOADED
