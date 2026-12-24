## What a foe looks like. Foe tells it what is happening; it decides how that is
## shown. Bodies for people and for creatures extend this.
##
## Clips every body should have: idle, walk, run, threaten, flinch (also _l _r
## _b), stagger, fall_f, fall_b, and one for each of its attacks. A body without
## one of the four flinches or falls may show its plain one.
class_name FoeBody
extends Node3D

## The row in Bestiary, and a number that is this one's own, for variety.
var kind: Dictionary
var dice := 0


## A move begins: a blow, a flinch, a fall. `clip` is held to its last frame if
## nothing follows.
func play(_clip: String, _fade: float) -> void:
	pass


## Every frame. `way` is velocity in the body's own frame (x right, -z ahead),
## mood is calm, wary or fight; tempo is how fast the present move runs, 0 to
## hold still.
func show_motion(_delta: float, _way: Vector3, _mood: String, _guarding: bool, _busy: bool, _tempo: float) -> void:
	pass


## What to do with quiet hours in one place: a post of a Camp, or {} for nothing
## in particular.
func keep_to(_post: Dictionary) -> void:
	pass


func look_toward(_point: Variant) -> void:
	pass


## Where the glint before a blow shows: the hand, the horns, the mouth.
func warn_point(_move: Dictionary) -> Vector3:
	return global_position + Vector3.UP


## What leaves a streak in the air, if anything.
func held() -> MeshInstance3D:
	return null


## Each frame, for what moves in the hands of itself: a bowstring.
func work_weapon(_fighter: Fighter) -> void:
	pass


## Its name in the Armory; "" for the plain weapon of the family.
func held_item() -> String:
	return ""


## 0 near, 1 middling, 2 far.
func set_detail(_level: int) -> void:
	pass


## The body goes: called once, some time after a defeat. Free the foe through
## the callable when nothing is left to see.
func go(gone: Callable) -> void:
	var t := create_tween()
	t.tween_property(self, "position:y", position.y - 1.2, 3.0).set_ease(Tween.EASE_IN)
	t.tween_callback(gone)
