## The ground passing on what something heavy did to it: the camera dips, dust
## goes up, and it is heard. One in the scene, made when first needed.
class_name Tremor
extends Node3D

const REACH := 48.0
const DUST := 6  # clouds that can hang at once

## 0 turns the camera's part off, for those whom it troubles.
static var strength := 1.0

var _much := 0.0
var _clock := 0.0
var _shaken: Camera3D
var _dust: Array[CPUParticles3D] = []
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0


## Something of this weight (1: a giant's foot) lands here.
static func land(by: Node3D, at: Vector3, weight: float, sound := "footfall") -> void:
	if not by.is_inside_tree():
		return
	var it := by.get_tree().get_first_node_in_group(&"tremor") as Tremor
	if it == null:
		it = Tremor.new()
		it.add_to_group(&"tremor")
		by.get_tree().current_scene.add_child(it)
	it._land(at, weight, sound)


func _ready() -> void:
	name = "Tremor"
	top_level = true
	for i in DUST:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.92
		p.amount = 14
		p.lifetime = 1.7
		p.direction = Vector3.UP
		p.spread = 82.0
		p.initial_velocity_min = 0.7
		p.initial_velocity_max = 2.4
		p.gravity = Vector3(0, -0.5, 0)
		p.damping_min = 1.2
		p.damping_max = 2.2
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.7
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.7
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(0.62, 0.55, 0.44, 0.0), Color(0.62, 0.55, 0.44, 0.34), Color(0.66, 0.60, 0.50, 0.0)])
		fade.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
		p.color_ramp = fade
		var puff := QuadMesh.new()
		puff.material = _puff()
		p.mesh = puff
		p.visibility_range_end = 90.0
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_dust.append(p)
	for i in 3:
		var v := AudioStreamPlayer3D.new()
		v.max_distance = 110.0
		v.unit_size = 14.0
		add_child(v)
		_voices.append(v)


static func _puff() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	var round_ := GradientTexture2D.new()
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(0.5, 0.0)
	round_.width = 64
	round_.height = 64
	var g := Gradient.new()
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	round_.gradient = g
	m.albedo_texture = round_
	return m


func _land(at: Vector3, weight: float, sound: String) -> void:
	_next += 1
	var p := _dust[_next % DUST]
	p.global_position = at
	p.scale = Vector3.ONE * clampf(weight, 0.4, 2.4)
	p.restart()
	var v := _voices[_next % _voices.size()]
	v.global_position = at
	v.stream = CreatureSounds.of(sound)
	v.pitch_scale = randf_range(0.9, 1.08) / maxf(0.75, pow(weight, 0.2))
	v.volume_db = linear_to_db(clampf(weight, 0.2, 1.4))
	v.play()
	var camera := get_viewport().get_camera_3d()
	if camera:
		var far := camera.global_position.distance_to(at)
		_much = minf(1.6, maxf(_much, weight * pow(maxf(0.0, 1.0 - far / REACH), 1.6)))
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	_much = maxf(0.0, _much - delta * (0.6 + _much * 2.6))
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(_shaken) and _shaken != camera:
		_shaken.v_offset = 0.0
		_shaken.h_offset = 0.0
	_shaken = camera
	if camera:
		camera.v_offset = sin(_clock * 47.0) * _much * 0.055 * strength
		camera.h_offset = sin(_clock * 31.0 + 1.0) * _much * 0.030 * strength
	if _much <= 0.0:
		set_process(false)
		for v in _voices:
			if v.playing:
				set_process(true)


func hush() -> void:
	for v in _voices:
		v.stop()
