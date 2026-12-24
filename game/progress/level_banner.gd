## A new level, said plainly in the middle of the screen for a few seconds.
class_name LevelBanner
extends Control

var _title := HouseStyle.title("", 46, HouseStyle.GOLD)
var _about := HouseStyle.text("", 21, HouseStyle.INK)
var _left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_preset(Control.PRESET_CENTER_TOP)
	column.offset_left = -360
	column.offset_right = 360
	column.offset_top = 210
	add_child(column)
	for l: Label in [_title, _about]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", HouseStyle.titles() if l == _title else HouseStyle.words())
		l.add_theme_color_override("font_outline_color", Hud.SHADOW)
		l.add_theme_constant_override("outline_size", 10)
	column.add_child(_title)
	column.add_child(HouseStyle.rule(420))
	column.add_child(_about)
	hide()


func show_level(level: int, points: int) -> void:
	_title.text = "Level %d" % level
	_about.text = "%d skill point%s to spend  ·  K" % [points, "" if points == 1 else "s"]
	_left = 4.2
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta / maxf(Engine.time_scale, 0.05)
	modulate.a = clampf((4.2 - _left) / 0.3, 0.0, 1.0) * clampf(_left / 0.9, 0.0, 1.0)
	if _left <= 0.0:
		hide()
