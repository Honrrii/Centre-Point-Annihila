## How a player's body moves, for any people: gait by speed, jumps, reaching, the
## fighting stance and its blows, and one activity on top for previews. It is one
## AnimationTree over whatever clips the skeleton family has. PlayerBody owns one.
class_name BodyMotion
extends RefCounted

## Every gait clip is one stride. Metres a second it was drawn for, and strides a
## second at that speed, on legs of ordinary length.
const GAITS := {"walk": [1.5, 0.95], "run": [4.2, 1.45], "sprint": [7.2, 1.85]}
const STEP_SPEED := 1.9

var skeleton: Skeleton3D
var tree := AnimationTree.new()
## Leg length against the figure the clips were drawn for.
var leg := 1.0
var weapon := ""
## A shield is on the other arm.
var shielded := false
var can_fight := false
var _player: AnimationPlayer
var _speed := 0.0
var _moving := 0.0
var _air := 0.0
var _air_time := 0.0
var _was_airborne := false
var _armed := 0.0
var _guard := 0.0
var _afoot := 0.0
var _steps := Vector2.ZERO
var _turn_of := 0
var _fighting := {}
var _doing := 0.0
var _activity := ""
var _activity_clip: AnimationNodeAnimation


func _init(player: AnimationPlayer, bones: Skeleton3D, bone_path: String, fight: AnimationLibrary) -> void:
	_player = player
	skeleton = bones
	can_fight = fight != null
	if fight and not player.has_animation_library("fight"):
		player.add_animation_library("fight", fight)
	var graph := AnimationNodeBlendTree.new()
	var gait := AnimationNodeBlendSpace1D.new()
	gait.min_space = 0.0
	gait.max_space = 8.0
	gait.sync = true
	for clip: String in GAITS:
		gait.add_blend_point(_clip(clip), GAITS[clip][0], -1, clip)
	graph.add_node("idle", _clip("idle"))
	graph.add_node("gait", gait)
	graph.add_node("cadence", AnimationNodeTimeScale.new())
	graph.add_node("moving", AnimationNodeBlend2.new())
	graph.connect_node("cadence", 0, "gait")
	graph.connect_node("moving", 0, "idle")
	graph.connect_node("moving", 1, "cadence")
	var below := "moving"
	if can_fight:
		_add_stance(graph, bone_path)
		below = "armed"
	for shot: Array in [["reach", "interact", 0.12, 0.25], ["land", "land", 0.04, 0.16]]:
		graph.add_node(shot[0] + "_clip", _clip(shot[1]))
		graph.add_node(shot[0], _shot(shot[2], shot[3]))
		graph.connect_node(shot[0], 0, below)
		graph.connect_node(shot[0], 1, shot[0] + "_clip")
		below = shot[0]
	if can_fight:
		for slot: String in ["a", "b"]:
			_fighting["blow_" + slot] = _clip("fight/fists_light1")
			graph.add_node("blow_clip_" + slot, _fighting["blow_" + slot])
			graph.add_node("tempo_" + slot, AnimationNodeTimeScale.new())
			graph.add_node("blow_" + slot, _shot(0.06, 0.14))
			graph.connect_node("tempo_" + slot, 0, "blow_clip_" + slot)
			graph.connect_node("blow_" + slot, 0, below)
			graph.connect_node("blow_" + slot, 1, "tempo_" + slot)
			below = "blow_" + slot
	graph.add_node("fall", _clip("fall"))
	graph.add_node("jump_clip", _clip("jump_start"))
	graph.add_node("jump", _shot(0.05, 0.14))
	graph.add_node("air", AnimationNodeBlend2.new())
	graph.connect_node("jump", 0, "fall")
	graph.connect_node("jump", 1, "jump_clip")
	graph.connect_node("air", 0, below)
	graph.connect_node("air", 1, "jump")
	_activity_clip = _clip("idle")
	graph.add_node("activity", _activity_clip)
	graph.add_node("doing", AnimationNodeBlend2.new())
	graph.connect_node("doing", 0, "air")
	graph.connect_node("doing", 1, "activity")
	graph.connect_node("output", 0, "doing")
	tree.name = "Motion"
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.tree_root = graph
	player.get_parent().add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.active = true


## Stance, footwork and guard, laid over the ordinary gait.
func _add_stance(graph: AnimationNodeBlendTree, bone_path: String) -> void:
	var footwork := AnimationNodeBlendSpace2D.new()
	footwork.sync = true
	for step: Array in [["step_f", Vector2(0, 1)], ["step_b", Vector2(0, -1)], ["step_l", Vector2(-1, 0)], ["step_r", Vector2(1, 0)]]:
		_fighting[step[0]] = _clip("fight/fists_" + step[0])
		footwork.add_blend_point(_fighting[step[0]], step[1], -1, step[0])
	for id: String in ["stance", "guard"]:
		_fighting[id] = _clip("fight/fists_" + id)
		graph.add_node(id + "_clip", _fighting[id])
	var guard := AnimationNodeBlend2.new()
	guard.filter_enabled = true  # arms and back only: the feet keep stepping
	for i in skeleton.get_bone_count():
		var up := i
		while up >= 0 and skeleton.get_bone_name(up) != "spine_01":
			up = skeleton.get_bone_parent(up)
		if up >= 0:
			guard.set_filter_path(NodePath(bone_path + ":" + skeleton.get_bone_name(i)), true)
	graph.add_node("footwork", footwork)
	graph.add_node("pace", AnimationNodeTimeScale.new())
	graph.add_node("afoot", AnimationNodeBlend2.new())
	graph.add_node("guard", guard)
	graph.add_node("armed", AnimationNodeBlend2.new())
	graph.connect_node("pace", 0, "footwork")
	graph.connect_node("afoot", 0, "stance_clip")
	graph.connect_node("afoot", 1, "pace")
	graph.connect_node("guard", 0, "afoot")
	graph.connect_node("guard", 1, "guard_clip")
	graph.connect_node("armed", 0, "moving")
	graph.connect_node("armed", 1, "guard")


func _clip(id: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	if not _player.has_animation(id):
		push_error("BodyMotion: this body has no clip '%s'" % id)
		id = "idle"
	node.animation = id
	return node


func _shot(fade_in: float, fade_out: float) -> AnimationNodeOneShot:
	var node := AnimationNodeOneShot.new()
	node.fadein_time = fade_in
	node.fadeout_time = fade_out
	return node


# --- Each frame ---------------------------------------------------------------------------

func advance(delta: float, speed: float, airborne: bool) -> void:
	_speed = move_toward(_speed, speed, 30.0 * delta)
	_moving = move_toward(_moving, 1.0 if speed > 0.25 else 0.0, delta * 6.0)
	tree["parameters/moving/blend_amount"] = smoothstep(0.0, 1.0, _moving)
	tree["parameters/gait/blend_position"] = _speed
	tree["parameters/cadence/scale"] = LioraBody.cadence(_speed) / leg
	_air_time = _air_time + delta if airborne else 0.0
	var flying := airborne and _air_time > 0.05  # a short drop off a kerb is no jump
	if flying and not _was_airborne:
		_fire("jump")
	elif _was_airborne and not flying and speed < 2.0:
		_fire("land")
	_was_airborne = flying
	_air = move_toward(_air, 1.0 if flying else 0.0, delta * (11.0 if flying else 9.0))
	tree["parameters/air/blend_amount"] = _air
	if speed > 1.0 and tree["parameters/reach/active"]:
		_stop("reach")
	_doing = move_toward(_doing, 1.0 if _activity and speed < 0.25 and not airborne else 0.0, delta * 2.6)
	tree["parameters/doing/blend_amount"] = smoothstep(0.0, 1.0, _doing)
	tree.advance(delta)


## Metres a second the gait is drawn at.
func pace() -> float:
	return _speed


func grounded() -> float:
	return 1.0 - _air


## How much of what is seen is a fighting stance, 0 to 1.
func fighting() -> float:
	return _armed


## How much of what is seen is the activity, 0 to 1.
func busy_with() -> float:
	return _doing


## Holds a clip over standing still; "" goes back to it.
func do(activity: String) -> void:
	if activity and _player.has_animation(activity):
		_activity_clip.animation = activity
		_activity = activity
	else:
		_activity = ""


func activity() -> String:
	return _activity


func reach() -> void:
	_fire("reach")


func _fire(id: String) -> void:
	tree["parameters/%s/request" % id] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


func _stop(id: String) -> void:
	tree["parameters/%s/request" % id] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT


# --- Fighting -------------------------------------------------------------------------------

func arm(id: String, with_shield := false) -> void:
	weapon = id
	shielded = with_shield
	if id != "" and can_fight:
		for clip: String in ["stance", "guard", "step_f", "step_b", "step_l", "step_r"]:
			_fighting[clip].animation = "fight/" + Moves.clip_name(id, clip, shielded)


## Two slots take turns, so one blow melts into the next.
func blow(clip: String, fade: float) -> void:
	if not can_fight:
		return
	var last := "blow_" + "ab"[_turn_of]
	_turn_of = 1 - _turn_of
	var slot := "ab"[_turn_of]
	var graph := tree.tree_root as AnimationNodeBlendTree
	(graph.get_node(last) as AnimationNodeOneShot).fadeout_time = fade
	var next := graph.get_node("blow_" + slot) as AnimationNodeOneShot
	next.fadein_time = fade
	next.fadeout_time = 0.14
	_fighting["blow_" + slot].animation = "fight/" + Moves.clip_name(weapon if weapon else "fists", clip, shielded)
	_stop(last)
	tree["parameters/tempo_%s/scale" % slot] = 1.0
	_fire("blow_" + slot)


func rest() -> void:
	if can_fight:
		_stop("blow_a")
		_stop("blow_b")


func hold_stance(delta: float, way: Vector2, guarding: bool, running: bool, tempo: float) -> void:
	if not can_fight:
		return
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
