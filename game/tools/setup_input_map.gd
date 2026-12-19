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

func wheel(button: MouseButton) -> InputEventMouseButton:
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
		"zoom_in": [wheel(MOUSE_BUTTON_WHEEL_UP), pad_button(JOY_BUTTON_DPAD_UP)],
		"zoom_out": [wheel(MOUSE_BUTTON_WHEEL_DOWN), pad_button(JOY_BUTTON_DPAD_DOWN)],
		"character_panel": [key(KEY_C), pad_button(JOY_BUTTON_Y)],
		"reset": [key(KEY_R), pad_button(JOY_BUTTON_BACK)],
		"pause": [key(KEY_ESCAPE), pad_button(JOY_BUTTON_START)],
		"toggle_fullscreen": [key(KEY_F11)],
		"perf_overlay": [key(KEY_F1)],
		"perf_open_logs": [key(KEY_F8)],
		"perf_benchmark": [key(KEY_F9)],
		"realm_test": [key(KEY_F10)],
	}
	for action in actions:
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.2, "events": actions[action]})
	var err := ProjectSettings.save()
	print("input map saved: ", error_string(err))
	quit()
