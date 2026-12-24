## HUD: interaction prompt, objective, clock, messages, dialogue and pause.
## Built in code so it has no art dependencies yet; Petra's UI art replaces it.
class_name Hud
extends CanvasLayer

signal dialogue_finished

const INK := Color("fff3d6")
const SHADOW := Color("161b29")
const TO_TITLE := "Return to title"

var objective := Label.new()
var clock := Label.new()
var prompt := Label.new()
var note := Label.new()
var controls := Label.new()
var dialogue_panel := PanelContainer.new()
var speaker := Label.new()
var line := Label.new()
var pause_panel := PanelContainer.new()
var _pause_column: VBoxContainer
var _title_button: Button
var _reset_button: Button

var _lines: PackedStringArray = []
var _line_index := 0
var _note_time := 0.0

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label(objective, Vector2(40, 30), 26)
	_label(clock, Vector2(40, 68), 20)
	_label(note, Vector2(0, 0), 26)
	note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.offset_top = -330
	note.offset_bottom = -290
	note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label(prompt, Vector2.ZERO, 28)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.offset_top = -250
	prompt.offset_bottom = -210
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label(controls, Vector2(40, 0), 17)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_top = -64
	controls.offset_left = 40
	controls.text = "WASD move  ·  Mouse look  ·  Shift sprint  ·  Space jump  ·  E interact  ·  Wheel zoom  ·  F fight  ·  I pack  ·  K skills  ·  C character  ·  N map  ·  R reset  ·  Esc pause  ·  F1 performance  ·  F11 fullscreen"
	_build_dialogue()
	_build_pause()
	Game.message.connect(show_note)

func _label(label: Label, pos: Vector2, size: int) -> void:
	add_child(label)
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_outline_color", SHADOW)
	label.add_theme_constant_override("outline_size", 8)

func _panel_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.08, 0.12, 0.86)
	box.border_color = Color("b88a3e")
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(22)
	return box

func _build_dialogue() -> void:
	add_child(dialogue_panel)
	dialogue_panel.add_theme_stylebox_override("panel", _panel_style())
	dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.custom_minimum_size = Vector2(1000, 150)
	dialogue_panel.offset_left = -500
	dialogue_panel.offset_right = 500
	dialogue_panel.offset_top = -280
	dialogue_panel.offset_bottom = -110
	var column := VBoxContainer.new()
	dialogue_panel.add_child(column)
	for item in [speaker, line]:
		column.add_child(item)
		item.add_theme_color_override("font_color", INK)
	speaker.add_theme_font_size_override("font_size", 22)
	speaker.add_theme_color_override("font_color", Color("e9b75a"))
	line.add_theme_font_size_override("font_size", 26)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hint := Label.new()
	column.add_child(hint)
	hint.text = "E / click to continue"
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dialogue_panel.hide()

func _build_pause() -> void:
	add_child(pause_panel)
	pause_panel.add_theme_stylebox_override("panel", _panel_style())
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.custom_minimum_size = Vector2(420, 0)
	pause_panel.offset_left = -210
	pause_panel.offset_right = 210
	pause_panel.offset_top = -140
	pause_panel.offset_bottom = 140
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	pause_panel.add_child(column)
	var title := Label.new()
	column.add_child(title)
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	_pause_column = column
	add_pause_button("Resume", resume)
	_reset_button = add_pause_button("Reset the market", _reset_from_pause)
	add_pause_button("Quit to desktop", _quit)
	_title_button = add_pause_button(TO_TITLE, _to_title)
	pause_panel.hide()

## Adds a button to the pause menu; after the first three it goes above "Quit".
func add_pause_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	_pause_column.add_child(button)
	if _pause_column.get_child_count() > 4:
		_pause_column.move_child(button, _pause_column.get_child_count() - 2)
	return button

func set_objective(text: String) -> void:
	objective.text = text

func set_prompt(text: String) -> void:
	prompt.text = text

func show_note(text: String, seconds := 3.5) -> void:
	note.text = text
	_note_time = seconds

func _process(delta: float) -> void:
	clock.text = Game.clock_text()
	_note_time -= delta
	if _note_time <= 0.0:
		note.text = ""
	prompt.visible = not dialogue_panel.visible and not pause_panel.visible

# --- Dialogue -----------------------------------------------------------

func in_dialogue() -> bool:
	return dialogue_panel.visible

func start_dialogue(who: String, lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_line_index = 0
	speaker.text = who
	line.text = lines[0]
	dialogue_panel.show()

func advance_dialogue() -> void:
	_line_index += 1
	if _line_index >= _lines.size():
		dialogue_panel.hide()
		dialogue_finished.emit()
	else:
		line.text = _lines[_line_index]

# --- Pause ----------------------------------------------------------------

func is_paused() -> bool:
	return pause_panel.visible

func pause() -> void:
	_title_button.text = TO_TITLE
	pause_panel.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resume() -> void:
	pause_panel.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## What the reset button says and does in a land that has no market to reset.
func set_reset(text: String, action: Callable) -> void:
	_reset_button.text = text
	_reset_button.pressed.disconnect(_reset_from_pause)
	_reset_button.pressed.connect(action)

func _reset_from_pause() -> void:
	resume()
	Game.reset_scene_state()

## Asks once, because where you stand is only kept by saving the moment.
func _to_title() -> void:
	if _title_button.text == TO_TITLE:
		_title_button.text = "Leave without saving the moment?"
		return
	pause_panel.hide()
	Realms.enter("res://entry/opening.tscn", Callable(), "…")

func _quit() -> void:
	get_tree().quit()
