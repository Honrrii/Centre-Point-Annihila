## How a body becomes undead: six named stages along one value, and the few
## choices that differ from one undead to another. Works for the player and for
## every townsperson; give a species its own by saving another of these.
class_name DecayProfile
extends Resource

## The book's landmarks, from the living on. The value is what set_decay() takes.
const STAGES := [
	{name = "Preserved", decay = 0.0, look = "Living."},
	{name = "Pallid", decay = 0.2, look = "Colour drains, the eyes catch light."},
	{name = "Deteriorating", decay = 0.4, look = "Grey, sunken, bruised; eyes cloud; clothes fade."},
	{name = "Partly skeletal", decay = 0.65, look = "Skin opens in places onto the skull and hands."},
	{name = "Predominantly skeletal", decay = 0.82, look = "Scraps of skin over bone, lights in the sockets."},
	{name = "Skeletal", decay = 1.0, look = "Bare bone. Hair, horns and clothes stay."},
]

@export var title := "Common undead"
## What dead flesh turns to.
@export var flesh_tint := Color(0.46, 0.52, 0.50)
## The light in empty sockets.
@export var socket_light := Color(0.25, 0.95, 0.85)
## Main colour of the bone, its stains, its shadows.
@export var bone: PackedColorArray = [Color("cfc2a2"), Color("94805e"), Color("2e2420")]
## Decay at which skin begins to open. Higher keeps a face longer.
@export_range(0.3, 0.8) var opens_at := 0.45
## How far clothes and hair fade by the end.
@export_range(0.0, 1.0) var wear := 0.55

static func stage_name(decay: float) -> String:
	var found: String = STAGES[0].name
	for s: Dictionary in STAGES:
		if decay >= s.decay - 0.05:
			found = s.name
	return found

func apply(mesh: GeometryInstance3D, decay: float) -> void:
	mesh.set_instance_shader_parameter("decay", decay)
	mesh.set_instance_shader_parameter("flesh_tint", flesh_tint)
	mesh.set_instance_shader_parameter("socket_light", socket_light)
	mesh.set_instance_shader_parameter("undead_course", Vector4(opens_at, wear, 0.0, 0.0))
