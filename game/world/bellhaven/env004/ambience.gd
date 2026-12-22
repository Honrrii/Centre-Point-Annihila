## Spatial ambient sound for Bellhaven (ENV-004).
##
## BEDS surround the listener; PLACES sound from where they are. Each has hours
## in which it is heard, so dawn, noon, dusk and night differ. To add a sound,
## put a loop in assets/bellhaven/env004/audio and add a row here.
##
## Respects what was already there: M (neighbors.mute) silences it, interiors
## hush it, and the lake loop, footsteps and quest melodies are untouched.
class_name Ambience
extends Node3D

const FOLDER := "res://assets/bellhaven/env004/audio/%s.ogg"
## [sound, dB, from hour, to hour] (from > to wraps past midnight)
const BEDS := [
	["wind", -21.0, 0.0, 24.0], ["birds", -20.0, 5.0, 19.5], ["crickets", -27.0, 19.0, 5.5], ["owl", -25.0, 21.0, 4.5],
]
## [sound, position, dB, metres it carries, from hour, to hour]
const PLACES := [
	["forge", Vector3(-6.4, 1.2, -13.4), -7.0, 34.0, 7.5, 18.0],
	["fire", Vector3(-6.4, 1.0, -14.6), -12.0, 11.0, 6.0, 22.0],
	["fire", Vector3(-9.0, 1.4, -45.5), -16.0, 9.0, 17.0, 2.0],
	["mill", Vector3(-33.9, 9.0, 8.0), -3.0, 46.0, 0.0, 24.0],
	["brook", Vector3(-6.0, 0.0, -59.3), -9.0, 24.0, 0.0, 24.0],
	["brook", Vector3(-24.0, 1.0, -63.2), -10.0, 24.0, 0.0, 24.0],
	["brook", Vector3(-41.0, 4.0, -71.0), -10.0, 24.0, 0.0, 24.0],
	["lapping", Vector3(8.6, -0.5, -12.0), -13.0, 20.0, 0.0, 24.0],
	["lapping", Vector3(8.6, -0.5, 6.0), -13.0, 20.0, 0.0, 24.0],
	["lapping", Vector3(16.0, -0.5, -39.0), -12.0, 22.0, 0.0, 24.0],
	["lapping", Vector3(7.6, -0.5, -82.0), -12.0, 24.0, 0.0, 24.0],
	["gulls", Vector3(24.0, 9.0, -40.0), -11.0, 70.0, 5.5, 19.5],
	["bells", Vector3(-3.0, 5.0, -40.5), -19.0, 40.0, 6.0, 22.0],
	["bells", Vector3(-40.0, 17.0, -57.0), -10.0, 90.0, 5.5, 21.0],
	["frogs", Vector3(8.6, -0.3, 11.0), -17.0, 26.0, 18.5, 4.0],
	["frogs", Vector3(-17.0, 0.0, -60.5), -17.0, 24.0, 18.5, 4.0],
]
const HUSH := -80.0

var enabled := true
var players: Array[Node] = []
var _levels: PackedFloat32Array = []
var _clock := 0.0
@onready var _neighbors: Node = get_node_or_null("../Neighbors")
@onready var _song: Node = get_node_or_null("../LakeSong")


func _ready() -> void:
	for row in BEDS:
		var p := AudioStreamPlayer.new()
		p.stream = load(FOLDER % row[0])
		_adopt(p, row[0])
	for row in PLACES:
		var p := AudioStreamPlayer3D.new()
		p.stream = load(FOLDER % row[0])
		p.position = row[1]
		p.max_distance = row[3]
		p.unit_size = row[3] * 0.22
		p.attenuation_filter_cutoff_hz = 9000.0
		p.panning_strength = 0.8
		_adopt(p, row[0])
	_settle(1000.0)


func _adopt(p: Node, id: String) -> void:
	p.name = id.capitalize().replace(" ", "")
	p.volume_db = HUSH
	add_child(p, true)
	players.append(p)
	_levels.append(0.0)


## How present a sound is at this hour, 0..1, easing in and out over 40 minutes.
static func presence(hour: float, from: float, to: float) -> float:
	if to - from >= 24.0:
		return 1.0
	var length := fposmod(to - from, 24.0)
	var into := fposmod(hour - from, 24.0)
	if into > length:
		return 0.0
	return clampf(minf(into, length - into) / 0.66, 0.0, 1.0)


func _process(delta: float) -> void:
	_clock -= delta
	if _clock <= 0.0:
		_settle(0.2 - _clock)
		_clock = 0.2


func _settle(elapsed: float) -> void:
	var hour := fmod(Game.minutes / 60.0, 24.0)
	var quiet: bool = not enabled or (_neighbors and _neighbors.mute) or (_song and _song.inside)
	for i in players.size():
		var bed := i < BEDS.size()
		var row: Array = BEDS[i] if bed else PLACES[i - BEDS.size()]
		var want := 0.0 if quiet else presence(hour, row[2 if bed else 4], row[3 if bed else 5])
		_levels[i] = move_toward(_levels[i], want, elapsed * 0.8)
		var p := players[i]
		p.volume_db = maxf(HUSH, float(row[1 if bed else 2]) + linear_to_db(maxf(_levels[i], 0.0001)))
		var heard := _levels[i] > 0.001 and DisplayServer.get_name() != "headless"
		if heard and not p.playing:
			# Start partway in, so two copies of a loop never run in step.
			p.play(fmod(i * 3.7, p.stream.get_length()))
		elif not heard and p.playing:
			p.stop()
