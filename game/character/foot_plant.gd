## Feet that meet the ground. On steps, kerbs and slopes each foot follows the
## world under it, the hips sink so the lower foot can reach, and the soles
## tilt with the ground. Works on any rig with the usual leg bone names; it
## sits on top of whatever clip is playing.
##
## A foot that carries weight also stays where it was put down: the body passes
## over it until the clip lifts it, or until it is left so far behind that it has
## to take a step. That is what keeps soles from skating when a stride and the
## ground speed do not quite agree, and when somebody turns on the spot.
class_name FootPlant
extends SkeletonModifier3D

const WORLD := 1  # collision layer; characters never stand on each other
const REACH := 0.42  # metres up and down that a foot will search
const TILT := 0.55  # radians a sole will lean
const DOWN := 0.025  # metres above its rest the ball of a foot may be and still carry weight
const DRAG := 0.17  # metres a planted foot may lag before it steps
const TWIST := 0.55  # radians it may be turned away before it steps

## 0 lets go (in the air, seated), 1 plants.
var grip := 1.0
## How far the hips have sunk, in the skeleton's own units. For things held.
var sunk := 0.0
## Metres a second the walk is drawn at. Feet stay put only while the body really
## travels like that: not in a boat, on a cart, or walking on the spot in a preview.
var pace := 0.0

var _legs: Array[Dictionary] = []
var _pelvis := -1
var _travel := 0.0
var _was := Vector3.INF

func _ready() -> void:
	var skeleton := get_skeleton()
	_pelvis = skeleton.find_bone("pelvis")
	for side in ["l", "r"]:
		var leg := {height = 0.0, normal = Vector3.UP, down = false, at = Vector2.ZERO, yaw = 0.0, off = Vector2.ZERO, twist = 0.0, step = 0.0}
		for bone in ["thigh", "calf", "foot", "ball"]:
			leg[bone] = skeleton.find_bone(bone + "_" + side)
		_legs.append(leg)
	measure()

## After the legs change length.
func measure() -> void:
	for leg in _legs:
		leg.rest = get_skeleton().get_bone_global_rest(leg.foot).origin.y
		leg.sole = get_skeleton().get_bone_global_rest(leg.ball).origin.y

func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	var world := get_world_3d()
	if skeleton == null or world == null or not is_inside_tree():
		return
	var space := world.direct_space_state
	var to_world := skeleton.global_transform
	var size := to_world.basis.get_scale().y
	var ease := 1.0 - exp(-14.0 * delta)
	var lowest := 0.0
	var moved := false
	var heading := atan2(to_world.basis.z.x, to_world.basis.z.z)
	if delta > 0.0:  # a skeleton may be asked for its pose more than once a frame
		var from := _was if _was.is_finite() else to_world.origin
		_was = to_world.origin
		_travel = lerpf(_travel, Vector2(_was.x - from.x, _was.z - from.z).length() / delta, 1.0 - exp(-9.0 * delta))
	var honest := absf(_travel - pace) < 0.12 + 0.35 * pace
	for i in 2:
		var leg := _legs[i]
		var ankle := to_world * skeleton.get_bone_global_pose(leg.foot).origin
		var ball := skeleton.get_bone_global_pose(leg.ball).origin  # what stays down while the heel rises
		leg.tip = ball
		_stay(leg, to_world * ball, heading, (ball.y - float(leg.sole)) * size, honest, _legs[1 - i].step <= 0.1, delta)
		ankle += Vector3(leg.off.x, 0.0, leg.off.y)
		var height := 0.0
		var normal := Vector3.UP
		if grip > 0.0:
			var level := to_world.origin.y
			var ray := PhysicsRayQueryParameters3D.create(
				Vector3(ankle.x, level + REACH, ankle.z), Vector3(ankle.x, level - REACH, ankle.z), WORLD)
			var hit := space.intersect_ray(ray)
			if hit and (hit.normal as Vector3).y > 0.6:
				height = (hit.position.y - level) / size * grip
				normal = hit.normal
		leg.height = lerpf(leg.height, height, ease)
		leg.normal = (leg.normal as Vector3).lerp(normal, ease).normalized()
		lowest = minf(lowest, leg.height)
		moved = moved or absf(leg.height) > 0.002 or leg.normal.y < 0.9995 or (leg.off as Vector2).length_squared() > 0.000004 or absf(leg.twist) > 0.004
	sunk = lowest
	if not moved:
		return
	# Where the clip wants the feet, before the hips move.
	var wanted: Array[Transform3D] = []
	for leg in _legs:
		wanted.append(skeleton.get_bone_global_pose(leg.foot))
	var hips := skeleton.get_bone_global_pose(_pelvis)
	hips.origin.y += lowest
	skeleton.set_bone_global_pose(_pelvis, hips)
	for i in 2:
		var leg := _legs[i]
		var foot := wanted[i]
		var lifted := foot.origin.y - float(leg.rest)
		foot.origin.y += leg.height + sin(float(leg.step) * PI) * 0.045 / size
		foot.origin += to_world.basis.inverse() * Vector3(leg.off.x, 0.0, leg.off.y)
		var spin := Basis(Vector3.UP, leg.twist)  # about the ball, not the ankle
		var heel := (wanted[i].origin - (leg.tip as Vector3)) * Vector3(1, 0, 1)
		foot.origin += spin * heel - heel
		foot.basis = spin * foot.basis
		var flat := 1.0 - smoothstep(0.0, 0.10, lifted)
		var up := (to_world.basis.inverse() * (leg.normal as Vector3)).normalized()
		var lean := minf(Vector3.UP.angle_to(up), TILT) * flat
		if lean > 0.01:
			foot.basis = Basis(Vector3.UP.cross(up).normalized(), lean) * foot.basis
		_reach(skeleton, leg, foot)

## Keeps a loaded foot over the spot where it came down, in the world's own metres.
func _stay(leg: Dictionary, ball: Vector3, heading: float, lifted: float, honest: bool, may_step: bool, delta: float) -> void:
	var here := Vector2(ball.x, ball.z)
	var loaded := honest and grip > 0.9 and lifted < DOWN
	if loaded and not leg.down and leg.step <= 0.0:
		leg.at = here + leg.off  # from wherever it is seen now
		leg.yaw = heading + leg.twist
	leg.down = loaded and leg.step <= 0.0
	if leg.down:
		leg.off = leg.at - here
		leg.twist = wrapf(leg.yaw - heading, -PI, PI)
		if leg.off.length() > 0.6:  # moved by other means than walking
			leg.off = Vector2.ZERO
			leg.twist = 0.0
			leg.down = false
		elif (leg.off.length() > DRAG or absf(leg.twist) > TWIST) and (may_step or leg.off.length() > DRAG * 1.6):
			leg.step = 1.0
			leg.down = false
	else:
		var home := exp(-(16.0 if leg.step > 0.0 else 11.0) * delta)
		leg.off *= home
		leg.twist *= home
	leg.step = maxf(0.0, leg.step - delta * 5.0)

## Two bones and a hinge: the knee keeps bending the way the clip bends it.
func _reach(skeleton: Skeleton3D, leg: Dictionary, foot: Transform3D) -> void:
	var thigh := skeleton.get_bone_global_pose(leg.thigh)
	var calf := skeleton.get_bone_global_pose(leg.calf)
	var ankle := skeleton.get_bone_global_pose(leg.foot).origin
	var upper := thigh.origin.distance_to(calf.origin)
	var lower := calf.origin.distance_to(ankle)
	var line := foot.origin - thigh.origin
	var far := clampf(line.length(), absf(upper - lower) + 0.01, (upper + lower) * 0.9995)
	var along := line.normalized()
	var old := (ankle - thigh.origin).normalized()
	var knee := calf.origin - thigh.origin
	var bend := knee - old * knee.dot(old)
	if bend.length() < 0.004:  # a dead straight leg bends toward the toes
		bend = skeleton.get_bone_global_pose(_pelvis).basis.z * signf(foot.origin.z - ankle.z + 0.0001)
	bend = Basis(_arc(old, along)) * bend
	bend = (bend - along * bend.dot(along)).normalized()
	var ahead := (upper * upper + far * far - lower * lower) / (2.0 * far)
	var joint := thigh.origin + along * ahead + bend * sqrt(maxf(0.0, upper * upper - ahead * ahead))
	var end := thigh.origin + along * far
	thigh.basis = Basis(_arc(knee.normalized(), (joint - thigh.origin).normalized())) * thigh.basis
	calf.basis = Basis(_arc((ankle - calf.origin).normalized(), (end - joint).normalized())) * calf.basis
	calf.origin = joint
	foot.origin = end
	skeleton.set_bone_global_pose(leg.thigh, thigh)
	skeleton.set_bone_global_pose(leg.calf, calf)
	skeleton.set_bone_global_pose(leg.foot, foot)

static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	return Quaternion.IDENTITY if from.dot(to) > 0.999999 else Quaternion(from, to)
