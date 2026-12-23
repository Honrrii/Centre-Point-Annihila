## The character creator's interface. It is drawn from data: the rail from the
## categories, each page from whatever controls the chosen people really has.
## It edits one CharacterLook and hands that same record on when it is finished.
class_name CreatorScreen
extends Control

signal finished(look: CharacterLook)
signal left
signal landscape_asked(step: int)
signal comfort_changed

## Pages made of something other than controls.
const PAGES := ["species", "ancestry", "presence", "identity"]
const MOTION_VIEW := {"portrait": "full", "eyes": "full", "upper": "full"}

var look := CharacterLook.of("human")
var history: LookHistory
var room: FittingRoom
var eye: InspectionCamera
var category := "species"
var group := ""
## The word on the last button: where confirming leads.
var ending := "Step into Bellhaven"
var rng := RandomNumberGenerator.new()

var _rail := VBoxContainer.new()
var _rail_buttons := {}
var _panel := HouseStyle.Frame.new()
var _heading := HouseStyle.title("", 32)
var _about := HouseStyle.text("", 17, HouseStyle.QUIET, true)
var _find := LineEdit.new()
var _tabs := HFlowContainer.new()
var _scroll := ScrollContainer.new()
var _page := VBoxContainer.new()
var _foot := HBoxContainer.new()
var _rows := {}
var _gaps: Array[Control] = []
var _views := {}
var _undo: Button
var _redo: Button
var _motion := OptionButton.new()
var _land := HouseStyle.text("", 18, HouseStyle.INK)
var _light: Button
var _auto: Button
var _crest := HouseStyle.title("", 26)
var _crest_line := HouseStyle.text("", 18, HouseStyle.INK)
var _notice := HouseStyle.text("", 18, HouseStyle.INK)
var _notice_left := 0.0
var _dialog: Control
var _after_dialog: Control
var _bar: Control
var _back: Control
var _ending: Control
var _manual := false  # the player took the camera; categories stop moving it
var _pressed := false


func _init(fitting: FittingRoom, camera: InspectionCamera) -> void:
	room = fitting
	eye = camera


func _ready() -> void:
	name = "Creator"
	theme = HouseStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()
	add_child(HouseStyle.shade(0.30, 0.55))
	_build_crest()
	_build_rail()
	_build_panel()
	_build_bar()
	_build_ending()
	add_child(_notice)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_notice.offset_top = 34
	_notice.add_theme_stylebox_override("normal", HouseStyle.padded(HouseStyle.box(HouseStyle.NIGHT, Color(HouseStyle.BRONZE, 0.6), 1), 20, 10))
	_notice.visible = false
	history = LookHistory.new(look)
	resized.connect(_fit)
	_fit()
	room.arrived.connect(func(who: Avatar) -> void:
		eye.look_at_person(who)
		_list_motions())


## Starts from a record. `fresh` begins with a new person of that people.
func open(with: CharacterLook, fresh := false) -> void:
	look = with.copy()
	if fresh:
		_apply_preset(_first_preset())
	history = LookHistory.new(look)
	_manual = false
	room.show_look(look)
	go_to("species")
	eye.show_view("full")


func _first_preset() -> Dictionary:
	var all := SpeciesLibrary.species(look.species).presets()
	for p: Dictionary in all:
		if p.id == "androgynous":
			return p
	return all[0] if not all.is_empty() else {}


# --- Building the screen --------------------------------------------------------------------

func _build_crest() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(44, 34)
	column.add_theme_constant_override("separation", 0)
	column.add_child(_crest)
	column.add_child(_crest_line)
	add_child(column)


func _build_rail() -> void:
	add_child(_rail)
	_rail.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_rail.offset_left = 40
	_rail.offset_right = 230
	_rail.offset_top = 130
	_rail.offset_bottom = -130
	_rail.alignment = BoxContainer.ALIGNMENT_CENTER
	_rail.add_theme_constant_override("separation", 5)
	var only := ButtonGroup.new()
	for c: Dictionary in SpeciesLibrary.controls().categories:
		var b := Button.new()
		b.text = c.name
		b.icon = HouseStyle.glyph(c.id)
		b.toggle_mode = true
		b.button_group = only
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(190, 52)
		b.add_theme_constant_override("icon_max_width", 26)
		b.add_theme_constant_override("h_separation", 14)
		b.add_theme_font_override("font", HouseStyle.titles())
		b.add_theme_font_size_override("font_size", 18)
		var plain := HouseStyle.padded(HouseStyle.box(Color(0.03, 0.033, 0.05, 0.66)), 14, 8)
		var over := HouseStyle.padded(HouseStyle.box(Color(0.03, 0.033, 0.05, 0.84), Color(HouseStyle.BRONZE, 0.8), 1), 14, 8)
		var on := HouseStyle.padded(HouseStyle.box(Color(0.13, 0.10, 0.06, 0.94)), 14, 8)
		on.border_color = HouseStyle.GOLD
		on.border_width_left = 3
		b.add_theme_stylebox_override("normal", plain)
		b.add_theme_stylebox_override("hover", over)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_color_override("icon_pressed_color", HouseStyle.GOLD)
		b.add_theme_color_override("icon_normal_color", HouseStyle.QUIET)
		b.pressed.connect(go_to.bind(c.id))
		_rail.add_child(b)
		_rail_buttons[c.id] = b


func _build_panel() -> void:
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -530
	_panel.offset_right = -40
	_panel.offset_top = 40
	_panel.offset_bottom = -122
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_panel.add_child(column)
	var top := HBoxContainer.new()
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_heading)
	_undo = HouseStyle.small("undo", "Undo (Ctrl+Z)", undo, 40)
	_redo = HouseStyle.small("redo", "Redo (Ctrl+Y)", redo, 40)
	top.add_child(_undo)
	top.add_child(_redo)
	column.add_child(top)
	column.add_child(HouseStyle.rule())
	column.add_child(_about)
	_find.placeholder_text = "Find a setting"
	_find.right_icon = HouseStyle.glyph("search", 0.8)
	_find.clear_button_enabled = true
	_find.text_changed.connect(func(_t: String) -> void: _fill_page())
	column.add_child(_find)
	_tabs.add_theme_constant_override("h_separation", 6)
	_tabs.add_theme_constant_override("v_separation", 6)
	column.add_child(_tabs)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_left", 4)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 8)
	_scroll.add_child(pad)
	_page.add_theme_constant_override("separation", 18)
	pad.add_child(_page)
	_foot.add_theme_constant_override("separation", 10)
	column.add_child(_foot)
	for b: Button in [HouseStyle.button("Surprise me here", throw_dice.bind(true), "dice", "Chance for this page only"), HouseStyle.button("Reset page", reset_page, "reset", "Put this page back")]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 17)
		_foot.add_child(b)


func _build_bar() -> void:
	var back := HouseStyle.button("Back", _ask_to_leave, "left")
	add_child(back)
	_back = back
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	back.offset_left = 40
	back.offset_right = 160
	back.offset_top = -92
	back.offset_bottom = -40
	_solid(back)
	var shelf := PanelContainer.new()
	shelf.add_theme_stylebox_override("panel", HouseStyle.box(HouseStyle.NIGHT, Color(HouseStyle.BRONZE, 0.45), 1, 6, 3))
	add_child(shelf)
	shelf.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	shelf.grow_vertical = Control.GROW_DIRECTION_BEGIN
	shelf.offset_left = 190
	shelf.offset_right = -560
	shelf.offset_top = -96
	shelf.offset_bottom = -36
	_bar = shelf
	var bar := HBoxContainer.new()
	bar.name = "Bar"
	shelf.add_child(bar)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 8)
	var only := ButtonGroup.new()
	for v: Array in [["full", "Whole figure (1)"], ["upper", "Upper body (2)"], ["portrait", "Portrait (3)"], ["lower", "Legs and feet (4)"], ["free", "Free look (5): drag to turn, wheel to come closer"]]:
		var b := HouseStyle.small(v[0], v[1], take_view.bind(v[0]), 46)
		b.toggle_mode = true
		b.button_group = only
		bar.add_child(b)
		_views[v[0]] = b
	_light = HouseStyle.small("light", "Even light, to judge colours (L)", _on_light, 46)
	_light.toggle_mode = true
	bar.add_child(_light)
	bar.add_child(_gap())
	_motion.tooltip_text = "See them move"
	_motion.accessibility_name = "Movement"
	_motion.custom_minimum_size.x = 130
	_motion.item_selected.connect(func(i: int) -> void: show_motion(_motion.get_item_metadata(i)))
	bar.add_child(_motion)
	bar.add_child(_gap())
	bar.add_child(HouseStyle.small("left", "Previous landscape", func() -> void: landscape_asked.emit(-1), 46))
	_land.custom_minimum_size.x = 230
	_land.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_land.clip_text = true
	_land.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_land.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_land)
	bar.add_child(HouseStyle.small("right", "Next landscape", func() -> void: landscape_asked.emit(1), 46))
	_auto = HouseStyle.small("play", "Let the landscapes change by themselves", _on_cycle, 46)
	_auto.toggle_mode = true
	bar.add_child(_auto)


## Larger text means less room: the spare parts step aside first.
func _fit() -> void:
	var tight := size.x < 1720.0
	_land.visible = not tight
	for g in _gaps:
		g.visible = not tight
	for b: Button in _rail_buttons.values():
		b.custom_minimum_size.y = clampf((size.y - 250.0) / 12.0 - 5.0, 34.0, 52.0)


func _gap() -> Control:
	var c := Control.new()
	_gaps.append(c)
	c.custom_minimum_size.x = 14
	return c


func _build_ending() -> void:
	var row := HBoxContainer.new()
	row.name = "Ending"
	add_child(row)
	_ending = row
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.offset_left = -530
	row.offset_right = -40
	row.offset_top = -92
	row.offset_bottom = -40
	row.add_theme_constant_override("separation", 10)
	row.add_child(HouseStyle.small("dice", "Surprise me: a whole new appearance", throw_dice.bind(false), 52))
	row.add_child(HouseStyle.small("look", "Saved appearances", _show_shelf, 52))
	row.add_child(HouseStyle.small("reset", "Start this person over", _ask_to_reset, 52))
	row.add_child(HouseStyle.small("gear", "Comfort settings", _show_comfort, 52))
	var done := HouseStyle.button("Finish", review, "check")
	done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done.add_theme_font_override("font", HouseStyle.titles())
	done.add_theme_font_size_override("font_size", 22)
	done.add_theme_stylebox_override("normal", HouseStyle.padded(HouseStyle.box(Color(0.20, 0.15, 0.08, 0.92), HouseStyle.GOLD, 1), 16, 8))
	row.add_child(done)
	for b: Button in row.get_children().slice(0, -1):
		_solid(b)


## Buttons that stand over the landscape need a ground of their own.
func _solid(b: Button) -> void:
	b.add_theme_stylebox_override("normal", HouseStyle.padded(HouseStyle.box(HouseStyle.NIGHT, Color(HouseStyle.BRONZE, 0.6), 1), 14, 7))
	b.add_theme_stylebox_override("hover", HouseStyle.padded(HouseStyle.box(Color(0.16, 0.13, 0.08, 0.94), HouseStyle.GOLD, 1), 14, 7))


# --- Pages ------------------------------------------------------------------------------------

## Categories with something in them for this people.
func pages() -> PackedStringArray:
	var out := PackedStringArray()
	var used := {}
	for c: Dictionary in _controls().values():
		used[c.category] = true
	for c: Dictionary in SpeciesLibrary.controls().categories:
		var id: String = c.id
		if id == "ancestry" and _ancestries().is_empty():
			continue
		if id == "voice" and VoiceLibrary.ids().is_empty():
			continue  # nothing recorded yet, so nothing to offer
		if id == "undead" and not SpeciesLibrary.rules().get("undead", false):
			continue
		if id in PAGES or used.has(id) or id == "voice":
			out.append(id)
	return out


func _controls() -> Dictionary:
	return SpeciesLibrary.species(look.species).controls(look.model())


func _ancestries() -> PackedStringArray:
	var kind := SpeciesLibrary.species(look.species)
	var out := PackedStringArray()
	for a: String in kind.ancestries:
		if kind.shows_ancestry(a, look.model()):
			out.append(a)
	return out


func go_to(id: String) -> void:
	var all := pages()
	if not all.has(id):
		id = all[0]
	if id != category:
		group = ""
		_scroll.scroll_vertical = 0
	category = id
	_find.text = ""
	for c: String in _rail_buttons:
		_rail_buttons[c].visible = all.has(c)
		_rail_buttons[c].set_pressed_no_signal(c == id)
	_fill_page()
	if not _manual and Comfort.camera_moves:
		_look_from(_page_view())


func _page_view() -> String:
	for c: Dictionary in SpeciesLibrary.controls().categories:
		if c.id == category:
			return c.view
	return "full"


func _look_from(view: String) -> void:
	if room.motion != "stand":
		view = MOTION_VIEW.get(view, view)
	if view != eye.view:
		eye.show_view(view)
	for v: String in _views:
		_views[v].set_pressed_no_signal(v == {"eyes": "portrait", "back": "full"}.get(view, view))


## The player's own choice of view holds until they ask for another.
func take_view(view: String) -> void:
	_manual = view == "free"
	eye.show_view(view, view == "free")
	for v: String in _views:
		_views[v].set_pressed_no_signal(v == view)


func _fill_page() -> void:
	for old in _page.get_children():
		_page.remove_child(old)
		old.queue_free()
	for old in _tabs.get_children():
		_tabs.remove_child(old)
		old.queue_free()
	_rows.clear()
	var kind := SpeciesLibrary.species(look.species)
	var seeking := _find.text.strip_edges().to_lower()
	_about.text = ""
	_foot.visible = true
	_find.visible = not category in PAGES or seeking != ""
	for c: Dictionary in SpeciesLibrary.controls().categories:
		if c.id == category:
			_heading.text = c.name
	if seeking:
		_heading.text = "Found"
		for c: Dictionary in _controls().values():
			if c.category and ("%s %s %s" % [c.name, c.group, c.category]).to_lower().contains(seeking):
				_add_row(c)
		if _rows.is_empty():
			_page.add_child(HouseStyle.text("Nothing here is called that for %s." % kind.title, 18, HouseStyle.QUIET, true))
	elif category == "species":
		_species_page()
	elif category == "ancestry":
		_ancestry_page()
	elif category == "presence":
		_presence_page()
	elif category == "identity":
		_identity_page()
	elif category == "voice":
		_voice_page()
	else:
		_control_page()
	_about.visible = _about.text != ""
	_refresh()


func _control_page() -> void:
	var groups := PackedStringArray()
	for c: Dictionary in _controls().values():
		if c.category == category and not groups.has(c.group):
			groups.append(c.group)
	if not groups.has(group):
		group = groups[0]
	if groups.size() > 1:
		var only := ButtonGroup.new()
		for g in groups:
			var b := HouseStyle.button(g, func() -> void:
				group = g
				_scroll.scroll_vertical = 0
				_fill_page())
			b.toggle_mode = true
			b.button_group = only
			b.button_pressed = g == group
			b.add_theme_font_size_override("font_size", 17)
			_tabs.add_child(b)
	for c: Dictionary in _controls().values():
		if c.category == category and c.group == group:
			_add_row(c)
	if category == "undead":
		_about.text = SpeciesLibrary.rules().get("about_undead", "")
		_stage_marks()
		if look.model() == "kit" and str(LookRecipe.from(look).head).get_slice("_", 0) in Villager.BONELESS:
			_about.text += " This people leave no bones."


func _add_row(c: Dictionary) -> void:
	var row := CreatorRows.make(c)
	row.chosen.connect(_on_chosen)
	row.put_back.connect(reset_one)
	_page.add_child(row)
	_rows[c.id] = row


func _stage_marks() -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for s: Dictionary in DecayProfile.STAGES:
		var b := HouseStyle.button(s.name, func() -> void: _on_chosen("decay", s.decay, false), "", s.look)
		b.add_theme_font_size_override("font_size", 16)
		flow.add_child(b)
	_page.add_child(flow)
	_page.move_child(flow, 1)


func _species_page() -> void:
	_foot.visible = false
	_about.text = "Every people meets the world with the same strength, speed and reach."
	var only := ButtonGroup.new()
	for id in SpeciesLibrary.ids():
		var kind := SpeciesLibrary.species(id)
		if kind == null:
			continue
		var gone := kind.missing()
		var here: bool = id == look.species
		var card := Button.new()
		card.text = kind.title
		card.toggle_mode = true
		card.button_group = only
		card.button_pressed = here
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.disabled = not gone.is_empty()
		card.add_theme_font_override("font", HouseStyle.titles())
		card.add_theme_font_size_override("font_size", 21)
		card.custom_minimum_size.y = 46
		card.pressed.connect(choose_species.bind(id))
		var fold := VBoxContainer.new()
		fold.add_theme_constant_override("separation", 6)
		fold.add_child(card)
		if not gone.is_empty():
			var why := HouseStyle.text("Not yet. " + gone[0], 16, HouseStyle.QUIET, true)
			fold.add_child(why)
		elif here:
			fold.add_child(HouseStyle.text(kind.data.about, 18, HouseStyle.INK, true))
			for line: String in kind.data.anatomy:
				fold.add_child(HouseStyle.text("·  " + line, 17, HouseStyle.QUIET, true))
		_page.add_child(fold)


func _ancestry_page() -> void:
	_foot.visible = false
	var kind := SpeciesLibrary.species(look.species)
	_about.text = "A line of descent, and the marks it leaves. It says nothing about where someone grew up or what they can learn. Your own choices stay on top."
	var only := ButtonGroup.new()
	for id: String in PackedStringArray([""]) + _ancestries():
		var b := Button.new()
		b.text = kind.ancestries[id].name if id else "Not stated"
		b.toggle_mode = true
		b.button_group = only
		b.button_pressed = id == look.ancestry
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", HouseStyle.titles())
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func() -> void:
			look.ancestry = id
			_changed())
		_page.add_child(b)
		if id:
			_page.add_child(HouseStyle.text(kind.ancestries[id].about, 17, HouseStyle.QUIET, true))


func _presence_page() -> void:
	_foot.visible = false
	_about.text = "Places to begin. Choosing one sets the whole appearance; everything can be changed afterwards, in any direction."
	for p: Dictionary in SpeciesLibrary.species(look.species).presets():
		var b := HouseStyle.button(p.name, func() -> void:
			_apply_preset(p)
			_changed()
			go_to("presence"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", HouseStyle.titles())
		b.add_theme_font_size_override("font_size", 21)
		b.custom_minimum_size.y = 52
		_page.add_child(b)
		if p.has("about"):
			_page.add_child(HouseStyle.text(p.about, 17, HouseStyle.QUIET, true))


func _identity_page() -> void:
	_foot.visible = false
	_about.text = "Yours to decide, and never touched by chance."
	_page.add_child(HouseStyle.text("Name", 18, HouseStyle.INK))
	var called := LineEdit.new()
	called.text = look.name
	called.max_length = 32
	called.placeholder_text = "What are you called?"
	called.accessibility_name = "Name"
	called.text_changed.connect(func(t: String) -> void:
		look.name = CharacterLook.clean_name(t)
		history.note(look, "name")
		_refresh_bar())
	called.focus_exited.connect(func() -> void: history.seal())
	_page.add_child(called)
	_page.add_child(HouseStyle.text("Pronouns", 18, HouseStyle.INK))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	var only := ButtonGroup.new()
	for set_: Array in [["they", "them", "their"], ["she", "her", "her"], ["he", "him", "his"], ["it", "it", "its"]]:
		var b := HouseStyle.button("%s / %s" % [set_[0], set_[2] if set_[1] == set_[0] else set_[1]], func() -> void:
			look.pronouns = set_.duplicate()
			_changed()
			_fill_page())
		b.toggle_mode = true
		b.button_group = only
		b.button_pressed = look.pronouns == set_
		flow.add_child(b)
	_page.add_child(flow)
	_page.add_child(HouseStyle.text("Or your own", 17))
	var own := HBoxContainer.new()
	own.add_theme_constant_override("separation", 8)
	for i in 3:
		var f := LineEdit.new()
		f.text = look.pronouns[i]
		f.max_length = 16
		f.placeholder_text = ["they", "them", "their"][i]
		f.accessibility_name = ["Subject pronoun", "Object pronoun", "Possessive pronoun"][i]
		f.tooltip_text = ["as in: they arrived", "as in: we met them", "as in: their pack"][i]
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.text_changed.connect(func(t: String) -> void:
			look.pronouns[i] = t.strip_edges()
			history.note(look, "pronouns"))
		own.add_child(f)
	_page.add_child(own)


func _voice_page() -> void:
	_foot.visible = false
	_about.text = "Any voice goes with any body."
	var only := ButtonGroup.new()
	for id in VoiceLibrary.ids():
		var v := VoiceLibrary.voice(id)
		var b := HouseStyle.button(v.name, func() -> void:
			look.voice = id
			VoiceLibrary.play(id, self)
			_changed(), "play")
		b.toggle_mode = true
		b.button_group = only
		b.button_pressed = look.voice == id
		_page.add_child(b)


# --- Changes ------------------------------------------------------------------------------------

func choose_species(id: String) -> void:
	if id == look.species or not SpeciesLibrary.species(id).is_playable():
		return
	# Same person, another body: name, pronouns and voice come along.
	var next := CharacterLook.of(id)
	next.name = look.name
	next.pronouns = look.pronouns.duplicate()
	next.voice = look.voice
	look = next
	_apply_preset(_first_preset())
	_changed()
	go_to("species")


func _apply_preset(p: Dictionary) -> void:
	look.edits.clear()
	for id: String in p.get("values", {}):
		look.set_value(id, p.values[id])


func _on_chosen(id: String, value: Variant, dragging: bool) -> void:
	var c := SpeciesLibrary.species(look.species).any_control(id)
	var good: Variant = SpeciesDefinition.usable(c, value)
	if good == null:
		return
	look.set_value(id, good)
	history.note(look, id)
	if not dragging:
		history.seal()
	room.show_look(look)
	eye.remeasure()
	if _manual == false and Comfort.camera_moves and not dragging and c.view != eye.view and not category in PAGES:
		_look_from(c.view)
	_refresh()


## After any change that is one step by itself.
func _changed() -> void:
	history.note(look)
	history.seal()
	room.show_look(look)
	eye.remeasure()
	_refresh()


func reset_one(id: String) -> void:
	look.edits.erase(id)
	_changed()


func reset_page() -> void:
	for id: String in look.edits.keys():
		var c := SpeciesLibrary.species(look.species).any_control(id)
		if c.get("category", "") == category:
			look.edits.erase(id)
	_changed()


func reset_all() -> void:
	var was := look
	look = CharacterLook.of(was.species)
	look.name = was.name
	look.pronouns = was.pronouns
	look.voice = was.voice
	_apply_preset(_first_preset())
	_changed()
	go_to(category)


func throw_dice(this_page: bool) -> void:
	LookDice.throw(look, rng, category if this_page else "")
	_changed()
	if not this_page:
		go_to(category)


func undo() -> void:
	if history.can_undo():
		_back_to(history.undo())


func redo() -> void:
	if history.can_redo():
		_back_to(history.redo())


func _back_to(was: CharacterLook) -> void:
	look = was
	room.show_look(look)
	eye.remeasure()
	if pages().has(category):
		_fill_page()
	else:
		go_to("species")


## Shows a record as one step that can be undone.
func wear(record: CharacterLook) -> void:
	look = record.copy()
	_changed()
	go_to(category)


func _refresh() -> void:
	for id: String in _rows:
		_rows[id].refresh(look.value(id), look.edits.has(id))
	_refresh_bar()


func _refresh_bar() -> void:
	_undo.disabled = not history.can_undo()
	_redo.disabled = not history.can_redo()
	_crest.text = look.name if look.name else "Unnamed traveler"
	var kind := SpeciesLibrary.species(look.species)
	_crest_line.text = kind.title + (", " + kind.ancestries[look.ancestry].name if look.ancestry else "")


# --- Movement, light, landscape ----------------------------------------------------------------

func _list_motions() -> void:
	_motion.clear()
	for id in room.motions():
		_motion.add_item(FittingRoom.MOTIONS[id][0])
		_motion.set_item_metadata(_motion.item_count - 1, id)
		if id == room.motion:
			_motion.select(_motion.item_count - 1)


func show_motion(id: String) -> void:
	room.move_as(id)
	if not _manual:
		_look_from(_page_view())


func _on_light() -> void:
	eye.stage.neutral_light = 1.0 if _light.button_pressed else 0.0


func _on_cycle() -> void:
	Comfort.cycle = _auto.button_pressed
	Comfort.keep()
	comfort_changed.emit()


func show_landscape(title: String) -> void:
	_land.text = title


func refresh_comfort() -> void:
	_auto.set_pressed_no_signal(Comfort.cycle)


func _process(delta: float) -> void:
	if _motion.item_count and _motion.get_selected_metadata() != room.motion and not _motion.get_popup().visible:
		for i in _motion.item_count:
			if _motion.get_item_metadata(i) == room.motion:
				_motion.select(i)
	eye.turn = wrapf(eye.turn + room.spin() * delta, -PI, PI)
	if _notice_left > 0.0:
		_notice_left -= delta
		_notice.modulate.a = clampf(_notice_left / 0.4, 0.0, 1.0)
		_notice.visible = _notice_left > 0.0
	if _dialog == null:
		var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if stick.length() > 0.2:
			eye.drag(Vector2(stick.x * 260.0, 0) * delta)
			eye.zoom(-stick.y * 5.0 * delta)


func say(text: String, seconds := 4.0) -> void:
	_notice.text = text
	_notice.visible = true
	_notice.modulate.a = 1.0
	_notice_left = seconds


# --- Hands ----------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_pressed = event.pressed
			if event.pressed and get_viewport().gui_get_focus_owner():
				get_viewport().gui_get_focus_owner().release_focus()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			eye.zoom(1.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			eye.zoom(-1.0)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT and _pressed:
			eye.drag(event.relative)
		elif event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			eye.slide(event.relative.y)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed():
		return
	var used := true
	if event.is_action_pressed("ui_cancel"):
		if _dialog:
			close_dialog()
		else:
			_ask_to_leave()
	elif _dialog:
		used = false
	elif event is InputEventKey and event.ctrl_pressed and event.keycode == KEY_Z and not event.shift_pressed:
		undo()
	elif event is InputEventKey and event.ctrl_pressed and (event.keycode == KEY_Y or event.keycode == KEY_Z):
		redo()
	elif event is InputEventKey and event.keycode >= KEY_1 and event.keycode <= KEY_5 and not event.is_echo():
		take_view(["full", "upper", "portrait", "lower", "free"][event.keycode - KEY_1])
	elif event is InputEventKey and event.keycode == KEY_L and not event.is_echo():
		_light.button_pressed = not _light.button_pressed
		_on_light()
	elif event is InputEventKey and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		step_page(1 if event.keycode == KEY_PAGEDOWN else -1)
	elif event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		step_page(1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1)
	elif event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START:
		review()
	elif get_viewport().gui_get_focus_owner() == null and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left")):
		_rail_buttons[category].grab_focus()
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


func step_page(way: int) -> void:
	var all := pages()
	go_to(all[posmod(all.find(category) + way, all.size())])
	if not _rows.is_empty():
		_rows.values()[0].first().grab_focus()
	else:
		_rail_buttons[category].grab_focus()


## Later in the frame, if it is still there by then.
static func give_focus(to: Control) -> void:
	(func() -> void:
		if is_instance_valid(to) and to.is_inside_tree():
			to.grab_focus()).call_deferred()


# --- Dialogs ----------------------------------------------------------------------------------------

## A panel over everything else. Returns the column to fill.
func _open_dialog(title: String, wide := 620.0) -> VBoxContainer:
	close_dialog()
	_after_dialog = get_viewport().gui_get_focus_owner()
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.012, 0.02, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_dialog = shade
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var frame := HouseStyle.Frame.new()
	frame.custom_minimum_size.x = wide
	centre.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	frame.add_child(column)
	var head := HouseStyle.title(title, 28)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(head)
	column.add_child(HouseStyle.rule())
	return column


func close_dialog() -> void:
	if _dialog:
		remove_child(_dialog)
		_dialog.queue_free()
		_dialog = null
		for part: Control in [_panel, _bar, _ending, _back]:
			part.visible = true
		if is_instance_valid(_after_dialog) and _after_dialog.is_inside_tree():
			_after_dialog.grab_focus()


func in_dialog() -> bool:
	return _dialog != null


func _buttons(column: VBoxContainer, all: Array) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	for b: Array in all:
		var made := HouseStyle.button(b[0], b[1])
		made.custom_minimum_size.x = 190
		row.add_child(made)
		if row.get_child_count() == 1:
			give_focus(made)


func _ask(title: String, words: String, yes: String, action: Callable) -> void:
	var column := _open_dialog(title)
	column.add_child(HouseStyle.text(words, 19, HouseStyle.INK, true))
	_buttons(column, [["Keep going", close_dialog], [yes, func() -> void:
		close_dialog()
		action.call()]])


func _ask_to_leave() -> void:
	_ask("Leave?", "This person has not been finished, and leaving forgets them. An appearance can be saved first with the ribbon button.", "Leave", func() -> void: left.emit())


func _ask_to_reset() -> void:
	_ask("Start over?", "Everything about this appearance goes back to the beginning. Undo brings it back.", "Start over", reset_all)


func _show_shelf() -> void:
	var column := _open_dialog("Saved appearances")
	var entry := LineEdit.new()
	entry.placeholder_text = "Name this appearance"
	entry.max_length = 32
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(entry)
	var save := func(_t := "") -> void:
		var title := CharacterLook.clean_name(entry.text)
		if title == "":
			entry.grab_focus()
			return
		if LookShelf.has(title) and entry.get_meta(&"sure", "") != title:
			entry.set_meta(&"sure", title)
			say("There is one called %s already. Press Save again to replace it." % title)
			return
		var trouble := LookShelf.keep(title, look)
		say("Saved as %s." % title if trouble == OK else "It could not be saved: %s." % error_string(trouble))
		_show_shelf()
	entry.text_submitted.connect(save)
	row.add_child(HouseStyle.button("Save", save))
	column.add_child(row)
	var titles := LookShelf.titles()
	if titles.is_empty():
		column.add_child(HouseStyle.text("Nothing saved yet. Names and pronouns are not part of an appearance.", 17, HouseStyle.QUIET, true))
	else:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size.y = clampf(titles.size() * 56.0, 60.0, 360.0)
		scroll.follow_focus = true
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		column.add_child(scroll)
		for t in titles:
			var line := HBoxContainer.new()
			var take := HouseStyle.button(t, load_look.bind(t))
			take.alignment = HORIZONTAL_ALIGNMENT_LEFT
			take.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(take)
			var gone := Button.new()
			gone.text = "Delete"
			gone.pressed.connect(func() -> void:
				if gone.text == "Delete":
					gone.text = "Really?"
				else:
					LookShelf.remove(t)
					_show_shelf())
			line.add_child(gone)
			list.add_child(line)
	_buttons(column, [["Close", close_dialog]])


func load_look(title: String) -> bool:
	var notes := PackedStringArray()
	var found := LookShelf.take(title, notes)
	if found and not SpeciesLibrary.species(found.species).is_playable():
		notes.append("%s can't be played yet." % SpeciesLibrary.species(found.species).title)
		found = null
	if found == null:
		say("%s could not be used. %s" % [title, " ".join(notes)], 7.0)
		return false
	found.name = look.name
	found.pronouns = look.pronouns.duplicate()
	found.voice = look.voice
	look = found
	_changed()
	close_dialog()
	go_to(category)
	if not notes.is_empty():
		say("Loaded, with repairs: " + " ".join(notes), 7.0)
	return true


func _show_comfort() -> void:
	var column := _open_dialog("Comfort")
	column.add_child(ComfortPanel.new(func() -> void: comfort_changed.emit()))
	_buttons(column, [["Done", close_dialog]])


## The last look before the world.
func review() -> void:
	if not is_visible_in_tree():
		return
	room.move_as("stand")
	take_view("full")
	_manual = false
	var kind := SpeciesLibrary.species(look.species)
	var column := _open_dialog("Is this you?", 640)
	var called := LineEdit.new()
	called.text = look.name
	called.max_length = 32
	called.placeholder_text = "Your name"
	called.alignment = HORIZONTAL_ALIGNMENT_CENTER
	called.add_theme_font_override("font", HouseStyle.titles())
	called.add_theme_font_size_override("font_size", 26)
	column.add_child(called)
	var line: String = kind.title + (", " + kind.ancestries[look.ancestry].name if look.ancestry else "") + "   ·   %s / %s" % [look.pronouns[0], look.pronouns[1]]
	if float(look.value("decay")) > 0.0:
		line += "   ·   " + DecayProfile.stage_name(look.value("decay"))
	var sum := HouseStyle.text(line, 19, HouseStyle.INK)
	sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sum)
	var words := HouseStyle.text("Nothing chosen here decides what you will be good at, whom you will side with or who you will become.", 18, HouseStyle.QUIET, true)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(words)
	var go := func(_t := "") -> void:
		look.name = CharacterLook.clean_name(called.text)
		if look.name == "":
			called.placeholder_text = "A name is needed first"
			called.grab_focus()
			return
		history.note(look)
		_refresh_bar()
		close_dialog()
		finished.emit(look.copy())
	called.text_submitted.connect(go)
	_buttons(column, [[ending, go], ["Not yet", close_dialog]])
	# Beside them, with everything else put away, so the whole person is in sight.
	(_dialog as ColorRect).color = Color(0, 0, 0, 0.0)
	(_dialog.get_child(0) as CenterContainer).anchor_left = 0.52
	for part: Control in [_panel, _bar, _ending, _back]:
		part.visible = false
	if look.name == "":
		give_focus(called)
