## One peaceful animal. Its Herd decides where the company goes; the animal
## looks after itself: grazing, looking up, keeping clear of people, and getting
## away from hunters. Its side is PREY, so beasts hunt it and it pays nothing.
class_name Animal
extends Node3D

enum { QUIET, WALK, WARY, FLEE, CLOSED, FLY, DEAD }

const LIES := 70.0  # seconds a body stays

var id := ""
var kind: Dictionary
var herd: Herd
var region: GreaterBellhaven
var model: CreatureModel
var state := QUIET
var health := 1.0
var yaw := 0.0
var _rng := RandomNumberGenerator.new()
var _goal := Vector3.INF
var _left := 0.0        # seconds more of what it is doing
var _speed := 0.0
var _from := Vector3.ZERO  # of a flight
var _along := 0.0
var _climb := 0.0
var _round := Vector3.ZERO  # how far a skimmer's way bends out over the water
var _struck := 0.0
var _tired := 0.0  # seconds of running in its legs
var _lean := Basis.IDENTITY
var _lean_in := 0.0
var _way_in := 0.0
var _way := Vector3.ZERO
var _fear := Vector3.ZERO
var _voice: AudioStreamPlayer3D
var _solid: AnimatableBody3D
var _toll_in := 0.0


static func make(id_: String, of: Herd, dice: int) -> Animal:
	var a := Animal.new()
	a.id = id_
	a.kind = Species.KINDS[id_]
	a.herd = of
	a.region = of.region
	a._rng.seed = dice
	return a


func _ready() -> void:
	name = id.to_pascal_case()
	health = kind.health
	model = CreatureModel.make(id)
	var size: Vector2 = kind.size
	model.scale = Vector3.ONE * _rng.randf_range(size.x, size.y)
	add_child(model)
	model.tell(&"own", Color(_rng.randf_range(0.86, 1.12), _rng.randf_range(0.88, 1.06), _rng.randf_range(0.86, 1.06)))
	for it in model.meshes:
		it.visibility_range_end = kind.seen
		it.visibility_range_end_margin = 6.0
	yaw = _rng.randf() * TAU
	rotation.y = yaw
	model.show_clip("idle", 0.0, 1.0, _rng.randf() * 3.0)
	_left = _rng.randf_range(0.0, 6.0)
	_toll_in = _rng.randf_range(2.0, 14.0)
	if kind.has("solid"):
		_stand_in_the_way()
	if kind.has("hums"):
		var hum := AudioStreamPlayer3D.new()
		hum.stream = CreatureSounds.of(kind.hums)
		hum.max_distance = 26.0
		hum.unit_size = 2.5
		hum.volume_db = -12.0
		add_child(hum)
		hum.play()
	add_to_group(Fighter.GROUP)
	add_to_group(&"wildlife")


## Too big to walk through: a body along its length.
func _stand_in_the_way() -> void:
	_solid = AnimatableBody3D.new()
	_solid.sync_to_physics = false
	_solid.collision_layer = 2
	_solid.collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = kind.solid
	capsule.height = maxf(float(kind.solid) * 3.4, float(kind.solid) * 2.0)
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.rotation.x = PI * 0.5
	shape.position.y = capsule.radius
	_solid.add_child(shape)
	add_child(_solid)


func _pace(which: String) -> float:
	return float(model.facts[which]) * model.scale.x


# --- Each frame, from Herd -------------------------------------------------------------------

## `far`: metres from the viewer.
func tend(delta: float, far: float) -> void:
	_left -= delta
	_tired = clampf(_tired + (delta if state == FLEE else -delta * 0.4), 0.0, 14.0)
	if _struck > 0.0:
		_struck = maxf(0.0, _struck - delta * 5.0)
		model.tell(&"struck", _struck)
	match state:
		QUIET, WARY, CLOSED: _stay(delta)
		WALK: _walk(delta, _pace("walk"))
		FLEE: _walk(delta, _pace("run") * lerpf(1.0, 0.72, clampf((_tired - 5.0) / 5.0, 0.0, 1.0)))
		FLY: _fly(delta)
		DEAD: _lie(delta)
	if state != FLY:
		_stand(delta, far)
	if kind.has("rings"):
		_toll(delta)
	model.advance(delta, 0.0 if far < 28.0 else (0.05 if far < 60.0 else 0.11))


## The bell it carries: now and then as it goes, and at dusk, standing, in turn.
func _toll(delta: float) -> void:
	_toll_in -= delta
	if _toll_in > 0.0 or state == DEAD:
		return
	var vigil := herd.keeping and state != WALK
	if vigil or (state == WALK and _rng.randf() < 0.5):
		say(kind.rings, 1.0 if vigil else 0.35)
	_toll_in = _rng.randf_range(5.0, 9.0) if vigil else _rng.randf_range(9.0, 26.0)


func _stay(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, delta * 3.0))
	if _left > 0.0:
		return
	if state == CLOSED:
		state = QUIET
	if state == WARY:
		state = QUIET
	if herd.resting:
		model.show_clip("lie", 1.0)
		_left = _rng.randf_range(20.0, 50.0)
		if herd.astray(self) > 7.0:
			_set_out(herd.spot(_rng))
		return
	if herd.keeping and herd.astray(self) <= 1.0:
		model.show_clip("idle", 1.0)
		_left = _rng.randf_range(8.0, 20.0)
		return
	if herd.astray(self) > 1.0 or _rng.randf() < 0.34:
		_set_out(herd.spot(_rng))
		return
	if kind.has("restless") and _rng.randf() < float(kind.restless) * 4.0:
		if kind.get("flock", false):
			herd.rise(null, _rng.randf_range(0.4, 0.8))
		else:
			take_off(herd.spot(_rng))
		return
	model.show_clip(_pastime(), 0.5)
	_left = _rng.randf_range(3.5, 11.0)


func _pastime() -> String:
	if herd.drinking:
		return "graze"
	var all := 0.0
	for w: float in kind.doing.values():
		all += w
	var roll := _rng.randf() * all
	for clip: String in kind.doing:
		roll -= float(kind.doing[clip])
		if roll <= 0.0:
			return clip
	return "idle"


func _set_out(to: Vector3) -> void:
	if to == Vector3.INF:
		_left = 3.0
		return
	_goal = to
	state = WALK
	_left = 30.0
	model.show_clip("walk", 0.3)


func _walk(delta: float, pace: float) -> void:
	_speed = move_toward(_speed, pace, delta * pace * 2.5)
	var to := _goal - global_position
	to.y = 0.0
	if to.length() < maxf(0.25, _speed * 0.12) or _left <= 0.0:
		_arrive()
		return
	_way_in -= delta
	if _way_in <= 0.0:
		_way_in = 0.2
		_way = _clear(to.normalized())
	if _way == Vector3.ZERO:
		_arrive()
		return
	yaw = atan2(-_way.x, -_way.z)
	rotation.y = rotate_toward(rotation.y, yaw, delta * (7.0 if state == FLEE else 2.6))
	var step := -global_basis.z
	step.y = 0.0
	var next := global_position + step.normalized() * _speed * delta
	if herd.suits(next) or not herd.suits(global_position):  # else it turns on the spot
		global_position = next
	model.set_speed(_speed / maxf(pace, 0.01) if state == FLEE else 1.0)


func _arrive() -> void:
	_speed = 0.0
	if state == FLEE:
		if herd.pressed(self):
			flee(_fear)
			if state == FLEE:
				return
		state = WARY
		yaw = _yaw_to(_fear)
		model.show_clip("look", 0.4)
		_left = _rng.randf_range(3.0, 6.0)
		return
	state = QUIET
	_left = 0.0
	model.show_clip("idle", 0.4)


## A way round trunks, walls and water; ZERO if there is none.
func _clear(ahead: Vector3) -> Vector3:
	var out := maxf(0.8, _speed * 0.5)
	var solid := herd.near_player
	for angle: float in [0.0, 32.0, -32.0, 70.0, -70.0, 115.0, -115.0]:
		var v := ahead.rotated(Vector3.UP, deg_to_rad(angle))
		var there := global_position + v * out
		var y := region.height(there.x, there.z)
		if absf(y - global_position.y) > out * 1.3 + 0.2 or not herd.suits(there):
			continue
		if y < global_position.y and not herd.suits(there, 0.2):
			continue
		if solid:
			var from := global_position + Vector3.UP * maxf(0.25, float(kind.height) * 0.5)
			var ray := PhysicsRayQueryParameters3D.create(from, from + v * (out + float(kind.radius)), 1)
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				continue
		return v
	return Vector3.ZERO


func _stand(delta: float, far: float) -> void:
	global_position.y = region.height(global_position.x, global_position.z)
	_lean_in -= delta
	if _lean_in <= 0.0:
		_lean_in = 0.08 if far < 30.0 else 0.35
		var long := maxf(0.2, float(kind.radius) * 2.6)
		_lean = Basis(Vector3.UP, -rotation.y) * CreatureModel.lean(region, global_position, rotation.y, long, long * 0.6, 0.5 if float(kind.height) < 0.7 else 0.24)
	model.basis = Basis(model.basis.get_rotation_quaternion().slerp(_lean.get_rotation_quaternion(), minf(1.0, delta * 7.0))).scaled(model.scale)


func _yaw_to(at: Vector3) -> float:
	var to := at - global_position
	return atan2(-to.x, -to.z)


# --- Alarm ------------------------------------------------------------------------------------

## Something stands quite still over there, and may be interesting, or warm.
func come_and_see(at: Vector3) -> void:
	if state != QUIET or herd.resting:
		return
	var off := global_position - at
	off.y = 0.0
	var to := at + off.normalized().rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7)) * maxf(float(kind.spook) * 0.5 + 0.8, 1.4)
	to.y = region.height(to.x, to.z)
	if off.length() < 2.2:
		yaw = _yaw_to(at)
		model.show_clip("look" if _rng.randf() < 0.5 else "idle", 0.4)
		_left = _rng.randf_range(2.0, 5.0)
	elif herd.suits(to):
		_set_out(to)


func calm() -> bool:
	return state in [QUIET, WALK]


func look_up(at: Vector3) -> void:
	if not calm() or herd.resting:
		return
	state = WARY
	yaw = _yaw_to(at)
	_speed = 0.0
	model.show_clip("look" if kind.startle != "curls" else "idle", 0.25)
	_left = _rng.randf_range(2.0, 4.0)


## Something is too close, at `at`.
func startle(at: Vector3, hunted := false) -> void:
	if state in [DEAD, FLY]:
		return
	_fear = at
	match String(kind.startle):
		"curls":
			if state != CLOSED:
				state = CLOSED
				_speed = 0.0
				model.show_clip("look", 0.18)
			_left = _rng.randf_range(4.0, 7.0)
		"flies":
			take_off(herd.away(self, at, kind.far))
		"walks":
			if hunted:
				flee(at)
			elif state != WALK:
				_set_out(herd.away(self, at, 9.0))
		_:
			if state != FLEE:
				if kind.has("call"):
					say(kind.call)
				flee(at)


func flee(at: Vector3) -> void:
	_fear = at
	var to := herd.away(self, at, kind.far)
	if to == Vector3.INF:
		state = WARY
		_left = 1.0
		return
	_goal = to
	state = FLEE
	_left = 9.0
	_way_in = 0.0
	model.show_clip("run", 0.12)


## `loud`: 1 carries across a valley when the sound is a bell.
func say(sound: String, loud := 0.0) -> void:
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		add_child(_voice)
	_voice.stream = CreatureSounds.of(sound)
	_voice.pitch_scale = _rng.randf_range(0.9, 1.12) if loud == 0.0 else 0.92 + 0.16 * fposmod(float(_rng.seed) * 0.618, 1.0)
	_voice.volume_db = -6.0 if loud == 0.0 else lerpf(-14.0, 0.0, loud)
	_voice.max_distance = 60.0 if loud == 0.0 else lerpf(60.0, 320.0, loud)
	_voice.unit_size = 5.0 if loud == 0.0 else lerpf(5.0, 22.0, loud)
	_voice.play()


# --- Flight -----------------------------------------------------------------------------------

func take_off(to: Vector3) -> void:
	if to == Vector3.INF or state == FLY or not model.has("fly"):
		return
	state = FLY
	_from = global_position
	_goal = to
	_goal.y = _floor(to.x, to.z)
	_along = 0.0
	if kind.get("skims", false):
		_round = _out_over_water()
	_climb = float(kind.cruise) * _rng.randf_range(0.8, 1.25)
	_speed = 0.0
	model.basis = Basis.IDENTITY.scaled(model.scale)
	model.show_clip("takeoff", 0.08, 1.0, 0.0)
	if kind.has("call"):
		say(kind.call)


## From one bit of shore to the next by way of the open water.
func _out_over_water() -> Vector3:
	var middle := (_from + _goal) * 0.5
	var best := Vector3.ZERO
	var deepest := 0.25
	for i in 12:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
		for out: float in [10.0, 18.0, 28.0]:
			var at := middle + way * out
			at.y = region.height(at.x, at.z)
			var deep := region.water_over(at)
			if deep > deepest + 0.05:
				deepest = deep
				best = way * out
	return best


## What a flight must clear: the ground, or for one that skims, the water.
func _floor(x: float, z: float) -> float:
	var y := region.height(x, z)
	return y + maxf(0.0, region.water_over(Vector3(x, y, z))) if kind.get("skims", false) else y


## An arc from place to place, clear of the ground all the way.
func _fly(delta: float) -> void:
	var span := maxf(4.0, Vector2(_goal.x - _from.x, _goal.z - _from.z).length() + _round.length() * 1.6)
	var cruise := _pace("run")
	_speed = move_toward(_speed, cruise * (0.35 if _along > 0.88 else 1.0), delta * cruise * 1.4)
	_along = minf(1.0, _along + _speed * delta / span)
	if model.clip == "takeoff" and model.finished():
		model.show_clip("fly", 0.1)
	elif model.clip in ["fly", "glide"]:
		# Beats on the way up and to land, and rests its wings between.
		var glides := _along > 0.35 and _along < 0.85 and sin(_along * span * 0.35 + float(_rng.seed % 7)) > 0.1
		model.show_clip("glide" if glides and id != "mossgrouse" else "fly", 0.3)
	var flat := _from.lerp(_goal, _along) + _round * sin(PI * _along)
	var arc := sin(PI * clampf(pow(_along, 0.75), 0.0, 1.0)) * _climb
	var ground := _floor(flat.x, flat.z)
	if kind.get("skims", false):
		arc = minf(arc + 0.10, 0.22)  # one pair of wings above the water, one in it
	var y := maxf(lerpf(_from.y, _goal.y, _along) + arc, ground + minf(arc, 2.0))
	# Over a brink it glides out instead of dropping.
	y = maxf(ground, move_toward(global_position.y, y, delta * cruise * 0.9))
	var at := Vector3(flat.x, y, flat.z)
	var went := at - global_position
	global_position = at
	if went.length() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(-went.x, -went.z), minf(1.0, delta * 6.0))
		model.rotation.x = lerpf(model.rotation.x, clampf(atan2(went.y, Vector2(went.x, went.z).length()), -0.6, 0.6), minf(1.0, delta * 5.0))
	if _along >= 1.0 and global_position.y < ground + 0.1:
		state = QUIET
		yaw = rotation.y
		_speed = 0.0
		_left = _rng.randf_range(2.0, 5.0)
		model.show_clip("idle", 0.2)


# --- Being hit (see Fighter) --------------------------------------------------------------------

func blow_side() -> int:
	return Sides.NEUTRAL if kind.get("unhunted", false) else Sides.PREY


func blow_open() -> bool:
	return state != DEAD and state != FLY


func blow_radius() -> float:
	return kind.radius


func blow_height() -> float:
	return minf(1.4, float(kind.height) * 0.6)


func blow_material() -> String:
	return "flesh"


func take_blow(blow: Dictionary) -> String:
	if state == DEAD or state == FLY:
		return ""
	health -= float(blow.damage)
	_struck = 1.0
	var by: Node3D = blow.by
	if health <= 0.0:
		_fall()
	elif kind.startle == "curls":
		startle(by.global_position)
	else:
		if kind.startle == "flies":
			take_off(herd.away(self, by.global_position, kind.far))
		else:
			flee(by.global_position)
	herd.scatter(by.global_position, self)
	return "hit"


func _fall() -> void:
	state = DEAD
	_left = LIES
	_speed = 0.0
	model.show_clip("die", 0.08, 1.0, 0.0)
	if _solid:
		_solid.collision_layer = 0
	herd.lost(self)


func _lie(delta: float) -> void:
	if _left < 0.0:
		model.position.y -= delta * 0.15
		if model.position.y < -1.2:
			queue_free()
