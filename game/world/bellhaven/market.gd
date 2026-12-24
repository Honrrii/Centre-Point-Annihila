## Bellhaven fish market (graybox). First milestone from PROJECT_VISION.md:
## walk to the catch, hum, see and hear the brass thread, repeat after a reset.
extends Level

@export var tintinnel: Tintinnel
@export var thread_end: Node3D

var _reached_end := false

func _ready() -> void:
	super()
	Game.flag_changed.connect(func(_f, _v): _update_objective())
	Game.reset_requested.connect(_on_reset)
	_update_objective()
	if GreaterBellhaven.wanted():
		add_child(TrainingYard.new())
		add_child(Frontier.new())
	# Whoever finished the lake's story before experience existed gets theirs now.
	var song := get_node_or_null("LakeSong")
	if song and song.seen("letter"):
		Progress.award.call_deferred(&"lake_that_sings")
	Perf.record_load("Launch to market ready", Time.get_ticks_msec())

func _on_reset() -> void:
	_reached_end = false
	_update_objective()

func _update_objective() -> void:
	if not Game.has_flag(Tintinnel.FLAG):
		hud.set_objective("Find the ringing catch at the fish stall")
	elif not _reached_end:
		hud.set_objective("Follow the brass thread toward the harbor")
	else:
		hud.set_objective("The thread ends where the harbor deepens  ·  R to reset and try again")

func _physics_process(_delta: float) -> void:
	if not _reached_end and Game.has_flag(Tintinnel.FLAG) and thread_end \
			and player.global_position.distance_to(thread_end.global_position) < 3.0:
		_reached_end = true
		Progress.award(&"brass_thread")
		Game.say("The brass thread runs on beneath the water. This is as far as the slice goes for now.", 6.0)
		_update_objective()
