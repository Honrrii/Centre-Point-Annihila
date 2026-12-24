## Light and flame for a camp whose stones, logs or tent come from the kit.
class_name CampFire
extends Node3D

var size := 1.0  # a hearth; a torch is a third of that
var _light := OmniLight3D.new()
var _clock := 0.0


func _init(of := 1.0) -> void:
	size = of


func _ready() -> void:
	for i in 3:
		var card := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.85, 1.15) * size * (1.0 - 0.18 * i)
		card.mesh = quad
		var m := ShaderMaterial.new()
		m.shader = preload("res://world/bellhaven/env004/flame.gdshader")
		m.set_shader_parameter("phase", i * 3.7)
		card.material_override = m
		card.position = Vector3(0.14 * (i - 1), 0.62 - 0.08 * i, 0.10 * (i - 1)) * size
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.visibility_range_end = 120.0
		add_child(card)
	_light.light_color = Color("ff9a48")
	_light.omni_range = 11.0 if size > 0.6 else 6.0
	_light.omni_attenuation = 1.2
	_light.position.y = 1.1 * size
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 60.0
	add_child(_light)


func _process(delta: float) -> void:
	_clock += delta
	_light.light_energy = (1.0 if size > 0.6 else 0.55) * (1.9 + 0.35 * sin(_clock * 11.0) * sin(_clock * 6.3) + 0.2 * sin(_clock * 23.0))
