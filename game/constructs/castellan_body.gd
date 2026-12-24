## The body of the Ember Castellan. Beyond what every giant does, it is held
## together by heat: pieces of its battlements circle it, the leaves of its gate
## open as the fight goes on, and its left forearm comes away and back. All that
## is laid over the clips here, because it depends on how the fight stands.
extends GiantBody

const SHARDS := 8
const ORANGE := Color(1.0, 0.42, 0.12)

var _light := OmniLight3D.new()
var _shards: Array[int] = []
var _home: Array[Vector3] = []  # where each piece circles, in the body's own frame
var _bone := {}
var _rise := 0.0    # 0 lying about as rubble, 1 in the air
var _thrown := 0.0  # 1 while its pieces are away, coming down on somebody
var _open := 0.0    # the gate's leaves: 0 shut, 1 open, 2 torn off
var _turn := 0.0
var _clock := 0.0


func _ready() -> void:
	super()
	banked = 0.22  # its fire never went out
	_power = banked
	var s := model.skeleton
	for i in SHARDS:
		_shards.append(s.find_bone("shard%d" % i))
		_home.append(s.get_bone_rest(_shards[i]).origin)
	for n in ["plate_l", "plate_r", "fore_l", "arm_l", "chest"]:
		_bone[n] = s.find_bone(n)
	_light.light_color = ORANGE
	_light.omni_range = 17.0
	_light.light_energy = 0.0
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 60.0
	_light.distance_fade_length = 20.0
	add_child(_light)
	_hold(0.0)


func phase() -> int:
	var f := foe()
	return f.mind.phase if f else 0


func show_motion(delta: float, way: Vector3, mood: String, guarding: bool, busy: bool, tempo: float) -> void:
	super(delta, way, mood, guarding, busy, tempo)
	_hold(delta)


func _hold(delta: float) -> void:
	_clock += delta
	var up := state != ASLEEP and state != SETTLING and not _fallen
	var clip := model.clip
	var t := model.at()
	_rise = move_toward(_rise, 1.0 if up else 0.0, delta * (0.35 if up else (0.9 if _fallen else 0.3)))
	var late := phase()
	var away := clip == "hail" and t > 1.62 and t < 3.0
	_thrown = move_toward(_thrown, 1.0 if away else 0.0, delta * (4.0 if away else 0.9))
	# During the change the leaves move with the clip, not before it.
	var want := float(late)
	if clip == "unbank" and t < 2.8:
		want = float(late - 1)
	if _fallen:
		want = 2.0
	_open = move_toward(_open, want, delta * (3.0 if clip == "unbank" else 0.8))
	_turn += delta * [0.35, 0.8, 1.5][clampi(late, 0, 2)] * (1.0 + (2.0 if clip in ["hail", "erupt"] and t < 1.6 else 0.0))
	_shard_poses()
	_gate()
	_forearm(clip, t)
	_light.position = _light.position.lerp(to_local(model.bone("core")) + Vector3(0, 0, -1.6), 0.5)
	var beat := 1.0 + 0.16 * sin(_clock * 2.3) + 0.08 * sin(_clock * 7.1)
	_light.light_energy = _power * beat * (1.4 + 1.5 * minf(_open, 1.0) + 0.6 * maxf(0.0, _open - 1.0))
	_light.visible = _light.light_energy > 0.02 and detail < 2


func _shard_poses() -> void:
	var s := model.skeleton
	for i in SHARDS:
		var h := _home[i]
		var a := atan2(h.x, h.z) + _turn * (1.0 if i % 2 else 0.86)
		var far := Vector2(h.x, h.z).length() * (1.0 + 0.10 * sin(_clock * 0.9 + i * 1.7) + 0.12 * phase())
		var there := Vector3(sin(a) * far, h.y + 0.35 * sin(_clock * 1.1 + i * 2.2) + _thrown * 16.0, cos(a) * far)
		# At rest they lie round it, half sunk, where nobody looks twice.
		var b := i * TAU / SHARDS + 0.3 * sin(i * 5.0)
		var lying := Vector3(sin(b) * (5.6 + 1.3 * sin(i * 3.1)), 0.12, cos(b) * (5.2 + 1.1 * cos(i * 2.3)))
		var u := clampf(_rise * 1.8 - 0.8 * float(i) / SHARDS, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		s.set_bone_pose_position(_shards[i], lying.lerp(there, u))
		s.set_bone_pose_rotation(_shards[i], Quaternion.from_euler(Vector3(0.5 * i + _clock * 0.3 * u, i * 1.1 + _clock * 0.5 * u, 0.2 * u)))


func _gate() -> void:
	var s := model.skeleton
	for side: float in [1.0, -1.0]:
		var i: int = _bone["plate_l" if side > 0.0 else "plate_r"]
		var ajar := minf(_open, 1.0)
		var off := maxf(_open - 1.0, 0.0)
		var shake := 0.015 * sin(_clock * 31.0 + side) * minf(_power, 1.0) * float(_open < 0.5)
		s.set_bone_pose_position(i, s.get_bone_rest(i).origin + Vector3(side * (0.62 * ajar + 0.75 * off) + shake, 0.10 * ajar + 0.45 * off + off * 0.12 * sin(_clock * 1.7 + side), 0.28 * ajar + 0.55 * off))
		s.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(0.1 * off, side * (0.85 * ajar + 0.4 * off), side * -0.18 * ajar)))


## It never quite touches the arm. When it is thrown, it goes.
func _forearm(clip: String, t: float) -> void:
	var s := model.skeleton
	var i: int = _bone.fore_l
	var out := Vector3(0, -0.05 - 0.05 * sin(_clock * 1.6) - 0.09 * _open, 0) * _rise
	if clip == "cast":
		var u := smoothstep(1.18, 1.55, t) * (1.0 - smoothstep(1.9, 2.7, t))
		out += Vector3(0.1, -0.55, 1.0).normalized() * 6.6 * u
	if out.length_squared() < 1e-6:
		return
	var arm := s.get_bone_global_pose(_bone.arm_l).basis
	s.set_bone_pose_position(i, s.get_bone_pose_position(i) + arm.inverse() * out)
