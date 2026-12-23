## The sound of each land: a few quiet loops, crossfaded with the picture.
class_name HorizonSound
extends Node

const ENV := "res://assets/bellhaven/env004/audio/"
const REGION := "res://assets/bellhaven/region/audio/"
const OWN := "res://assets/first_horizon/audio/"
const LOOPS := {
	"wind": ENV + "wind.ogg", "birds": ENV + "birds.ogg", "brook": ENV + "brook.ogg", "crickets": ENV + "crickets.ogg",
	"fire": ENV + "fire.ogg", "forge": ENV + "forge.ogg", "frogs": ENV + "frogs.ogg", "gulls": ENV + "gulls.ogg",
	"lapping": ENV + "lapping.ogg", "owl": ENV + "owl.ogg", "falls": REGION + "falls.ogg", "murmur": REGION + "murmur.ogg",
	"high_wind": OWN + "high_wind.ogg", "sea": OWN + "sea.ogg", "undersea": OWN + "undersea.ogg",
	"cavern": OWN + "cavern.ogg", "rumble": OWN + "rumble.ogg", "shimmer": OWN + "shimmer.ogg",
}
const LOUDEST := -9.0  # dB; everything sits under voices and interface sounds

var volume := 1.0:
	set(value):
		volume = clampf(value, 0.0, 1.0)
		_apply()

var _players := {}  # name -> AudioStreamPlayer
var _from := {}
var _to := {}
var _amount := 1.0


func _init() -> void:
	name = "Sound"


func set_land(land: HorizonLandscape) -> void:
	_from = _levels()
	_to = {}
	for loop: String in land.ambience:
		if not LOOPS.has(loop) or not ResourceLoader.exists(LOOPS[loop]):
			push_warning("Landscape %s asks for unknown sound '%s'" % [land.id, loop])
			continue
		_to[loop] = land.ambience[loop]
		if not _players.has(loop):
			var player := AudioStreamPlayer.new()
			player.name = loop.to_pascal_case()
			var stream: AudioStream = load(LOOPS[loop])
			if stream is AudioStreamOggVorbis and not stream.loop:
				stream = stream.duplicate()
				stream.loop = true
			player.stream = stream
			player.volume_db = -80.0
			add_child(player)
			_players[loop] = player
			if DisplayServer.get_name() != "headless":
				player.play(randf() * stream.get_length())
	set_arrival(0.0)


func set_arrival(amount: float) -> void:
	_amount = amount
	_apply()
	if amount >= 1.0:
		for loop: String in _players.keys():
			if not _to.has(loop):
				_players[loop].queue_free()
				_players.erase(loop)


func _levels() -> Dictionary:
	var out := {}
	for loop: String in _players:
		out[loop] = lerpf(_from.get(loop, 0.0), _to.get(loop, 0.0), _amount)
	return out


func _apply() -> void:
	var levels := _levels()
	for loop: String in levels:
		_players[loop].volume_db = LOUDEST + linear_to_db(maxf(levels[loop] * volume, 0.0001))
