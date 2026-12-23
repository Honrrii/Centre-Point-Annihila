## What a fight shows on screen: health and breath, the opponent's, the lesson,
## and experience as it comes in. Out of a fight only the level is left.
class_name FightHud
extends Control

const HEALTH := Color("c8483c")
const BREATH := Color("6fae6a")
const GOLD := Color("e9b75a")
const FIGHT_KEYS := "Left mouse strike  ·  Q heavy  ·  Right mouse guard (just in time turns a blow aside)  ·  Ctrl dodge  ·  Tab slow time  ·  1-5 belt  ·  F lower  ·  Shift run"

var combat: PlayerCombat
var _own := {}
var _theirs := {}
var _level := Label.new()
var _lesson := Label.new()
var _toast := Label.new()
var _focus := Label.new()
var _toast_left := 0.0
var _usual_keys := ""
var _tint := ColorRect.new()
var _queue: Array[String] = []


func _init(of: PlayerCombat) -> void:
	combat = of
	name = "FightHud"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.color = Color(0.20, 0.32, 0.55, 0.13)
	add_child(_tint)
	_own = _bars(Control.PRESET_CENTER_BOTTOM, -178, 460)
	_theirs = _bars(Control.PRESET_CENTER_TOP, 34, 560)
	_text(_level, 20, Control.PRESET_TOP_RIGHT, Rect2(-520, 30, 480, 30), HORIZONTAL_ALIGNMENT_RIGHT)
	_text(_toast, 26, Control.PRESET_TOP_RIGHT, Rect2(-720, 66, 680, 80), HORIZONTAL_ALIGNMENT_RIGHT)
	_toast.add_theme_color_override("font_color", GOLD)
	_text(_lesson, 24, Control.PRESET_CENTER_TOP, Rect2(-520, 128, 1040, 36), HORIZONTAL_ALIGNMENT_CENTER)
	_text(_focus, 20, Control.PRESET_CENTER_TOP, Rect2(-300, 166, 600, 30), HORIZONTAL_ALIGNMENT_CENTER)
	_focus.text = "Slow time  ·  Tab"
	_usual_keys = _hud().controls.text
	combat.changed.connect(_refresh)
	Progress.changed.connect(_refresh)
	Progress.gained.connect(func(title: String, amount: int) -> void: _queue.append("%s  +%d XP" % [title, amount]))
	Belongings.got.connect(func(text: String) -> void: _queue.append(text))
	Belongings.broke.connect(func(id: StringName) -> void: _queue.append("%s is broken" % Arsenal.title(id)))
	Progress.levelled.connect(func(level: int, points: int) -> void: _queue.append("Level %d  ·  %d skill points to spend (K)" % [level, points]))
	_refresh()


func _hud() -> Hud:
	return get_parent()


func _text(label: Label, size: int, preset: int, box: Rect2, align: int) -> void:
	add_child(label)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Hud.INK)
	label.add_theme_color_override("font_outline_color", Hud.SHADOW)
	label.add_theme_constant_override("outline_size", 8)
	label.horizontal_alignment = align as HorizontalAlignment
	_put(label, preset, box)


func _put(item: Control, preset: int, box: Rect2) -> void:
	item.set_anchors_preset(preset as Control.LayoutPreset)
	item.offset_left = box.position.x
	item.offset_top = box.position.y
	item.offset_right = box.end.x
	item.offset_bottom = box.end.y


## A name over a thick bar and a thin one.
func _bars(preset: int, top: float, wide: float) -> Dictionary:
	var title := Label.new()
	_text(title, 20, preset, Rect2(-wide / 2, top, wide, 28), HORIZONTAL_ALIGNMENT_CENTER)
	var out := {title = title}
	for row: Array in [["health", 30.0, 16.0, HEALTH], ["breath", 50.0, 9.0, BREATH]]:
		var back := Panel.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.07, 0.08, 0.12, 0.80)
		box.border_color = Color("b88a3e")
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		back.add_theme_stylebox_override("panel", box)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(back)
		_put(back, preset, Rect2(-wide / 2, top + row[1], wide, row[2]))
		for part: String in ["lost", ""]:
			var fill := ColorRect.new()
			fill.color = Color(1, 0.9, 0.7, 0.55) if part == "lost" else row[3]
			fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			back.add_child(fill)
			fill.position = Vector2(2, 2)
			fill.size = Vector2(wide - 4, row[2] - 4)
			out[row[0] + part] = fill
		out[row[0] + "_back"] = back
	out.wide = wide - 4
	return out


func _show_bars(bars: Dictionary, on: bool) -> void:
	for id in ["title", "health_back", "breath_back"]:
		bars[id].visible = on


func _fill(bars: Dictionary, f: Fighter, delta: float) -> void:
	for row: Array in [["health", f.health / f.health_most], ["breath", f.stamina / f.stamina_most]]:
		var want: float = bars.wide * clampf(row[1], 0.0, 1.0)
		bars[row[0]].size.x = want
		var lost: ColorRect = bars[row[0] + "lost"]
		lost.size.x = maxf(want, lost.size.x - bars.wide * 0.45 * delta)


func _refresh() -> void:
	var raised := combat.raised()
	_hud().controls.text = FIGHT_KEYS if raised else _usual_keys
	var into := Progress.within()
	var points := Progress.points_left()
	_level.text = "Level %d  ·  %d / %d XP" % [Progress.level(), into.x, into.y]
	if points > 0:
		_level.text += "  ·  %d points (K)" % points
	(_own.title as Label).text = _in_hand()


## What is in the hand, how it holds up, and what is left to shoot.
func _in_hand() -> String:
	var id := Belongings.id_of(combat.holding)
	if id == &"":
		return Moves.LABELS[combat.weapon]
	var out := Arsenal.title(id)
	if combat.shield():
		out += " and " + Arsenal.title(combat.shield())
	if Arsenal.soundness(id, Belongings.wear_of(combat.holding)) < 0.5:
		out += "  ·  " + Arsenal.condition(id, Belongings.wear_of(combat.holding)).to_lower()
	if Arsenal.AMMO.has(combat.weapon):
		out += "  ·  %d %ss" % [Belongings.count(Arsenal.AMMO[combat.weapon]), Arsenal.AMMO[combat.weapon]]
	return out


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.05)
	var quiet := _hud().in_dialogue() or _hud().is_paused()
	var own := combat.raised() and not quiet
	_show_bars(_own, own)
	if own:
		_fill(_own, combat.fighter, delta)
	var foe := combat.opponent as SparringPartner
	_show_bars(_theirs, foe != null and not quiet)
	if foe and not quiet:
		(_theirs.title as Label).text = foe.label
		_fill(_theirs, foe.fighter, delta)
	_tint.visible = combat.slowed()
	_focus.visible = combat.slowed()
	var yard := get_tree().get_first_node_in_group("training_yard") as TrainingYard
	_lesson.text = yard.lesson() if yard and not quiet else ""
	_toast_left -= delta
	if _toast_left <= 0.0:
		_toast.text = ""
		if not _queue.is_empty():
			_toast.text = _queue.pop_front()
			_toast_left = 4.0 if _queue.is_empty() else 1.4
	_toast.modulate.a = clampf(_toast_left / 0.6, 0.0, 1.0)
