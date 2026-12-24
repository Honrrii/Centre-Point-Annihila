## The creator's eye. Every view is worked out from the body in front of it, so a
## dwarf's face and a stag's antlers both fit the frame. The world stands still
## behind: to see another side the traveler turns, not the camera, because the
## landscape is a painting with edges.
class_name InspectionCamera
extends Camera3D

const VIEWS := ["full", "upper", "portrait", "eyes", "lower", "back", "free"]
const TILT := [-0.16, 0.42]

var view := "full"
## Where the traveler stands across the picture, -1 left edge to 1 right edge.
var beside := -0.16
var stage: Node3D
var avatar: Avatar
## 0 is face to face.
var turn := 0.0
var tilt := 0.03
var nearness := 1.0
var lift := 0.0
var still := false  # no travelling: cut to each view

var _at := Vector3.ZERO  # looked-at point
var _far := 5.0
var _fov := 30.0
var _turn_now := 0.0
var _tilt_now := 0.03
var _measured := {}
var _started := false


func look_at_person(who: Avatar) -> void:
	avatar = who
	_measured = {}
	if avatar:
		avatar.rotation.y = PI + _turn_now


## Forget the last measurement after proportions change.
func remeasure() -> void:
	_measured = {}


func show_view(id: String, keep_turn := false) -> void:
	if not VIEWS.has(id):
		id = "full"
	view = id
	nearness = 1.0
	lift = 0.0
	tilt = 0.03
	if not keep_turn:
		turn = 2.55 if id == "back" else {"portrait": 0.32, "eyes": 0.12, "upper": 0.26}.get(id, 0.2)


## Dragging turns the traveler and tips the eye; the wheel comes closer.
func drag(by: Vector2) -> void:
	turn = wrapf(turn + by.x * 0.0085, -PI, PI)
	tilt = clampf(tilt + by.y * 0.003, TILT[0], TILT[1])


func slide(by: float) -> void:
	lift = clampf(lift + by * 0.0016, -1.2, 1.2)


func zoom(steps: float) -> void:
	nearness = clampf(nearness * pow(0.9, steps), 0.45, 1.9)


## Heights that matter, in metres: soles, hips, chest, eyes, crown and all above it.
func measure() -> Dictionary:
	if not _measured.is_empty() or avatar == null or avatar.figure() == null:
		return _measured
	var figure := avatar.figure()
	var skeleton: Skeleton3D = figure.villager.skeleton if figure is PlayerBody else figure.skeleton
	var size: float = figure.scale.y * (figure.villager.scale.y if figure is PlayerBody else 1.0)
	var y := func(bone: String) -> float: return skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin.y * size
	var m := {hips = y.call("pelvis"), chest = y.call("spine_03"), neck = y.call("neck_01"), head = y.call("head"), wide = absf(skeleton.get_bone_global_rest(skeleton.find_bone("upperarm_l")).origin.x) * size}
	m.crown = avatar.figure_height()
	m.top = maxf(m.crown + 0.05, figure.top() * size if figure is PlayerBody else 1.86 * size)
	m.face = m.head + figure.villager.eye_height() * size if figure is PlayerBody else lerpf(m.head, m.crown, 0.42)
	m.wide = maxf(m.wide, figure.reach_across() * size if figure is PlayerBody else 0.0)
	_measured = m
	return m


## What the view should hold: its middle and its height, in metres, and the lens.
func _wanted() -> Dictionary:
	var m := measure()
	if m.is_empty():
		return {middle = 1.0, tall = 2.3, fov = 30.0}
	var head: float = maxf(m.crown - m.head, 0.18)
	match view:
		"portrait":
			var top := minf(m.top, m.crown + head * 0.9)
			return {middle = lerpf(m.neck, top, 0.5) + 0.01, tall = maxf((top - m.neck) * 1.75, m.wide * 1.3), fov = 24.0}
		"eyes":
			return {middle = m.face, tall = head * 1.7, fov = 22.0}
		"upper":
			return {middle = lerpf(m.hips, m.top, 0.52), tall = (m.top - m.hips) * 1.35, fov = 27.0}
		"lower":
			return {middle = m.hips * 0.52, tall = m.hips * 1.5, fov = 27.0}
	if avatar.figure() is PlayerBody and avatar.figure().villager.serpent:  # room for the coil beside her
		return {middle = m.top * 0.47, tall = m.top * 1.48, fov = 30.0}
	return {middle = m.top * 0.455, tall = m.top * 1.33, fov = 30.0}  # room for the toolbar under the feet


func _process(delta: float) -> void:
	var w := _wanted()
	var ease := 1.0 if still or not _started else 1.0 - exp(-4.2 * delta)
	_started = _started or avatar != null
	_fov = lerpf(_fov, w.fov, ease)
	var far: float = w.tall * 0.5 / tan(deg_to_rad(_fov) * 0.5) * nearness
	_far = lerpf(_far, clampf(far, 0.6, 9.0), ease)
	_at = _at.lerp(Vector3(0, w.middle + lift, 0), ease)
	_tilt_now = lerpf(_tilt_now, tilt, 1.0 if still else 1.0 - exp(-9.0 * delta))
	_turn_now = lerp_angle(_turn_now, turn, 1.0 if still else 1.0 - exp(-7.0 * delta))
	if avatar:
		avatar.rotation.y = PI + _turn_now
	var home: Vector3 = stage.stand.global_position if stage and stage.get("stand") else Vector3.ZERO
	if avatar:
		home.y += avatar.position.y * 0.8  # a jump stays in the picture, and still reads as one
	var shape := get_viewport().get_visible_rect().size
	var half := tan(deg_to_rad(_fov) * 0.5) * shape.x / maxf(shape.y, 1.0)
	var aside := Vector3(-beside * half * _far, 0, 0)
	var from := home + _at + aside + Vector3(0, sin(_tilt_now), cos(_tilt_now)) * _far
	from.y = maxf(from.y, home.y + 0.16)
	fov = _fov
	if stage and stage.has_method("clamp_view"):
		global_transform = stage.clamp_view(from, home + _at + aside, _fov)
	else:
		look_at_from_position(from, home + _at + aside)
	if stage and stage.has_method("set_focus"):
		# The far land softens as the eye comes closer, and is sharp in the wide view.
		stage.set_focus(_far, clampf(remap(_far, 1.0, 3.6, 1.0, 0.0), 0.0, 1.0) * 0.7)


## Where on the body the eye is resting, for the traveler to glance back at.
func eye() -> Vector3:
	return global_position
