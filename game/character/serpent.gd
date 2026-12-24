## A serpent's body below the hips of somebody upright, and how it gets along.
##
## The hips are carried by the usual clips. From there a column goes down to the
## ground behind her, and the rest lies along the way she came: the front of the
## body weaves from side to side as it goes, and every part behind passes over the
## same ground. Standing still, it draws itself into a loose coil around her. It lies
## on whatever is under it, leaves the ground with a leap, and stretches out along
## the ground when she is down.
##
## It writes ordinary bone poses after the clip, so a body that is no longer animated
## keeps the last one. Build data: `serpent` in PeopleKit's builds.
class_name Serpent
extends RefCounted

const WORLD := 1  # collision layer, as in FootPlant
const BACK := 0.30  # metres behind the hips that the column meets the ground, on a figure of size 1
const TIGHTEST := 0.27  # metres of radius the body will bend to
const GRAIN := 0.03  # metres between remembered places
const PATIENCE := 0.35  # seconds of standing before it gathers
const TIP := 0.55  # metres of tail end that is held up
const LEAP := 1.6  # metres in one frame that are no movement but another place
const TWIST := 1.15  # radians she turns above it before it has to come round
const STEEP := 0.85  # metres up or down in one of its length
const BLOCKED := Vector2.INF

## Where it lies, for whoever needs to know: points in the world from the hips to the tip.
var line := PackedVector3Array()
## 0 gathers loosely, 1 closely, as in a fight.
var wary := 0.0
## Turns with her all of a piece, as on a stand being looked at.
var turntable := false

var _skeleton: Skeleton3D
var _first := 0
var _n := 0
var _step := 0.145  # rest distance of the bones, in the skeleton's units
var _long := 1.0  # what the sliders do to it
var _size := 1.0
var _girth: PackedFloat32Array
var _pelvis := -1
var _legs: Array[PackedInt32Array] = []
var _track := PackedVector2Array()  # the way it came, oldest first
var _high := PackedFloat32Array()  # of each bone above the world's zero
var _ground := PackedFloat32Array()
var _probed := PackedVector2Array()
var _phase := 0.0
var _weave := 0.0
var _still := 0.0
var _side := 1.0
var _rest_yaw := 0.0
var _floor := false  # there is ground to be felt here
var _facing := 0.0
var _stance := 0.0  # which way from the hips it reaches the ground
var _pace := 0.0
var _was := Vector3.INF
var _going := 0.0  # metres a second really travelled
var _clock := 0.0
var _chain := PackedVector2Array()  # how it lies, a bone's length at a time, from under her to the tip
var _links := PackedFloat32Array()  # how far each of those reaches over the ground
var _down := 0.0
var _thick := 1.0


func _init(skeleton: Skeleton3D, first: int, build: Dictionary) -> void:
	_skeleton = skeleton
	_first = first
	var s: Dictionary = build.serpent
	_n = s.bones
	_step = s.step
	_girth = s.girth
	_size = build.size
	_pelvis = skeleton.find_bone("pelvis")
	for side: String in ["_l", "_r"]:
		_legs.append(PackedInt32Array([skeleton.find_bone("thigh" + side), skeleton.find_bone("calf" + side), skeleton.find_bone("foot" + side)]))
	_high.resize(_n)
	_ground.resize(_n)
	_probed.resize(_n)


## `length` and `girth` against the body as it was modelled.
func measure(length: float, girth: float) -> void:
	_long = length
	_thick = girth
	_probed.fill(BLOCKED)


## Lies down in its coil at once, wherever the body stands now.
func settle() -> void:
	_was = Vector3.INF
	advance(0.0, 0.0)


func advance(delta: float, speed: float, airborne := false) -> void:
	var to_world := _skeleton.global_transform
	var size := to_world.basis.get_scale().y
	var here := to_world.origin
	var turned := to_world.basis.orthonormalized()
	var behind := _flat(turned.z).normalized()
	var across := Vector2(behind.y, -behind.x)
	var hips := to_world * _skeleton.get_bone_global_pose(_pelvis)
	var down := -hips.basis.y.normalized()
	var upright := clampf(-down.y * 1.4, 0.0, 1.0)
	var metre := size * _size  # of a figure of size 1, seen here
	_clock += delta
	_down = lerpf(_down, 1.0 - smoothstep(0.35, 0.75, -down.y), 1.0 - exp(-9.0 * delta)) if delta > 0.0 else 1.0 - smoothstep(0.35, 0.75, -down.y)

	# What really happened since the last time: walked, carried, or put somewhere else.
	var moved := here - _was if _was.is_finite() else Vector3.INF
	_was = here
	var afresh := not moved.is_finite() or moved.length() > maxf(LEAP, speed * delta * 3.0)
	var gone := Vector2.ZERO if afresh else _flat(moved)
	if delta > 0.0:
		_going = lerpf(_going, gone.length() / delta, 1.0 - exp(-9.0 * delta))
	if afresh:
		_going = 0.0
	if turntable and not afresh:
		var by := angle_difference(_facing, behind.angle())
		for i in _track.size():
			_track[i] = _flat(here) + (_track[i] - _flat(here)).rotated(by)
		_rest_yaw += by
		_stance += by
	_facing = behind.angle()
	if afresh:
		pass
	elif speed < 0.1 and gone.length() > 0.0004:  # on a boat or a cart it comes along
		_shift(gone)
	elif speed > 0.25 and _going < speed * 0.3:  # walking on the spot, as in the creator
		_shift(behind * speed * delta)
		gone = -behind * speed * delta
	var pace := gone.length() / delta if delta > 0.0 else 0.0

	# The front of the body weaves; the rest comes after it.
	var wave := lerpf(1.25, 2.2, clampf((speed - 1.5) / 5.5, 0.0, 1.0)) * metre
	_phase = fposmod(_phase + gone.length() / wave * TAU, TAU)
	_weave = lerpf(_weave, clampf(pace / 1.6, 0.0, 1.0) * lerpf(0.135, 0.17, clampf(speed / 7.0, 0.0, 1.0)), 1.0 - exp(-5.0 * delta))
	var flat_down := _flat(down)
	_pace = 0.0 if afresh else lerpf(_pace, minf(pace, 5.0), 1.0 - exp(-7.0 * delta))
	# Down to the ground in line with how it lies there, as far as she can twist above it.
	var off := _side * 0.6
	if not afresh:
		var next := (_chain[2] - _flat(hips.origin)).angle()
		off = clampf(angle_difference(behind.angle(), _stance) + angle_difference(_stance, next) * (1.0 - exp(-12.0 * delta)), -TWIST, TWIST)
	_stance = behind.angle() + off
	var trail := Vector2.from_angle(_stance)
	var foot := _flat(hips.origin) + trail * (BACK + 0.035 * _pace) * metre * upright + flat_down * 0.40 * metre
	var base := foot + across * sin(_phase) * _weave * metre
	var pitch := _step * _long * size
	if afresh:
		_links.resize(_n)
		_links.fill(pitch)
		_rest_yaw = behind.angle()
		_lay(base, _coil(behind, _n, pitch, metre, flat_down))
	else:
		_follow(base, trail, pitch / (TIGHTEST * metre), gone.length() * 1.3 + 2.5 * delta)

	# Down to the ground, and along it.
	var level := here.y
	var radius := _radius(0.5) * size
	if afresh:
		_ground.fill(level)
		_high.fill(level + radius)
		_probed.fill(BLOCKED)
	var lead := (_chain[2] - _chain[0]).normalized()
	var lies := Vector3(base.x, _high[_contact()], base.y)
	var fall := hips.origin.distance_to(lies)
	var bend := PackedVector3Array([hips.origin, hips.origin + down * fall * 0.52, lies - Vector3(lead.x, 0.0, lead.y) * fall * lerpf(0.42, 0.30, _down), lies])
	var column := PackedVector3Array()
	var arc := PackedFloat32Array([0.0])
	for i in 15:
		column.append(bend[0].bezier_interpolate(bend[1], bend[2], bend[3], i / 14.0))
		if i:
			arc.append(arc[-1] + column[i].distance_to(column[i - 1]))
	var tall := arc[-1]
	var at := PackedVector3Array()
	at.resize(_n)
	var grounded := 0
	for i in _n:
		var s := i * pitch
		if s < tall:
			grounded = i + 1
			var k := arc.bsearch(s, false) - 1
			at[i] = column[k].lerp(column[k + 1], (s - arc[k]) / maxf(arc[k + 1] - arc[k], 0.0001))

	# Standing still it gathers; lying down it straightens.
	_still = 0.0 if speed > 0.2 or airborne else _still + delta
	if (_still > PATIENCE or _down > 0.4) and not afresh and delta > 0.0:
		_gather(delta, behind, metre, pitch, flat_down)
	var reach := 0.0
	for i in range(grounded, _n):
		var lies_at := _along(i * pitch - tall, pitch)
		at[i] = Vector3(lies_at.x, 0.0, lies_at.y)
	_heights(at, grounded, level, size, pitch, airborne, delta, afresh)
	# The end of the tail is held up, and never quite at rest.
	var lift := lerpf(0.17, 0.05, clampf(speed / 3.0, 0.0, 1.0)) * (1.0 - _down) * metre
	for i in range(grounded, _n):
		reach = 1.0 - (_n - 1 - i) * pitch / (TIP * metre)
		at[i].y = _high[i]
		if reach > 0.0:
			var t := reach * reach
			at[i].y += lift * t * (1.0 + 0.25 * sin(_clock * 1.3))
			at[i] += Vector3(across.x, 0.0, across.y) * sin(_clock * 0.9 + 1.7) * 0.05 * metre * t * (1.0 - _down)
			at[i] = at[i - 1] + (at[i] - at[i - 1]).normalized() * pitch
	_ease(at, mini(grounded + 8, _n - 2), pitch, TIGHTEST * metre)
	line = at
	_pose(at, to_world, turned.z, Vector3(trail.x, 0.0, trail.y), grounded)


# --- The way it lies -------------------------------------------------------------------------

static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _radius(at: float) -> float:
	return _girth[clampi(int(at * _girth.size()), 0, _girth.size() - 1)] * 0.90 * _thick


func _contact() -> int:
	return clampi(int(1.05 * _size / (_step * _long)), 0, _n - 1)


func _shift(by: Vector2) -> void:
	for i in _track.size():
		_track[i] += by
	_probed.fill(BLOCKED)


## The front has gone to `base`. Going forward it leaves a longer way behind it, going
## back it slides along the way it lies on. What the way cannot explain, a step aside or
## a turn on the spot, drags the body after it. No bend gets tighter than `most` radians,
## and no part goes further than `quick` at once.
func _follow(base: Vector2, trail: Vector2, most: float, quick: float) -> void:
	var t := (_chain[1] - _chain[0]).normalized()
	var on := (_chain[0] - base).dot(t)
	if on > 0.0:
		if _track[-1].distance_to(base) > GRAIN:
			_track.append(base)
	else:
		while _track.size() > 2 and on < 0.0:
			on += _track[-1].distance_to(_track[-2])
			if on < 0.0 or (_track[-1] - base).dot(t) < 0.0:
				_track.remove_at(_track.size() - 1)
	var n := _chain.size()
	var next := PackedVector2Array([base])
	var from := base
	var i := _track.size() - 1
	var way := trail
	var dragged := false
	for k in range(1, n):
		var link := _links[k - 1]
		while i > 0 and from.distance_to(_track[i]) < link:
			i -= 1
		var to := _track[i]
		var far := from.distance_to(to)
		if far > link and i < _track.size() - 1:  # where the way leaves a circle one link wide
			var near := _track[i + 1]
			var d := to - near
			var e := near - from
			var b := e.dot(d)
			var a := d.length_squared()
			var c := e.length_squared() - link * link
			if c <= 0.0 and a > 0.0:
				to = near + d * clampf((-b + sqrt(maxf(b * b - a * c, 0.0))) / a, 0.0, 1.0)
		elif far < link:  # beyond the end of what is remembered
			to = from + way * link
		if to.distance_to(_chain[k]) > quick:
			to = _chain[k] + (to - _chain[k]).limit_length(quick)
			dragged = true
		var turn := way.angle_to(to - from)
		var limit := most * (1.5 if k == 1 else 1.0)
		if absf(turn) > limit:
			turn = clampf(turn, -limit, limit)
			dragged = true
		way = way.rotated(turn)
		to = from + way * link
		next.append(to)
		from = to
	_chain = next
	if dragged:
		_track = _chain.duplicate()
		_track.reverse()
	elif _track.size() > 420:
		_track = _track.slice(140)


func _along(s: float, pitch: float) -> Vector2:
	var k := clampi(int(s / pitch), 0, _chain.size() - 2)
	return _chain[k].lerp(_chain[k + 1], s / pitch - k)


## Angles of a resting body from the front to the tip: a coil beside her, or a long
## easy curve for somebody lying down.
func _coil(behind: Vector2, n: int, pitch: float, metre: float, flat_down: Vector2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if _down > 0.4 and flat_down.length() > 0.2:
		for i in n:
			out.append(flat_down.angle() + 0.55 * _side * sin(i * 0.33))
		return out
	var a := _rest_yaw + _side * 0.6
	var inner := lerpf(0.40, 0.35, wary) * metre
	var outer := lerpf(0.66, 0.50, wary) * metre
	for i in n:
		out.append(a)
		a -= _side * pitch / lerpf(inner, outer, minf(1.0, float(i) / n * 1.15))
	return out


func _lay(base: Vector2, angles: PackedFloat32Array) -> void:
	_chain = PackedVector2Array([base])
	for i in angles.size():
		_chain.append(_chain[-1] + Vector2.from_angle(angles[i]) * _links[i])
	_track = _chain.duplicate()
	_track.reverse()


## Turns every part a little toward where it would rest. No part outruns `quick`.
func _gather(delta: float, behind: Vector2, metre: float, pitch: float, flat_down: Vector2) -> void:
	if absf(angle_difference(_rest_yaw, behind.angle())) > 0.55:
		_rest_yaw = behind.angle()
	var n := _chain.size() - 1
	var now := PackedFloat32Array()
	for i in n:
		var a := (_chain[i + 1] - _chain[i]).angle()
		now.append(a if i == 0 else now[-1] + angle_difference(now[-1], a))
	# Whichever way round is nearer to how it lies already.
	if _still - delta <= PATIENCE and _down < 0.4:
		var bent := now[-1] - now[0]
		_side = -signf(bent) if absf(bent) > 0.5 else _side
	var want := _coil(behind, n, pitch, metre, flat_down)
	var start := angle_difference(now[0], want[0]) + now[0] - want[0]
	var off := 0.0
	var swing := 0.0  # how fast the tip would go
	for i in n:
		want[i] += start
		off = maxf(off, absf(want[i] - now[i]))
		swing += absf(want[i] - now[i]) * pitch
	if off < 0.03:
		return
	var hurry := maxf(wary, _down)
	var share := minf(1.0 - exp(-lerpf(1.5, 3.2, hurry) * delta), lerpf(1.5, 3.4, hurry) * delta / maxf(swing, 0.001))
	var next := PackedVector2Array([_chain[0]])
	var most := pitch / (TIGHTEST * metre)
	for i in n:
		var a := now[i] + (want[i] - now[i]) * share
		if i:
			var last := (next[-1] - next[-2]).angle()
			a = last + clampf(angle_difference(last, a), -most, most)
		next.append(_kept_out(next[-1], next[-1] + Vector2.from_angle(a) * _links[i], i))
	_chain = next
	_track = next.duplicate()
	_track.reverse()


## A wall turns the body aside.
func _kept_out(from: Vector2, to: Vector2, i: int) -> Vector2:
	var world := _skeleton.get_world_3d()
	if world == null or from.distance_squared_to(to) < 0.0001:
		return to
	var y := _high[mini(_contact() + i, _n - 1)] + 0.24  # over a step, not over a wall
	var on := (to - from).normalized() * 0.14
	var ray := PhysicsRayQueryParameters3D.create(Vector3(from.x, y, from.y), Vector3(to.x + on.x, y, to.y + on.y), WORLD)
	var hit := world.direct_space_state.intersect_ray(ray)
	if hit.is_empty() or absf((hit.normal as Vector3).y) > 0.5:
		return to
	var n := _flat(hit.normal).normalized()
	var along := Vector2(-n.y, n.x)
	if along.dot(to - from) < 0.0:
		along = -along
	return from + (along + n * 0.25).normalized() * from.distance_to(to)


## Opens every bend that is too tight, most of all where the column meets the ground.
func _ease(at: PackedVector3Array, last: int, pitch: float, tightest: float) -> void:
	var most := pitch / tightest
	for turn in 6:
		var done := true
		for i in range(2, last):
			var a := at[i] - at[i - 1]
			var b := at[i + 1] - at[i]
			if a.angle_to(b) > most:
				var to := (at[i - 1] + at[i + 1]) * 0.5
				at[i] = at[i].lerp(Vector3(to.x, maxf(to.y, at[i].y), to.z), 0.45)
				done = false
		if done:
			return


# --- Up and down ------------------------------------------------------------------------------

func _heights(at: PackedVector3Array, grounded: int, level: float, size: float, pitch: float, airborne: bool, delta: float, afresh: bool) -> void:
	var world := _skeleton.get_world_3d()
	var space := world.direct_space_state if world else null
	var n := at.size()
	var near := level
	var reach := 0.55 * size
	_floor = _floor and not afresh
	var want := PackedFloat32Array()
	want.resize(n)
	var first := mini(_contact(), grounded)
	for i in range(first, n):
		var p := Vector2(at[i].x, at[i].z) if i >= grounded else _chain[0]
		if space and (_probed[i] == BLOCKED or _probed[i].distance_squared_to(p) > 0.0001 or absf(_ground[i] - near) > reach):
			_probed[i] = p
			var from := maxf(near, _ground[i] if absf(_ground[i] - near) < reach else near)
			var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, from + reach, p.y), Vector3(p.x, near - 1.3 * size, p.y), WORLD)
			var hit := space.intersect_ray(ray)
			if hit and (hit.normal as Vector3).y > 0.4:
				_ground[i] = hit.position.y
				_floor = true
			else:  # over an edge it hangs; where there is nothing at all, she stands on her own level
				_ground[i] = near - 0.25 * size if _floor else level
		near = _ground[i]
		var r := _girth[i] * 0.90 * size * _thick
		want[i] = _ground[i] + r
		if airborne:  # the part nearest to her leaves the ground first
			want[i] = maxf(want[i], level + r - pow(maxf(0.0, (i - first) * pitch), 1.3) * 0.55)
	if not airborne:  # she is up the next step before it is
		want[first] = maxf(want[first], (minf(level, want[first] + 0.3 * size) + _girth[first] * 0.90 * size * _thick + want[first + 1]) * 0.5)
	# A body bridges the edge of a step instead of folding round it.
	for over: int in [3, 2, 1, 1]:
		var span := want.duplicate()
		for i in range(first + 1, n - 1):
			var d := mini(over, mini(i - first, n - 1 - i))
			want[i] = maxf(want[i], (span[i - d] + span[i + d]) * 0.5 - 0.008 * d)
	for i in range(first + 1, n):
		want[i] = maxf(want[i], want[i - 1] - STEEP * pitch)
	for i in range(n - 2, first - 1, -1):
		want[i] = maxf(want[i], want[i + 1] - STEEP * pitch)
	# Where it crosses itself, the part in front goes over.
	for i in range(grounded, n - 5):
		for j in range(i + 5, n):
			var both := (_girth[i] + _girth[j]) * 0.92 * size * _thick
			var d := Vector2(at[i].x - at[j].x, at[i].z - at[j].z).length_squared()
			if d < both * both:
				want[i] = maxf(want[i], want[j] + sqrt(both * both - d))
	for i in range(first, n):
		if i > first:  # what it climbs it does not cover
			var climb := minf(absf(_high[i] - _high[i - 1]), pitch * 0.85)
			var k := maxi(i - grounded, 0)
			_links[k] = lerpf(_links[k], sqrt(pitch * pitch - climb * climb), 1.0 if afresh else 1.0 - exp(-5.0 * delta))
		_high[i] = want[i] if afresh or delta <= 0.0 else maxf(lerpf(_high[i], want[i], 1.0 - exp(-(22.0 if want[i] > _high[i] else 13.0) * delta)), want[i] - 0.07)


# --- Bones ----------------------------------------------------------------------------------------

func _pose(at: PackedVector3Array, to_world: Transform3D, spine: Vector3, trail: Vector3, grounded: int) -> void:
	var home := to_world.affine_inverse()
	var spin := home.basis.orthonormalized()
	for i in _n:
		var way := at[mini(i + 1, _n - 1)] - at[maxi(i - 1, 0)]
		if i == 0:
			way = -(to_world.basis * _skeleton.get_bone_global_pose(_pelvis).basis.y).normalized() * 0.5 + (at[1] - at[0]).normalized() * 0.5
		way = way.normalized()
		var level := Vector3(way.x, 0.0, way.z)
		var out := Vector3.UP * level.length()
		if i < grounded:
			var back := spine.slerp(trail, float(i) / grounded)
			out = Vector3.UP * maxf(0.0, way.dot(back)) - back * way.y
		else:
			out -= level.normalized() * way.y
		if _down > 0.0 and i < grounded:  # lying on her back, so does it
			var z: Vector3 = (to_world.basis * _skeleton.get_bone_global_pose(_pelvis).basis.z).normalized()
			out = out.lerp(z, _down * (1.0 - float(i) / grounded))
		out = (out - way * out.dot(way)).normalized()
		var b := Basis(way.cross(out) * -1.0, -way, out)
		_skeleton.set_bone_pose_position(_first + i, home * at[i])
		_skeleton.set_bone_pose_rotation(_first + i, (spin * b).get_rotation_quaternion())
	# There are no legs. What hangs from these bones, a skirt, follows the column.
	var pitch := _step * _long
	for leg in _legs:
		for k in 2:
			var bone := leg[k]
			var length := _skeleton.get_bone_rest(leg[k + 1]).origin.length()
			var s0 := (0.0 if k == 0 else _skeleton.get_bone_rest(leg[1]).origin.length()) / pitch
			var s1 := s0 + length / pitch
			var a := at[mini(int(s0), _n - 2)].lerp(at[mini(int(s0) + 1, _n - 1)], s0 - int(s0))
			var b := at[mini(int(s1), _n - 2)].lerp(at[mini(int(s1) + 1, _n - 1)], s1 - int(s1))
			var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.orthonormalized()
			var want := (parent.inverse() * (home.basis * (b - a))).normalized()
			var rest := _skeleton.get_bone_rest(leg[k + 1]).origin.normalized()
			_skeleton.set_bone_pose_rotation(bone, Quaternion(rest, want) if rest.dot(want) < 0.9999 else Quaternion.IDENTITY)


## The bind that carries the modelled skin of bone `i` onto this figure.
func bind(i: int, figure: Dictionary, root: Vector3) -> Transform3D:
	var hips: Basis = figure.stretch[_pelvis]
	var t := clampf(float(i) / 4.0, 0.0, 1.0)
	var s := Basis.from_scale(Vector3(lerpf(hips.x.x, _thick, t), _long if i else lerpf(1.0, _long, 0.5), lerpf(hips.z.z, _thick, t)))
	return Transform3D(s, s * -(root - Vector3(0.0, i * _step, 0.0)))
