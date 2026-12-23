## What a fight leaves in the air: the streak behind a weapon, a burst where a
## blow lands, and the glint that warns of one. One small mesh per fighter,
## drawn in world space and empty when nothing is happening.
class_name BlowEffects
extends MeshInstance3D

const KEEP := 0.13  # seconds a streak lasts
const HIT := Color(1.0, 0.86, 0.62)
const GUARDED := Color(0.72, 0.84, 1.0)
const PARRIED := Color(1.0, 0.95, 0.70)
const WARNING := Color(1.0, 0.92, 0.78)
const WARNING_HEAVY := Color(1.0, 0.42, 0.16)

## What flies off, by what was hit: colour, how many, how far it is thrown, and
## the sound it makes instead of the usual one.
const MATTER := {
	"flesh": [Color(0.55, 0.42, 0.30), 5, 1.7, "thud", 1.0],
	"bone": [Color(0.86, 0.80, 0.62), 9, 2.6, "wood", 1.45],
	"wood": [Color(0.62, 0.42, 0.22), 9, 2.4, "wood", 0.9],
	"post": [Color(0.80, 0.62, 0.30), 7, 2.0, "wood", 1.0],
	"stone": [Color(1.0, 0.72, 0.36), 11, 3.4, "steel", 0.72],
	"air": [Color(0.55, 0.75, 1.0), 10, 1.4, "spark", 1.0],
}

static var _look: StandardMaterial3D
var _points: Array = []  # [age, near end, far end]
var _bursts: Array = []  # [age, life, where, colour, size, seed]
var _bits: Array = []  # [age, life, where, speed, colour, size]
var _voice := AudioStreamPlayer3D.new()
var _drawn := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _drawn
	custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(8000, 1200, 8000))
	if _look == null:
		_look = StandardMaterial3D.new()
		_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_look.cull_mode = BaseMaterial3D.CULL_DISABLED
		_look.vertex_color_use_as_albedo = true
		_look.vertex_color_is_srgb = true
	material_override = _look
	_voice.max_distance = 45.0
	_voice.max_polyphony = 4
	add_child(_voice)


func sound(id: String, at: Vector3, pitch := 1.0) -> void:
	_voice.global_position = at
	_voice.pitch_scale = pitch * randf_range(0.95, 1.05)
	_voice.stream = FightSounds.of(id)
	_voice.play()


func hush() -> void:
	_voice.stop()


## Call each frame of a swing with the weapon held.
func trail(held: MeshInstance3D, weapon: String, item := "") -> void:
	if held == null or Moves.is_ranged(weapon) or weapon == "knuckles":
		return
	var span := WeaponArt.trail_of(item if item else weapon)
	var at := held.global_transform
	_points.append([0.0, at * Vector3(0, span.x, 0), at * Vector3(0, span.y, 0)])


func burst(at: Vector3, colour: Color, size := 0.5, life := 0.16) -> void:
	_bursts.append([0.0, life, at, colour, size, randi()])


## Chips, splinters, motes: a few small things that fly, fall and are gone.
func bits(at: Vector3, colour: Color, count: int, throw: float, lift := 1.0) -> void:
	for i in count:
		var way := Vector3(randf_range(-1, 1), randf_range(0.2, 1.3) * lift, randf_range(-1, 1)) * throw
		_bits.append([0.0, randf_range(0.35, 0.7), at + way * 0.03, way, colour, randf_range(0.012, 0.03)])


func _process(delta: float) -> void:
	if _points.is_empty() and _bursts.is_empty() and _bits.is_empty():
		if _drawn.get_surface_count() > 0:
			_drawn.clear_surfaces()
		return
	for p: Array in _points:
		p[0] += delta
	for b: Array in _bursts:
		b[0] += delta
	for b: Array in _bits:
		b[0] += delta
		b[3] += Vector3.DOWN * 7.5 * delta
		b[2] += b[3] * delta
	_bits = _bits.filter(func(b: Array) -> bool: return b[0] < b[1])
	_points = _points.filter(func(p: Array) -> bool: return p[0] < KEEP)
	_bursts = _bursts.filter(func(b: Array) -> bool: return b[0] < b[1])
	_drawn.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	if camera == null or (_points.size() < 2 and _bursts.is_empty() and _bits.is_empty()):
		return
	_drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, _points.size()):
		_ribbon(_points[i - 1], _points[i])
	for b: Array in _bursts:
		_star(b, camera.global_basis)
	for b: Array in _bits:
		var c := Color(b[4] as Color, 1.0 - b[0] / b[1])
		var along: Vector3 = (b[3] as Vector3).limit_length(1.0) * float(b[5]) * 1.6
		var across := along.cross(camera.global_basis.z).normalized() * float(b[5]) * 0.6
		for v: Vector3 in [-along - across, along, -along + across]:
			_drawn.surface_set_color(c)
			_drawn.surface_add_vertex(b[2] + v)
	_drawn.surface_end()


func _ribbon(a: Array, b: Array) -> void:
	var ca := Color(1.0, 0.94, 0.82, 0.42 * (1.0 - a[0] / KEEP))
	var cb := Color(1.0, 0.94, 0.82, 0.42 * (1.0 - b[0] / KEEP))
	for v: Array in [[a[1], Color(ca, 0.0)], [a[2], ca], [b[2], cb], [a[1], Color(ca, 0.0)], [b[2], cb], [b[1], Color(cb, 0.0)]]:
		_drawn.surface_set_color(v[1])
		_drawn.surface_add_vertex(v[0])


func _star(b: Array, eye: Basis) -> void:
	var u: float = b[0] / b[1]
	var colour := Color(b[3] as Color, (1.0 - u) * 0.85)
	var rng := RandomNumberGenerator.new()
	rng.seed = b[5]
	for i in 7:
		var angle := TAU * (i + rng.randf_range(-0.3, 0.3)) / 7.0
		var way := eye.x * cos(angle) + eye.y * sin(angle)
		var wide := (eye.y * cos(angle) - eye.x * sin(angle)) * float(b[4]) * 0.07 * (1.0 - u)
		var far: float = b[4] * rng.randf_range(0.6, 1.0) * (0.35 + 0.65 * sqrt(u))
		var near := far * u * 0.7
		var at: Vector3 = b[2]
		for v: Array in [[at + way * near, colour], [at + way * lerpf(near, far, 0.4) + wide, colour], [at + way * far, Color(colour, 0.0)],
				[at + way * near, colour], [at + way * far, Color(colour, 0.0)], [at + way * lerpf(near, far, 0.4) - wide, colour]]:
			_drawn.surface_set_color(v[1])
			_drawn.surface_add_vertex(v[0])


## Sight and sound of a blow that met something.
func landed(result: String, at: Vector3, heavy: bool, by: String, against: String) -> void:
	var metal := by in ["dagger", "longsword", "spear"] and against in ["dagger", "longsword", "spear"]
	match result:
		"hit":
			var m: Array = MATTER.get(against, MATTER.flesh)
			burst(at, HIT.lerp(m[0], 0.5) if against == "air" else HIT, 0.62 if heavy else 0.42)
			bits(at, m[0], int(m[1]) * (2 if heavy else 1), m[2])
			sound(m[3], at, float(m[4]) * (0.8 if heavy else 1.0))
		"blocked", "broken":
			burst(at, GUARDED, 0.55 if result == "broken" else 0.36)
			sound("steel" if metal else "wood", at)
		"parried":
			burst(at, PARRIED, 0.75, 0.24)
			sound("parry" if metal else "wood", at, 1.0 if metal else 1.35)


## The warning before a blow: seen at the hand and heard.
func warn(at: Vector3, heavy: bool) -> void:
	burst(at, WARNING_HEAVY if heavy else WARNING, 0.5 if heavy else 0.26, 0.30 if heavy else 0.20)
	sound("cue_heavy" if heavy else "cue", at)
