## What floats past the cliff: leaves, snow, embers, bubbles, a far flock. Each land
## names kinds and amounts; old air thins out while the new comes in.
class_name HorizonAir
extends Node3D

## shape: see horizon_air.gdshader. fall: metres a second. box: half size, metres.
const KINDS := {
	"motes": {"shape": 0, "count": 90, "size": [0.006, 0.016], "fall": 0.02, "swirl": 0.25, "color": Color(1.0, 0.95, 0.8, 0.5), "life": 9.0},
	"dust": {"shape": 0, "count": 120, "size": [0.006, 0.02], "fall": 0.02, "swirl": 0.3, "color": Color(0.95, 0.8, 0.55, 0.4), "life": 7.0, "blow": 1.6},
	"leaves": {"shape": 1, "count": 26, "size": [0.045, 0.085], "fall": 0.45, "swirl": 0.8, "color": Color(0.80, 0.36, 0.08, 1.0), "color2": Color(0.86, 0.62, 0.14, 1.0), "life": 11.0},
	"petals": {"shape": 1, "count": 34, "size": [0.022, 0.042], "fall": 0.28, "swirl": 0.7, "color": Color(0.95, 0.78, 0.86, 1.0), "color2": Color(0.86, 0.74, 0.96, 1.0), "life": 12.0},
	"snow": {"shape": 2, "count": 420, "size": [0.012, 0.034], "fall": 0.65, "swirl": 0.45, "color": Color(0.88, 0.92, 1.0, 0.85), "life": 9.0},
	"ash": {"shape": 2, "count": 130, "size": [0.01, 0.026], "fall": 0.25, "swirl": 0.5, "color": Color(0.42, 0.36, 0.35, 0.7), "life": 10.0},
	"embers": {"shape": 4, "count": 60, "size": [0.02, 0.05], "fall": -0.45, "swirl": 0.8, "color": Color(1.6, 0.55, 0.12, 0.9), "life": 6.0},
	"fireflies": {"shape": 4, "count": 30, "size": [0.045, 0.085], "fall": 0.0, "swirl": 0.45, "color": Color(1.0, 0.9, 0.4, 0.9), "life": 9.0},
	"spores": {"shape": 4, "count": 70, "size": [0.025, 0.06], "fall": -0.06, "swirl": 0.35, "color": Color(0.55, 1.0, 0.9, 0.7), "life": 11.0},
	"bubbles": {"shape": 3, "count": 60, "size": [0.012, 0.05], "fall": -0.45, "swirl": 0.35, "color": Color(0.75, 0.95, 1.0, 0.7), "life": 9.0},
	"spray": {"shape": 0, "count": 160, "size": [0.008, 0.022], "fall": 0.2, "swirl": 0.5, "color": Color(0.9, 0.96, 1.0, 0.45), "life": 5.0, "blow": 1.4},
}

var clock := 0.0
var share := 1.0  # of the particles, from the quality setting

var _now: Array[GPUParticles3D] = []
var _going: Array[GPUParticles3D] = []
var _flock: MultiMeshInstance3D
var _flock_wanted := 0
var _puffs: Array[MeshInstance3D] = []


func _init() -> void:
	name = "Air"
	_build_flock()
	_build_puffs()


func set_land(land: HorizonLandscape, at_once: bool) -> void:
	for old in _going:
		old.queue_free()
	_going = _now
	_now = []
	for kind: String in land.air:
		if KINDS.has(kind):
			_now.append(_cloud(kind, land.air[kind], land, at_once))
		else:
			push_warning("Landscape %s asks for unknown air '%s'" % [land.id, kind])
	for old in _going:
		old.emitting = false
	if at_once:
		for old in _going:
			old.queue_free()
		_going.clear()
	_flock_wanted = land.flock
	_flock.material_override.set_shader_parameter("color", land.flock_color)
	_flock.material_override.set_shader_parameter("swim", land.underwater)
	_flock.multimesh.visible_instance_count = _flock_wanted


## 0 the old air, 1 the new.
func set_arrival(amount: float) -> void:
	for cloud in _now:
		cloud.material_override.set_shader_parameter("shown", smoothstep(0.3, 1.0, amount))
	for cloud in _going:
		cloud.material_override.set_shader_parameter("shown", 1.0 - smoothstep(0.0, 0.7, amount))
	_flock.material_override.set_shader_parameter("shown", smoothstep(0.7, 1.0, amount))
	if amount >= 1.0:
		for cloud in _going:
			cloud.queue_free()
		_going.clear()


func set_mist(color: Color, amount: float) -> void:
	for puff in _puffs:
		puff.material_override.set_shader_parameter("color", Vector4(color.r, color.g, color.b, amount))


func thin(share_now: float) -> void:
	share = share_now
	for cloud in _now:
		cloud.amount_ratio = share


func _process(_delta: float) -> void:
	for cloud in _now + _going:
		cloud.material_override.set_shader_parameter("clock", clock)
	for item: MeshInstance3D in _puffs:
		item.material_override.set_shader_parameter("clock", clock)
	_flock.material_override.set_shader_parameter("clock", clock)


func _cloud(kind: String, amount: float, land: HorizonLandscape, at_once: bool) -> GPUParticles3D:
	var rule: Dictionary = KINDS[kind]
	var cloud := GPUParticles3D.new()
	cloud.name = kind.capitalize()
	cloud.amount = maxi(1, int(rule.count * amount))
	cloud.amount_ratio = share
	cloud.lifetime = rule.life
	cloud.preprocess = rule.life if at_once else rule.life * 0.5
	cloud.randomness = 1.0
	cloud.position = Vector3(0, 1.6, -2.5)
	cloud.visibility_aabb = AABB(Vector3(-14, -8, -14), Vector3(28, 18, 28))
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(8, 3.4, 6.5)
	var blow: float = rule.get("blow", 0.35) * land.wind
	p.direction = Vector3(1, 0, 0.15)
	p.spread = 25.0
	p.initial_velocity_min = blow * 0.5
	p.initial_velocity_max = blow * 1.4
	p.gravity = Vector3(0, -rule.fall * 0.25, 0)
	p.turbulence_enabled = true
	p.turbulence_noise_strength = rule.swirl
	p.turbulence_noise_scale = 2.2
	p.turbulence_noise_speed = Vector3(0.1, -rule.fall * 0.5, 0.05)
	p.turbulence_influence_min = 0.03
	p.turbulence_influence_max = 0.10
	p.scale_min = rule.size[0]
	p.scale_max = rule.size[1]
	var c: Color = rule.color
	var ramp := Gradient.new()
	ramp.set_color(0, c * land.air_color)
	ramp.set_color(1, (rule.get("color2", c) as Color) * land.air_color)
	var pick := GradientTexture1D.new()
	pick.gradient = ramp
	pick.use_hdr = true
	p.color_initial_ramp = pick
	var fade := Curve.new()
	for point in [Vector2(0, 0), Vector2(0.15, 1), Vector2(0.8, 1), Vector2(1, 0)]:
		fade.add_point(point)
	var fades := CurveTexture.new()
	fades.curve = fade
	p.alpha_curve = fades
	cloud.process_material = p
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 2.0
	cloud.draw_pass_1 = card
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/first_horizon/horizon_air.gdshader")
	m.set_shader_parameter("shape", rule.shape)
	m.set_shader_parameter("shown", 1.0 if at_once else 0.0)
	cloud.material_override = m
	add_child(cloud)
	return cloud


func _build_flock() -> void:
	# A bird is two wings: four triangles that the shader beats and steers.
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, -0.35), Vector3(-1, 0, 0.12), Vector3(0, 0, 0.32),
		Vector3(0, 0, -0.35), Vector3(0, 0, 0.32), Vector3(1, 0, 0.12)])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var birds := MultiMesh.new()
	birds.transform_format = MultiMesh.TRANSFORM_3D
	birds.use_custom_data = true
	birds.mesh = mesh
	birds.instance_count = 40
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 40:
		birds.set_instance_transform(i, Transform3D())
		birds.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), float(i % 3)))
	_flock = MultiMeshInstance3D.new()
	_flock.name = "Flock"
	_flock.multimesh = birds
	_flock.custom_aabb = AABB(Vector3.ONE * -300, Vector3.ONE * 600)
	_flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/first_horizon/horizon_flock.gdshader")
	_flock.material_override = m
	add_child(_flock)


## Mist breathing up from below the edge joins the stone to the painting.
func _build_puffs() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for i in 9:
		var puff := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size = Vector2(r.randf_range(11, 17), r.randf_range(4.0, 6.0))
		puff.mesh = card
		var side := (float(i) / 8.0 - 0.5) * 2.0
		puff.position = Vector3(side * 13.0, -4.6 - (1.0 - absf(side)) * 1.1 + r.randf_range(-0.5, 0.5), -7.5 - r.randf() * 7.0)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = preload("res://world/first_horizon/horizon_mist.gdshader")
		m.set_shader_parameter("seed", r.randf() * 40.0)
		m.set_shader_parameter("untone", HorizonBackdrop.UNTONE)
		puff.material_override = m
		add_child(puff)
		_puffs.append(puff)
