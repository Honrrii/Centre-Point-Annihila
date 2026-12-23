## How a body carries itself on top of whatever clip plays: arms held clear of a
## wide trunk, and a back that stands proud or stoops. See Physique.
class_name Carriage
extends SkeletonModifier3D

## Radians each upper arm opens.
var arms := 0.0
## -1 stooped, 1 upright.
var posture := 0.0
## Raised arms already clear the body, so they open less.
var _bones := {}


func set_from(figure: Dictionary) -> void:
	arms = figure.get("arms", 0.0)
	posture = figure.get("posture", 0.0)
	active = absf(arms) > 0.001 or absf(posture) > 0.001


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if _bones.is_empty():
		for id in ["upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "spine_02", "spine_03", "neck_01", "head", "pelvis"]:
			_bones[id] = skeleton.find_bone(id)
	# Works in the skeleton's own axes, whichever way its bones were rolled.
	var ahead := signf(skeleton.get_bone_global_rest(skeleton.find_bone("ball_l")).origin.z - skeleton.get_bone_global_rest(skeleton.find_bone("foot_l")).origin.z)
	if absf(posture) > 0.001:
		var bow := -posture * 0.13 * ahead
		_turn(skeleton, _bones.spine_02, Vector3.RIGHT, bow)
		_turn(skeleton, _bones.spine_03, Vector3.RIGHT, bow)
		_turn(skeleton, _bones.neck_01, Vector3.RIGHT, -bow * 0.6)
		_turn(skeleton, _bones.head, Vector3.RIGHT, -bow * 1.1)
	if absf(arms) > 0.001:
		for side: String in ["l", "r"]:
			var shoulder := skeleton.get_bone_global_pose(_bones["upperarm_" + side]).origin
			var elbow := skeleton.get_bone_global_pose(_bones["lowerarm_" + side]).origin
			var hang := clampf((shoulder - elbow).normalized().y, 0.0, 1.0)
			var outward := signf(skeleton.get_bone_global_rest(_bones["upperarm_" + side]).origin.x)
			_turn(skeleton, _bones["upperarm_" + side], Vector3.BACK, arms * outward * hang)
			_turn(skeleton, _bones["lowerarm_" + side], Vector3.BACK, -arms * outward * hang * 0.45)


func _turn(skeleton: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
