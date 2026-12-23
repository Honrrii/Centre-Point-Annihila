## The small things a body does on top of its clips because it is alive: it
## breathes, harder after running; it leans into a start and back into a stop; and
## the eyes, head and chest turn a corner before the hips do. Bone names are those
## of every rig here, and it works in the skeleton's own axes.
class_name Poise
extends SkeletonModifier3D

## Less of it while fighting, where every move is drawn in full.
var amount := 1.0
var _breath := 0.0
var _effort := 0.0
var _push := 0.0
var _speed := 0.0
var _lead := 0.0
var _bones := {}
var _ahead := 0.0


## Every frame: metres a second, and radians a second the body is turning.
func advance(delta: float, speed: float, turning: float) -> void:
	if delta <= 0.0:
		return
	_effort = clampf(_effort + delta * (0.10 if speed > 5.0 else (0.03 if speed > 3.0 else -0.09)), 0.0, 1.0)
	_breath = fposmod(_breath + delta * TAU * lerpf(0.24, 0.62, _effort), TAU)
	var gain := clampf((speed - _speed) / delta, -14.0, 14.0)
	_speed = speed
	_push = lerpf(_push, gain * 0.016, 1.0 - exp(-7.0 * delta))
	_lead = lerpf(_lead, clampf(turning * 0.11, -0.6, 0.6), 1.0 - exp(-9.0 * delta))


## 0 rested, 1 out of breath.
func effort() -> float:
	return _effort


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if _bones.is_empty():
		for id in ["spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "clavicle_r"]:
			_bones[id] = skeleton.find_bone(id)
		_ahead = signf(skeleton.get_bone_global_rest(skeleton.find_bone("ball_l")).origin.z - skeleton.get_bone_global_rest(skeleton.find_bone("foot_l")).origin.z)
	var air := sin(_breath) * lerpf(0.010, 0.034, _effort) * amount
	var bow := (_push + 0.05 * _effort * clampf(1.0 - _speed, 0.0, 1.0)) * _ahead * amount
	var lead := _lead * amount
	_turn(skeleton, "spine_01", Vector3.RIGHT, bow * 0.5)
	_turn(skeleton, "spine_02", Vector3.RIGHT, bow * 0.5 - air * 0.4 * _ahead)
	_turn(skeleton, "spine_03", Vector3.UP, lead * 0.30)
	_turn(skeleton, "spine_03", Vector3.RIGHT, -air * _ahead)
	for side: String in ["l", "r"]:  # the shoulders rise with the ribs
		var out := signf(skeleton.get_bone_global_rest(_bones["clavicle_" + side]).origin.x + 0.0001 * (1.0 if side == "l" else -1.0))
		_turn(skeleton, "clavicle_" + side, Vector3.BACK, air * 1.3 * out)
	_turn(skeleton, "neck_01", Vector3.UP, lead * 0.35)
	_turn(skeleton, "neck_01", Vector3.RIGHT, air * 0.7 * _ahead - bow * 0.4)
	_turn(skeleton, "head", Vector3.UP, lead * 0.35)
	_turn(skeleton, "head", Vector3.RIGHT, air * 0.7 * _ahead - bow * 0.5)


func _turn(skeleton: Skeleton3D, id: String, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0005:
		return
	var pose := skeleton.get_bone_global_pose(_bones[id])
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(_bones[id], pose)
