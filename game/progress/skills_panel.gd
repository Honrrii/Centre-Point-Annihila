## Skills (K). Two things kept apart: what skill points from levels can buy, and
## how well each kind of weapon is known, which only use and training can raise.
## Points are planned first and only spent when confirmed, because nothing but a
## monastery can take them back.
class_name SkillsPanel
extends PanelContainer

var player: PlayerController
var plan := {}
var _title := Label.new()
var _left := Label.new()
var _rows := {}
var _confirm := Button.new()
var _undo := Button.new()
var _told := Label.new()
var _arms := {}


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
	column.add_child(HSeparator.new())
	column.add_child(_label("Weapon mastery", 24))
	_told.add_theme_font_size_override("font_size", 17)
	_told.add_theme_color_override("font_color", Color("e9b75a"))
	column.add_child(_told)
	var arms := GridContainer.new()
	arms.columns = 4
	arms.add_theme_constant_override("h_separation", 18)
	arms.add_theme_constant_override("v_separation", 3)
	column.add_child(arms)
	for d: StringName in Progress.DISCIPLINES:
		var level := _label("", 18)
		level.custom_minimum_size.x = 30
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(190, 18)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", HouseStyle.box(Color(1, 1, 1, 0.10), Color(HouseStyle.BRONZE, 0.6), 1))
		bar.add_theme_stylebox_override("fill", HouseStyle.box(Color("a8782f")))
		var count := _label("", 16)
		count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count.add_theme_constant_override("outline_size", 5)
		count.add_theme_color_override("font_outline_color", Hud.SHADOW)
		bar.add_child(count)
		var gives := _label("", 16)
		gives.modulate.a = 0.75
		gives.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := _label(Progress.DISCIPLINES[d], 18)
		title.custom_minimum_size.x = 180
		for it: Control in [title, level, bar, gives]:
			arms.add_child(it)
		_arms[d] = [level, bar, count, gives]
	var note := _label("Skill points come from levels, and stay spent until there is a monastery to rethink them in.\nMastery comes only from beating hostile creatures with a weapon, and from the training yard.  K or Esc closes.", 16)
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
	for d: StringName in _arms:
		_show_mastery(d)
	_told.visible = Progress.refunded > 0
	_told.text = "Weapons are now learned by using them. The %d points you had put into them are yours to spend again,\nand you may still wield everything you could before." % Progress.refunded
	_confirm.disabled = plan.is_empty()
	_undo.disabled = plan.is_empty()


func _show_mastery(d: StringName) -> void:
	var level := Progress.mastery_level(d)
	var held := Progress.mastery_within(d)
	var row: Array = _arms[d]
	row[0].text = str(level)
	row[1].max_value = maxi(1, held.y)
	row[1].value = held.x if held.y else 1
	row[2].text = "%d / %d" % [held.x, held.y] if held.y else "%d past the last step" % held.x
	var says: PackedStringArray = []
	if d == &"shield":
		says.append("stops %.1f%% more" % (level * Arsenal.SHIELD_POINT * 100.0) if level else "a shield stops more")
	else:
		says.append("+%d%% harm, -%d%% breath" % [roundi(level * Progress.DAMAGE_PER_MASTERY * 100), roundi(level * Progress.EASE_PER_MASTERY * 100)] if level else "harder, less tiring blows")
	var ask := Arsenal.next_asked(d, Progress.standing(d))
	if ask:
		says.append("more weapons at %d" % ask)
	row[3].text = "  ·  ".join(says)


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
	if Progress.refunded:
		Progress.refunded = 0
		Progress.keep()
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
