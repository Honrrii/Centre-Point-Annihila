## A shade wears the shape of a person and nothing else of them. It thins out
## when it draws back, gathers to strike, and its face is two lights.
class_name ShadeBody
extends PersonBody

var _look := ShaderMaterial.new()
var _here := 0.0
var _wrath := 0.0
var _eyes: Array[MeshInstance3D] = []
var _gone := false


func _ready() -> void:
	super()
	_look.shader = preload("res://foes/shade.gdshader")
	held().material_override = _look
	villager.built.connect(_cover)
	for x: float in [-0.034, 0.034]:
		var it := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.012
		ball.height = 0.02
		ball.radial_segments = 8
		ball.rings = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(2.2, 2.6, 3.4)
		ball.material = m
		it.mesh = ball
		it.position = Vector3(x, 0.095, -0.105)
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.visibility_range_end = 40.0
		villager.socket("head").add_child(it)
		_eyes.append(it)


func _cover() -> void:
	for m in [villager.body, villager._far]:
		m.material_override = _look
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func show_motion(delta: float, way: Vector3, mood: String, guarding: bool, busy: bool, tempo: float) -> void:
	super(delta, way, mood, guarding, busy, tempo)
	var want := 0.55 if mood == "calm" else 0.85
	if "dodge" in _clip:
		want = 0.08
	elif busy:
		want = 1.0
	if _gone:
		want = 0.0
	_here = move_toward(_here, want, delta * (3.4 if busy else 1.1))
	_wrath = move_toward(_wrath, 1.0 if mood == "fight" and busy else 0.0, delta * 3.0)
	for m: GeometryInstance3D in [villager.body, villager._far, held()]:
		m.set_instance_shader_parameter("here", _here)
		m.set_instance_shader_parameter("wrath", _wrath)
	for e in _eyes:
		e.visible = _here > 0.25


func play(clip: String, fade: float) -> void:
	super(clip, fade)
	if clip.begins_with("fall"):
		_gone = true  # it does not lie there: it is let go of


func go(gone: Callable) -> void:
	gone.call()
