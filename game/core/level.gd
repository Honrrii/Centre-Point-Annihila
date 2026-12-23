## Base for a playable area: wires the player, camera, HUD and dialogue, and
## routes the global actions (interact, pause, reset, character panel).
## A region scene's root extends this and adds its own objectives.
class_name Level
extends Node3D

@export var player: PlayerController
@export var camera_rig: ThirdPersonCamera
@export var hud: Hud
@export var character_panel: CharacterPanel
## Waypoints the benchmark walks through, in order, as local positions.
@export var benchmark_route: PackedVector3Array = []
## Shown when the player presses reset.
@export var reset_message := "The market resets. The catch waits to be found again."

## F10 jumps here and back (priority 8 feasibility test).
const REALM_TEST := "res://world/realm_test/realm_test.tscn"

var _talking_to: Npc
var _bench_index := 0

func _ready() -> void:
	player.add_to_group("player")
	if Traveler.look:
		player.avatar.wear(Traveler.look)
	player.sensor.focus_changed.connect(_on_focus_changed)
	player.add_child(PlayerCombat.new())
	hud.add_child(FightHud.new(player.combat))
	add_child(Waking.new())
	hud.add_child(SkillsPanel.new(player))
	hud.add_child(PackPanel.new(player))
	hud.add_child(TradePanel.new(player))
	add_child(Spoils.new())
	hud.dialogue_finished.connect(_on_dialogue_finished)
	Perf.benchmark_started.connect(_on_benchmark_started)
	Perf.benchmark_finished.connect(_on_benchmark_finished)
	if character_panel:
		character_panel.avatar = player.avatar
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if character_panel and character_panel.visible:
			character_panel.close()
		elif hud.is_paused():
			hud.resume()
		else:
			hud.pause()
		get_viewport().set_input_as_handled()
		return
	if hud.is_paused():
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
			and not (character_panel and character_panel.visible):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("interact") or (hud.in_dialogue() and event is InputEventMouseButton and event.pressed):
		interact()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reset") and not hud.in_dialogue():
		Game.reset_scene_state()
		Game.say(reset_message)
	elif event.is_action_pressed("realm_test") and not hud.in_dialogue():
		if Realms.in_realm():
			Realms.back()
		else:
			Realms.jump(REALM_TEST)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("character_panel") and character_panel:
		character_panel.toggle()
		player.input_enabled = not character_panel.visible

## The interact action: advance dialogue, otherwise use what is in focus.
func interact() -> void:
	if hud.in_dialogue():
		hud.advance_dialogue()
		return
	player.sensor.try_interact()

func start_dialogue(npc: Npc, speaker: String, lines: PackedStringArray) -> void:
	_talking_to = npc
	player.input_enabled = false
	player.face_towards(npc.global_position)
	hud.start_dialogue(speaker, lines)

func _on_dialogue_finished() -> void:
	player.input_enabled = true
	if _talking_to:
		_talking_to.end_talk()
		_talking_to = null

func _on_focus_changed(target: Interactable) -> void:
	if target == null:
		hud.set_prompt("")
	elif target.enabled:
		hud.set_prompt("[E]  " + target.current_prompt())
	else:
		hud.set_prompt(target.current_prompt())

func _process(_delta: float) -> void:
	# Keep the prompt current if the focused thing changes state.
	var focus := player.sensor.focus
	if focus:
		_on_focus_changed(focus)
	if Perf.benchmark_running():
		_drive_benchmark()

# --- Benchmark walk -------------------------------------------------------

func _on_benchmark_started() -> void:
	if not is_inside_tree():
		return
	Game.reset_scene_state()
	player.input_enabled = false
	_bench_index = 0
	Game.say("Benchmark: walking the market for 30 seconds. Hands off.", 4.0)

func _drive_benchmark() -> void:
	if benchmark_route.is_empty():
		return
	var goal := to_global(benchmark_route[_bench_index % benchmark_route.size()])
	var to := goal - player.global_position
	to.y = 0
	if to.length() < 1.2:
		_bench_index += 1
	player.scripted_move = to.normalized()
	# Look where the player walks so the view sweeps the whole market.
	camera_rig.yaw = lerp_angle(camera_rig.yaw, atan2(-to.x, -to.z), 0.04)

func _on_benchmark_finished(path: String) -> void:
	player.scripted_move = Vector3.ZERO
	player.input_enabled = true
	Game.say("Benchmark saved: %s  (F8 opens the folder)" % path.get_file(), 8.0)
