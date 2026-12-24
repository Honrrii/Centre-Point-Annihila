## Graphics quality for Bellhaven and the lands beyond: Low, Medium, High (default),
## Ultra, and each part of the picture on its own.
##
## F5 cycles the four levels, the pause menu has a panel for the parts, and
## `-- --quality=low` sets a level for one run (`--set=water:high` one part of it). Choices are kept in
## user://graphics.cfg. Every number that trades looks for frame time is in LEVELS,
## so tuning for a machine is one table.
class_name Quality
extends Node

const NAMES := ["Low", "Medium", "High", "Ultra"]
## density: share of grass, flowers and small growth drawn. reach: how far plants are.
## land, land_far: how far the finest and the middle shapes of the land reach.
## water: 0 colour and foam, 1 refraction, 2 reflections. mist: valley mist and sunbeams.
## air: share of drifting particles. motion: how much the wind moves.
## sharp: anisotropic steps for painted surfaces. scale: render size.
const LEVELS := [
	{"density": 0.3, "reach": 0.55, "land": 0.6, "land_far": 0.7, "water": 0, "volumetric": false, "ssao": false, "ssil": false, "mist": 0.3, "fine_shadows": false, "atlas": 2048, "msaa": Viewport.MSAA_DISABLED, "air": 0.3, "motion": 1.0, "sharp": Viewport.ANISOTROPY_2X, "blur": 0.4, "scale": 0.8},
	{"density": 0.6, "reach": 0.8, "land": 0.85, "land_far": 0.9, "water": 1, "volumetric": false, "ssao": true, "ssil": false, "mist": 0.65, "fine_shadows": false, "atlas": 4096, "msaa": Viewport.MSAA_DISABLED, "air": 0.6, "motion": 1.0, "sharp": Viewport.ANISOTROPY_4X, "blur": 0.0, "scale": 1.0},
	{"density": 1.0, "reach": 1.0, "land": 1.0, "land_far": 1.0, "water": 2, "volumetric": true, "ssao": true, "ssil": false, "mist": 1.0, "fine_shadows": true, "atlas": 4096, "msaa": Viewport.MSAA_2X, "air": 1.0, "motion": 1.0, "sharp": Viewport.ANISOTROPY_4X, "blur": 0.0, "scale": 1.0},
	{"density": 1.0, "reach": 1.4, "land": 1.5, "land_far": 1.6, "water": 2, "volumetric": true, "ssao": true, "ssil": true, "mist": 1.0, "fine_shadows": true, "atlas": 4096, "msaa": Viewport.MSAA_4X, "air": 1.0, "motion": 1.0, "sharp": Viewport.ANISOTROPY_16X, "blur": -0.25, "scale": 1.0},
]
## What can be set by itself: id -> [name in the menu, the numbers it holds].
const PARTS := {
	"land": ["Land detail", ["land"]], "land_far": ["Land distance", ["land_far"]],
	"density": ["Plants: how many", ["density"]], "reach": ["Plants: how far", ["reach"]],
	"shadow": ["Shadows", ["fine_shadows", "atlas", "ssao", "ssil"]], "sharp": ["Surface sharpness", ["sharp", "blur"]],
	"air": ["Mist and light", ["volumetric", "mist", "air"]], "water": ["Water", ["water"]],
	"motion": ["Wind in leaves and grass", ["motion"]], "picture": ["Render size and edges", ["msaa", "scale"]],
}
const STILL := ["Still", "Calm", "Full", "Full"]
const SAVE := "user://graphics.cfg"

## How much the wind moves plants; region_weather.gd adds the weather's share.
static var motion := 1.0

var level := 2
## part -> level, for those set apart from the rest.
var own := {}
var _button: Button
var _panel: PanelContainer
var _choices := {}
@onready var _hours: Node = $"../GoldenHours"
@onready var _surroundings: Surroundings = $"../Surroundings"


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE) == OK:
		level = clampi(int(file.get_value("graphics", "quality", level)), 0, 3)
		for part: String in PARTS:
			if file.has_section_key("parts", part):
				own[part] = clampi(int(file.get_value("parts", part)), 0, 3)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--quality="):
			var i := NAMES.find(arg.get_slice("=", 1).capitalize())
			if i >= 0:
				level = i
				own.clear()
		elif arg.begins_with("--set="):  # one part for this run: --set=air:high
			var part := arg.get_slice("=", 1).get_slice(":", 0)
			var i := NAMES.find(arg.get_slice(":", 1).capitalize())
			if PARTS.has(part) and i >= 0:
				own[part] = i
	_use()
	_button = (get_parent() as Level).hud.add_pause_button("", _open)
	_build_panel()
	_label()


func _exit_tree() -> void:
	# The realm test and menus keep the project's own viewport settings.
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().texture_mipmap_bias = 0.0
	Perf.graphics = ""


func _enter_tree() -> void:
	if is_node_ready():
		_use()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5 and not Perf.benchmark_running():
		choose_next()
		Game.say("Graphics: %s" % NAMES[level])
		get_viewport().set_input_as_handled()


## The player's own choice: applied and remembered.
func choose_next() -> void:
	choose((level + 1) % LEVELS.size())


func choose(to: int) -> void:
	apply(to)
	_save()


## One part by itself; the rest stay as they are.
func choose_part(part: String, to: int) -> void:
	own[part] = to
	if to == level:
		own.erase(part)
	_use()
	_save()


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("graphics", "quality", level)
	for part: String in own:
		file.set_value("parts", part, own[part])
	if file.save(SAVE) != OK:
		push_warning("Could not save the graphics setting")
	_label()


func _label() -> void:
	_button.text = "Graphics: %s%s  (F5)" % [NAMES[level], "" if own.is_empty() else ", with changes"]
	for part: String in _choices:
		(_choices[part] as OptionButton).select(level if part == "" else int(own.get(part, level)))


## Applies a level, every part of it, without saving (benchmark passes use this).
func apply(to: int) -> void:
	level = to
	own.clear()
	_use()


## The numbers in force: the level's, but for the parts set apart.
func numbers() -> Dictionary:
	var q: Dictionary = LEVELS[level].duplicate()
	for part: String in own:
		for key: String in PARTS[part][1]:
			q[key] = LEVELS[own[part]][key]
		if part == "motion":
			q.motion = [0.0, 0.5, 1.0, 1.0][own[part]]
	return q


func _use() -> void:
	var q := numbers()
	Perf.graphics = NAMES[level] + ("" if own.is_empty() else "+")
	Flora.set_quality(get_tree(), q.density, q.reach)
	RegionLand.detail = q.land
	RegionLand.distance = q.land_far
	RegionMist.share = q.mist
	motion = q.motion
	RenderingServer.global_shader_parameter_set("breeze", motion)
	Looks.lake().set_shader_parameter("detail", q.water)
	Looks.brook().set_shader_parameter("detail", q.water)
	_hours.volumetric = q.volumetric
	_hours.occlusion = q.ssao
	_hours.bounce = q.ssil
	_hours.fine_shadows = q.fine_shadows
	_hours.apply_time()
	RenderingServer.directional_shadow_atlas_set_size(q.atlas, true)
	var view := get_viewport()
	view.msaa_3d = q.msaa
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q.scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = q.scale
	view.anisotropic_filtering_level = q.sharp
	view.texture_mipmap_bias = q.blur
	for cloud: GPUParticles3D in [_surroundings.leaves, _surroundings.motes, _surroundings.fireflies] + _surroundings.smoke:
		cloud.amount_ratio = q.air


# --- The panel in the pause menu ------------------------------------------------------------

func _build_panel() -> void:
	var hud: Node = (get_parent() as Level).hud
	_panel = PanelContainer.new()
	_panel.name = "GraphicsPanel"
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_panel.add_theme_stylebox_override("panel", hud.pause_panel.get_theme_stylebox("panel"))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)
	var title := Label.new()
	title.text = "Graphics"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	_row(column, "", "Everything")
	column.add_child(HSeparator.new())
	for part: String in PARTS:
		_row(column, part, PARTS[part][0])
	var back := Button.new()
	back.text = "Back"
	back.add_theme_font_size_override("font_size", 20)
	back.pressed.connect(_close)
	column.add_child(back)
	hud.add_child(_panel)
	_panel.hide()
	hud.pause_panel.visibility_changed.connect(_follow)


func _row(column: VBoxContainer, part: String, words: String) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = words
	label.custom_minimum_size.x = 270
	label.add_theme_font_size_override("font_size", 18)
	row.add_child(label)
	var pick := OptionButton.new()
	pick.custom_minimum_size.x = 150
	pick.add_theme_font_size_override("font_size", 18)
	for name_: String in (STILL if part == "motion" else NAMES):
		pick.add_item(name_)
	pick.item_selected.connect(func(to: int) -> void:
		if part == "":
			choose(to)
		else:
			choose_part(part, to))
	row.add_child(pick)
	column.add_child(row)
	_choices[part] = pick


var _opened := false

func _open() -> void:
	var hud: Node = (get_parent() as Level).hud
	_opened = true
	hud.pause_panel.modulate.a = 0.0
	_panel.show()
	_panel.reset_size()
	_panel.position = (hud.get_viewport().get_visible_rect().size - _panel.size) * 0.5
	(_choices[""] as Control).grab_focus()


func _close() -> void:
	_opened = false
	_panel.hide()
	var hud: Node = (get_parent() as Level).hud
	hud.pause_panel.modulate.a = 1.0
	_button.grab_focus()


## The panel goes when the pause menu does.
func _follow() -> void:
	if _opened and not (get_parent() as Level).hud.pause_panel.visible:
		_opened = false
		_panel.hide()
		(get_parent() as Level).hud.pause_panel.modulate.a = 1.0
