## Between two harbors: the chart, and a ship drawn along its course while one
## land is let go and the next is made. Nothing to press; it ends by itself.
class_name Voyage
extends CanvasLayer

const LEAST := 4.2  # seconds, so that a fast machine still gets to see the sea
const SHOWS := 760.0  # chart pixels across the screen

var course := PackedVector2Array()
var from: StringName
var to: StringName
var hours := 0.0
var along := 0.0  # 0 to 1
var _done := false
var _shown := 0.0
var _view := Control.new()
var _chart: Texture2D = preload("res://assets/world/chart.webp")


func _init(way: Array, leaving: StringName, bound: StringName, takes: float) -> void:
	for p: Array in way:
		course.append(Vector2(p[0], p[1]))
	from = leaving
	to = bound
	hours = takes


func _ready() -> void:
	layer = 95  # over the darkness of Realms
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.theme = HouseStyle.theme()
	_view.modulate.a = 0.0
	_view.draw.connect(_draw_sea)
	add_child(_view)
	var words := VBoxContainer.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	words.grow_horizontal = Control.GROW_DIRECTION_BOTH
	words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	words.offset_bottom = -56
	words.add_child(HouseStyle.title("To " + World.title(to), 40))
	words.add_child(HouseStyle.rule(420))
	words.add_child(HouseStyle.text("%d hours under sail from %s" % [roundi(hours), World.title(from)], 20, HouseStyle.INK))
	for l in words.get_children():
		if l is Label:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.9))
			l.add_theme_constant_override("outline_size", 10)
	_view.add_child(words)
	create_tween().tween_property(_view, "modulate:a", 1.0, 0.5)


## The land is ready: let the ship come in, then clear the screen.
func finish() -> void:
	_done = true
	if DisplayServer.get_name() == "headless":
		queue_free()


func _process(delta: float) -> void:
	_shown += minf(delta, 0.1)
	var due := 0.94 * (1.0 - exp(-_shown * 0.62)) if not _done else 1.0
	along = move_toward(along, due, delta * (0.9 if _done else 0.6))
	_view.queue_redraw()
	if _done and along >= 1.0 and _shown >= LEAST:
		set_process(false)
		var t := create_tween()
		t.tween_property(_view, "modulate:a", 0.0, 0.6)
		t.tween_callback(queue_free)


## A point on the course and the way it heads there.
func at(share: float) -> Array:
	var total := 0.0
	for i in range(1, course.size()):
		total += course[i].distance_to(course[i - 1])
	var left := total * clampf(share, 0.0, 1.0)
	for i in range(1, course.size()):
		var leg := course[i].distance_to(course[i - 1])
		if left <= leg or i == course.size() - 1:
			return [course[i - 1].lerp(course[i], minf(left / maxf(leg, 0.001), 1.0)), (course[i] - course[i - 1]).angle()]
		left -= leg
	return [course[-1], 0.0]


func _draw_sea() -> void:
	var by := _view.size.x / SHOWS  # screen pixels to one chart pixel
	var whole := World.chart_size
	var ship: Array = at(along)
	var shows := _view.size / by
	var mid: Vector2 = ship[0]
	mid = mid.clamp(shows * 0.5, whole - shows * 0.5)
	var corner := mid - shows * 0.5
	var pixels := Vector2(_chart.get_size()) / whole
	_view.draw_texture_rect_region(_chart, Rect2(Vector2.ZERO, _view.size), Rect2(corner * pixels, shows * pixels))
	_view.draw_rect(Rect2(Vector2.ZERO, _view.size), Color(0.03, 0.04, 0.08, 0.22))
	var line := PackedVector2Array()
	for p in smoothed(course):
		line.append((p - corner) * by)
	dashes(_view, line, Color(HouseStyle.INK, 0.75), 2.5, 13.0, 9.0)
	for end: Vector2 in [course[0], course[-1]]:
		_view.draw_circle((end - corner) * by, 8.0, HouseStyle.GOLD)
		_view.draw_circle((end - corner) * by, 5.0, Color("20243a"))
	var here: Vector2 = (mid_on(along) - corner) * by
	little_ship(_view, here, 1.0, cos(ship[1]) < 0.0, sin(_shown * 2.1) * 0.06)


func mid_on(share: float) -> Vector2:
	var line := smoothed(course)
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
	var left := total * clampf(share, 0.0, 1.0)
	for i in range(1, line.size()):
		var leg := line[i].distance_to(line[i - 1])
		if left <= leg:
			return line[i - 1].lerp(line[i], left / maxf(leg, 0.001))
		left -= leg
	return line[-1]


static func smoothed(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points.size() - 1:
		for k in 8:
			out.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], k / 8.0))
	out.append(points[-1])
	return out


static func dashes(on: CanvasItem, line: PackedVector2Array, color: Color, width: float, dash: float, gap: float) -> void:
	var run := 0.0
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var leg := a.distance_to(b)
		var at_ := 0.0
		while at_ < leg:
			var phase := fmod(run + at_, dash + gap)
			var step := minf((dash if phase < dash else dash + gap) - phase + 0.01, leg - at_)
			if phase < dash:
				on.draw_line(a.lerp(b, at_ / leg), a.lerp(b, (at_ + step) / leg), color, width, true)
			at_ += step
		run += leg


static func little_ship(on: CanvasItem, at_: Vector2, size_: float, flip: bool, lean: float) -> void:
	on.draw_set_transform(at_, lean, Vector2(-size_ if flip else size_, size_))
	var hull := PackedVector2Array([Vector2(-25, 2), Vector2(26, -2), Vector2(18, 13), Vector2(-17, 13)])
	var aft := PackedVector2Array([Vector2(-17, -1), Vector2(-3, -34), Vector2(-3, -1)])
	var fore := PackedVector2Array([Vector2(1, -39), Vector2(20, -5), Vector2(1, -3)])
	for part: Array in [[hull, Color("5a3520")], [aft, Color("f3e6c8")], [fore, Color("fff4db")]]:
		on.draw_colored_polygon(part[0], part[1])
		var edge: PackedVector2Array = part[0].duplicate()
		edge.append(edge[0])
		on.draw_polyline(edge, Color("1d1a24"), 2.0, true)
	on.draw_line(Vector2(-1, 2), Vector2(-1, -44), Color("1d1a24"), 2.5, true)
	on.draw_set_transform(Vector2.ZERO)
