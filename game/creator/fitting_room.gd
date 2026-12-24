## The traveler standing on the cliff while being made. Small changes go straight
## to the body; a change of people, frame or face makes a new body out of sight
## and swaps it in when it is whole, so nobody ever sees an empty place.
class_name FittingRoom
extends Node3D

## Another body stands here now.
signal arrived(avatar: Avatar)

## name -> [label, seconds, or 0 to go on until told]
const MOTIONS := {
	"stand": ["Stand", 0.0], "walk": ["Walk", 0.0], "run": ["Run", 0.0], "sprint": ["Sprint", 0.0], "jump": ["Jump", 1.5], "turn": ["Turn", 0.0],
	"reach": ["Reach", 1.6], "sit_ground": ["Sit", 0.0], "wave": ["Wave", 3.0], "talk": ["Talk", 0.0], "stretch": ["Stretch", 5.0], "dance": ["Dance", 0.0],
}
const SPEEDS := {"walk": 1.5, "run": 4.2, "sprint": 7.2}
const RISE := 6.2
const FALL := 20.0

var avatar: Avatar
var look: CharacterLook
var motion := "stand"
## Milliseconds from asking for the last new body to seeing it.
var last_swap_ms := 0.0
var _coming: Avatar
var _wanted: CharacterLook
var _asked := 0
var _since := 0.0
var _up := 0.0
var _speed := 0.0
var _spin := 0.0


func show_look(to: CharacterLook) -> void:
	look = to.copy()
	if _coming:
		_wanted = look  # only the newest is worth making next
		if _coming.adjust(look):
			_wanted = null
		return
	if avatar and avatar.adjust(look):
		return
	_asked = Time.get_ticks_usec()
	_coming = Avatar.new()
	_coming.visible = false
	_coming.set_process(false)
	add_child(_coming)
	_coming.wear(look)


func is_settled() -> bool:
	return _coming == null and _wanted == null and not (avatar and avatar.figure() is PlayerBody and avatar.figure().villager._task >= 0)


## Waits for the body instead of letting it arrive. For tests and pictures.
func finish() -> void:
	while _coming:
		if _coming.figure() is PlayerBody:
			_coming.figure().finish()
		_take()
	if avatar and avatar.figure() is PlayerBody:
		avatar.figure().finish()


func _take() -> void:
	var old := avatar
	avatar = _coming
	_coming = null
	avatar.visible = true
	if old:
		avatar.rotation = old.rotation
		avatar.position = old.position
		old.queue_free()
	last_swap_ms = (Time.get_ticks_usec() - _asked) / 1000.0
	_perform()  # goes on where the last body was; a jump does not start again
	arrived.emit(avatar)
	if _wanted:
		var next := _wanted
		_wanted = null
		show_look(next)


## Motions this body really has.
func motions() -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in MOTIONS:
		if id in ["stand", "walk", "run", "sprint", "jump", "reach"]:
			out.append(id)
		elif avatar and avatar.figure() is PlayerBody and avatar.figure().villager.animation.has_animation("turn_left" if id == "turn" else id):
			out.append(id)
	return out


func move_as(id: String) -> void:
	motion = id if MOTIONS.has(id) else "stand"
	_since = 0.0
	_spin = 0.0
	if avatar == null:
		return
	_perform()
	if motion == "jump":
		_up = RISE
	if motion == "reach":
		avatar.reach()


func _perform() -> void:
	if motion == "turn":
		avatar.perform("turn_left")
	else:
		avatar.perform("" if motion in ["stand", "walk", "run", "sprint", "jump", "reach"] else motion)


## Degrees a second the body turns by itself, for the camera to follow.
func spin() -> float:
	return _spin


func _process(delta: float) -> void:
	if _coming and (_coming.figure() is LioraBody or (_coming.figure() is PlayerBody and _coming.figure().villager.is_built)):
		_take()
	if avatar == null:
		return
	_since += delta
	if avatar.figure() is PlayerBody and avatar.figure().villager.serpent:
		avatar.figure().villager.serpent.turntable = motion != "turn"
	var lasts: float = MOTIONS[motion][1]
	if lasts > 0.0 and _since > lasts:
		move_as("stand")
	_spin = 1.1 if motion == "turn" else 0.0
	_speed = move_toward(_speed, SPEEDS.get(motion, 0.0), delta * 6.0)
	var airborne := false
	if motion == "jump" and _since > 0.1 and (_up > 0.0 or avatar.position.y > 0.0):
		_up -= FALL * delta
		avatar.position.y = maxf(0.0, avatar.position.y + _up * delta)
		airborne = avatar.position.y > 0.0
	elif motion != "jump":
		avatar.position.y = move_toward(avatar.position.y, 0.0, delta * 4.0)
	avatar.animate(delta, _speed, airborne)
