## The controls a category is made of. Each row shows one control from
## character/species/controls.json, says what it is worth, and can be put back.
class_name CreatorRows
extends RefCounted


## Common ground: a title line with the value and a way back.
class Row extends VBoxContainer:
	## value: what was chosen. dragging: more is coming at once.
	signal chosen(id: String, value: Variant, dragging: bool)
	signal put_back(id: String)

	var control: Dictionary
	var title := HouseStyle.text("", 18, HouseStyle.INK)
	var figure := HouseStyle.text("", 17, HouseStyle.GOLD)
	var back := Button.new()
	var line := HBoxContainer.new()

	func _init(c: Dictionary) -> void:
		control = c
		name = str(c.id)
		add_theme_constant_override("separation", 5)
		title.text = c.name
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(title)
		line.add_child(figure)
		back.icon = HouseStyle.glyph("reset")
		back.flat = true
		back.tooltip_text = "Reset %s" % (c.name as String).to_lower()
		back.accessibility_name = back.tooltip_text
		back.add_theme_constant_override("icon_max_width", 16)
		back.add_theme_color_override("icon_normal_color", HouseStyle.QUIET)
		back.custom_minimum_size = Vector2(28, 26)
		back.pressed.connect(func() -> void: put_back.emit(control.id))
		line.add_child(back)
		add_child(line)

	## `edited`: the player's own choice, not the body's.
	func refresh(_value: Variant, edited: bool) -> void:
		back.modulate.a = 1.0 if edited else 0.0
		back.disabled = not edited
		back.focus_mode = Control.FOCUS_ALL if edited else Control.FOCUS_NONE

	## What keyboard and controller land on first.
	func first() -> Control:
		return back


class SliderRow extends Row:
	var slider := HSlider.new()
	var entry := LineEdit.new()
	var _dragging := false

	func _init(c: Dictionary) -> void:
		super(c)
		figure.visible = false
		entry.custom_minimum_size = Vector2(66, 30)
		entry.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		entry.max_length = 4
		entry.add_theme_font_size_override("font_size", 17)
		entry.add_theme_color_override("font_color", HouseStyle.GOLD)
		entry.add_theme_stylebox_override("normal", HouseStyle.box(Color(1, 1, 1, 0.05), Color.TRANSPARENT, 0, 4))
		entry.accessibility_name = "%s, as a number" % c.name
		entry.text_submitted.connect(_typed)
		entry.focus_exited.connect(func() -> void: _typed(entry.text))
		line.add_child(entry)
		line.move_child(entry, 1)
		slider.min_value = c.get("min", -1.0) * 100.0
		slider.max_value = c.get("max", 1.0) * 100.0
		slider.step = 1.0
		slider.custom_minimum_size.y = 26
		slider.focus_mode = Control.FOCUS_ALL
		slider.scrollable = false
		slider.accessibility_name = c.name
		slider.drag_started.connect(func() -> void: _dragging = true)
		slider.drag_ended.connect(func(_c: bool) -> void:
			_dragging = false
			chosen.emit(control.id, slider.value / 100.0, false))
		slider.value_changed.connect(func(v: float) -> void:
			_say(v)
			chosen.emit(control.id, v / 100.0, _dragging))
		slider.draw.connect(_mark_middle)
		add_child(slider)
		var ends := HBoxContainer.new()
		var low := HouseStyle.text(c.get("low", ""), 15)
		low.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ends.add_child(low)
		ends.add_child(HouseStyle.text(c.get("high", ""), 15))
		add_child(ends)

	func _mark_middle() -> void:
		if slider.min_value < 0.0:
			var x := slider.size.x * 0.5
			slider.draw_line(Vector2(x, slider.size.y * 0.5 - 7), Vector2(x, slider.size.y * 0.5 + 7), Color(HouseStyle.BRONZE, 0.9), 1.0)

	func _typed(text: String) -> void:
		var clean := text.replace("%", "").strip_edges()
		if clean.is_valid_float():
			slider.value = clampf(clean.to_float(), slider.min_value, slider.max_value)
		_say(slider.value)

	func _say(v: float) -> void:
		entry.text = "%d%%" % v if control.get("percent", false) else ("+%d" % v if v > 0.0 else "%d" % v)

	func refresh(value: Variant, edited: bool) -> void:
		super(value, edited)
		slider.set_value_no_signal(float(value) * 100.0)
		_say(slider.value)

	func first() -> Control:
		return slider


## A few named options as a wrapping set of buttons.
class ChoiceRow extends Row:
	var _group := ButtonGroup.new()
	var _buttons := {}

	func _init(c: Dictionary) -> void:
		super(c)
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		for o: Dictionary in c.options:
			var b := Button.new()
			b.text = o.name
			b.toggle_mode = true
			b.button_group = _group
			b.add_theme_font_size_override("font_size", 17)
			b.pressed.connect(func() -> void: chosen.emit(control.id, o.id, false))
			flow.add_child(b)
			_buttons[o.id] = b
		add_child(flow)

	func refresh(value: Variant, edited: bool) -> void:
		super(value, edited)
		for id: String in _buttons:
			_buttons[id].set_pressed_no_signal(id == value)

	func first() -> Control:
		for b: Button in _buttons.values():
			if b.button_pressed:
				return b
		return _buttons.values()[0]


class ToggleRow extends Row:
	var button := CheckButton.new()

	func _init(c: Dictionary) -> void:
		super(c)
		button.accessibility_name = c.name
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.toggled.connect(func(on: bool) -> void: chosen.emit(control.id, on, false))
		line.add_child(button)
		line.move_child(button, 1)

	func refresh(value: Variant, edited: bool) -> void:
		super(value, edited)
		button.set_pressed_no_signal(value)

	func first() -> Control:
		return button


## Swatches from the people's own range, and a shade of one's own.
class ColorRow extends Row:
	var _swatches := {}
	var _own := Button.new()
	var _mix := VBoxContainer.new()
	var _sliders: Array[HSlider] = []
	var _value := ""
	var _quiet := false

	func _init(c: Dictionary) -> void:
		super(c)
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		if c.get("auto", false):
			var plain := Button.new()
			plain.text = c.get("auto_name", "Natural")
			plain.toggle_mode = true
			plain.add_theme_font_size_override("font_size", 16)
			plain.pressed.connect(func() -> void: chosen.emit(control.id, "", false))
			flow.add_child(plain)
			_swatches[""] = plain
		for i in c.swatches.size():
			var s := Swatch.new(Color(c.swatches[i] as String))
			s.accessibility_name = "%s, shade %d of %d" % [c.name, i + 1, c.swatches.size()]
			s.pressed.connect(func() -> void: chosen.emit(control.id, c.swatches[i], false))
			flow.add_child(s)
			_swatches[c.swatches[i]] = s
		_own.text = "Mix"
		_own.toggle_mode = true
		_own.tooltip_text = "Mix a shade of your own"
		_own.add_theme_font_size_override("font_size", 16)
		_own.toggled.connect(func(on: bool) -> void: _mix.visible = on)
		flow.add_child(_own)
		add_child(flow)
		_mix.visible = false
		_mix.add_theme_constant_override("separation", 2)
		for part: String in ["Hue", "Strength", "Light"]:
			var row := HBoxContainer.new()
			var l := HouseStyle.text(part, 15)
			l.custom_minimum_size.x = 76
			row.add_child(l)
			var s := HSlider.new()
			s.max_value = 100
			s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s.custom_minimum_size.y = 26
			s.scrollable = false
			s.accessibility_name = "%s, %s" % [c.name, part.to_lower()]
			s.value_changed.connect(func(_v: float) -> void: _mixed(true))
			s.drag_ended.connect(func(_c: bool) -> void: _mixed(false))
			row.add_child(s)
			_sliders.append(s)
			_mix.add_child(row)
		add_child(_mix)

	func _mixed(dragging: bool) -> void:
		if not _quiet:
			var c := Color.from_hsv(_sliders[0].value / 100.0, _sliders[1].value / 100.0 * 0.92, 0.06 + _sliders[2].value / 100.0 * 0.90)
			chosen.emit(control.id, "#" + c.to_html(false), dragging)

	func refresh(value: Variant, edited: bool) -> void:
		super(value, edited)
		_value = value
		for id: String in _swatches:
			_swatches[id].set_pressed_no_signal(id == value)
		var over := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		if value != "" and not (over in _sliders):
			_quiet = true
			var c := Color(value as String)
			_sliders[0].value = c.h * 100.0
			_sliders[1].value = c.s / 0.92 * 100.0
			_sliders[2].value = (c.v - 0.06) / 0.90 * 100.0
			_quiet = false

	func first() -> Control:
		return _swatches.get(_value, _own)


class Swatch extends Button:
	var color: Color

	func _init(of: Color) -> void:
		color = of
		toggle_mode = true
		custom_minimum_size = Vector2(38, 38)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var on := state.contains("pressed")
			var s := HouseStyle.box(color, HouseStyle.GOLD if on else (HouseStyle.INK if state == "hover" else Color(0, 0, 0, 0.55)), 3 if on else 1, 0, 19)
			add_theme_stylebox_override(state, s)
		var ring := HouseStyle.box(Color.TRANSPARENT, HouseStyle.INK, 2, 0, 22)
		ring.set_expand_margin_all(4)
		add_theme_stylebox_override("focus", ring)


static func make(c: Dictionary) -> Row:
	match c.kind:
		"choice": return ChoiceRow.new(c)
		"color": return ColorRow.new(c)
		"toggle": return ToggleRow.new(c)
	return SliderRow.new(c)
