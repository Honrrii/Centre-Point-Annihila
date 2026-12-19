## Builds a thin tube along a Path3D and animates its reveal.
## Edit the path's points in the editor to re-route the thread.
class_name BrassThread
extends MeshInstance3D

const SHADER := preload("res://world/effects/brass_thread.gdshader")

@export var path: Path3D
@export var radius := 0.035
@export var reveal_seconds := 2.2
## Gentle sway so the line reads as a thread, not a pipe.
@export var sway := 0.06

var revealed := false
var _material := ShaderMaterial.new()
var _tween: Tween

func _ready() -> void:
	_material.shader = SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rebuild()
	hide_now()

func rebuild() -> void:
	if path == null or path.curve == null:
		return
	var curve := path.curve
	var total := curve.get_baked_length()
	_material.set_shader_parameter("length_m", total)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := maxi(8, int(total / 0.25))
	var sides := 6
	var points: Array[Vector3] = []
	for i in rings + 1:
		var d := total * i / rings
		var p := path.global_transform * curve.sample_baked(d, true)
		p.y += sin(d * 0.9) * sway
		points.append(global_transform.affine_inverse() * p)
	for i in rings + 1:
		var forward := (points[mini(i + 1, rings)] - points[maxi(i - 1, 0)]).normalized()
		var side := forward.cross(Vector3.UP).normalized()
		if side.length() < 0.1:
			side = Vector3.RIGHT
		var up := side.cross(forward).normalized()
		for s in sides + 1:
			var a := TAU * s / sides
			var n := side * cos(a) + up * sin(a)
			st.set_uv(Vector2(float(i) / rings, float(s) / sides))
			st.set_normal(n)
			st.add_vertex(points[i] + n * radius)
	for i in rings:
		for s in sides:
			var a := i * (sides + 1) + s
			var b := a + sides + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(b + 1)
	mesh = st.commit()

func reveal() -> void:
	revealed = true
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_reveal, 0.0, 1.0, reveal_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func hide_now() -> void:
	revealed = false
	if _tween:
		_tween.kill()
	_set_reveal(0.0)
	visible = false

func _set_reveal(value: float) -> void:
	_material.set_shader_parameter("reveal", value)

func reveal_amount() -> float:
	return _material.get_shader_parameter("reveal")
