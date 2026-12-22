## Finds the best Interactable in reach and in front of the player.
## Reach is the sensor's own shape, the same for every body type.
class_name InteractionSensor
extends Area3D

signal focus_changed(target: Interactable)

## Minimum dot product between facing and the direction to the target.
@export var facing_tolerance := -0.2

var focus: Interactable

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	monitorable = false

func _physics_process(_delta: float) -> void:
	var best: Interactable = null
	var best_score := INF
	var owner_body := get_parent() as PlayerController
	var forward := owner_body.facing() if owner_body else -global_basis.z
	for area in get_overlapping_areas():
		var item := area as Interactable
		if item == null or (not item.enabled and item.unavailable_prompt.is_empty()):
			continue
		var to := item.global_position - global_position
		to.y = 0
		var dist := to.length()
		var dot := forward.dot(to / dist) if dist > 0.05 else 1.0
		if dot < facing_tolerance:
			continue
		var score := dist - 1.5 * dot + item.rank * 0.5
		if score < best_score:
			best_score = score
			best = item
	if best != focus:
		focus = best
		focus_changed.emit(focus)

func try_interact() -> bool:
	if focus and focus.can_interact():
		var target := focus
		if target.interact(get_parent()):
			_show_reach(target)
			return true
	return false

## She reaches out to things, not to people she is talking with.
func _show_reach(target: Interactable) -> void:
	var player := get_parent() as PlayerController
	if player and not target.get_parent() is Npc and player.avatar.has_method("reach"):
		player.avatar.reach()
