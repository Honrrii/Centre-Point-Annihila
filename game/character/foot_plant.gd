## Feet that meet the ground. On steps, kerbs and slopes each foot follows the
## world under it, the hips sink so the lower foot can reach, and the soles
## tilt with the ground. Works on any rig with the usual leg bone names; it
## sits on top of whatever clip is playing and changes nothing on level floor.
class_name FootPlant
extends SkeletonModifier3D

const WORLD := 1  # collision layer; characters never stand on each other
const REACH := 0.42  # metres up and down that a foot will search
const TILT := 0.55  # radians a sole will lean

## 0 lets go (in the air, seated), 1 plants.
var grip := 1.0
## How far the hips have sunk, in the skeleton's own units. For things held.
var sunk := 0.0

var _legs: Array[Dictionary] = []
var _pelvis := -1

func _ready() -> void:
	var skeleton := get_skeleton()
	_pelvis = skeleton.find_bone("pelvis")
	for side in ["l", "r"]:
		var leg := {height = 0.0, normal = Vector3.UP}
		for bone in ["thigh", "calf", "foot"]:
			leg[bone] = skeleton.find_bone(bone + "_" + side)
		_legs.append(leg)
	measure()

## After the legs change length.
func measure() -> void:
	for leg in _legs:
		leg.rest = get_skeleton().get_bone_global_rest(leg.foot).origin.y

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
	for leg in _legs:
		var ankle := to_world * skeleton.get_bone_global_pose(leg.foot).origin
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
		moved = moved or absf(leg.height) > 0.002 or leg.normal.y < 0.9995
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
		foot.origin.y += leg.height
		var flat := 1.0 - smoothstep(0.0, 0.10, lifted)
		var up := (to_world.basis.inverse() * (leg.normal as Vector3)).normalized()
		var lean := minf(Vector3.UP.angle_to(up), TILT) * flat
		if lean > 0.01:
			foot.basis = Basis(Vector3.UP.cross(up).normalized(), lean) * foot.basis
		_reach(skeleton, leg, foot)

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
