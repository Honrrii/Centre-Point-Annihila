## One skeleton at rest, and a pose for it worked out from where hands, feet and
## hips should be. The same solving as pipeline/blender/characters/kit/clips.py,
## in the figure's own frame: +x is its right, +y up, -z forward.
extends RefCounted

const FINGERS := ["index", "middle", "ring", "pinky"]

var bones: PackedStringArray
var parents: PackedInt32Array
## Rest joints and rest axes in the figure's frame.
var at: Array[Vector3] = []
var rest: Array[Basis] = []
var id := {}
var hand_scale := 1.0
var leg_scale := 1.0
var tails: Array[int] = []

# The pose being made.
var turned: Array[Basis] = []  # rotation away from rest, absolute
var local := {}  # bone -> rotation relative to its parent, in rest axes
var fixed := {}  # bone -> absolute rotation
var hips := Vector3.ZERO


## `to_figure` turns the skeleton's own axes into the figure's.
func setup(skeleton: Skeleton3D, to_figure := Basis.IDENTITY) -> void:
	for i in skeleton.get_bone_count():
		var g := skeleton.get_bone_global_rest(i)
		bones.append(skeleton.get_bone_name(i))
		parents.append(skeleton.get_bone_parent(i))
		at.append(to_figure * g.origin)
		rest.append(to_figure * g.basis.orthonormalized())
		id[bones[i]] = i
		if bones[i].begins_with("tail_") and bones[parents[i]] in ["pelvis", "tail_01", "tail_02", "tail_03", "tail_04"]:
			tails.append(i)
	hand_scale = (_len("upperarm_r", "lowerarm_r") + _len("lowerarm_r", "hand_r")) / 0.4326
	leg_scale = joint("thigh_r").y / 0.9627


func joint(bone: String) -> Vector3:
	return at[id[bone]]


func _len(a: String, b: String) -> float:
	return joint(a).distance_to(joint(b))


func clear() -> void:
	local.clear()
	fixed.clear()
	hips = Vector3.ZERO


## Degrees: bend forward, lean to the right, twist to the left.
func turn(bone: String, bend: float, side := 0.0, twist := 0.0) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(twist)) * Basis(Vector3.BACK, -deg_to_rad(side)) * Basis(Vector3.RIGHT, -deg_to_rad(bend))
	local[bone] = b * (local.get(bone, Basis.IDENTITY) as Basis)


func absolute(bone: String) -> Basis:
	if fixed.has(bone):
		return fixed[bone]
	var p := parents[id[bone]]
	var up := absolute(bones[p]) if p >= 0 else Basis.IDENTITY
	return up * (local.get(bone, Basis.IDENTITY) as Basis)


func place(bone: String) -> Vector3:
	var i: int = id[bone]
	var p := parents[i]
	if p < 0:
		return at[i]
	var spot := place(bones[p]) + absolute(bones[p]) * (at[i] - at[p])
	return spot + hips if bone == "pelvis" else spot


static func arc(a: Vector3, b: Vector3) -> Basis:
	a = a.normalized()
	b = b.normalized()
	if a.dot(b) > 0.999999:
		return Basis.IDENTITY
	if a.dot(b) < -0.99999:
		return Basis(a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized(), PI)
	return Basis(Quaternion(a, b))


## Turns two bones so the third joint comes to the goal, bent toward the hint.
func two_bones(a: String, b: String, c: String, goal: Vector3, hint: Vector3) -> void:
	var d1 := joint(b) - joint(a)
	var d2 := joint(c) - joint(b)
	var l1 := d1.length()
	var l2 := d2.length()
	var from := place(a)
	var line := goal - from
	var far := clampf(line.length(), absf(l1 - l2) * 1.05 + 0.02, (l1 + l2) * 0.996)
	var t := line.normalized()
	var k := (l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far)
	var f := (hint - t * hint.dot(t)).normalized()
	var mid := from + t * l1 * k + f * l1 * sqrt(maxf(0.0, 1.0 - k * k))
	var r1 := arc(d1, mid - from)
	fixed[a] = r1
	fixed[b] = arc(r1 * d2, from + t * far - mid) * r1


## Ankle where asked. Angles in degrees; pitch lifts the heel.
func leg(side: String, ankle: Vector3, pitch: float, yaw: float, knee_out := 0.16, knee_up := 0.0) -> void:
	var out := 1.0 if side == "r" else -1.0
	var toes := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3.FORWARD
	two_bones("thigh_" + side, "calf_" + side, "foot_" + side, ankle, toes + Vector3(out * knee_out, knee_up, -0.4))
	var foot := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, -deg_to_rad(pitch))
	fixed["foot_" + side] = foot
	# The ball of the foot stays flat while the heel is up.
	fixed["ball_" + side] = foot * Basis(Vector3.RIGHT, deg_to_rad(clampf(pitch, 0.0, 55.0) * 0.85))


## Where a hand's palm is and how it lies, at rest: x is across it to the right,
## y toward the thumb (the way a held blade points), -z toward the fingers.
func grip(side: String) -> Transform3D:
	return WeaponArt.grip_of(joint("hand_" + side), joint("middle_01_" + side), joint("index_01_" + side), joint("pinky_01_" + side), side)


static func hand_basis(side: String, aim: Vector3, palm: Vector3) -> Basis:
	aim = aim.normalized()
	palm = (palm - aim * palm.dot(aim)).normalized()
	var fingers := palm.cross(aim) * (1.0 if side == "r" else -1.0)
	return Basis(fingers.cross(aim), aim, -fingers)


## The palm to a point. `aim` is where the thumb side points, `palm` where the
## palm faces. With `straight`, the wrist follows the forearm and only rolls.
func hand(side: String, goal: Vector3, aim: Vector3, palm: Vector3, elbow: Vector3, straight: bool, curl: float) -> void:
	var a := "upperarm_" + side
	var b := "lowerarm_" + side
	var c := "hand_" + side
	var out := 1.0 if side == "r" else -1.0
	var hint := Vector3(elbow.x * out, elbow.y, elbow.z)
	var g := grip(side)
	var reach := g.origin - joint(c)
	var want: Basis
	if straight:
		# Two passes: the hand lies along the forearm, which depends on the wrist.
		var fingers := (goal - place(a)).normalized()
		for i in 3:
			var facing := (palm - fingers * palm.dot(fingers)).normalized()
			var thumb := fingers.cross(facing) * out
			want = Basis(fingers.cross(thumb), thumb, -fingers)
			two_bones(a, b, c, goal - want * (g.basis.inverse() * reach), hint)
			fingers = ((fixed[b] as Basis) * (joint(c) - joint(b))).normalized()
	else:
		want = hand_basis(side, aim, palm)
		two_bones(a, b, c, goal - want * (g.basis.inverse() * reach), hint)
	var r := want * g.basis.inverse()
	fixed[c] = r
	# The forearm rolls part of the way with the hand.
	var bone: Vector3 = ((fixed[b] as Basis) * (joint(c) - joint(b))).normalized()
	var q := Quaternion((r * (fixed[b] as Basis).inverse()).orthonormalized())
	if q.w < 0.0:
		q = -q
	var roll := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(bone), q.w)
	fixed[b] = Basis(bone, clampf(roll * 0.55, -1.2, 1.2)) * (fixed[b] as Basis)
	_curl(side, curl)


## Metres along a shaft where this hand can really hold it, as near as can be to
## the place asked for. The hand turns round the shaft to suit the arm.
func along_shaft(side: String, from: Vector3, shaft: Vector3, wish: float) -> Dictionary:
	var shoulder := place("upperarm_" + side)
	var length := _len("upperarm_" + side, "lowerarm_" + side) + _len("lowerarm_" + side, "hand_" + side)
	var g := grip(side)
	var reach := g.basis.inverse() * (g.origin - joint("hand_" + side))
	var best := {}
	var closest := INF
	for i in 61:
		var d := wish + 0.02 * ((i + 1) / 2) * (1.0 if i % 2 else -1.0)
		if wish * d <= 0.0 or absf(d) < 0.10:
			continue  # never across or on top of the other hand
		var point := from + shaft * d
		var way := point - shoulder
		way = (way - shaft * way.dot(shaft)).normalized()
		var palm := way.cross(shaft) * (-1.0 if side == "r" else 1.0)
		var wrist := point - hand_basis(side, shaft, palm) * reach
		var over := maxf(0.0, wrist.distance_to(shoulder) - length * 0.985)
		if over < closest - 0.0005:
			closest = over
			best = {at = d, palm = palm}
		if over == 0.0:
			break
	best.miss = closest
	return best


func _curl(side: String, amount: float) -> void:
	var g := grip(side)
	var palm := g.basis.x * (-1.0 if side == "r" else 1.0)
	var hinge := (-g.basis.z).cross(palm).normalized()  # turns fingers toward the palm
	for f in FINGERS.size():
		for i in 3:
			var bone := "%s_0%d_%s" % [FINGERS[f], i + 1, side]
			var share: float = [0.80, 1.12, 0.80][i] * (1.0 + 0.05 * f)
			local[bone] = Basis(hinge, deg_to_rad(amount * share))
	# The thumb closes over the fingers.
	var along := -g.basis.z
	var goals := [along * 0.75 + palm * 0.60 + g.basis.y * 0.10, along * 0.45 + palm * 0.55 - g.basis.y * 0.55, along * 0.10 + palm * 0.45 - g.basis.y * 0.85]
	var before := Basis.IDENTITY
	for i in 3:
		var bone := "thumb_0%d_%s" % [i + 1, side]
		var points := joint("thumb_0%d_%s" % [i + 2, side]) - joint(bone) if i < 2 else joint(bone) - joint("thumb_02_" + side)
		var now := Basis.IDENTITY.slerp(arc(points, goals[i]), clampf(amount / 85.0, 0.0, 1.0))
		local[bone] = before.inverse() * now
		before = now


## The turn each bone makes against its parent, in the skeleton's own rest axes.
func pose_of(i: int) -> Quaternion:
	var here := absolute(bones[i]) * rest[i]
	var p := parents[i]
	var up := absolute(bones[p]) * rest[p] if p >= 0 else Basis.IDENTITY
	return Quaternion((up.inverse() * here).orthonormalized())
