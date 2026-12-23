## Small procedural sounds so the prototype needs no audio files yet.
class_name Synth
extends RefCounted

const RATE := 22050

## A struck bell: inharmonic partials with exponential decay.
static func bell(freq: float, seconds := 2.4, volume := 0.5) -> AudioStreamWAV:
	var partials := [[1.0, 1.0], [2.0, 0.55], [2.76, 0.35], [5.4, 0.18], [8.9, 0.08]]
	return _render(seconds, func(t: float) -> float:
		var v := 0.0
		for p in partials:
			v += sin(TAU * freq * p[0] * t) * p[1] * exp(-t * (1.6 + p[0] * 0.5))
		return v * volume * minf(1.0, t * 400.0))

## A hummed note with slight vibrato and soft attack and release.
static func hum(freq: float, seconds := 1.3, volume := 0.35) -> AudioStreamWAV:
	return _render(seconds, func(t: float) -> float:
		var f := freq * (1.0 + 0.006 * sin(TAU * 5.0 * t))
		var env := minf(1.0, t * 6.0) * minf(1.0, (seconds - t) * 4.0)
		return (sin(TAU * f * t) + 0.3 * sin(TAU * 2.0 * f * t) + 0.12 * sin(TAU * 3.0 * f * t)) * env * volume * 0.7)

## Knuckles, latches and lids: short thumps at the given moments.
static func taps(moments: Array, freq: float, volume := 0.5) -> AudioStreamWAV:
	var noise := RandomNumberGenerator.new()
	noise.seed = 5
	return _render(float(moments[-1]) + 0.3, func(t: float) -> float:
		var v := 0.0
		for m: float in moments:
			var u := t - m
			if u >= 0.0:
				v += (sin(TAU * freq * u) + 0.5 * sin(TAU * freq * 2.3 * u)) * exp(-u * 32.0) + noise.randf_range(-0.6, 0.6) * exp(-u * 130.0)
		return v * volume)

static func _render(seconds: float, fn: Callable) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var s := clampf(fn.call(float(i) / RATE), -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
