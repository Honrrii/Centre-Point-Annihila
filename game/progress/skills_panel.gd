## Skills (K): where skill points go. Points are planned first and only spent
## when confirmed, because nothing but a monastery can take them back.
class_name SkillsPanel
extends PanelContainer

var player: PlayerController
var plan := {}
var _title := Label.new()
var _left := Label.new()
var _rows := {}
var _confirm := Button.new()
var _undo := Button.new()


func _init(of: PlayerController) -> void:
	player = of
	name = "SkillsPanel"


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", (get_parent() as Hud)._panel_style())
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(820, 0)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	_title.add_theme_font_size_override("font_size", 28)
	column.add_child(_title)
	_left.add_theme_font_size_override("font_size", 19)
	_left.add_theme_color_override("font_color", Color("e9b75a"))
	column.add_child(_left)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	for id: StringName in Progress.SKILLS:
		var row: Array = Progress.SKILLS[id]
		var title := _label(row[0], 21)
		title.custom_minimum_size.x = 140
		grid.add_child(title)
		var about := _label(row[1], 17)
		about.modulate.a = 0.7
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(about)
		var count := _label("", 21)
		count.custom_minimum_size.x = 110
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(count)
		var add := Button.new()
		add.text = " + "
		add.add_theme_font_size_override("font_size", 20)
		add.pressed.connect(plan_point.bind(id))
		grid.add_child(add)
		_rows[id] = [count, add]
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	column.add_child(buttons)
	for b: Array in [[_confirm, "Spend these points", confirm], [_undo, "Undo", undo]]:
		b[0].text = b[1]
		b[0].add_theme_font_size_override("font_size", 20)
		b[0].pressed.connect(b[2])
		buttons.add_child(b[0])
	var note := _label("Points come from levels, and levels from experience. Spent points stay spent until there is a monastery to rethink them in.\nK or Esc closes.", 16)
	note.modulate.a = 0.6
	column.add_child(note)
	Progress.changed.connect(_refresh)


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	return l


func _planned() -> int:
	var n := 0
	for id: StringName in plan:
		n += plan[id]
	return n


func plan_point(id: StringName) -> void:
	if _planned() < Progress.points_left() and Progress.points_in(id) + plan.get(id, 0) < Progress.MOST:
		plan[id] = plan.get(id, 0) + 1
	_refresh()


func undo() -> void:
	plan.clear()
	_refresh()


func confirm() -> void:
	var spend := plan.duplicate()
	plan.clear()
	Progress.invest(spend)
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	var into := Progress.within()
	_title.text = "Skills  ·  Level %d" % Progress.level()
	var left := Progress.points_left() - _planned()
	_left.text = "%d points to spend  ·  %d / %d XP to the next level" % [left, into.x, into.y]
	for id: StringName in _rows:
		var more: int = plan.get(id, 0)
		_rows[id][0].text = "%d%s / %d" % [Progress.points_in(id), "  +%d" % more if more else "", Progress.MOST]
		_rows[id][1].disabled = left <= 0 or Progress.points_in(id) + more >= Progress.MOST
	_confirm.disabled = plan.is_empty()
	_undo.disabled = plan.is_empty()


func open() -> void:
	plan.clear()
	visible = true
	player.input_enabled = false
	player.combat.set_slow(false)
	_refresh()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	plan.clear()
	player.input_enabled = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if visible:
		if event.is_action_pressed("skills_panel") or event.is_action_pressed("pause"):
			close()
		# Everything else waits, so a click beside the panel does not grab the mouse.
		if not (event is InputEventMouseMotion):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("skills_panel") and player.input_enabled and not (get_parent() as Hud).is_paused():
		if player.combat.opponent:
			Game.say("Not in the middle of a bout.")
		else:
			open()
		get_viewport().set_input_as_handled()
