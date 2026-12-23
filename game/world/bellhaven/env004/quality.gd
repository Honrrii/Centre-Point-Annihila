## Graphics quality for Bellhaven (ENV-004): Low, Medium, High (default), Ultra.
##
## F5 cycles it, the pause menu has a button, and `-- --quality=low` sets it for
## one run. The choice is kept in user://graphics.cfg. Every number that trades
## looks for frame time is in LEVELS, so tuning for a machine is one table.
class_name Quality
extends Node

const NAMES := ["Low", "Medium", "High", "Ultra"]
## density: share of grass and flowers drawn. reach: draw distance multiplier.
## water: 0 colour and foam, 1 refraction, 2 reflections. air: share of particles.
const LEVELS := [
	{"density": 0.3, "reach": 0.55, "water": 0, "volumetric": false, "ssao": false, "ssil": false, "fine_shadows": false, "atlas": 2048, "msaa": Viewport.MSAA_DISABLED, "air": 0.3, "scale": 0.8},
	{"density": 0.6, "reach": 0.8, "water": 1, "volumetric": false, "ssao": true, "ssil": false, "fine_shadows": false, "atlas": 4096, "msaa": Viewport.MSAA_DISABLED, "air": 0.6, "scale": 1.0},
	{"density": 1.0, "reach": 1.0, "water": 2, "volumetric": true, "ssao": true, "ssil": false, "fine_shadows": true, "atlas": 4096, "msaa": Viewport.MSAA_2X, "air": 1.0, "scale": 1.0},
	{"density": 1.0, "reach": 1.4, "water": 2, "volumetric": true, "ssao": true, "ssil": true, "fine_shadows": true, "atlas": 4096, "msaa": Viewport.MSAA_4X, "air": 1.0, "scale": 1.0},
]
const SAVE := "user://graphics.cfg"

var level := 2
var _button: Button
@onready var _hours: Node = $"../GoldenHours"
@onready var _surroundings: Surroundings = $"../Surroundings"


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE) == OK:
		level = clampi(int(file.get_value("graphics", "quality", level)), 0, 3)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--quality="):
			var i := NAMES.find(arg.get_slice("=", 1).capitalize())
			if i >= 0:
				level = i
	apply(level)
	_button = (get_parent() as Level).hud.add_pause_button("", choose_next)
	_label()


func _exit_tree() -> void:
	# The realm test and menus keep the project's own viewport settings.
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0
	Perf.graphics = ""


func _enter_tree() -> void:
	if is_node_ready():
		apply(level)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5 and not Perf.benchmark_running():
		choose_next()
		Game.say("Graphics: %s" % NAMES[level])
		get_viewport().set_input_as_handled()


## The player's own choice: applied and remembered.
func choose_next() -> void:
	apply((level + 1) % LEVELS.size())
	var file := ConfigFile.new()
	file.set_value("graphics", "quality", level)
	if file.save(SAVE) != OK:
		push_warning("Could not save the graphics setting")
	_label()


func _label() -> void:
	_button.text = "Graphics: %s  (F5)" % NAMES[level]


## Applies a level without saving it (benchmark passes use this).
func apply(to: int) -> void:
	level = to
	Perf.graphics = NAMES[to]
	var q: Dictionary = LEVELS[to]
	Flora.set_quality(get_tree(), q.density, q.reach)
	Looks.lake().set_shader_parameter("detail", q.water)
	Looks.brook().set_shader_parameter("detail", q.water)
	_hours.volumetric = q.volumetric
	_hours.occlusion = q.ssao
	_hours.bounce = q.ssil
	_hours.fine_shadows = q.fine_shadows
	_hours.apply_time()
	RenderingServer.directional_shadow_atlas_set_size(q.atlas, true)
	get_viewport().msaa_3d = q.msaa
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q.scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = q.scale
	for cloud: GPUParticles3D in [_surroundings.leaves, _surroundings.motes, _surroundings.fireflies] + _surroundings.smoke:
		cloud.amount_ratio = q.air
