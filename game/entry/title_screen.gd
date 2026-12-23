## The title: the game's name over the horizon and a short list of ways in.
class_name TitleScreen
extends Control

signal new_game
signal go_on
signal mend
signal comfort_changed
## An earlier journey was taken up again; Traveler holds it now.
signal journey_taken

var busy := false:
	set(v):
		busy = v
		for b: Button in _list.find_children("*", "Button", true, false):
			b.disabled = v
var _list := VBoxContainer.new()
var _line := HouseStyle.text("", 18, HouseStyle.INK, true)


func _ready() -> void:
	name = "Title"
	theme = HouseStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(HouseStyle.shade(0.62, 0.72))
	var column := VBoxContainer.new()
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = 120
	column.offset_right = 740
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	column.add_child(HouseStyle.title("Centre Point", 34, HouseStyle.GOLD))
	column.add_child(HouseStyle.title("Annihila", 104))
	var rule := HouseStyle.rule(420)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size.y = 34
	column.add_child(gap)
	_list.add_theme_constant_override("separation", 8)
	column.add_child(_list)
	_line.custom_minimum_size.y = 70
	column.add_child(_line)


func open() -> void:
	visible = true
	busy = false
	_line.text = ""
	_main()


func _main() -> void:
	_clear()
	if Traveler.is_damaged():
		_line.text = "The saved traveler could not be read. %s\nYour progress is untouched, and they can be made again." % " ".join(Traveler.notes)
		_entry("Make them again", func() -> void: mend.emit())
	elif Traveler.has_journey():
		_entry("Continue", func() -> void: go_on.emit(), Traveler.describe(Traveler.look) if Traveler.look else "Liora")
	_entry("New game", _new, "")
	if not Traveler.shelf().is_empty():
		_entry("Earlier journeys", _journeys)
	_entry("Comfort", _comfort)
	_entry("Quit", func() -> void: get_tree().quit())
	(_list.get_child(0) as Button).grab_focus.call_deferred()


func _clear() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()


func _entry(words: String, action: Callable, aside := "") -> Button:
	var b := HouseStyle.button(words + ("     " + aside if aside else ""), action)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(420, 54)
	b.add_theme_font_override("font", HouseStyle.titles())
	b.add_theme_font_size_override("font_size", 25)
	b.add_theme_stylebox_override("normal", HouseStyle.padded(HouseStyle.box(Color.TRANSPARENT), 14, 7))
	_list.add_child(b)
	return b


func _new() -> void:
	if not Traveler.has_journey() or Traveler.is_damaged():
		new_game.emit()
		return
	_clear()
	_line.text = "The journey you have now is set aside whole, not deleted. It will be under Earlier journeys."
	_entry("Begin a new journey", func() -> void: new_game.emit())
	_entry("Back", open)
	(_list.get_child(0) as Button).grab_focus.call_deferred()


func _journeys() -> void:
	_clear()
	_line.text = "Taking one up sets the present journey aside in its place."
	for j: Dictionary in Traveler.shelf().slice(0, 7):
		_entry(j.title, func() -> void:
			var trouble := Traveler.take_up(j.place)
			open()
			if trouble != OK:
				say("That journey could not be taken up: %s." % error_string(trouble))
			journey_taken.emit(), j.about)
	_entry("Back", open)
	(_list.get_child(0) as Button).grab_focus.call_deferred()


func _comfort() -> void:
	_clear()
	_line.text = ""
	var panel := HouseStyle.Frame.new()
	panel.custom_minimum_size.x = 520
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.add_child(ComfortPanel.new(func() -> void: comfort_changed.emit()))
	_list.add_child(panel)
	_entry("Back", open).grab_focus.call_deferred()


func say(text: String) -> void:
	_line.text = text


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not busy and event.is_action_pressed("ui_cancel"):
		open()
		get_viewport().set_input_as_handled()
