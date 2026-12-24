# godot --headless --script tools/run_tool.gd -- res://tools/combat/make_combat_clips.gd
# Draws every fighting clip for Liora and for each family of townspeople, from
# tools/combat/choreography.gd and the times in combat/moves.gd. Writes
#   assets/characters/liora/liora_combat.res
#   assets/characters/people/combat/<family>.res
# Run again after changing either file, or if a skeleton's rest pose changes.
extends Node

const Rig := preload("res://tools/combat/combat_rig.gd")
const Dance := preload("res://tools/combat/choreography.gd")
const RATE := 30.0
## The body each family's clips are measured on.
const FAMILIES := {"humanoid": "woman", "serpent": "lamia", "compact": "dwarf", "paw": "lean", "hoof": "graceful", "large": "bear"}


## Struck from the front a serpent can't go down on her back, for her own coils lie
## there: she reels, turns aside and falls next to them. Degrees she turns.
const ASIDE := 60.0

var _coils := false  # the body being drawn lies in coils behind itself


func _ready() -> void:
	var liora := (load("res://assets/characters/liora/liora.glb") as PackedScene).instantiate()
	var skeleton: Skeleton3D = liora.find_child("Skeleton3D", true, false)
	var rig := Rig.new()
	rig.setup(skeleton, Basis(Vector3.UP, PI))
	var lib := _library(rig, skeleton, "Liora/Skeleton3D", Basis(Vector3.UP, PI), false, 1.0)
	_save(lib, "res://assets/characters/liora/liora_combat.res")
	liora.free()
	DirAccess.make_dir_recursive_absolute(PeopleKit.PATH + "combat")
	for family: String in FAMILIES:
		var recipe := VillagerRecipe.new()
		recipe.build = FAMILIES[family]
		var who := Villager.new()
		who.recipe = recipe
		add_child(who)
		_coils = who.serpent != null
		rig = Rig.new()
		rig.setup(who.skeleton)
		_save(_library(rig, who.skeleton, "Skeleton", Basis.IDENTITY, true, who.skeleton.motion_scale), PeopleKit.PATH + "combat/%s.res" % family)
		who.free()
	get_tree().quit()


func _save(lib: AnimationLibrary, path: String) -> void:
	var err := ResourceSaver.save(lib, path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d clips, %s" % [path, lib.get_animation_list().size(), error_string(err)])


func _library(rig: Rig, skeleton: Skeleton3D, path: String, turn: Basis, travels: bool, scale_: float) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for weapon: String in Array(Moves.WEAPONS) + ["shield"]:
		var wanted := Moves.clips(weapon)
		for clip: String in wanted:
			lib.add_animation("%s_%s" % [weapon, clip], _clip(rig, skeleton, path, turn, travels, scale_, weapon, clip, wanted[clip]))
	return lib


func _clip(rig: Rig, skeleton: Skeleton3D, path: String, turn: Basis, travels: bool, scale_: float, weapon: String, clip: String, seconds: float) -> Animation:
	var a := Animation.new()
	a.length = absf(seconds)
	a.loop_mode = Animation.LOOP_LINEAR if seconds < 0.0 else Animation.LOOP_NONE
	# Slow clips need fewer drawings than blows.
	var count := int(ceilf(a.length * (12.0 if clip in ["stance", "guard"] else RATE)))
	var turns: Array[Array] = []
	var places: Array[Vector3] = []
	missed = 0.0
	for k in count + 1:
		var t := a.length * k / count
		var p := Dance.pose(weapon, clip, t, a.length)
		var aside := Basis.IDENTITY
		if _coils and clip == "fall_b":
			p = Dance.between(p, Dance.pose(weapon, "fall_f", t, a.length), smoothstep(0.08, 0.30, t))
			aside = Basis(Vector3.UP, deg_to_rad(ASIDE * smoothstep(0.10, 0.70, t)))
		solve(rig, p)
		var row: Array[Quaternion] = []
		for i in rig.bones.size():
			row.append(rig.pose_of(i))
		if aside != Basis.IDENTITY:
			var hips: int = rig.id["pelvis"]
			var over := rig.rest[rig.parents[hips]] if rig.parents[hips] >= 0 else Basis.IDENTITY
			row[hips] = Quaternion(over.inverse() * aside * over) * row[hips]
		turns.append(row)
		places.append(aside * rig.hips)
	if missed > 0.02:
		print("  %s %s: the left hand falls %.2f m short" % [weapon, clip, missed])
	for i in rig.bones.size():
		var bone := rig.bones[i]
		if not _moves(rig, i):
			continue
		var track := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(track, NodePath("%s:%s" % [path, bone]))
		var first: Quaternion = turns[0][i]
		var still := turns.all(func(row: Array) -> bool: return first.angle_to(row[i]) < 0.002)
		for k in (1 if still else count + 1):
			a.rotation_track_insert_key(track, a.length * k / count, turns[k][i])
	var track := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(track, NodePath("%s:%s" % [path, "hips_travel" if travels else "pelvis"]))
	var i: int = rig.id["pelvis"]
	var home := skeleton.get_bone_rest(i).origin
	var up := rig.rest[rig.parents[i]] if rig.parents[i] >= 0 else Basis.IDENTITY
	for k in count + 1:
		var at := places[k] / scale_ if travels else home + up.inverse() * places[k]
		a.position_track_insert_key(track, a.length * k / count, at)
	return a


## Hair, ears, lids and scarves are left to whatever moves them already.
func _moves(rig: Rig, i: int) -> bool:
	var bone := rig.bones[i]
	for part in ["pelvis", "spine", "thigh", "calf", "foot", "ball", "clavicle", "neck", "upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"]:
		if bone.begins_with(part) or bone == "head":
			return true
	return false


## Worst gap between a second hand and its weapon since last cleared, metres.
static var missed := 0.0

static func solve(rig: Rig, p: Dictionary) -> void:
	rig.clear()
	var g := rig.leg_scale
	var h := rig.hand_scale
	rig.hips = _v(p.hip) * g
	rig.turn("pelvis", p.tip.x, p.tip.y, p.turn)
	var shares := {"spine_01": 0.40, "spine_02": 0.35, "spine_03": 0.25}
	for bone: String in shares:
		var k: float = shares[bone]
		rig.turn(bone, p.lean.x * k, p.lean.y * k, p.lean.z * k)
	rig.turn("neck_01", p.look.x * 0.4, p.look.y * 0.4, p.look.z * 0.45)
	rig.turn("head", p.look.x * 0.6, p.look.y * 0.6, p.look.z * 0.55)
	for side in ["l", "r"]:
		var foot := _v(p["f" + side]) * g
		var ankle := rig.joint("foot_" + side)
		var pitch: float = p["p" + side]
		# Lifting the heel turns the foot about its ball.
		var ball := rig.joint("ball_" + side) - ankle
		var yaw := Basis(Vector3.UP, deg_to_rad(p["y" + side]))
		var swing := maxf(pitch, 0.0)
		var lift := yaw * (ball - Basis(Vector3.RIGHT, -deg_to_rad(swing)) * ball) if foot.y < 0.2 else Vector3.ZERO
		rig.leg(side, Vector3(foot.x, ankle.y + foot.y, foot.z) + lift, pitch, p["y" + side], 0.16, p.knee)
	var chest := (rig.place("upperarm_l") + rig.place("upperarm_r")) * 0.5
	var right := chest + _v(p.r) * h
	var left := chest + _v(p.l) * h
	var aim := _v(p.la)
	var palm := _v(p.lp)
	var held: float = p.get("held", 1.0 if is_finite(p.on) else 0.0)
	if held > 0.0:
		var shaft := _v(p.ra).normalized()
		var hold := rig.along_shaft("l", right, shaft, p.on * h)
		# Out of the second hand's reach: the whole weapon comes nearer to it.
		for i in 6:
			if hold.miss < 0.004:
				break
			var pull: Vector3 = rig.place("upperarm_l") - (right + shaft * hold.at)
			right += pull.normalized() * hold.miss * held * 1.05
			hold = rig.along_shaft("l", right, shaft, p.on * h)
		left = left.lerp(right + shaft * hold.at, held)
		aim = aim.lerp(shaft, held)
		palm = palm.lerp(hold.palm, held)
		if held > 0.99 and hold.miss > missed:
			missed = hold.miss
	rig.hand("r", right, _v(p.ra), _v(p.rp), _e(p.re), p.right_straight > 0.5, p.rc)
	rig.hand("l", left, aim, palm, _e(p.le), p.left_straight > 0.5, p.lc)


## (right, up, forward) to the figure's axes.
static func _v(a: Vector3) -> Vector3:
	return Vector3(a.x, a.y, -a.z)


## (outward, up, back) to the figure's axes; the rig mirrors the outward part.
static func _e(a: Vector3) -> Vector3:
	return a
