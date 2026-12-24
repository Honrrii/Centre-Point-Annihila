## A pair of wings on somebody's back. They are for looks: nothing here moves the body,
## slows a fall or reaches anyone.
##
## Every flight feather is a bone, so a wing folds as a bird's does, by sliding its
## feathers over one another. `open` runs from 0, laid along the back, to 1, spread.
## Folded at rest and breathing, loosened at a run, half raised in a fight, spread in a
## leap; lying down they lie flat. They stay in when walls are near and never go
## through the ground they hang over.
##
## It writes ordinary bone poses after the clip. The frame of a wing is `frame` of the
## piece "wings" in PeopleKit; pipeline/blender/characters/kit/wings.py makes both.
class_name Wings
extends RefCounted

const WORLD := 1  # collision layer, as in FootPlant
const NAMES := ["wing_l", "wing_r"]
const PROBE := 0.12  # seconds between two looks for walls

## How far open now, 0 to 1.
var open := 0.0
## In a fight or on guard, 0 to 1.
var wary := 0.0
## How far open somebody likes to carry them when nothing is happening, 0 to 1.
var habit := 0.0

var _skeleton: Skeleton3D
var _first := 0
var _frame: Array
var _n := 0
var _carrier := -1
var _scale := 1.0  # of the frame's metres, sliders included
var _more := 1.0  # what the sliders alone do
var _shown := -1.0
var _low := PackedVector2Array()  # by tenths of `open`: the lowest tip, outward and down
var _wide := PackedFloat32Array()  # by tenths of `open`: how far out it reaches
var _room := 1.0
var _due := 0.0
var _clock := 0.0
var _beat := 0.0
var _air := 0.0
var _speed := 0.0
var _splay := 0.0


## Adds the bones; `first` is where the skins' weights expect them.
func _init(skeleton: Skeleton3D, carrier: int) -> void:
	_skeleton = skeleton
	_carrier = carrier
	_frame = PeopleKit.shared().pieces.wings.frame
	_n = _frame.size()
	_first = skeleton.get_bone_count()
	for side in 2:
		for b: Dictionary in _frame:
			var i := skeleton.add_bone(NAMES[side] + ("" if b.parent < 0 else "_" + str(b.name)))
			skeleton.set_bone_parent(i, carrier if int(b.parent) < 0 else _first + side * _n + int(b.parent))
	for i in 11:
		var tips := _tips(i / 10.0)
		var low := Vector2.ZERO
		var wide := 0.0
		for t in tips:
			if t.y < low.y:
				low = t
			wide = maxf(wide, t.x)
		_low.append(low)
		_wide.append(wide)


func count() -> int:
	return _n * 2


## Puts them on a back. `root` is the left shoulder of the wings from the carrier, in the
## skeleton's metres; `size` the figure's; `more` what the slider does to them.
func seat(root: Vector3, size: float, more: float) -> void:
	_more = more
	_scale = size * more
	for side in 2:
		for i in _n:
			var b: Dictionary = _frame[i]
			var at := root * Vector3(1.0 if side == 0 else -1.0, 1, 1)
			if int(b.parent) >= 0:
				at = (_place(side, i) - _place(side, int(b.parent))) * _scale
			_skeleton.set_bone_rest(_first + side * _n + i, Transform3D(Basis.IDENTITY, at))
			_skeleton.set_bone_pose_position(_first + side * _n + i, at)
	_shown = -1.0


## The mesh comes at the figure's size with its shoulder at the origin.
func bind(i: int) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * _more), -_place(i / _n, i % _n) * _scale)


## Where a joint is in the wing as modelled, in the game's axes. Her left is -x.
func _place(side: int, i: int) -> Vector3:
	var at: Array = _frame[i].at
	return Vector3(-at[0] if side == 0 else at[0], at[1], at[2])


## Degrees above the horizon of one bone. The arm leads and the feathers follow.
static func _angle(b: Dictionary, amount: float) -> float:
	var t := amount
	if (b.name as String).begins_with("quill"):
		t = smoothstep(0.0, 1.0, amount) * 0.6 + amount * 0.4
	return lerpf(b.shut, b.open, t)


## Ends of the arm and of every feather, from the shoulder: metres outward and up.
func _tips(amount: float) -> PackedVector2Array:
	var at := PackedVector2Array()
	var out := PackedVector2Array()
	for b: Dictionary in _frame:
		var p := Vector2.ZERO
		if int(b.parent) >= 0:
			var up: Dictionary = _frame[b.parent]
			var off := Vector2(b.at[0] - up.at[0], b.at[1] - up.at[1])
			p = at[b.parent] + off.rotated(deg_to_rad(_angle(up, amount) - float(up.open)) if int(up.parent) >= 0 else 0.0)
		at.append(p)
		out.append(p + Vector2.from_angle(deg_to_rad(_angle(b, amount))) * float(b.long))
	return out


## Shut or as `habit` has it, at once.
func settle() -> void:
	open = habit
	_room = 1.0
	_air = 0.0
	_shown = -1.0
	advance(0.0, 0.0)


func advance(delta: float, speed: float, airborne := false, lying := 0.0) -> void:
	_clock += delta
	_speed = lerpf(_speed, speed, 1.0 - exp(-6.0 * delta))
	_air = move_toward(_air, 1.0 if airborne else 0.0, delta * (6.0 if airborne else 3.0))
	var run := clampf((_speed - 2.6) / 3.0, 0.0, 1.0)
	var want := maxf(habit, 0.16 * run)
	want = maxf(want, 0.30 * wary)
	want = lerpf(want, 0.95, _air)
	want = lerpf(want, maxf(habit, 0.72), lying)
	_due -= delta
	if _due <= 0.0:
		_due = PROBE
		_room = _feel(maxf(want, open)) if maxf(want, open) > 0.12 else 1.0
	want = minf(want, _room)
	open = lerpf(open, want, 1.0 - exp(-(9.0 if want > open else 4.5) * delta))
	if absf(open - _shown) > 0.0015:
		_slide(open)
	# Down in the air they beat once or twice, and then they are only held.
	_beat = _beat + delta * 9.0 if airborne else 0.0
	var beat := sin(_beat) * exp(-_beat * 0.16) * _air
	var breath := sin(_clock * 1.55) * 0.018 + sin(_clock * (4.0 + 2.2 * _speed)) * 0.030 * run
	var yaw := lerpf(0.30, 0.20, open) + 0.16 * run + 0.42 * beat + breath
	var pitch := 0.10 * (1.0 - open) + 0.16 * run
	yaw = lerpf(yaw, 0.02, lying)
	pitch *= 1.0 - lying
	var splay := _clearance(delta) * (1.0 - lying)
	var raise := splay + 0.26 * open * smoothstep(0.0, 1.0, _air) + 0.12 * beat
	for side in 2:
		var s := 1.0 if side == 0 else -1.0
		var turn := Basis(Vector3.UP, s * yaw) * Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, -s * raise)
		_skeleton.set_bone_pose_rotation(_first + side * _n, turn.get_rotation_quaternion())


## Joints and feathers at one degree of opening.
func _slide(amount: float) -> void:
	_shown = amount
	var turned := PackedFloat32Array()
	for b: Dictionary in _frame:
		turned.append(deg_to_rad(_angle(b, amount) - float(b.open)) if int(b.parent) >= 0 else 0.0)
	for i in range(1, _n):
		var by := turned[i] - turned[_frame[i].parent]
		_skeleton.set_bone_pose_rotation(_first + i, Quaternion(Vector3.BACK, -by))
		_skeleton.set_bone_pose_rotation(_first + _n + i, Quaternion(Vector3.BACK, by))


static func _at_tenth(list: Variant, amount: float) -> Variant:
	var t := clampf(amount, 0.0, 1.0) * 10.0
	var i := mini(int(t), 9)
	return lerp(list[i], list[i + 1], t - i)


## How far the wings must swing outward for their tips to stay off the ground, in radians.
func _clearance(delta: float) -> float:
	var up := _skeleton.get_bone_global_pose(_carrier)
	var high := (up * _skeleton.get_bone_pose_position(_first)).y - 0.05 * _scale
	var tip: Vector2 = _at_tenth(_low, open) * _scale
	var want := 0.0
	if -tip.y > high:  # a triangle: the tip on the end of its line, the ground below
		var far := tip.length()
		want = acos(clampf(high / far, 0.0, 1.0)) - atan2(tip.x, -tip.y)
	_splay = lerpf(_splay, clampf(want, 0.0, 1.5), 1.0 - exp(-10.0 * delta)) if delta > 0.0 else clampf(want, 0.0, 1.5)
	return _splay


## The share of opening there is room for between walls.
func _feel(amount: float) -> float:
	if not _skeleton.is_inside_tree():
		return 1.0
	var space := _skeleton.get_world_3d().direct_space_state
	if space == null:
		return 1.0
	var to_world := _skeleton.global_transform
	var metre := to_world.basis.get_scale().y
	var from := to_world * (_skeleton.get_bone_global_pose(_carrier) * _skeleton.get_bone_pose_position(_first))
	from.y += 0.1 * metre
	var reach := (_wide[10] * _scale + 0.12) * metre
	var near := reach
	for side: float in [-1.0, 1.0]:
		var way := (to_world.basis * Vector3(side, 0, 0.22)).normalized()
		var ray := PhysicsRayQueryParameters3D.create(from, from + way * reach, WORLD)
		var hit := space.intersect_ray(ray)
		if hit:
			near = minf(near, from.distance_to(hit.position))
	if near >= reach:
		return 1.0
	for i in range(10, -1, -1):
		if (_wide[i] * _scale + 0.12) * metre <= near:
			return i / 10.0
	return 0.0
