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
## Seconds of game time before it can be used again. Activation-cycle logic
## (once per reset) belongs to the owner, which sets `enabled`.
## Counted in physics ticks, so it pauses with the game, follows
## Engine.time_scale (tactical slow motion) and doesn't run out during a
## hitch or a load. It used to be wall-clock time, which made it shorter in
## game time whenever frames were slow and broke --fixed-fps runs.
@export var cooldown := 0.4
## Lower wins when two are equally close and in front of the player.
@export var rank := 0

## Game seconds left before the next use.
var cooldown_left := 0.0

func _ready() -> void:
	collision_layer = 4  # layer 3: interactables
	collision_mask = 0
	monitoring = false
	monitorable = true
	set_physics_process(false)

## Half a millisecond: absorbs float error so 0.4 s is exactly 24 ticks at 60 Hz.
const _EPSILON := 0.0005

func _physics_process(delta: float) -> void:
	cooldown_left -= delta
	if cooldown_left <= _EPSILON:
		cooldown_left = 0.0
		set_physics_process(false)

func can_interact() -> bool:
	return enabled and cooldown_left <= 0.0

func current_prompt() -> String:
	if enabled:
		return prompt
	return unavailable_prompt

func interact(by: Node3D) -> bool:
	if not can_interact():
		return false
	cooldown_left = cooldown
	set_physics_process(cooldown_left > 0.0)
	interacted.emit(by)
	return true
