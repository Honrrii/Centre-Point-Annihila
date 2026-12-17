## The Tintinnel in Mina's catch (lore.js, The Thirteenth Bell, scene 1).
## Hum to it and it answers; a brass thread rises and runs toward the harbor.
## Activation cycle: the clue appears once, stays until reset, then can be
## found again. Humming a second time in the same cycle changes nothing.
class_name Tintinnel
extends Node3D

const FLAG := &"thread_revealed"

@export var thread: BrassThread
## The bell above the stall, struck at noon.
@export var bell: Node3D

@onready var hum_spot: Interactable = $Hum
@onready var fish: MeshInstance3D = $Fish
@onready var voice: AudioStreamPlayer3D = $Voice

var reveals := 0  # how many times the clue appeared since launch (tests read this)
var _hum_sound := Synth.hum(196.0)
var _answer := Synth.bell(784.0, 2.6, 0.55)
var _noon_bell := Synth.bell(392.0, 3.2, 0.6)
var _rang_noon := false
var _glow: StandardMaterial3D

func _ready() -> void:
	hum_spot.prompt = "Hum to the Tintinnel"
	hum_spot.unavailable_prompt = "The brass thread is already showing"
	hum_spot.interacted.connect(_on_hum)
	Game.reset_requested.connect(reset_cycle)
	_glow = fish.material_override as StandardMaterial3D
	_rang_noon = Game.minutes >= 12 * 60

func _on_hum(_by: Node3D) -> void:
	if Game.has_flag(FLAG):
		return
	Game.set_flag(FLAG)
	hum_spot.enabled = false
	reveals += 1
	_play(_hum_sound)
	await get_tree().create_timer(1.1).timeout
	if not Game.has_flag(FLAG):
		return  # reset while the hum was sounding
	_play(_answer)
	thread.reveal()
	Game.say("The fish answers your hum. A brass thread rises from the catch and runs toward the harbor.", 6.0)

func reset_cycle() -> void:
	thread.hide_now()
	hum_spot.enabled = true

func _play(stream: AudioStream) -> void:
	if DisplayServer.get_name() == "headless":
		return
	voice.stream = stream
	voice.play()

func _process(delta: float) -> void:
	# The catch shimmers so it stands out against ordinary fish.
	var t := Time.get_ticks_msec() / 1000.0
	if _glow:
		_glow.emission_energy_multiplier = 0.35 + 0.25 * sin(t * 2.2) + (0.8 if Game.has_flag(FLAG) else 0.0)
	fish.rotation.z = sin(t * 3.1) * 0.08
	if not _rang_noon and Game.minutes >= 12 * 60:
		_rang_noon = true
		_ring_noon()

func _ring_noon() -> void:
	Game.say("Noon. Twelve clear notes ring from the catch in Mina's net… then a thirteenth.", 7.0)
	for i in 13:
		_play(_noon_bell if i < 12 else _answer)
		if bell:
			var tw := create_tween()
			tw.tween_property(bell, "rotation:z", 0.18 if i % 2 == 0 else -0.18, 0.25)
			tw.tween_property(bell, "rotation:z", 0.0, 0.3)
		await get_tree().create_timer(0.6 if i < 11 else 1.4).timeout
