## The frame the pack and every shop share: a list on the left, the thing picked
## on the right, turning slowly, with its numbers beside those of what is in the
## hand. Opens like the skills panel: the world goes on, the traveler stands.
class_name ItemsPanel
extends PanelContainer

const GOOD := Color("9cc98a")
const POOR := Color("e08a6e")
## Numbers shown for a weapon: key, words, how they are written, more is better.
const FIGURES := [["damage", "Damage", "%.0f", true], ["heavy", "Heavy blow", "%.0f", true], ["pace", "Blows a second", "%.1f", true], ["reach", "Reach", "%.2f m", true],
	["shake", "Shakes", "%.0f", true], ["breath", "Breath a blow", "%.0f", false], ["guard", "Guard stops", "%.0f%%", true], ["weight", "Weight", "%.1f kg", false], ["lasts", "Lasts", "%.0f blows", true]]
const KIND_ORDER := ["ammo", "remedy", "food", "material", "gem", "hide", "remains", "construct", "curio", "wares"]

var player: PlayerController
var rows := []
var picked := -1
var tabs: Array[String] = []
var tab := 0
var _head := HouseStyle.title("", 30)
var _purse := HouseStyle.text("", 19, HouseStyle.GOLD)
var _tabs := HBoxContainer.new()
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _name := HouseStyle.title("", 25)
var _kind := HouseStyle.text("", 17)
var _view := SubViewportContainer.new()
var _port := SubViewport.new()
var _stand := Node3D.new()
var _shown := MeshInstance3D.new()
var _beside := HouseStyle.text("", 16)
var _figures := GridContainer.new()
var _about := HouseStyle.text("", 18, HouseStyle.INK, true)
var _needs := HouseStyle.text("", 17, HouseStyle.WARN, true)
var _actions := HBoxContainer.new()
var _note := HouseStyle.text("", 17, HouseStyle.GOLD)
var _hint := HouseStyle.text("", 15)


func _init(of: PlayerController) -> void:
	player = of


func _ready() -> void:
	visible = false
	theme = HouseStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(1220, 880)
	add_theme_stylebox_override("panel", HouseStyle.box(Color(HouseStyle.NIGHT, 0.965), Color(HouseStyle.BRONZE, 0.6), 1, 22, 4))
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var top := HBoxContainer.new()
	_head.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(_head)
	top.add_child(_purse)
	column.add_child(top)
	column.add_child(HouseStyle.rule())
	_tabs.add_theme_constant_override("separation", 8)
	column.add_child(_tabs)
	var halves := HBoxContainer.new()
	halves.size_flags_vertical = SIZE_EXPAND_FILL
	halves.add_theme_constant_override("separation", 26)
	column.add_child(halves)
	_scroll.custom_minimum_size.x = 570
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	_scroll.add_child(_list)
	halves.add_child(_scroll)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	halves.add_child(right)
	right.add_child(_name)
	right.add_child(_kind)
	_view.stretch = true
	_view.custom_minimum_size = Vector2(0, 190)
	right.add_child(_view)
	_studio()
	_figures.columns = 3
	_figures.add_theme_constant_override("h_separation", 26)
	_figures.add_theme_constant_override("v_separation", 0)
	right.add_child(_beside)
	right.add_child(_figures)
	right.add_child(_needs)
	right.add_child(_about)
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	right.add_child(gap)
	right.add_child(_note)
	_actions.add_theme_constant_override("separation", 10)
	right.add_child(_actions)
	column.add_child(_hint)
	Belongings.changed.connect(refresh)


# --- For the pack and the shops to fill in -----------------------------------------------------

## [{id, uid, count, note, price, wear, ...}] for the open tab.
func _things() -> Array:
	return []


func _title() -> String:
	return ""


## Buttons for the row that is picked: [[words, Callable, enabled], ...].
func _doings(_row: Dictionary) -> Array:
	return []


func _mark(_row: Dictionary) -> String:
	return ""


# --- Showing --------------------------------------------------------------------------------------

func _studio() -> void:
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.msaa_3d = Viewport.MSAA_4X
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.add_child(_port)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.position = Vector3(0, 0, 4)
	_port.add_child(eye)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0, 0, 0, 0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("8f97b0")
	air.ambient_light_energy = 0.9
	eye.environment = air
	for l: Array in [[Vector3(-40, 35, 0), 1.5, Color("fff0d8")], [Vector3(-10, -140, 0), 0.8, Color("a8c0ff")]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		_port.add_child(sun)
	_port.add_child(_stand)
	_stand.add_child(_shown)


## Lies across the frame, whatever its length, and turns about its own middle.
func _show_shape(id: StringName) -> void:
	var there := Arsenal.is_gear(id) or id in [&"arrow", &"bolt"]
	_view.visible = there
	_port.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if there and visible else SubViewport.UPDATE_DISABLED
	if not there:
		return
	_shown.mesh = WeaponArt.mesh(String(id))
	var box := _shown.mesh.get_aabb()
	_shown.position = -box.get_center()
	_shown.rotation = Vector3.ZERO
	var board := Arsenal.is_shield(id)
	_stand.basis = Basis.IDENTITY if board else Basis(Vector3.BACK, -PI * 0.42)
	(_port.get_camera_3d() as Camera3D).size = box.size.y * 1.15 if board else maxf(box.size.y / 2.75, maxf(box.size.z, box.size.x) * 1.25)


func _process(delta: float) -> void:
	if visible and _view.visible:
		_shown.get_parent().rotate_object_local(Vector3.UP, delta * 0.7)


func refresh() -> void:
	if not visible:
		return
	_head.text = _title()
	_purse.text = "%d coins   ·   %.1f of %.0f kg" % [Belongings.coins, Belongings.weight(), Belongings.CARRIES]
	for c in _tabs.get_children():
		c.free()
	for i in tabs.size():
		var b := HouseStyle.button(tabs[i], show_tab.bind(i))
		b.add_theme_color_override("font_color", HouseStyle.GOLD if i == tab else HouseStyle.QUIET)
		b.focus_mode = Control.FOCUS_CLICK
		_tabs.add_child(b)
	_tabs.visible = tabs.size() > 1
	rows = _things()
	picked = clampi(picked, 0, rows.size() - 1) if rows else -1
	var held := get_viewport().gui_get_focus_owner()
	var in_list := held == null or _list.is_ancestor_of(held) or _actions.is_ancestor_of(held)
	for c in _list.get_children():
		c.free()
	for i in rows.size():
		_list.add_child(_line(i))
	if rows.is_empty():
		_list.add_child(HouseStyle.text("Nothing here.", 19))
	_detail()
	if picked >= 0 and in_list and DisplayServer.get_name() != "headless":
		(_list.get_child(picked) as Button).grab_focus.call_deferred()


func _line(i: int) -> Button:
	var row: Dictionary = rows[i]
	var b := Button.new()
	b.custom_minimum_size.y = 40
	b.accessibility_name = Arsenal.title(row.id)
	b.focus_entered.connect(pick.bind(i))
	b.pressed.connect(pick.bind(i))
	var across := HBoxContainer.new()
	across.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	across.offset_top = 0
	across.offset_bottom = 0
	across.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(across)
	var words := HouseStyle.text(Arsenal.title(row.id) + ("  ×%d" % row.count if int(row.count) > 1 else ""), 19, Arsenal.RARITY_COLOURS[Arsenal.item(row.id).get("rarity", "Common")])
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	across.add_child(words)
	for part: String in [_mark(row), "%d" % row.price if row.has("price") else ""]:
		if part:
			var l := HouseStyle.text(part, 17, HouseStyle.GOLD if row.has("price") and part == str(int(row.price)) else HouseStyle.QUIET)
			l.size_flags_vertical = SIZE_EXPAND_FILL
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.custom_minimum_size.x = 54
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			across.add_child(l)
	return b


func _light_up(line: Button, on: bool) -> void:
	if on:
		line.add_theme_stylebox_override("normal", HouseStyle.box(Color(HouseStyle.GOLD, 0.16), HouseStyle.GOLD, 1))
	else:
		line.remove_theme_stylebox_override("normal")


func show_tab(i: int) -> void:
	tab = i
	picked = 0
	_note.text = ""
	refresh()
	_scroll.scroll_vertical = 0


func pick(i: int) -> void:
	if i != picked:
		picked = i
		_note.text = ""
		_detail()


func _detail() -> void:
	for c in _figures.get_children() + _actions.get_children():
		c.free()
	var there := picked >= 0
	_beside.hide()
	for i in rows.size():
		_light_up(_list.get_child(i), i == picked)
	for c: Control in [_name, _kind, _view, _figures, _needs, _about]:
		c.visible = there
	if not there:
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var row: Dictionary = rows[picked]
	var it := Arsenal.item(row.id)
	_name.text = it.name
	_name.add_theme_color_override("font_color", Arsenal.RARITY_COLOURS[it.get("rarity", "Common")])
	_show_shape(row.id)
	if Arsenal.is_gear(row.id):
		var family: String = "Shield" if it.family == "shield" else Moves.LABELS[it.family]
		_kind.text = "%s  ·  %s  ·  %s  ·  %s" % [it.rarity, family, it.origin, Arsenal.condition(row.id, row.get("wear", 0.0))]
		_compare(row)
		_needs.text = Arsenal.refusal(row.id)
	else:
		_kind.text = "%s  ·  %.2f kg each" % [String(it.kind).capitalize(), it.weight]
		_needs.text = ""
	_needs.visible = _needs.text != ""
	_about.text = it.about + _extras(it)
	for d: Array in _doings(row):
		var b := HouseStyle.button(d[0], _do.bind(d[1]))
		b.disabled = not d[2]
		_actions.add_child(b)


func _extras(it: Dictionary) -> String:
	var out := ""
	if it.has("materials"):
		out += "\nMade of %s." % ", ".join(it.materials)
	if it.has("kind") and it.has("family"):
		out += " Its harm is %s." % Arsenal.KINDS[it.kind]
	if it.has("gift"):
		out += " %s." % Arsenal.GIFTS[it.gift]
	if it.has("use"):
		var does: PackedStringArray = []
		for k: String in it.use:
			does.append("%d %s" % [int(it.use[k]), k])
		out += "\nGives back %s." % " and ".join(does)
	return out


## This one's numbers, and how much better or worse than what is in use.
func _compare(row: Dictionary) -> void:
	var mine := Arsenal.figures(row.id, row.get("wear", 0.0))
	var other := Belongings.shield if Arsenal.is_shield(row.id) else player.combat.holding
	if other == "" and not Arsenal.is_shield(row.id):
		other = Belongings.belt[1]
	var same: bool = other == row.get("uid", "-") or other == ""
	var theirs := {} if same else Arsenal.figures(Belongings.id_of(other), Belongings.wear_of(other))
	for f: Array in FIGURES:
		if not mine.has(f[0]) or (f[0] == "reach" and mine.reach == 0.0):
			continue
		var a: float = mine[f[0]]
		_figures.add_child(HouseStyle.text(f[1], 16))
		_figures.add_child(HouseStyle.text(f[2] % a, 17, HouseStyle.INK))
		var off := a - float(theirs.get(f[0], a))
		var tells := absf(off) > maxf(0.02 * absf(a), 0.04) and theirs.has(f[0])
		var better := off > 0.0 if f[3] else off < 0.0
		_figures.add_child(HouseStyle.text((("+" if off > 0.0 else "−") + f[2] % absf(off)) if tells else "", 16, GOOD if better else POOR))
	_beside.text = "Compared with your %s" % Arsenal.title(Belongings.id_of(other)) if theirs else ""
	_beside.visible = not theirs.is_empty()


## Runs a button and says what came of it: a string is a reason it did not work.
func _do(what: Callable) -> void:
	var said: Variant = what.call()
	refresh()
	_note.text = said if said is String else ""


# --- Opening and closing ----------------------------------------------------------------------------

func _ready_to_open() -> bool:
	var hud: Hud = get_parent()
	if visible or not player.input_enabled or hud.is_paused() or hud.in_dialogue():
		return false
	if player.combat.opponent or Foes.hunted():
		Game.say("Not in the middle of a fight.")
		return false
	return true


func appear() -> void:
	visible = true
	tab = 0
	picked = 0
	_note.text = ""
	player.input_enabled = false
	player.combat.set_slow(false)
	refresh()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	player.input_enabled = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("pack") or event.is_action_pressed("trade"):
		close()
	elif tabs.size() > 1 and event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		show_tab(posmod(tab + (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), tabs.size()))
	# Everything else waits, so a click beside the panel does not grab the mouse.
	if not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
