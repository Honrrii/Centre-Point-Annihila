## A wandering light. Calm, it is warm and drifts at the height of a lantern
## somebody might be carrying; roused, it goes cold and swells before it strikes.
class_name WispBody
extends FoeBody

const CALM := Color("ffcf7a")
const ROUSED := Color("7fb8ff")
const STRIKING := Color("d59bff")

var _halo := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _colour := CALM
var _swell := 0.0
var _clock := 0.0
var _clip := ""
var _since := 0.0
var _down := false


func _ready() -> void:
	_clock = dice % 1000 * 0.1
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.5
	_halo.mesh = quad
	var m := ShaderMaterial.new()
	m.shader = preload("res://foes/wisp.gdshader")
	_halo.material_override = m
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position.y = 1.35
	add_child(_halo)
	_light.omni_range = 7.0
	_light.position.y = 1.35
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 60.0
	add_child(_light)


func play(clip: String, _fade: float) -> void:
	_clip = clip
	_since = 0.0
	if clip.begins_with("fall"):
		_down = true


func warn_point(_move: Dictionary) -> Vector3:
	return _halo.global_position


func show_motion(delta: float, _way: Vector3, mood: String, _guarding: bool, busy: bool, tempo: float) -> void:
	_clock += delta
	_since += delta * maxf(tempo, 0.0)
	var striking := busy and _clip in ["lash", "dart"]
	var want := STRIKING if striking else (CALM if mood == "calm" else ROUSED)
	_colour = _colour.lerp(want, minf(1.0, delta * 5.0))
	var grown := sin(clampf(_since / 0.62, 0.0, 1.0) * PI) if striking else 0.0
	_swell = lerpf(_swell, grown, minf(1.0, delta * 14.0))
	var fade := clampf(1.0 - _since / 0.9, 0.0, 1.0) if _down else 1.0
	var shaken := 0.12 * sin(_clock * 46.0) if busy and (_clip.begins_with("flinch") or _clip == "stagger") else 0.0
	_halo.position = Vector3(sin(_clock * 0.9) * 0.22 + shaken, 1.35 + sin(_clock * 1.7) * 0.16 + (1.0 - fade) * 0.8, cos(_clock * 1.1) * 0.22)
	_halo.scale = Vector3.ONE * (1.0 + 0.08 * sin(_clock * 5.0) + 0.9 * _swell) * maxf(fade, 0.01)
	_halo.set_instance_shader_parameter("colour", _colour)
	_halo.set_instance_shader_parameter("swell", _swell + (1.0 - fade))
	_light.position = _halo.position
	_light.light_color = _colour
	_light.light_energy = (1.3 + 0.2 * sin(_clock * 7.0) + 2.2 * _swell) * fade


func go(gone: Callable) -> void:
	gone.call()
