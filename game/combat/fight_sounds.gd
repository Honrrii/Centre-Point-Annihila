## Swings, knocks and rings, made in code like the bells. Placeholders until
## there are recordings.
class_name FightSounds
extends RefCounted

static var _made := {}


static func of(id: String) -> AudioStreamWAV:
	if not _made.has(id):
		_made[id] = _make(id)
	return _made[id]


## Makes them all, so none is made in the middle of a fight.
static func ready_all() -> void:
	for id in ["swing", "swing_heavy", "thud", "wood", "steel", "parry", "cue", "cue_heavy", "level", "spark"]:
		of(id)


static func _make(id: String) -> AudioStreamWAV:
	match id:
		"swing":
			return _air(0.20, 0.16, 0.22)
		"swing_heavy":
			return _air(0.32, 0.09, 0.34)
		"thud":
			return _knock(0.16, 92.0, 30.0, 0.30, 0.55)
		"wood":
			return _knock(0.14, 410.0, 38.0, 0.35, 0.40)
		"steel":
			return _ring(0.42, [1310.0, 2170.0, 3460.0], 11.0, 0.24)
		"parry":
			return _ring(0.75, [1760.0, 2640.0, 4180.0], 5.5, 0.30)
		"cue":
			return _ring(0.16, [740.0], 18.0, 0.12)
		"cue_heavy":
			return _ring(0.30, [330.0, 495.0], 9.0, 0.22)
		"level":
			return _ring(1.5, [392.0, 523.3, 659.3, 784.0], 2.6, 0.20)
		"spark":
			return _ring(0.34, [1180.0, 1571.0, 2093.0], 11.0, 0.16)
	push_error("FightSounds: no sound '%s'" % id)
	return AudioStreamWAV.new()


## Air moving past something: soft noise that swells and goes.
static func _air(seconds: float, softness: float, volume: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var low := [0.0, 0.0]
	return Synth._render(seconds, func(t: float) -> float:
		low[0] += (rng.randf_range(-1.0, 1.0) - low[0]) * softness * (1.0 + 2.0 * t / seconds)
		low[1] += (low[0] - low[1]) * 0.6
		return low[1] * volume * 4.0 * sin(PI * t / seconds) ** 2)


static func _knock(seconds: float, pitch: float, decay: float, noise: float, volume: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return Synth._render(seconds, func(t: float) -> float:
		var tone := sin(TAU * pitch * t * (1.0 - t * 1.2))
		return (tone + rng.randf_range(-1.0, 1.0) * noise * exp(-t * 90.0)) * exp(-t * decay) * volume * minf(1.0, t * 900.0))


static func _ring(seconds: float, tones: Array, decay: float, volume: float) -> AudioStreamWAV:
	return Synth._render(seconds, func(t: float) -> float:
		var v := 0.0
		for i in tones.size():
			v += sin(TAU * tones[i] * t) / (i + 1.0)
		return v * exp(-t * decay) * volume * minf(1.0, t * 500.0) * minf(1.0, (seconds - t) * 30.0))
