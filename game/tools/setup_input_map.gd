# godot --headless --script tools/setup_input_map.gd
# Writes the prototype's Input Map into project.godot. Rebind in
# Project Settings > Input Map afterwards; rerunning this resets bindings.
extends SceneTree

func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.device = -1  # all devices
	e.physical_keycode = code
	return e

func pad_button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = -1
	e.button_index = button
	return e

func axis(a: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.device = -1
	e.axis = a
	e.axis_value = value
	return e

func mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.device = -1
	e.button_index = button
	return e

func _initialize():
	var actions := {
		"move_forward": [key(KEY_W), key(KEY_UP), axis(JOY_AXIS_LEFT_Y, -1)],
		"move_back": [key(KEY_S), key(KEY_DOWN), axis(JOY_AXIS_LEFT_Y, 1)],
		"move_left": [key(KEY_A), key(KEY_LEFT), axis(JOY_AXIS_LEFT_X, -1)],
		"move_right": [key(KEY_D), key(KEY_RIGHT), axis(JOY_AXIS_LEFT_X, 1)],
		"look_left": [axis(JOY_AXIS_RIGHT_X, -1)],
		"look_right": [axis(JOY_AXIS_RIGHT_X, 1)],
		"look_up": [axis(JOY_AXIS_RIGHT_Y, -1)],
		"look_down": [axis(JOY_AXIS_RIGHT_Y, 1)],
		"sprint": [key(KEY_SHIFT), pad_button(JOY_BUTTON_LEFT_STICK)],
		"jump": [key(KEY_SPACE), pad_button(JOY_BUTTON_A)],
		"interact": [key(KEY_E), pad_button(JOY_BUTTON_X)],
		"zoom_in": [mouse(MOUSE_BUTTON_WHEEL_UP), pad_button(JOY_BUTTON_DPAD_UP)],
		"zoom_out": [mouse(MOUSE_BUTTON_WHEEL_DOWN), pad_button(JOY_BUTTON_DPAD_DOWN)],
		"character_panel": [key(KEY_C), pad_button(JOY_BUTTON_Y)],
		"reset": [key(KEY_R), pad_button(JOY_BUTTON_BACK)],
		"pause": [key(KEY_ESCAPE), pad_button(JOY_BUTTON_START)],
		"toggle_fullscreen": [key(KEY_F11)],
		"perf_overlay": [key(KEY_F1)],
		"perf_open_logs": [key(KEY_F8)],
		"perf_benchmark": [key(KEY_F9)],
		"realm_test": [key(KEY_F10)],
		"fight_ready": [key(KEY_F), pad_button(JOY_BUTTON_RIGHT_STICK)],
		"attack_light": [mouse(MOUSE_BUTTON_LEFT), pad_button(JOY_BUTTON_RIGHT_SHOULDER)],
		"attack_heavy": [key(KEY_Q), axis(JOY_AXIS_TRIGGER_RIGHT, 1)],
		"guard": [mouse(MOUSE_BUTTON_RIGHT), pad_button(JOY_BUTTON_LEFT_SHOULDER)],
		"dodge": [key(KEY_CTRL), pad_button(JOY_BUTTON_B)],
		"slow_time": [key(KEY_TAB), axis(JOY_AXIS_TRIGGER_LEFT, 1)],
		"skills_panel": [key(KEY_K)],
		"pack": [key(KEY_I)],
		"map": [key(KEY_N)],
		"trade": [key(KEY_B)],
		"weapon_next": [pad_button(JOY_BUTTON_DPAD_RIGHT)],
		"weapon_previous": [pad_button(JOY_BUTTON_DPAD_LEFT)],
		"weapon_1": [key(KEY_1)],
		"weapon_2": [key(KEY_2)],
		"weapon_3": [key(KEY_3)],
		"weapon_4": [key(KEY_4)],
		"weapon_5": [key(KEY_5)],
	}
	for action in actions:
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.2, "events": actions[action]})
	var err := ProjectSettings.save()
	print("input map saved: ", error_string(err))
	quit()
