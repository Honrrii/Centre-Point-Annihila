## Character panel (C): switch body plan and set undead decomposition.
## Feasibility spike for priority 7, not the final character creator.
class_name CharacterPanel
extends PanelContainer

var avatar: Avatar
var _plans := OptionButton.new()
var _slider := HSlider.new()
var _state := Label.new()
var _note := Label.new()

func _ready() -> void:
	visible = false
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.08, 0.12, 0.9)
	box.border_color = Color("b88a3e")
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(22)
	add_theme_stylebox_override("panel", box)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	custom_minimum_size = Vector2(460, 0)
	offset_left = -500
	offset_right = -40
	offset_top = -170
	offset_bottom = 170
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var title := Label.new()
	title.text = "Character (test)"
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	column.add_child(_caption("Body plan"))
	for plan in Avatar.PLANS:
		_plans.add_item(Avatar.PLANS[plan][2])
		_plans.set_item_metadata(_plans.item_count - 1, plan)
	_plans.item_selected.connect(_on_plan)
	column.add_child(_plans)
	column.add_child(_caption("Decomposition"))
	_slider.min_value = 0
	_slider.max_value = 100
	_slider.step = 1
	_slider.custom_minimum_size = Vector2(400, 30)
	_slider.value_changed.connect(_on_decay)
	column.add_child(_slider)
	_state.add_theme_font_size_override("font_size", 18)
	column.add_child(_state)
	_note.text = "Same speed, jump and reach on every body.\nC or Esc closes."
	_note.add_theme_font_size_override("font_size", 16)
	_note.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	column.add_child(_note)

func _caption(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color("e9b75a"))
	return l

func toggle() -> void:
	if visible:
		close()
	else:
		open()

func open() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if avatar:
		_slider.set_value_no_signal(avatar.decay * 100.0)
		for i in _plans.item_count:
			if _plans.get_item_metadata(i) == avatar.plan:
				_plans.select(i)
	_update_state()

func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	if player:
		player.input_enabled = true

func _on_plan(index: int) -> void:
	if avatar:
		var keep := avatar.decay
		avatar.build(_plans.get_item_metadata(index))
		avatar.decay = keep
	_plans.release_focus()

func _on_decay(value: float) -> void:
	if avatar:
		avatar.decay = value / 100.0
	_update_state()

func _update_state() -> void:
	var d := _slider.value
	_state.text = "%d%%  %s" % [d, "living" if d < 5 else ("gaunt" if d < 45 else ("partly bone" if d < 90 else "skeletal"))]
