## The bar of a great foe: its name, how much of it is left, and marks where it
## will change. Shown from the moment it comes for the traveler until the fight
## is over. Part of FightHud.
class_name BossBar
extends Control

const WIDE := 860.0
const FILL := Color("d8622b")
const EDGE := Color("b88a3e")

var foe: Foe
var _title := Label.new()
var _fill := ColorRect.new()
var _lost := ColorRect.new()
var _marks: Array[ColorRect] = []
var _shown := 0.0


func _ready() -> void:
	name = "BossBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -WIDE / 2
	offset_right = WIDE / 2
	offset_top = 30
	offset_bottom = 90
	modulate.a = 0.0
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_color_override("font_color", Hud.INK)
	_title.add_theme_color_override("font_outline_color", Hud.SHADOW)
	_title.add_theme_constant_override("outline_size", 9)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size = Vector2(WIDE, 38)
	add_child(_title)
	var back := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.06, 0.09, 0.85)
	box.border_color = EDGE
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	back.add_theme_stylebox_override("panel", box)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.position = Vector2(0, 40)
	back.size = Vector2(WIDE, 20)
	add_child(back)
	for it: ColorRect in [_lost, _fill]:
		it.position = Vector2(3, 3)
		it.size = Vector2(WIDE - 6, 14)
		it.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(it)
	_lost.color = Color(1, 0.9, 0.7, 0.55)
	_fill.color = FILL
	Foes.roused.connect(_on_roused)


func _on_roused(who: Node3D, target: Node3D) -> void:
	if who is Foe and who.kind.has("phases") and target is PlayerCombat:
		foe = who
		_title.text = foe.kind.title
		_lost.size.x = WIDE - 6
		for it in _marks:
			it.queue_free()
		_marks.clear()
		for page: Dictionary in foe.kind.phases:
			var it := ColorRect.new()
			it.color = EDGE
			it.size = Vector2(3, 20)
			it.position = Vector2(3 + (WIDE - 6) * float(page.below) - 1.5, 0)
			_fill.get_parent().add_child(it)
			_marks.append(it)


## Is this the one whose bar is up? Then the small bar need not show it as well.
func shows(who: Node3D) -> bool:
	return foe != null and who == foe


func tend(delta: float, quiet: bool) -> void:
	var on := is_instance_valid(foe) and not quiet and (foe.mind.fighting() or (foe.down and foe._since_down < 3.0))
	_shown = move_toward(_shown, 1.0 if on else 0.0, delta * 2.0)
	modulate.a = _shown
	visible = _shown > 0.0
	if not is_instance_valid(foe):
		foe = null
		return
	var want := (WIDE - 6) * clampf(foe.fighter.health / foe.fighter.health_most, 0.0, 1.0)
	_fill.size.x = want
	_lost.size.x = maxf(want, _lost.size.x - (WIDE - 6) * 0.25 * delta)
	_fill.color = FILL.lerp(Color("ffd9a0"), 0.6) if foe.open() else FILL
	if _shown <= 0.0 and not foe.mind.fighting():
		foe = null
