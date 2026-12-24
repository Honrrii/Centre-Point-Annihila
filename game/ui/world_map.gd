## The traveler's map (N): the land underfoot, and by zooming out, the chart of
## the world. It shows what has been learned and no more. Ground nobody has
## walked stays under paper; a place has its name once it was visited; a find is
## marked once it was found. Camps, bosses and treasure are never on it. Lands
## that no ship reaches yet say so.
class_name WorldMap
extends Control

const FOG_STEP := 8.0      # metres to one pixel of the paper that covers the unknown
const MOST := 7.0          # screen pixels to a metre, closest
const PAPER := Color("cdb488")
const SHADOW := Color("2b2118")
const RIBBON := Color("8c2f2a")

var land: Land
var on_chart := false
var by := 1.0             # screen pixels to one map unit (a metre, or a chart pixel)
var mid := Vector2.ZERO   # map unit at the middle of the sheet
var chosen: Dictionary = {}  # the marker being named
var last_drawn := {}      # what the last drawing showed, for tests: {word: screen position}

var _chart: Texture2D
var _ground: Texture2D
var _paper: ImageTexture
var _paper_of := -1
var _sheet := Control.new()
var _head := Label.new()
var _sub := Label.new()
var _foot := Label.new()
var _turn: Button
var _word := LineEdit.new()
var _marker_box := HBoxContainer.new()
var _drag := false
var _moved := 0.0


func _init(of: Land) -> void:
	land = of


func _ready() -> void:
	name = "WorldMap"
	visible = false
	theme = HouseStyle.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 20
	var back := ColorRect.new()
	back.color = Color(0.02, 0.022, 0.035, 0.985)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_sheet.name = "Sheet"
	_sheet.clip_contents = true
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.offset_left = 44
	_sheet.offset_right = -44
	_sheet.offset_top = 104
	_sheet.offset_bottom = -74
	_sheet.draw.connect(_draw_sheet)
	_sheet.gui_input.connect(_on_sheet)
	add_child(_sheet)
	_head.add_theme_font_override("font", HouseStyle.titles())
	_head.add_theme_font_size_override("font_size", 38)
	_head.add_theme_color_override("font_color", HouseStyle.INK)
	_head.position = Vector2(48, 20)
	add_child(_head)
	_sub.add_theme_font_size_override("font_size", 19)
	_sub.add_theme_color_override("font_color", HouseStyle.QUIET)
	_sub.position = Vector2(50, 68)
	add_child(_sub)
	_turn = HouseStyle.button("", turn_over)
	_turn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_turn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_turn.offset_right = -48
	_turn.offset_top = 34
	add_child(_turn)
	_foot.add_theme_font_size_override("font_size", 18)
	_foot.add_theme_color_override("font_color", HouseStyle.QUIET)
	_foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot.offset_left = 50
	_foot.offset_bottom = -24
	add_child(_foot)
	_marker_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_marker_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_marker_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_marker_box.offset_right = -48
	_marker_box.offset_bottom = -16
	_marker_box.add_theme_constant_override("separation", 10)
	_word.custom_minimum_size.x = 300
	_word.max_length = 40
	_word.placeholder_text = "Write on the marker"
	_word.text_changed.connect(_name_marker)
	_word.text_submitted.connect(func(_t: String) -> void: choose({}))
	_marker_box.add_child(_word)
	_marker_box.add_child(HouseStyle.button("Take it off", _take_off))
	_marker_box.hide()
	add_child(_marker_box)
	land.level.hud.add_pause_button("The map  (N)", func() -> void:
		land.level.hud.resume()
		open())


# --- Opening and closing ------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map") and not visible and can_open():
		open()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or (event.is_action_pressed("map") and not _word.has_focus()):
		if not chosen.is_empty() and event.is_action_pressed("pause"):
			choose({})
		else:
			close()
		get_viewport().set_input_as_handled()


func can_open() -> bool:
	var level := land.level
	return not get_tree().paused and not level.hud.is_paused() and not level.hud.in_dialogue() and level.player.input_enabled and not World.sailing


func open() -> void:
	if _chart == null:  # nothing of the map is in memory until it is first asked for
		_chart = load("res://assets/world/chart.webp")
		_ground = load("res://world/lands/%s/map.webp" % land.id)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	move_to_front()
	show_land()


func close() -> void:
	choose({})
	hide()
	_drag = false
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func show_land() -> void:
	on_chart = false
	_lay_paper()
	var p := land.level.player.global_position
	mid = Vector2(p.x, p.z)
	by = clampf(1.7, _least(), MOST)
	_words()


func show_chart() -> void:
	on_chart = true
	choose({})
	var m: Array = World.open[String(land.id)].mark
	mid = Vector2(m[0], m[1])
	by = maxf(_least(), 1.9)
	_words()


func turn_over() -> void:
	if on_chart:
		show_land()
	else:
		show_chart()


func _words() -> void:
	_hold()
	if on_chart:
		_head.text = "The world as charted"
		var there := World.known.size()
		_sub.text = "%s walked. Ships wait where the line is drawn; other shores have no landing yet." % ("One land" if there <= 1 else "%d lands" % there)
		_turn.text = "Back to " + World.title(land.id)
		_foot.text = "Wheel: nearer, farther    Drag: move the chart    N or Esc: put it away"
	else:
		_head.text = World.title(land.id)
		_sub.text = String(World.open[String(land.id)].part) + (", in " + String(World.open["bellhaven"].chart) if land.id == World.HOME else "") + ".  Day %d, %s" % [int(Game.minutes) / 1440 + 1, Game.clock_text().get_slice("  ", 1)]
		_turn.text = "The world chart"
		_foot.text = "Wheel: nearer, farther    Drag: move the map    Right click: put down a marker    Click a marker: write on it    N or Esc: put it away"
	_sheet.queue_redraw()


# --- Moving about -------------------------------------------------------------------------------------

func _bounds() -> Rect2:
	return Rect2(Vector2.ZERO, World.chart_size) if on_chart else Rect2(land.bank.area)


## The scale at which the whole sheet is still covered.
func _least() -> float:
	var all := _bounds().size
	return minf(_sheet.size.x / all.x, _sheet.size.y / all.y)


func to_screen(p: Vector2) -> Vector2:
	return (p - mid) * by + _sheet.size * 0.5


func to_map(p: Vector2) -> Vector2:
	return (p - _sheet.size * 0.5) / by + mid


## Nearer or farther, keeping what is under `at` where it is. Past the whole land
## comes the chart; near enough on the chart, over the land you stand in, the land.
func zoom(times: float, at: Vector2) -> void:
	if not on_chart and times < 1.0 and by <= _least() * 1.001:
		show_chart()
		return
	if on_chart and times > 1.0 and by >= 5.99:
		var m: Array = World.open[String(land.id)].mark
		if to_map(at).distance_to(Vector2(m[0], m[1])) < 60.0:
			show_land()
			by = _least()
			_hold()
			_words()
		return
	var held := to_map(at)
	by = clampf(by * times, _least(), 6.0 if on_chart else MOST)
	mid = held - (at - _sheet.size * 0.5) / by
	_hold()
	_sheet.queue_redraw()


func _hold() -> void:
	var all := _bounds()
	var half := _sheet.size * 0.5 / by
	for i in 2:
		var lo := all.position[i] + half[i]
		var hi := all.end[i] - half[i]
		mid[i] = all.get_center()[i] if lo > hi else clampf(mid[i], lo, hi)


func _process(delta: float) -> void:
	if not visible or _word.has_focus():
		return
	var push := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	push += Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if push != Vector2.ZERO:
		mid += push * delta * 620.0 / by
		_hold()
		_sheet.queue_redraw()
	var near := int(Input.is_action_just_pressed("zoom_in")) - int(Input.is_action_just_pressed("zoom_out"))
	if near != 0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_WHEEL_UP) and not _wheeled:
		zoom(1.25 if near > 0 else 0.8, _sheet.size * 0.5)
	_wheeled = false


var _wheeled := false

func _on_sheet(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				_wheeled = true
				if event.pressed:
					zoom(1.18 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, event.position)
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_drag = true
					_moved = 0.0
				else:
					_drag = false
					if _moved < 6.0:
						choose(marker_at(event.position))
			MOUSE_BUTTON_RIGHT:
				if event.pressed and not on_chart:
					var near := marker_at(event.position)
					choose(near if not near.is_empty() else put_down(to_map(event.position)))
	elif event is InputEventMouseMotion and _drag:
		_moved += event.relative.length()
		mid -= event.relative / by
		_hold()
		_sheet.queue_redraw()


# --- The traveler's own markers ---------------------------------------------------------------------------

func marker_at(at: Vector2) -> Dictionary:
	if on_chart:
		return {}
	for m: Dictionary in World.markers:
		if m.land == String(land.id) and (to_screen(Vector2(m.x, m.z)) + Vector2(0, -12)).distance_to(at) < 20.0:
			return m
	return {}


func put_down(at: Vector2) -> Dictionary:
	if not Rect2(land.bank.area).has_point(at) or not World.mark(land.id, at, ""):
		return {}
	return World.markers[-1]


func choose(marker: Dictionary) -> void:
	chosen = marker
	_marker_box.visible = not marker.is_empty()
	if marker.is_empty():
		_word.release_focus()
	else:
		_word.text = marker.word
		_word.grab_focus()
	_sheet.queue_redraw()


func _name_marker(word: String) -> void:
	if not chosen.is_empty():
		chosen.word = word
		World.touch()
		_sheet.queue_redraw()


func _take_off() -> void:
	World.unmark(chosen)
	choose({})


# --- Drawing ------------------------------------------------------------------------------------------------

## The paper over ground nobody has walked: one soft pixel to eight metres.
func _lay_paper() -> void:
	var seen: Dictionary = World.explored.get(String(land.id), {})
	if _paper and _paper_of == seen.size():
		return
	_paper_of = seen.size()
	var area := land.bank.area
	var picture := Image.create(int(area.size.x / FOG_STEP), int(area.size.y / FOG_STEP), false, Image.FORMAT_LA8)
	for z in picture.get_height():
		for x in picture.get_width():
			var at := (Vector2(x, z) + Vector2(0.5, 0.5)) * FOG_STEP + Vector2(area.position)
			# Four squares about the point, so that the edge of the known wanders softly.
			var k := at / World.CELL - Vector2(0.5, 0.5)
			var i := Vector2i(k.floor())
			var f := k - Vector2(i)
			var known_ := lerpf(lerpf(float(seen.has(i)), float(seen.has(i + Vector2i(1, 0))), f.x), lerpf(float(seen.has(i + Vector2i(0, 1))), float(seen.has(i + Vector2i(1, 1))), f.x), f.y)
			var ragged := fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0)
			picture.set_pixel(x, z, Color(0.94 + 0.06 * ragged, 0, 0, 1.0 - smoothstep(0.22, 0.72, known_ + (ragged - 0.5) * 0.08)))
	_paper = ImageTexture.create_from_image(picture)


func _draw_sheet() -> void:
	last_drawn.clear()
	_sheet.draw_rect(Rect2(Vector2.ZERO, _sheet.size), Color("1a1512") if on_chart else Color("3a2f22"))
	if on_chart:
		_draw_chart()
	else:
		_draw_land()
	_sheet.draw_rect(Rect2(Vector2.ZERO, _sheet.size), Color(HouseStyle.BRONZE, 0.8), false, 2.0)


func _draw_land() -> void:
	var area := Rect2(land.bank.area)
	var place := Rect2(to_screen(area.position), area.size * by)
	_sheet.draw_texture_rect(_ground, place, false)
	_sheet.draw_texture_rect(_paper, place, false, PAPER)
	_sheet.draw_rect(place, Color(SHADOW, 0.8), false, 3.0)  # where the charted ground ends
	var id := land.id
	# Where ships go from here.
	var post := land.harbor_at()
	var pier := to_screen(Vector2(post.x, post.z))
	if World.has_seen(id, post.x, post.z):
		_sheet.draw_circle(pier, 9.0, SHADOW)
		_sheet.draw_circle(pier, 7.0, HouseStyle.GOLD)
		Voyage.little_ship(_sheet, pier + Vector2(0, -20), 0.5, false, 0.0)
		var ships := World.ships_from(id).map(func(s: Array) -> String: return World.title(s[0]))
		_write("Ships to " + " and ".join(ships), pier + Vector2(0, 24), 17, HouseStyle.INK, true)
	for d: Array in land.memory.districts():
		if World.has_found(id, d[0]):
			_write(d[0], to_screen(Vector2(d[1], d[2])), 25, HouseStyle.INK, true, HouseStyle.titles())
	for f: Array in land.memory.finds():
		if World.has_found(id, f[0]):
			var at := to_screen(Vector2(f[1], f[2]))
			_diamond(at, 7.0, HouseStyle.GOLD)
			if by > 1.6:
				_write(f[0], at + Vector2(0, 20), 17, HouseStyle.INK, true)
	for r: Array in land.rests():
		if World.has_seen(id, r[1], r[2]):
			var at := to_screen(Vector2(r[1], r[2]))
			_sheet.draw_circle(at, 7.0, SHADOW)
			_sheet.draw_circle(at, 5.0, Color("9fc3e8"))
			if by > 2.2:
				_write("a bed", at + Vector2(0, 18), 15, HouseStyle.INK, true)
	for m: Dictionary in World.markers:
		if m.land == String(id):
			var at := to_screen(Vector2(m.x, m.z))
			_flag(at, m == chosen)
			if m.word != "":
				_write(m.word, at + Vector2(0, 16), 17, HouseStyle.INK, true)
			last_drawn["marker:" + String(m.word)] = at
	_me(to_screen(Vector2(land.level.player.global_position.x, land.level.player.global_position.z)), land.level.player.avatar.rotation.y)
	_scale()


func _draw_chart() -> void:
	var place := Rect2(to_screen(Vector2.ZERO), World.chart_size * by)
	_sheet.draw_texture_rect(_chart, place, false)
	for r: Array in World.routes:
		var line := PackedVector2Array()
		var course := PackedVector2Array()
		for p: Array in r[3]:
			course.append(Vector2(p[0], p[1]))
		for p in Voyage.smoothed(course):
			line.append(to_screen(p))
		var been: bool = World.known.has(r[0]) and World.known.has(r[1])
		Voyage.dashes(_sheet, line, Color(SHADOW, 0.55), 5.0, 12.0, 9.0)
		Voyage.dashes(_sheet, line, HouseStyle.GOLD if been else Color(HouseStyle.INK, 0.85), 2.6, 12.0, 9.0)
		if by > 1.5:
			_write("%d h" % roundi(r[2]), line[line.size() / 2] + Vector2(0, -16), 15, HouseStyle.INK, true)
	var landings := {}
	for id: String in World.open:
		landings[World.open[id].chart] = id
	for l: Dictionary in World.lands:
		if not World.is_named(l):
			continue
		var at := to_screen(Vector2(l.at[0], l.at[1]))
		var reached: bool = landings.has(l.name)
		_write(l.name, at + Vector2(0, -26 if reached else 0), 27 if l.great else 19, HouseStyle.INK if reached else Color("e3d6bd"), true, HouseStyle.titles())
		if by > 1.35:
			_write(l.type if reached else "%s. No ship sails here yet." % l.type, at + Vector2(0, -2 if reached else 22), 15, HouseStyle.QUIET.lightened(0.25), true)
	for id: String in World.open:
		var m: Array = World.open[id].mark
		var at := to_screen(Vector2(m[0], m[1]))
		var been := World.known.has(id)
		_sheet.draw_circle(at, 10.0, SHADOW)
		_sheet.draw_circle(at, 7.5, HouseStyle.GOLD if been else HouseStyle.INK)
		if not been:
			_sheet.draw_circle(at, 4.5, SHADOW)
		last_drawn["landing:" + id] = at
		if by > 1.5 or id == String(land.id):
			_write(World.open[id].part, at + Vector2(0, 22), 17, HouseStyle.INK, true)
		if id == String(land.id):
			_flag(at + Vector2(0, -8), true)


func _write(word: String, at: Vector2, size_: int, color: Color, centred := false, font: Font = null) -> void:
	last_drawn[word] = at
	if font == null:
		font = HouseStyle.words()
	var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	var from := at + Vector2(-wide * 0.5 if centred else 0.0, size_ * 0.36)
	_sheet.draw_string_outline(font, from, word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 7, Color(SHADOW, 0.92))
	_sheet.draw_string(font, from, word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)


func _diamond(at: Vector2, r: float, color: Color) -> void:
	for ring: Array in [[r + 2.5, SHADOW], [r, color]]:
		var k: float = ring[0]
		_sheet.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -k), at + Vector2(k, 0), at + Vector2(0, k), at + Vector2(-k, 0)]), ring[1])


func _flag(at: Vector2, bright: bool) -> void:
	_sheet.draw_line(at, at + Vector2(0, -27), SHADOW, 5.0, true)
	_sheet.draw_line(at, at + Vector2(0, -26), HouseStyle.INK, 2.2, true)
	var cloth := PackedVector2Array([at + Vector2(1, -27), at + Vector2(20, -21), at + Vector2(1, -14)])
	_sheet.draw_colored_polygon(cloth, RIBBON.lightened(0.25) if bright else RIBBON)
	cloth.append(cloth[0])
	_sheet.draw_polyline(cloth, SHADOW, 1.6, true)


## The traveler, pointing the way they face.
func _me(at: Vector2, yaw: float) -> void:
	last_drawn["you"] = at
	var ahead := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-ahead.y, ahead.x)
	for ring: Array in [[1.0, SHADOW], [0.74, Color("ffd27a")]]:
		var k: float = 19.0 * float(ring[0])
		_sheet.draw_colored_polygon(PackedVector2Array([at + ahead * k, at - ahead * k * 0.7 + side * k * 0.68, at - ahead * k * 0.3, at - ahead * k * 0.7 - side * k * 0.68]), ring[1])


func _scale() -> void:
	var metres := 200.0 if by < 0.8 else 100.0 if by < 2.0 else 50.0 if by < 4.0 else 20.0
	var from := Vector2(26, _sheet.size.y - 26)
	_sheet.draw_line(from, from + Vector2(metres * by, 0), SHADOW, 7.0)
	_sheet.draw_line(from + Vector2(1, 0), from + Vector2(metres * by - 1, 0), HouseStyle.INK, 3.0)
	_write("%d m" % metres, from + Vector2(metres * by + 12, 0), 17, HouseStyle.INK)
	_write("N", Vector2(_sheet.size.x - 34, 44), 20, HouseStyle.INK, true, HouseStyle.titles())
	_diamond(Vector2(_sheet.size.x - 34, 22), 7.0, HouseStyle.INK)
