## Comfort settings, shown from the title and from the creator.
class_name ComfortPanel
extends VBoxContainer

var _after: Callable


func _init(after: Callable) -> void:
	_after = after
	add_theme_constant_override("separation", 14)
	_slider("Text and buttons", 80, 135, 5, Comfort.ui_scale * 100.0, "%d%%", func(v: float) -> void: Comfort.ui_scale = v / 100.0, true)
	_slider("Sound of the landscape", 0, 100, 5, Comfort.volume * 100.0, "%d%%", func(v: float) -> void: Comfort.volume = v / 100.0, false)
	_switch("Less motion", "Calmer clouds and mist, and no gliding camera", Comfort.reduced_motion, func(on: bool) -> void: Comfort.reduced_motion = on)
	_switch("Camera follows the page", "Moves to the face for the face, and so on", Comfort.camera_moves, func(on: bool) -> void: Comfort.camera_moves = on)
	_switch("Landscapes change by themselves", "", Comfort.cycle, func(on: bool) -> void: Comfort.cycle = on)


func _slider(title: String, low: float, high: float, step: float, now: float, form: String, act: Callable, at_end: bool) -> void:
	var row := HBoxContainer.new()
	var l := HouseStyle.text(title, 19, HouseStyle.INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var say := HouseStyle.text(form % now, 18, HouseStyle.GOLD)
	row.add_child(say)
	add_child(row)
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = step
	s.value = now
	s.custom_minimum_size.y = 26
	s.accessibility_name = title
	var held := [false]
	s.drag_started.connect(func() -> void: held[0] = true)
	s.value_changed.connect(func(v: float) -> void:
		say.text = form % v
		act.call(v)
		if not (at_end and held[0]):  # the screen must not grow under the mouse
			_done())
	s.drag_ended.connect(func(_c: bool) -> void:
		held[0] = false
		_done())
	add_child(s)


func _switch(title: String, about: String, now: bool, act: Callable) -> void:
	var row := HBoxContainer.new()
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(HouseStyle.text(title, 19, HouseStyle.INK))
	if about:
		words.add_child(HouseStyle.text(about, 16))
	row.add_child(words)
	var b := CheckButton.new()
	b.button_pressed = now
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.accessibility_name = title
	b.toggled.connect(func(on: bool) -> void:
		act.call(on)
		_done())
	row.add_child(b)
	add_child(row)


func _done() -> void:
	Comfort.keep()
	_after.call()
