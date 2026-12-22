## Game: the one place that holds world state for this prototype.
## Scenes read and request changes here. Every timed system reads the game
## clock, never the computer's clock, so world time stops when the game is closed.
extends Node

signal flag_changed(flag: StringName, value: bool)
signal reset_requested
signal message(text: String, seconds: float)

## In-game minutes since the start of day 1. Bellhaven opens just before noon.
var minutes := 11.0 * 60.0 + 45.0
## Real seconds per in-game minute while playing. 2 s keeps noon close.
var seconds_per_minute := 2.0
var clock_running := true
var flags := {}

func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene is Level and scene.hud and scene.hud.in_dialogue(): return
	if clock_running and not get_tree().paused:
		minutes += delta / seconds_per_minute

func clock_text() -> String:
	var m := int(minutes) % (24 * 60)
	return "Day %d  %02d:%02d" % [int(minutes) / (24 * 60) + 1, m / 60, m % 60]

func has_flag(flag: StringName) -> bool:
	return flags.get(flag, false)

func set_flag(flag: StringName, value := true) -> void:
	if flags.get(flag, false) == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)

func say(text: String, seconds := 3.5) -> void:
	message.emit(text, seconds)

## Resets the current scene's activation cycle: clues, flags and the player's
## position. The clock keeps running, as it would in the world.
func reset_scene_state() -> void:
	flags.clear()
	reset_requested.emit()
