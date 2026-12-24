## A company of animals and the ground it keeps to. The day moves it: out to
## graze at first light, to water when it is warm, into cover to sleep. It is
## only made while somebody is near; how many it has is kept by Wildlife.
class_name Herd
extends Node3D

const LOOKS := 0.25  # seconds between looks round
const WALKS_BY := 1.5

var row: Dictionary
var region: GreaterBellhaven
var keeper: Wildlife
var animals: Array[Animal] = []
var awake := false
var resting := false
var drinking := false
## At dusk some companies stop at a place that means something to them (row `vigil`:
## at, hours, wide).
var keeping := false
var near_player := false
var centre := Vector2.ZERO
var _need := "dry"
var _rng := RandomNumberGenerator.new()
var _look_in := 0.0
var _plan_in := 0.0
var _water := Vector2.INF
var _cover := Vector2.INF
var _known := false
var _spots: Array[Vector2] = []  # for those tied to the water's edge
var _alarmed := 0.0


func setup(of: Dictionary, in_region: GreaterBellhaven, by: Wildlife) -> void:
	row = of
	region = in_region
	keeper = by
	name = String(row.id).to_pascal_case()
	centre = Vector2(row.x, row.z)
	_need = row.need
	_rng.seed = hash(row.id)
	position = Vector3(row.x, region.height(row.x, row.z), row.z)


func head_count() -> int:
	var n := 0
	for k: String in row.who:
		n += int(row.who[k])
	return n


func seen_from() -> float:
	var out := 0.0
	for k: String in row.who:
		out = maxf(out, Species.KINDS[k].seen)
	return out + float(row.roam)


static func within(hours: Variant, hour: float) -> bool:
	if hours == null:
		return false
	var from: float = hours[0]
	var to: float = hours[1]
	return (hour >= from and hour < to) if from < to else (hour >= from or hour < to)


func about(hour: float) -> bool:
	return not row.has("hours") or within(row.hours, hour)


# --- Coming and going ---------------------------------------------------------------------------

func wake() -> void:
	if awake:
		return
	awake = true
	_learn()
	_plan()
	var i := 0
	for k: String in row.who:
		for n in int(row.who[k]):
			i += 1
			if keeper.is_lost(row.id, i):
				continue
			var a := Animal.make(k, self, hash([row.id, i]))
			a.set_meta(&"number", i)
			var at := spot(_rng)
			if at == Vector3.INF:
				at = Vector3(centre.x, region.height(centre.x, centre.y), centre.y)
			a.top_level = true
			a.position = at
			add_child(a)
			animals.append(a)


func sleep() -> void:
	awake = false
	for a in animals:
		if is_instance_valid(a):
			a.queue_free()
	animals.clear()


## What the place offers, found out once.
func _learn() -> void:
	if _known:
		return
	_known = true
	var home := Vector2(row.x, row.z)
	if row.get("drinks", false):
		_water = region.bank_near(home.x, home.y, 4.0)
		var best := INF
		for r: float in [15.0, 30.0, 45.0, 60.0]:
			for i in 14:
				var p := home + Vector2.from_angle(TAU * i / 14.0) * r
				var h := region.habitat(p.x, p.y)
				if h.fresh > 0.5 and h.fresh < 5.0 and h.slope < 0.6 and r < best:
					best = r
					_water = p
		if best == INF:
			_water = Vector2.INF
	var thick := 0.35
	for i in 40:
		var p := home + Vector2.from_angle(_rng.randf() * TAU) * float(row.roam) * sqrt(_rng.randf()) * 1.3
		var h := region.habitat(p.x, p.y)
		if h.forest > thick and h.slope < 0.45 and not h.water:
			thick = h.forest
			_cover = p
	if _need in ["shallow", "bank"]:
		for i in 900:
			var p := home + Vector2.from_angle(_rng.randf() * TAU) * float(row.roam) * sqrt(_rng.randf())
			if _fits(p):
				_spots.append(p)
				if _spots.size() >= 40:
					break


func _fits(p: Vector2) -> bool:
	var h := region.habitat(p.x, p.y)
	if h.building < 2.5:
		return false
	match _need:
		"shallow": return h.water and h.depth > 0.03 and h.depth < 0.42
		"bank": return not h.water and minf(h.fresh, h.shore) < 2.2 and h.slope < 0.9
	return not h.water and h.slope < float(row.get("steep", 0.75))


## Can one of them go there?
## `spare` metres shallower than it could bear, to turn round in time.
func suits(at: Vector3, spare := 0.0) -> bool:
	if _need == "shallow":
		return region.water_over(at + Vector3.UP * (region.height(at.x, at.z) - at.y)) < 0.5 - spare
	# Frogs cross the shallows on the bottom.
	return region.water_over(Vector3(at.x, region.height(at.x, at.z), at.z)) < (0.05 if _need == "dry" else 0.8 - spare)


## Where the company is now, by the hour.
func _plan() -> void:
	var hour := fmod(Game.minutes / 60.0, 24.0)
	resting = within(row.get("sleeps"), hour)
	drinking = false
	keeping = row.has("vigil") and within(row.vigil.hours, hour)
	if keeping:
		resting = false
		centre = Vector2(row.vigil.at[0], row.vigil.at[1])
		return
	if _need != "dry":
		return
	var home := Vector2(row.x, row.z)
	if resting and _cover != Vector2.INF:
		centre = _cover
	elif _water != Vector2.INF and (within([11.5, 13.0], hour) or within([18.0, 19.0], hour)):
		centre = _water
		drinking = true
	else:
		# Its grazing drifts over the ground in the course of a day.
		var a := hour * 0.9 + float(hash(row.id) % 100)
		centre = home + Vector2(cos(a), sin(a * 0.7)) * float(row.roam) * 0.45


## A place for one of them to go to, or INF.
func spot(rng: RandomNumberGenerator) -> Vector3:
	if not _spots.is_empty():
		for i in 6:
			var s := _spots[rng.randi() % _spots.size()]
			if _open_above(s):
				return Vector3(s.x, region.height(s.x, s.y), s.y)
		return Vector3.INF
	var wide := (0.22 if resting or drinking else 0.5) * float(row.roam)
	if keeping:
		wide = float(row.vigil.wide)
	for i in 8:
		var p := centre + Vector2.from_angle(rng.randf() * TAU) * wide * sqrt(rng.randf())
		if _fits(p) and _open_above(p):
			return Vector3(p.x, region.height(p.x, p.y), p.y)
	return Vector3.INF


## Nothing built or grown over it: no landing stage, trunk or boulder.
func _open_above(p: Vector2) -> bool:
	var y := region.height(p.x, p.y)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 4.0, p.y), Vector3(p.x, y + 0.3, p.y), 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## How far outside its company an animal is; 0 when with them.
func astray(a: Animal) -> float:
	if not _spots.is_empty():
		return 0.0
	var wide := (0.3 if resting or drinking else 0.6) * float(row.roam)
	if keeping:
		wide = float(row.vigil.wide) + 2.0
	return maxf(0.0, Vector2(a.global_position.x, a.global_position.z).distance_to(centre) - wide)


## Somewhere the other way, for one that must leave.
func away(a: Animal, from: Vector3, far: float) -> Vector3:
	var here := Vector2(a.global_position.x, a.global_position.z)
	var off := (here - Vector2(from.x, from.z)).normalized()
	if off == Vector2.ZERO:
		off = Vector2.from_angle(a._rng.randf() * TAU)
	if not _spots.is_empty():
		var best := Vector3.INF
		var score := -INF
		for i in 12:
			var s := _spots[a._rng.randi() % _spots.size()]
			var gain := s.distance_to(Vector2(from.x, from.z)) - 0.25 * s.distance_to(here)
			if gain > score:
				score = gain
				best = Vector3(s.x, region.height(s.x, s.y), s.y)
		return best
	# Together, and not for ever farther from home.
	var home := Vector2(row.x, row.z)
	var pull := (home - here) / maxf(float(row.roam) * 2.0, 1.0)
	off = (off * 1.4 + (pull if pull.length() > 0.6 else Vector2.ZERO)).normalized()
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		for reach: float in [1.0, 0.6]:
			var p := here + off.rotated(turn + a._rng.randf_range(-0.2, 0.2)) * far * reach
			if _fits(p):
				return Vector3(p.x, region.height(p.x, p.y), p.y)
	return Vector3.INF


# --- Each frame ------------------------------------------------------------------------------------

func tend(delta: float, eye: Vector3) -> void:
	_alarmed -= delta
	_plan_in -= delta
	if _plan_in <= 0.0:
		_plan_in = 5.0
		_plan()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOKS
		_look_round()
	var i := 0
	while i < animals.size():
		var a := animals[i]
		if is_instance_valid(a) and not a.is_queued_for_deletion():
			a.tend(delta, eye.distance_to(a.global_position))
			i += 1
		else:
			animals.remove_at(i)


func _look_round() -> void:
	var player := region.level.player
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var loud := 0.5 if speed < 0.4 else (1.0 if speed < 4.6 else 1.5)
	var night := lerpf(0.65, 1.0, FoeMind.daylight())
	var at := player.global_position
	near_player = at.distance_to(Vector3(centre.x, at.y, centre.y)) < float(row.roam) + 30.0
	for a in animals:
		if not is_instance_valid(a) or a.state in [Animal.DEAD, Animal.FLY]:
			continue
		var here := a.global_position
		for f: Foe in keeper.hunters:
			if is_instance_valid(f) and not f.down and here.distance_to(f.global_position) < float(a.kind.beasts) * (1.5 if f.mind.fighting() else 1.0):
				a.startle(f.global_position, true)
				_spread(f.global_position, a, true)
				break
		var far := here.distance_to(at)
		var spook: float = float(a.kind.spook) * loud * night
		if far < spook:
			a.startle(at)
			_spread(at, a, false)
		elif speed < 0.4 and far < float(a.kind.get("curious", 0.0)) and _rng.randf() < 0.12:
			a.come_and_see(at)
		elif far < spook * 1.7 and a.calm() and _rng.randf() < 0.22:
			a.look_up(at)


## One has bolted: the rest look up, and most go too.
func _spread(at: Vector3, by: Animal, hunted: bool) -> void:
	if _alarmed > 0.0 or by.kind.startle in ["curls", "walks"] and not hunted:
		return
	_alarmed = 4.0
	for a in animals:
		if a != by and is_instance_valid(a) and a.global_position.distance_to(by.global_position) < 18.0:
			var late := _rng.randf_range(0.1, 0.7)
			get_tree().create_timer(late, false).timeout.connect(_go_too.bind(a, at, hunted))


func _go_too(a: Variant, at: Vector3, hunted: bool) -> void:
	if is_instance_valid(a) and not (a as Node).is_queued_for_deletion():
		a.startle(at, hunted)


## Is what frightened it still after it?
func pressed(a: Animal) -> bool:
	var player := region.level.player
	if a.global_position.distance_to(player.global_position) < float(a.kind.spook) * 1.2:
		a._fear = player.global_position
		return true
	for f: Foe in keeper.hunters:
		if is_instance_valid(f) and not f.down and a.global_position.distance_to(f.global_position) < float(a.kind.beasts) * 1.1:
			a._fear = f.global_position
			return true
	return false


func scatter(at: Vector3, by: Animal) -> void:
	_alarmed = 0.0
	_spread(at, by, true)


## All of them go up together.
func rise(from: Variant, within_seconds := 0.5) -> void:
	var to := spot(_rng)
	if to == Vector3.INF:
		return
	for a in animals:
		if is_instance_valid(a) and a.calm():
			var there := to + Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4))
			get_tree().create_timer(_rng.randf() * within_seconds, false).timeout.connect(func() -> void:
				if is_instance_valid(a) and a.calm():
					a.take_off(there))


func lost(a: Animal) -> void:
	keeper.lost(row.id, a.get_meta(&"number"))
