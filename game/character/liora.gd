## The upright player body: Liora, modelled after Honri's headshots.
## Owns her materials, clips and small signs of life (blinking, hair and scarf
## that swing). Avatar decides when she is shown; PlayerController never knows.
class_name LioraBody
extends Node3D

# Loaded when built, not preloaded: a fresh checkout parses scripts before it imports art.
const ART := "res://assets/characters/liora/"
const ONE_SIDED := preload("res://character/painted_figure.gdshader")
const TWO_SIDED := preload("res://character/painted_figure_two_sided.gdshader")
const LOOPS := ["idle", "walk", "run", "sprint", "fall"]
## Every gait clip is one full stride in one second. Metres per second each was
## drawn for, and how many strides per second she takes at that speed.
const GAITS := {"walk": [1.5, 0.95], "run": [4.2, 1.45], "sprint": [7.2, 1.85]}
## Shapes of her face that move by themselves; all others are the creator's sliders.
const MOVING := ["blink", "smile", "brow_up", "gaunt"]
## Metres a second her fighting steps are drawn for.
const STEP_SPEED := 1.9

var materials: Array[ShaderMaterial] = []
var skeleton: Skeleton3D
var tree: AnimationTree
var feet: FootPlant
## How she looks undead; null is the common kind.
var undead: DecayProfile
## Fighting: how far she is in her stance, and what she holds. See combat/.
var weapon := ""
var _armed := 0.0
var _guard := 0.0
var _afoot := 0.0
var _steps := Vector2.ZERO
var _turn_of := 0  # which of the two blow slots plays now
var _held: MeshInstance3D
var _fighting := {}  # node name -> clip, for the clips that change with the weapon
var _bones: MeshInstance3D
## Her own rests and skin binds, before anybody's proportions. See set_physique().
var _rests: Array[Transform3D] = []
var _skins := {}
var _figure := {}
var carriage := Carriage.new()
var poise := Poise.new()
var _face: MeshInstance3D
var _shaped: Array[MeshInstance3D] = []
var _blink_in := 2.0
var _blink := 0.0
var _moving := 0.0
var _air := 0.0
var _speed := 0.0
var _was_airborne := false
var _air_time := 0.0
var _lean := 0.0
var _last_yaw := 0.0
var _brow := 0.0

func _ready() -> void:
	var model := (load(ART + "liora.glb") as PackedScene).instantiate() as Node3D
	model.name = "Model"
	model.rotation.y = PI  # models face +Z, the game moves toward -Z
	add_child(model)
	skeleton = model.find_child("Skeleton3D", true, false)
	_dress(model, "Head", ONE_SIDED, "liora_head", {"alpha_is_decay": true, "has_bone_paint": true,
		"bone_paint": load(ART + "liora_skull.webp"), "gloss": 0.10, "evenness": 0.6, "turn_strength": 0.22, "rim_strength": 0.40})
	_dress(model, "Outfit", TWO_SIDED, "liora_outfit", {"relief": 1.0, "gloss": 0.04, "turn_color": Color("6a2038"), "turn_strength": 0.22})
	_dress(model, "Hair", ONE_SIDED, "liora_hair", {"relief": 0.5, "gloss": 0.22, "turn_color": Color("8a2a2c"), "turn_strength": 0.34, "rim_strength": 0.18})
	_dress(model, "Eyes", ONE_SIDED, "liora_eyes", {"is_eye": true, "alpha_is_decay": true, "evenness": 0.7, "gloss": 0.5, "turn_strength": 0.0, "rim_strength": 0.0})
	_face = model.find_child("Head", true, false)
	for part: String in ["Head", "Hair", "Eyes"]:
		_shaped.append(model.find_child(part, true, false))
	_build_animation(model)
	carriage.name = "Carriage"
	carriage.active = false
	skeleton.add_child(carriage)
	poise.name = "Poise"
	skeleton.add_child(poise)
	feet = FootPlant.new()
	feet.name = "Feet"
	skeleton.add_child(feet)
	_build_springs()

func _dress(model: Node, part: String, shader: Shader, texture: String, settings: Dictionary) -> void:
	var mesh := model.find_child(part, true, false) as MeshInstance3D
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("paint", load(ART + texture + ".webp"))
	for key in settings:
		m.set_shader_parameter(key, settings[key])
	mesh.material_override = m
	materials.append(m)

## Follows her upper back. `xform` places the child in avatar space at rest.
func back_socket(xform: Transform3D) -> Node3D:
	var bone := BoneAttachment3D.new()
	bone.name = "BackBone"
	bone.bone_name = "spine_03"
	skeleton.add_child(bone)
	var socket := Node3D.new()
	socket.name = "SocketBack"
	bone.add_child(socket)
	var avatar_to_skeleton := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("spine_03"))
	socket.transform = rest.affine_inverse() * avatar_to_skeleton * xform
	return socket

## The same stages and bones as every townsperson's, see DecayProfile.
func set_decay(value: float) -> void:
	var profile := undead if undead else DecayProfile.new()
	if value > 0.0 and _bones == null:
		# The kit's skull on her own measure: her eyes sit where its eyes do.
		var turned := Basis(Vector3.UP, PI)
		var own := _figure
		_set_figure({})
		_bones = UndeadBones.dress(skeleton, 1.05, Transform3D(turned * Basis.from_scale(Vector3(0.0965, 0.0955, 0.0955)), Vector3(0, 0.939, 0.0045)), profile)
		for m in materials:
			m.set_shader_parameter("bones_inside", true)
		_set_figure(own)
	if _bones:
		_bones.visible = value > 0.0
		profile.apply(_bones, value)
	if _face:
		_shape("gaunt", smoothstep(0.05, 0.6, value))

## Proportions as every traveler's are, -1 to 1 each: see Physique.
func set_physique(values: Dictionary) -> void:
	_remember_rests()
	var bones := PackedStringArray()
	var parents := PackedInt32Array()
	var joints := PackedVector3Array()
	var borne := PackedStringArray()
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		bones.append(bone)
		parents.append(skeleton.get_bone_parent(i))
		joints.append(_rest_of(i).origin)
		if bone.begins_with("tail_") or bone.begins_with("fringe_") or bone == "socket_back":
			borne.append(bone)
	_set_figure(Physique.solve(bones, parents, joints, values, borne))

func _remember_rests() -> void:
	if _rests.is_empty():
		for i in skeleton.get_bone_count():
			_rests.append(skeleton.get_bone_rest(i))

func _rest_of(i: int) -> Transform3D:
	var up := skeleton.get_bone_parent(i)
	return (_rest_of(up) if up >= 0 else Transform3D.IDENTITY) * _rests[i]

## {} is the body as modelled.
func _set_figure(figure: Dictionary) -> void:
	_figure = figure
	_remember_rests()
	var made := {}
	for i in skeleton.get_bone_count():
		made[i] = _rest_of(i)
		if figure:
			made[i].origin = figure.joints[i]
	for i in skeleton.get_bone_count():
		var up := skeleton.get_bone_parent(i)
		var rest: Transform3D = (made[up] as Transform3D).affine_inverse() * made[i] if up >= 0 else made[i]
		skeleton.set_bone_rest(i, rest)
		skeleton.set_bone_pose_position(i, rest.origin)
	var hips := skeleton.find_bone("pelvis")
	skeleton.motion_scale = made[hips].origin.y / _rest_of(hips).origin.y
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null or mesh.get_parent() != skeleton:
			continue
		if not _skins.has(mesh):
			_skins[mesh] = mesh.skin
		var skin: Skin = _skins[mesh]
		if figure:
			skin = skin.duplicate()
			for b in skin.get_bind_count():
				var i := skeleton.find_bone(skin.get_bind_name(b)) if skin.get_bind_name(b) else skin.get_bind_bone(b)
				var plain := _rest_of(i)
				skin.set_bind_pose(b, Physique.bind(figure, i, plain.origin, plain.basis))
		mesh.skin = skin
	carriage.set_from(figure)
	if feet:
		feet.measure()

## The face sliders her head has: the names Villager.shape_ids() uses.
func shape_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for i in (_face.mesh as ArrayMesh).get_blend_shape_count():
		var id := String((_face.mesh as ArrayMesh).get_blend_shape_name(i))
		if not id in MOVING:
			out.append(id)
	return out

## -1 to 1, 0 as she was modelled. Hair and eyes go along.
func set_shape(id: String, value: float) -> void:
	set_shapes({id: value})

func set_shapes(values: Dictionary) -> void:
	for id: String in values:
		var known := false
		for part: MeshInstance3D in _shaped:
			var i := part.find_blend_shape_by_name(id)
			if i >= 0 and not id in MOVING:
				part.set_blend_shape_value(i, clampf(values[id], -1.0, 1.0))
				known = true
		if not known:
			push_warning("LioraBody: her head has no '%s' to shape" % id)

func _shape(shape: String, amount: float) -> void:
	var i := _face.find_blend_shape_by_name(shape)
	if i >= 0:
		_face.set_blend_shape_value(i, amount)

func _build_animation(model: Node) -> void:
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for clip in LOOPS:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	var gait := AnimationNodeBlendSpace1D.new()
	gait.min_space = 0.0
	gait.max_space = 8.0
	gait.sync = true
	for clip in GAITS:
		gait.add_blend_point(_clip(clip), GAITS[clip][0], -1, clip)
	player.add_animation_library("fight", load(ART + "liora_combat.res"))
	var graph := AnimationNodeBlendTree.new()
	graph.add_node("idle", _clip("idle"))
	graph.add_node("gait", gait)
	graph.add_node("cadence", AnimationNodeTimeScale.new())
	graph.add_node("moving", AnimationNodeBlend2.new())
	graph.add_node("reach_clip", _clip("interact"))
	graph.add_node("reach", _shot(0.12, 0.25))
	graph.add_node("land_clip", _clip("land"))
	graph.add_node("land", _shot(0.04, 0.16))
	graph.add_node("fall", _clip("fall"))
	graph.add_node("jump_clip", _clip("jump_start"))
	graph.add_node("jump", _shot(0.05, 0.14))
	graph.add_node("air", AnimationNodeBlend2.new())
	graph.connect_node("cadence", 0, "gait")
	graph.connect_node("moving", 0, "idle")
	graph.connect_node("moving", 1, "cadence")
	_add_stance(graph)
	graph.connect_node("reach", 0, "armed")
	graph.connect_node("reach", 1, "reach_clip")
	graph.connect_node("land", 0, "reach")
	graph.connect_node("land", 1, "land_clip")
	graph.connect_node("jump", 0, "fall")
	graph.connect_node("jump", 1, "jump_clip")
	_add_blows(graph)
	graph.connect_node("air", 0, "blow_b")
	graph.connect_node("air", 1, "jump")
	graph.connect_node("output", 0, "air")
	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	tree.tree_root = graph
	model.add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.active = true

## Her fighting stance, its footwork and her guard, laid over the ordinary gait.
func _add_stance(graph: AnimationNodeBlendTree) -> void:
	var footwork := AnimationNodeBlendSpace2D.new()
	footwork.sync = true
	for step: Array in [["step_f", Vector2(0, 1)], ["step_b", Vector2(0, -1)], ["step_l", Vector2(-1, 0)], ["step_r", Vector2(1, 0)]]:
		_fighting[step[0]] = _clip("fight/fists_" + step[0])
		footwork.add_blend_point(_fighting[step[0]], step[1], -1, step[0])
	for id in ["stance", "guard"]:
		_fighting[id] = _clip("fight/fists_" + id)
		graph.add_node(id + "_clip", _fighting[id])
	graph.add_node("footwork", footwork)
	graph.add_node("pace", AnimationNodeTimeScale.new())
	graph.add_node("afoot", AnimationNodeBlend2.new())
	var guard := AnimationNodeBlend2.new()
	guard.filter_enabled = true  # arms and back only: the feet keep stepping
	for i in skeleton.get_bone_count():
		var up := i
		while up >= 0 and skeleton.get_bone_name(up) != "spine_01":
			up = skeleton.get_bone_parent(up)
		if up >= 0:
			guard.set_filter_path(NodePath("Liora/Skeleton3D:" + skeleton.get_bone_name(i)), true)
	graph.add_node("guard", guard)
	graph.add_node("armed", AnimationNodeBlend2.new())
	graph.connect_node("pace", 0, "footwork")
	graph.connect_node("afoot", 0, "stance_clip")
	graph.connect_node("afoot", 1, "pace")
	graph.connect_node("guard", 0, "afoot")
	graph.connect_node("guard", 1, "guard_clip")
	graph.connect_node("armed", 0, "moving")
	graph.connect_node("armed", 1, "guard")

## Two slots take turns, so one blow melts into the next. "tempo" holds a blow
## still for the instant it lands, and holds the last pose of a yield.
func _add_blows(graph: AnimationNodeBlendTree) -> void:
	var below := "land"
	for slot in ["a", "b"]:
		_fighting["blow_" + slot] = _clip("fight/fists_light1")
		graph.add_node("blow_clip_" + slot, _fighting["blow_" + slot])
		graph.add_node("tempo_" + slot, AnimationNodeTimeScale.new())
		graph.add_node("blow_" + slot, _shot(0.06, 0.14))
		graph.connect_node("tempo_" + slot, 0, "blow_clip_" + slot)
		graph.connect_node("blow_" + slot, 0, below)
		graph.connect_node("blow_" + slot, 1, "tempo_" + slot)
		below = "blow_" + slot

## Takes a weapon in hand; "" puts it away and leaves the stance.
func arm(id: String) -> void:
	weapon = id
	if _held == null:
		var hand := BoneAttachment3D.new()
		hand.name = "Weapon"
		hand.bone_name = "hand_r"
		skeleton.add_child(hand)
		_held = MeshInstance3D.new()
		hand.add_child(_held)
		_held.transform = WeaponArt.grip(skeleton, "r", Basis(Vector3.UP, PI))
	_held.mesh = null if id in ["", "fists"] else WeaponArt.mesh(id)
	if id != "":
		for clip in ["stance", "guard", "step_f", "step_b", "step_l", "step_r"]:
			_fighting[clip].animation = "fight/%s_%s" % [id, clip]

## The held weapon, for trails; null with bare hands.
func held() -> MeshInstance3D:
	return _held if _held and _held.mesh else null

## One fighting move from its start.
func blow(clip: String, fade: float) -> void:
	var last := "blow_" + ("b" if _turn_of else "a")
	_turn_of = 1 - _turn_of
	var slot := "ab"[_turn_of]
	var graph := tree.tree_root as AnimationNodeBlendTree
	(graph.get_node(last) as AnimationNodeOneShot).fadeout_time = fade
	(graph.get_node("blow_" + slot) as AnimationNodeOneShot).fadein_time = fade
	(graph.get_node("blow_" + slot) as AnimationNodeOneShot).fadeout_time = 0.14
	_fighting["blow_" + slot].animation = "fight/%s_%s" % [weapon, clip]
	tree["parameters/%s/request" % last] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT
	tree["parameters/tempo_%s/scale" % slot] = 1.0
	tree["parameters/blow_%s/request" % slot] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE

## Lets go of whatever move is playing.
func rest() -> void:
	for slot in ["a", "b"]:
		tree["parameters/blow_%s/request" % slot] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT

## Every tick while fighting. `way` is where she steps, in her own frame (x right,
## y ahead) in metres a second; `tempo` is the speed of the move she is in.
func hold_stance(delta: float, way: Vector2, guarding: bool, running: bool, tempo: float) -> void:
	_armed = move_toward(_armed, 0.0 if weapon == "" or running else 1.0, delta * 6.0)
	_guard = move_toward(_guard, 1.0 if guarding else 0.0, delta * 10.0)
	_afoot = move_toward(_afoot, 1.0 if way.length() > 0.2 else 0.0, delta * 7.0)
	_steps = _steps.move_toward(way.normalized() if way.length() > 0.2 else _steps, delta * 8.0)
	tree["parameters/armed/blend_amount"] = smoothstep(0.0, 1.0, _armed)
	tree["parameters/guard/blend_amount"] = smoothstep(0.0, 1.0, _guard)
	tree["parameters/afoot/blend_amount"] = smoothstep(0.0, 1.0, _afoot)
	tree["parameters/footwork/blend_position"] = _steps
	tree["parameters/pace/scale"] = clampf(way.length() / STEP_SPEED, 0.5, 1.7)
	tree["parameters/tempo_%s/scale" % "ab"[_turn_of]] = tempo

func _clip(clip: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = clip
	return node

func _shot(fade_in: float, fade_out: float) -> AnimationNodeOneShot:
	var node := AnimationNodeOneShot.new()
	node.fadein_time = fade_in
	node.fadeout_time = fade_out
	return node

func _build_springs() -> void:
	var spring := SpringBoneSimulator3D.new()
	spring.name = "HairAndScarf"
	skeleton.add_child(spring)
	spring.setting_count = 2
	for i in 2:
		var chain: String = ["fringe", "tail"][i]
		spring.set_root_bone_name(i, chain + "_01")
		spring.set_end_bone_name(i, chain + "_03")
		spring.set_extend_end_bone(i, true)
		spring.set_end_bone_length(i, [0.06, 0.12][i])
		spring.set_stiffness(i, [2.6, 0.7][i])
		spring.set_drag(i, [0.45, 0.35][i])
		spring.set_gravity(i, [0.0, 0.55][i])
		spring.set_radius(i, [0.012, 0.03][i])
		spring.set_enable_all_child_collisions(i, true)
	# Keep the scarf end off her back and legs, and the fringe off her cheek.
	_collider(spring, "head", 0.092, 0.0, Vector3(0, 0.02, 0.015))
	_collider(spring, "spine_02", 0.125, 0.42, Vector3(0, 0.02, -0.01))
	_collider(spring, "pelvis", 0.165, 0.40, Vector3(0, -0.06, -0.01))

func _collider(spring: SpringBoneSimulator3D, bone: String, radius: float, height: float, offset: Vector3) -> void:
	var shape: SpringBoneCollision3D
	if height > 0.0:
		var capsule := SpringBoneCollisionCapsule3D.new()
		capsule.radius = radius
		capsule.height = height
		shape = capsule
	else:
		var ball := SpringBoneCollisionSphere3D.new()
		ball.radius = radius
		shape = ball
	spring.add_child(shape)
	shape.bone_name = bone
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	# Offsets are given along the skeleton's own axes, not the bone's.
	shape.position_offset = rest.basis.inverse() * offset
	shape.rotation_offset = rest.basis.get_rotation_quaternion().inverse()

func animate(delta: float, speed: float, airborne: bool) -> void:
	_speed = move_toward(_speed, speed, 30.0 * delta)
	_moving = move_toward(_moving, 1.0 if speed > 0.25 else 0.0, delta * 6.0)
	tree["parameters/moving/blend_amount"] = smoothstep(0.0, 1.0, _moving)
	tree["parameters/gait/blend_position"] = _speed
	tree["parameters/cadence/scale"] = cadence(_speed)
	# Short drops off a kerb do not count as a jump.
	_air_time = _air_time + delta if airborne else 0.0
	var flying := airborne and _air_time > 0.05
	if flying and not _was_airborne:
		tree["parameters/jump/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE
	elif _was_airborne and not flying and speed < 2.0:
		tree["parameters/land/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE
	_was_airborne = flying
	_air = move_toward(_air, 1.0 if flying else 0.0, delta * (11.0 if flying else 9.0))
	tree["parameters/air/blend_amount"] = _air
	feet.grip = 1.0 - _air
	feet.pace = _speed
	if speed > 1.0 and tree["parameters/reach/active"]:
		tree["parameters/reach/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT
	# Lean into turns, more at speed.
	var yaw := global_rotation.y
	var turn := wrapf(yaw - _last_yaw, -PI, PI) / maxf(delta, 0.001)
	_last_yaw = yaw
	poise.amount = 1.0 - 0.8 * _armed
	poise.advance(delta, speed, turn)
	_lean = lerpf(_lean, clampf(turn * _speed * 0.0065, -0.22, 0.22), 1.0 - exp(-8.0 * delta))
	rotation.z = _lean

## Strides per second at a given ground speed, so feet match the road.
static func cadence(speed: float) -> float:
	var walk: Array = GAITS["walk"]
	var run: Array = GAITS["run"]
	var sprint: Array = GAITS["sprint"]
	if speed < walk[0]:
		return maxf(0.35, speed / walk[0] * walk[1])
	if speed < run[0]:
		return remap(speed, walk[0], run[0], walk[1], run[1])
	return remap(speed, run[0], sprint[0], run[1], sprint[1])

## Reach out to something in the world.
func reach() -> void:
	tree["parameters/reach/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE
	_brow = 1.0

func _process(delta: float) -> void:
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 1.0
		_blink_in = randf_range(2.2, 5.5)
	_blink = maxf(0.0, _blink - delta * 5.5)
	_shape("blink", sin(_blink * PI))
	_brow = maxf(0.0, _brow - delta * 0.7)
	_shape("brow_up", smoothstep(0.0, 0.4, _brow) * 0.7)
