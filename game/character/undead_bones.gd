## Threads loose bones along a skeleton's joints. It needs only the rig's usual
## bone names, so any body of any proportion can be given a frame of its own.
class_name UndeadBones
extends RefCounted

## [piece, bone that carries it, transform] for each bone under the skin.
## `joints`: bone name -> rest position. `size`: 1 for a person of about 1.7 m.
## `facing` turns the ribs toward a body's front, for models that look along +Z.
static func thread(joints: Dictionary, size: float, facing := Basis.IDENTITY) -> Array:
	var out := []
	for s in ["_l", "_r"]:
		var elbow: Vector3 = joints["lowerarm" + s]
		var wrist: Vector3 = joints["hand" + s]
		_bone(out, "clavicle" + s, joints["clavicle" + s], joints["upperarm" + s], 0.011 * size)
		_bone(out, "upperarm" + s, joints["upperarm" + s], elbow, 0.018 * size)
		var across: Vector3 = (joints["index_01" + s] - joints["pinky_01" + s]).normalized() * 0.013 * size
		_bone(out, "lowerarm" + s, elbow - across, wrist - across, 0.0105 * size)
		_bone(out, "lowerarm" + s, elbow + across, wrist + across, 0.0120 * size)
		for f in ["index", "middle", "ring", "pinky", "thumb"]:
			var a: Vector3 = joints[f + "_01" + s]
			var b: Vector3 = joints[f + "_02" + s]
			var c: Vector3 = joints[f + "_03" + s]
			if f != "thumb":
				_bone(out, "hand" + s, wrist.lerp(a, 0.16), a, 0.0068 * size)
			_bone(out, f + "_01" + s, a, b, 0.0062 * size)
			_bone(out, f + "_02" + s, b, c, 0.0056 * size)
			_bone(out, f + "_03" + s, c, c + (c - b) * 0.85, 0.0048 * size)
		var knee: Vector3 = joints["calf" + s]
		var ankle: Vector3 = joints["foot" + s]
		var out_side := Vector3(signf(ankle.x) * 0.019 * size, 0, 0)
		_bone(out, "thigh" + s, joints["thigh" + s], knee, 0.024 * size)
		_bone(out, "calf" + s, knee, ankle, 0.020 * size)
		_bone(out, "calf" + s, knee + out_side, ankle + out_side, 0.0095 * size)
	var chest: Vector3 = joints["spine_03"]
	var neck: Vector3 = joints["neck_01"]
	var head: Vector3 = joints["head"]
	for i in 6:
		var t := (i + 0.2) / 6.0
		_disc(out, "neck_01", neck.lerp(head, t), head - neck, 0.026 * size, facing)
	for i in 3:
		_disc(out, "spine_03", chest.lerp(neck, 0.45 + i * 0.2), neck - chest, 0.030 * size, facing)
	var wide := absf(joints["upperarm_l"].x - joints["upperarm_r"].x) * 0.70
	out.append(["bone_ribcage", "spine_03", Transform3D(facing * Basis.from_scale(Vector3(wide, wide * 1.15, wide * 0.60)), neck + Vector3(0, -0.60 * wide, 0.0))])
	return out

## The long back of somebody without legs: vertebrae to the tip and a pair of ribs at
## each, as [piece, how many bones down, transform].
static func serpent(body: Dictionary, size: float) -> Array:
	var out := []
	var root: Vector3 = body.root
	var girth: PackedFloat32Array = body.girth
	for i in int(body.bones):
		var at := root - Vector3(0, i * float(body.step), 0)
		var r := girth[i]
		var spine := at + Vector3(0, 0, r * 0.34)
		for k in 2:
			_disc(out, str(i), spine - Vector3(0, (k * 0.5 - 0.25) * float(body.step), 0), Vector3.UP, clampf(r * 0.24, 0.008, 0.034 * size), Basis.IDENTITY)
		if r > 0.035 and i > 0:
			for side: float in [-1.0, 1.0]:
				var wide := spine + Vector3(side * r * 0.72, -0.02 * size, -r * 0.30)
				_bone(out, str(i), spine, wide, r * 0.055)
				_bone(out, str(i), wide, spine + Vector3(side * r * 0.42, -0.035 * size, -r * 0.98), r * 0.045)
	return out

## The arms within a pair of wings, spread and with the shoulder at the origin, as
## [piece, how many bones in, transform].
static func wings(frame: Array, size: float) -> Array:
	var out := []
	for side in 2:
		var x := -1.0 if side == 0 else 1.0
		for i in frame.size():
			var b: Dictionary = frame[i]
			if int(b.parent) < 0:
				continue
			var quill: bool = (b.name as String).begins_with("quill")
			var a := deg_to_rad(b.open)
			var from := Vector3(x * b.at[0], b.at[1], b.at[2]) * size
			var to := from + Vector3(x * cos(a), sin(a), 0) * float(b.long) * size * (0.13 if quill else 1.0)
			var carrier := str(side * frame.size() + i)
			if b.name == "fore":
				_bone(out, carrier, from + Vector3(0, 0.013, 0) * size, to + Vector3(0, 0.010, 0) * size, 0.0070 * size)
			_bone(out, carrier, from, to, (0.0035 if quill else 0.0125 if b.name == "arm" else 0.0100) * size)
	return out

static func _bone(out: Array, carrier: String, from: Vector3, to: Vector3, radius: float) -> void:
	var y := to - from
	var x := y.cross(Vector3.BACK if absf(y.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	out.append(["bone_long", carrier, Transform3D(Basis(x * radius, y, z * radius), from)])

static func _disc(out: Array, carrier: String, at: Vector3, up: Vector3, radius: float, facing: Basis) -> void:
	var y := up.normalized()
	var x := y.cross(facing.z).normalized()
	out.append(["bone_vertebra", carrier, Transform3D(Basis(x, y, x.cross(y)).scaled_local(Vector3.ONE * radius), at)])

## Where the lights sit in the kit's human skull, and how big they are there.
const HUMAN_SOCKET := Vector3(0.321, 7.215, -1.272)
const HUMAN_LIGHT := 0.065

static func human_light(side: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * HUMAN_LIGHT), HUMAN_SOCKET * Vector3(side, 1, 1))

## A whole frame for a skeleton that is not one of the people kit's, as one mesh
## under it. `skull` carries the kit's skull (decimetres, facing -Z) into place.
static func dress(skeleton: Skeleton3D, size: float, skull: Transform3D, profile: DecayProfile) -> MeshInstance3D:
	var kit := PeopleKit.shared()
	var joints := {}
	for i in skeleton.get_bone_count():
		joints[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i).origin
	var parts := thread(joints, size, skull.basis.orthonormalized())
	parts.append(["human_skull", "head", skull])
	for side in [1.0, -1.0]:
		parts.append(["socket_light", "head", skull * human_light(side)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	for part: Array in parts:
		var piece: Dictionary = kit.pieces[part[0]]
		var lod: Dictionary = piece.lods[0]
		var xf: Transform3D = part[2]
		var base := verts.size()
		verts.append_array(xf * (piece.shape[0][0] as PackedVector3Array))
		normals.append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * (piece.shape[0][1] as PackedVector3Array))
		uvs.append_array(lod.uv)
		colors.append_array(lod.color)
		var carrier := skeleton.find_bone(part[1])
		for i in lod.n:
			bones.append_array([carrier, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
		for i: int in lod.index:
			index.append(base + i)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = index
	for c in 3:
		arrays[Mesh.ARRAY_CUSTOM0 + c] = Villager._fill(profile.bone[c], verts.size())
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Villager._format())
	mesh.surface_set_material(0, Villager.undead_material())
	var node := MeshInstance3D.new()
	node.name = "Bones"
	node.mesh = mesh
	node.skin = skeleton.create_skin_from_rest_transforms()
	skeleton.add_child(node)
	node.skeleton = NodePath("..")
	return node
