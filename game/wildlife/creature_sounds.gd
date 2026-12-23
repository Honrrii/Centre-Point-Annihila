## Voices and footfalls of creatures, made in code. Placeholders until there are
## recordings.
class_name CreatureSounds
extends RefCounted

static var _made := {}


static func of(id: String) -> AudioStreamWAV:
	if not _made.has(id):
		_made[id] = _make(id)
	return _made[id]


static func ready_all() -> void:
	for id in ["footfall", "grind", "waking", "growl", "roar", "bark", "wings", "chitter", "chime"]:
		of(id)


static func _make(id: String) -> AudioStreamWAV:
	match id:
		"footfall":  # tons, set down with care
			return _rumble(1.3, 44.0, 4.2, 0.55, 0.05)
		"grind":  # stone turning on stone
			return _rumble(1.6, 61.0, 1.6, 0.30, 0.16)
		"waking":
			return _voice(4.4, 55.0, 98.0, 0.5, 0.34)
		"growl":
			return _voice(1.1, 74.0, 62.0, 0.9, 0.34)
		"roar":
			return _voice(1.7, 96.0, 58.0, 1.0, 0.44)
		"bark":  # a deer's alarm
			return _voice(0.34, 330.0, 170.0, 0.55, 0.30)
		"wings":
			return _beats(0.62, 11.0)
		"chitter":
			return _beats(0.8, 27.0)
		"chime":
			return FightSounds._ring(2.6, [262.0, 393.0, 611.0, 917.0], 1.5, 0.20)
	push_error("CreatureSounds: no sound '%s'" % id)
	return AudioStreamWAV.new()


static func _rumble(seconds: float, pitch: float, decay: float, volume: float, rough: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var low := [0.0]
	return Synth._render(seconds, func(t: float) -> float:
		low[0] += (rng.randf_range(-1.0, 1.0) - low[0]) * rough
		return (sin(TAU * pitch * t * (1.0 - t * 0.12)) * 0.7 + low[0] * 2.2) * exp(-t * decay) * volume * minf(1.0, t * 160.0) * minf(1.0, (seconds - t) * 8.0))


## A throat: a buzz that slides from one pitch to another, with breath in it.
static func _voice(seconds: float, from: float, to: float, rough: float, volume: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var s := [0.0, 0.0]
	return Synth._render(seconds, func(t: float) -> float:
		var u := t / seconds
		s[0] += lerpf(from, to, u) / float(Synth.RATE)
		var buzz := fposmod(s[0], 1.0) * 2.0 - 1.0
		s[1] += ((buzz + rng.randf_range(-1.0, 1.0) * rough * 0.6) * (1.0 + rough * 0.4 * sin(TAU * 23.0 * t)) - s[1]) * 0.09
		return s[1] * volume * sin(PI * pow(u, 0.7)) * 1.8)


static func _beats(seconds: float, rate: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var low := [0.0]
	return Synth._render(seconds, func(t: float) -> float:
		low[0] += (rng.randf_range(-1.0, 1.0) - low[0]) * 0.22
		return low[0] * 0.9 * maxf(0.0, sin(TAU * rate * t)) ** 2 * (1.0 - t / seconds))
