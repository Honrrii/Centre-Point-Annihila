## One person's proportions, laid over any build. Every joint is moved and every
## bone's skin is stretched through its bind, so flesh, clothes, fur and the bones
## of the undead all follow together, on the graphics card, with no mesh to rebuild.
##
## Values run from -1 to 1 and 0 is the body as it was modelled. The body stays an
## ordinary skeleton: clips, sockets and foot planting never know.
class_name Physique
extends RefCounted

## Every value this understands. Sliders are declared in character/species/controls.json.
const VALUES := ["fat", "muscle", "shoulders", "chest", "waist", "hips", "neck_size", "neck_length", "torso_length", "arm_length", "arm_size",
	"forearm_size", "hand_size", "leg_length", "thigh_size", "calf_size", "foot_size", "head_size", "tail_length", "tail_size", "posture"]
const SIDES := ["_l", "_r"]


## bones and parents as in PeopleKit, joints at rest in skeleton space (metres).
## `borne` names bones that only hang on the one above, such as a scarf's.
## Returns {joints, stretch: one Basis a bone, arms: radians to hold them out, posture}.
static func solve(bones: PackedStringArray, parents: PackedInt32Array, joints: PackedVector3Array, values: Dictionary, borne := PackedStringArray()) -> Dictionary:
	var v := {}
	for id: String in VALUES:
		v[id] = clampf(float(values.get(id, 0.0)), -1.0, 1.0)
	var at := joints.duplicate()
	var stretch: Array[Basis] = []
	stretch.resize(bones.size())
	stretch.fill(Basis.IDENTITY)
	var plain := true
	for id: String in v:
		plain = plain and (id == "posture" or is_zero_approx(v[id]))
	if plain:
		return {joints = at, stretch = stretch, arms = 0.0, posture = v.posture}
	var girth := _girths(v)
	for i in _order(parents):
		var bone := bones[i]
		var up := parents[i]
		if up >= 0:
			at[i] = at[up] + stretch[up] * (joints[i] - joints[up])
		var base := bone.trim_suffix("_l").trim_suffix("_r")
		if up >= 0 and borne.has(bone) or base in ["jaw", "lid", "ear", "hair_01", "hair_02"] or base.get_slice("_", 0) in ["index", "middle", "ring", "pinky", "thumb"]:
			stretch[i] = stretch[up]  # part of the head, part of the hand
			continue
		if base.begins_with("tail_"):
			base = "tail"
		if not girth.has(base):
			continue
		var g: Array = girth[base]
		if g.size() == 3:  # the trunk: across, up, through
			stretch[i] = Basis.from_scale(Vector3(g[0], g[1], g[2]))
		else:  # a limb: along itself, around itself
			var along := _along(bones, parents, joints, i)
			stretch[i] = _limb(along, g[0], g[1])
	# Stand on the ground again: the soles, not the ankles, touch it.
	var foot := bones.find("foot_l")
	var sole := at[foot].y - stretch[foot].y.y * joints[foot].y
	for i in at.size():
		at[i].y -= sole
	return {joints = at, stretch = stretch, arms = _arms_out(bones, joints, at, stretch), posture = v.posture}


## The bind that carries a vertex of the modelled body onto this one. `turned` is
## the bone's own rest rotation, for skeletons that have one.
static func bind(figure: Dictionary, i: int, joint: Vector3, turned := Basis.IDENTITY) -> Transform3D:
	var s: Basis = turned.inverse() * (figure.stretch[i] as Basis)
	return Transform3D(s, s * -joint)


## Fat sits on the trunk and thins toward the wrist; muscle fills shoulders and
## limbs and leaves the waist alone. Single sliders add to both.
static func _girths(v: Dictionary) -> Dictionary:
	var fat: float = v.fat * (1.0 if v.fat > 0.0 else 0.55)
	var lean: float = v.muscle * (1.0 if v.muscle > 0.0 else 0.7)
	var tall: float = 1.0 + 0.12 * v.torso_length
	var around := func(own: float, f: float, m: float, reach: float) -> float: return 1.0 + own * reach + fat * f + lean * m
	return {
		"pelvis": [around.call(v.hips, 0.20, 0.03, 0.17), 1.0, around.call(v.hips, 0.26, 0.04, 0.13)],
		"spine_01": [around.call(v.waist, 0.30, 0.02, 0.18), tall, around.call(v.waist, 0.42, 0.02, 0.20)],
		"spine_02": [around.call((v.waist + v.chest) * 0.5, 0.26, 0.06, 0.18), tall, around.call((v.waist + v.chest) * 0.5, 0.36, 0.07, 0.20)],
		"spine_03": [around.call(v.chest, 0.13, 0.10, 0.10), tall, around.call(v.chest, 0.17, 0.13, 0.20)],
		"clavicle": [1.0 + 0.24 * v.shoulders + 0.06 * lean, around.call(v.shoulders, 0.08, 0.10, 0.06)],
		"neck_01": [1.0 + 0.30 * v.neck_length, around.call(v.neck_size, 0.16, 0.14, 0.20)],
		"head": [1.0 + 0.09 * v.head_size, 1.0 + 0.09 * v.head_size, 1.0 + 0.09 * v.head_size],
		"upperarm": [1.0 + 0.12 * v.arm_length, around.call(v.arm_size, 0.20, 0.20, 0.24)],
		"lowerarm": [1.0 + 0.12 * v.arm_length, around.call(v.forearm_size, 0.12, 0.16, 0.24)],
		"hand": [1.0 + 0.16 * v.hand_size, 1.0 + 0.16 * v.hand_size, 1.0 + 0.16 * v.hand_size],
		"thigh": [1.0 + 0.14 * v.leg_length, around.call(v.thigh_size, 0.20, 0.13, 0.22)],
		"calf": [1.0 + 0.14 * v.leg_length, around.call(v.calf_size, 0.12, 0.13, 0.22)],
		"foot": [1.0 + 0.16 * v.foot_size, 1.0 + 0.16 * v.foot_size, 1.0 + 0.16 * v.foot_size],
		"ball": [1.0 + 0.16 * v.foot_size, 1.0 + 0.16 * v.foot_size, 1.0 + 0.16 * v.foot_size],
		"tail": [1.0 + 0.35 * v.tail_length, 1.0 + 0.35 * v.tail_size],
	}


static func _order(parents: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var done := {-1: true}
	while out.size() < parents.size():
		for i in parents.size():
			if not done.has(i) and done.has(parents[i]):
				done[i] = true
				out.append(i)
	return out


const NEXT := {"clavicle": "upperarm", "upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot", "neck_01": "head"}

static func _along(bones: PackedStringArray, parents: PackedInt32Array, joints: PackedVector3Array, i: int) -> Vector3:
	var bone := bones[i]
	var side := bone.right(2) if bone.right(2) in SIDES else ""
	var next: String = NEXT.get(bone.trim_suffix(side), "")
	if next:
		return (joints[bones.find(next + side)] - joints[i]).normalized()
	for j in bones.size():  # a tail points at its next piece, the last one away from the one before
		if parents[j] == i:
			return (joints[j] - joints[i]).normalized()
	return (joints[i] - joints[parents[i]]).normalized()


static func _limb(along: Vector3, length: float, girth: float) -> Basis:
	var more := along * (length - girth)
	return Basis(Vector3(girth, 0, 0) + along.x * more, Vector3(0, girth, 0) + along.y * more, Vector3(0, 0, girth) + along.z * more)


## How far the arms must open so that hands hang beside wider hips, not in them.
static func _arms_out(bones: PackedStringArray, was: PackedVector3Array, at: PackedVector3Array, stretch: Array[Basis]) -> float:
	var arm := bones.find("upperarm_l")
	var thigh := bones.find("thigh_l")
	var girth := absf(was[arm].x) * 0.92  # about where the flesh of the hips and belly ends
	var wider := girth * (maxf(stretch[bones.find("pelvis")].x.x, stretch[bones.find("spine_01")].x.x) - 1.0)
	wider += 0.035 * (absf(stretch[bones.find("upperarm_l")].z.z) - 1.0) / 0.2
	wider += absf(at[thigh].x) * (stretch[thigh].x.x - 1.0) * 0.5
	var moved := absf(at[arm].x) - absf(was[arm].x)
	var reach := absf(at[arm].y - at[thigh].y) + 0.12
	return clampf(atan2(wider - moved, reach), 0.0, 0.42)
