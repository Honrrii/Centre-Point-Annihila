## Something the player can use with the interact action.
## Add as an Area3D child of the object; give it a CollisionShape3D for reach.
## The InteractionSensor on the player picks the nearest one in front of them.
class_name Interactable
extends Area3D

signal interacted(by: Node3D)

## Text after the key glyph, e.g. "Hum to the Tintinnel".
@export var prompt := "Use"
## Shown instead of the prompt while unavailable, empty to hide the prompt.
@export var unavailable_prompt := ""
@export var enabled := true
## Seconds before it can be used again. Activation-cycle logic (once per
## reset) belongs to the owner, which sets `enabled`.
@export var cooldown := 0.4
## Lower wins when two are equally close and in front of the player.
@export var rank := 0

var _ready_at := 0.0

func _ready() -> void:
	collision_layer = 4  # layer 3: interactables
	collision_mask = 0
	monitoring = false
	monitorable = true

func can_interact() -> bool:
	return enabled and Time.get_ticks_msec() / 1000.0 >= _ready_at

func current_prompt() -> String:
	if enabled:
		return prompt
	return unavailable_prompt

func interact(by: Node3D) -> bool:
	if not can_interact():
		return false
	_ready_at = Time.get_ticks_msec() / 1000.0 + cooldown
	interacted.emit(by)
	return true
