## Sound for Greater Bellhaven, on top of the village's ambience.gd.
##
## PLACES list where each sound lives and when; a few players are lent to the
## nearest ones. The crowd grows with the people actually there, rain follows
## the weather, and the great bell strikes the hour from the tower.
class_name RegionSound
extends Node3D

const NEW := "res://assets/bellhaven/region/audio/%s.ogg"
const VOICES := 12
## [sound, position, dB, metres it carries, from hour, to hour]
const PLACES := [
	["lapping", Vector3(5, 0, 90), -11.0, 26.0, 0.0, 24.0], ["lapping", Vector3(9, 0, 128), -11.0, 28.0, 0.0, 24.0], ["lapping", Vector3(26, 0, 184), -12.0, 28.0, 0.0, 24.0], ["lapping", Vector3(42, 0, 200), -12.0, 26.0, 0.0, 24.0],
	["gulls", Vector3(18, 12, 118), -10.0, 90.0, 5.5, 19.5], ["gulls", Vector3(30, 10, 190), -13.0, 70.0, 5.5, 19.5],
	["murmur", Vector3(-10, 2, 118), -9.0, 52.0, 6.0, 20.0], ["murmur", Vector3(-31, 2, 108), -9.0, 22.0, 17.0, 23.0], ["murmur", Vector3(-152, 10, 72), -10.0, 50.0, 7.0, 19.0], ["murmur", Vector3(-62, 51, -482), -13.0, 50.0, 8.0, 18.0],
	["fire", Vector3(-33, 1.5, 104), -13.0, 14.0, 6.0, 24.0], ["bells", Vector3(-19, 5, 96), -20.0, 34.0, 6.0, 22.0],
	["forge", Vector3(-154, 10.5, 41), -5.0, 46.0, 7.0, 16.0], ["fire", Vector3(-154, 10, 40), -11.0, 14.0, 6.0, 18.0], ["workshop", Vector3(-138, 10.5, 42), -9.0, 34.0, 7.0, 16.0], ["workshop", Vector3(-12, 2, 154), -10.0, 34.0, 7.0, 16.0],
	["fountain", Vector3(-152, 10, 72), -12.0, 24.0, 0.0, 24.0], ["fountain", Vector3(-62, 51, -482), -8.0, 40.0, 0.0, 24.0], ["fountain", Vector3(-10, 39, -424), -13.0, 22.0, 0.0, 24.0], ["fountain", Vector3(-92, 77, -626), -13.0, 22.0, 0.0, 24.0], ["fountain", Vector3(-32, 77, -626), -13.0, 22.0, 0.0, 24.0],
	["falls", Vector3(-147, 60, -560), -4.0, 95.0, 0.0, 24.0], ["falls", Vector3(-40, 2, -326), -11.0, 90.0, 0.0, 24.0], ["bells", Vector3(-46, 52, -400), -17.0, 46.0, 6.0, 21.0],
	["frogs", Vector3(-346, 29, -112), -15.0, 36.0, 18.5, 4.0], ["frogs", Vector3(16, 0, 178), -17.0, 30.0, 18.5, 4.0], ["birds", Vector3(-280, 48, -130), -11.0, 90.0, 5.0, 19.0],
	["owl", Vector3(-390, 46, -130), -13.0, 110.0, 20.5, 4.5], ["sheep", Vector3(-384, 8, 396), -8.0, 80.0, 6.0, 20.5], ["cattle", Vector3(-352, 8, 388), -8.0, 95.0, 5.0, 21.0], ["cattle", Vector3(-272, 5, 300), -13.0, 50.0, 5.0, 21.0],
	["hens", Vector3(-228, 5, 308), -14.0, 26.0, 5.5, 20.0], ["hens", Vector3(-123, 9, 257), -14.0, 26.0, 5.5, 20.0], ["hens", Vector3(-326, 6, 350), -14.0, 24.0, 5.5, 20.0], ["mill", Vector3(-330, 12, 204), -9.0, 50.0, 7.0, 16.0], ["mill", Vector3(-412, 12, 262), -9.0, 50.0, 7.0, 15.0],
	["crickets", Vector3(-230, 5, 330), -17.0, 150.0, 19.0, 5.0],
]
const BELL := Vector3(-62, 104, -650)

var region: Land
## PLACES, and one for each fall and quick reach of the rivers.
var places: Array = []
var voices: Array[AudioStreamPlayer3D] = []
var rain := AudioStreamPlayer.new()
var bell := AudioStreamPlayer3D.new()
var strokes := 0
var _streams := {}
var _held: PackedInt32Array = []
var _levels: PackedFloat32Array = []
var _hour := -1
var _wait := 0.0
var _clock := 0.0


func setup(of: Land) -> void:
	region = of
	places = rows()
	_waters()
	for row: Array in places:
		if not _streams.has(row[0]):
			var path := NEW % row[0]
			_streams[row[0]] = load(_voice(row[0], path))
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.name = "Voice%d" % i
		p.attenuation_filter_cutoff_hz = 9000.0
		p.panning_strength = 0.8
		p.volume_db = -80.0
		add_child(p)
		voices.append(p)
		_held.append(-1)
		_levels.append(0.0)
	rain.name = "RainSound"
	rain.stream = load(NEW % "rain")
	rain.volume_db = -80.0
	add_child(rain)
	bell.name = "GreatBell"
	bell.stream = load(NEW % "great_bell")
	bell.position = BELL
	bell.unit_size = 190.0
	bell.max_distance = 1500.0
	bell.volume_db = -5.0
	bell.max_polyphony = 3
	add_child(bell)
	_hour = int(Game.minutes / 60.0)


func rows() -> Array:
	return PLACES.duplicate()


func quiet() -> bool:
	var neighbors: Node = region.level.get_node_or_null("Neighbors")
	return (neighbors != null and neighbors.mute) or region.level.player.global_position.y < -10.0


## Water is heard where it is drawn: every fall by its height, and running water
## every forty metres.
func _waters() -> void:
	var moving: RegionWater = region.land.get_node("RunningWater")
	for f: Array in moving.falls:
		places.append(["falls", f[0], -13.0 + minf(f[1], 20.0) * 0.4, 45.0 + f[1] * 3.0, 0.0, 24.0])
	places.append(["falls", Vector3(-374, 10, -352), -3.0, 130.0, 0.0, 24.0])
	var runs: Array = [_points(region.bank.plan.stream)]
	for id: String in region.bank.plan.rivers:
		runs.append(_points(region.bank.plan.rivers[id].points))
	for run: Array in runs:
		for i in range(10, run.size(), 20):
			places.append(["brook", run[i], -9.0, 32.0, 0.0, 24.0])


static func _points(rows: Array) -> Array:
	return rows.map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))


## How many strokes an hour gets: 1 to 12, and never one more.
static func strokes_for(hour: int) -> int:
	return (hour + 11) % 12 + 1


func _process(delta: float) -> void:
	if region == null:
		return
	_strike(delta)
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = 0.2
	var camera := get_viewport().get_camera_3d()
	if camera:
		_share(camera.global_position, 0.2)


func _strike(delta: float) -> void:
	var hour := int(Game.minutes / 60.0)
	if hour != _hour:
		# After a skip of the clock only the hour just reached rings.
		strokes = strokes_for(hour) if hour == _hour + 1 and hour % 24 >= 6 and hour % 24 <= 22 else 0
		_hour = hour
		_wait = 0.0
	if strokes > 0:
		_wait -= delta
		if _wait <= 0.0:
			_wait = 2.4
			strokes -= 1
			if DisplayServer.get_name() != "headless" and not quiet():
				bell.play()


## Voices go to the places heard best from here; one changes hands only when faded out.
func _share(ear: Vector3, elapsed: float) -> void:
	var hour := fmod(Game.minutes / 60.0, 24.0)
	var best := []
	if not quiet():
		for i in places.size():
			var row: Array = places[i]
			var d: float = ear.distance_to(row[1]) / float(row[3])
			if d < 1.0:
				var there := Ambience.presence(hour, row[4], row[5])
				if there > 0.0:
					best.append([d - 0.02 * row[2], i, there])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var wanted := {}
	for b: Array in best.slice(0, VOICES):
		wanted[b[1]] = b[2]
	for v in VOICES:
		var i := _held[v]
		var level: float = wanted.get(i, 0.0)
		if i >= 0 and places[i][0] == "murmur":
			level *= _crowd(places[i][1])
		if i >= 0 and region.places.inside_of.is_empty() == false and ear.distance_to(places[i][1]) > 14.0:
			level *= 0.35  # walls
		_levels[v] = move_toward(_levels[v], level, elapsed * 1.2)
		if i >= 0:
			voices[v].volume_db = maxf(-80.0, float(places[i][2]) + linear_to_db(maxf(_levels[v], 0.0001)))
		if _levels[v] <= 0.001 and not wanted.has(i):
			if voices[v].playing:
				voices[v].stop()
			_held[v] = -1
	for i: int in wanted:
		if i in _held:
			continue
		var v := _held.find(-1)
		if v < 0:
			break
		_held[v] = i
		var p := voices[v]
		p.stream = _streams[places[i][0]]
		p.position = places[i][1]
		p.max_distance = places[i][3]
		p.unit_size = float(places[i][3]) * 0.22
		p.volume_db = -80.0
		if DisplayServer.get_name() != "headless":
			p.play(fmod(i * 3.7, p.stream.get_length()))
	var pour: float = 0.0 if quiet() else region.weather.now.y * (0.4 if not region.places.inside_of.is_empty() else 1.0)
	rain.volume_db = -13.0 + linear_to_db(maxf(pour, 0.0001))
	if DisplayServer.get_name() != "headless":
		if pour > 0.01 and not rain.playing:
			rain.play()
		elif pour <= 0.01 and rain.playing:
			rain.stop()


func _crowd(at: Vector3) -> float:
	var n := 0
	for r in (region as GreaterBellhaven).people.people:
		if not r.hidden and r.at.distance_squared_to(at) < 900.0:
			n += 1
	return clampf(n / 16.0, 0.0, 1.0)


## A sound of the region's own, the village's, or the opening's.
static func _voice(id: String, own: String) -> String:
	for path: String in [own, Ambience.FOLDER % id, "res://assets/first_horizon/audio/%s.ogg" % id]:
		if ResourceLoader.exists(path):
			return path
	return own
