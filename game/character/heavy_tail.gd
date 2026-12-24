## A tail with weight, for bodies that carry one down to the ground: the clips still
## say where it would like to be, but it comes along a little late, swings wide in a
## turn and lies on whatever is beneath it.
class_name HeavyTail
extends RefCounted

## How soon each joint follows, per second, from the hips outward.
const QUICK := [0.0, 22.0, 15.0, 11.0, 8.5, 7.0]
const TRAIL := 0.075  # metres each joint may be behind its place, times how far out it is
const PACE := 5.0  # radians a second any part of it may turn
const LEAP := 1.5  # further than this in a moment, it was put somewhere else
const PROBE := 0.12  # seconds between two looks at the ground

var _skeleton: Skeleton3D
var _first: int
var _tip: Vector3  # from the last joint to the end, at rest
var _thick: PackedFloat32Array
var _at := PackedVector3Array()
var _ground := PackedFloat32Array([0.0, 0.0])  # under its middle and its end
var _due := 0.0


func _init(skeleton: Skeleton3D, first: int, tip: Vector3, thick: PackedFloat32Array) -> void:
	_skeleton = skeleton
	_first = first
	_tip = tip
	_thick = thick


func advance(delta: float) -> void:
	var to_world := _skeleton.global_transform
	var metre := to_world.basis.get_scale().y
	var posed := PackedVector3Array()
	var turns: Array[Basis] = []
	for i in 5:
		var pose := _skeleton.get_bone_global_pose(_first + i)
		posed.append(pose.origin)
		turns.append(pose.basis)
	posed.append(posed[4] + turns[4] * _tip)
	var want := to_world * posed
	var afresh := _at.is_empty() or _at[0].distance_to(want[0]) > LEAP * metre
	if afresh:
		_at = want.duplicate()
	_due -= delta
	if afresh or _due <= 0.0:
		_due = PROBE
		_feel(want, to_world.origin.y, metre)
	var lay := PackedVector3Array()  # which way each part lay a moment ago
	for i in range(1, 6):
		lay.append((_at[i] - _at[i - 1]).normalized())
	_at[0] = want[0]
	for i in range(1, 6):
		var late := _at[i].lerp(want[i], 1.0 - exp(-float(QUICK[i]) * delta)) - want[i]
		_at[i] = want[i] + late.limit_length(TRAIL * i * metre)
	for i in range(1, 6):
		var way := (_at[i] - _at[i - 1]).normalized()
		var turn := lay[i - 1].angle_to(way)
		if turn > PACE * delta and turn < PI - 0.01:
			way = lay[i - 1].slerp(way, PACE * delta / turn)
		_at[i] = _at[i - 1] + way * posed[i].distance_to(posed[i - 1]) * metre
	for again in 2:
		for i in range(1, 6):
			var low := _under(i) + _thick[i] * metre * 0.92
			_at[i].y = maxf(_at[i].y, low)
			var long := posed[i].distance_to(posed[i - 1]) * metre
			_at[i] = _at[i - 1] + (_at[i] - _at[i - 1]).normalized() * long
	var back := to_world.affine_inverse()
	var up := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(_first)).basis.orthonormalized()
	for i in 5:
		var was := (posed[i + 1] - posed[i]).normalized()
		var now := (back.basis * (_at[i + 1] - _at[i])).normalized()
		var turned := Basis(Quaternion(was, now)) * turns[i].orthonormalized() if was.dot(now) > -0.99 else turns[i].orthonormalized()
		_skeleton.set_bone_pose_rotation(_first + i, (up.inverse() * turned).get_rotation_quaternion())
		up = turned


func _under(i: int) -> float:
	return lerpf(_ground[0], _ground[1], clampf((i - 3) / 2.0, 0.0, 1.0))


func _feel(want: PackedVector3Array, level: float, metre: float) -> void:
	_ground.fill(level)
	if not _skeleton.is_inside_tree():
		return
	var space := _skeleton.get_world_3d().direct_space_state
	if space == null:
		return
	for k in 2:
		var p := want[3 + 2 * k]
		var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, level + 0.55 * metre, p.z), Vector3(p.x, level - 0.8 * metre, p.z), 1)
		var hit := space.intersect_ray(ray)
		if hit and (hit.normal as Vector3).y > 0.4:
			_ground[k] = hit.position.y
