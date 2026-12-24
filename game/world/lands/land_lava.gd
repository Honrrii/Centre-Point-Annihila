## Lava along the courses in a land's plan. In Varkhul some of it runs uphill; the
## water shader's flow only knows the order of the points, so it simply may.
class_name LandLava
extends Node3D

const ACROSS := 6

var _lamps: Array[OmniLight3D] = []
var _spots: Array[Vector3] = []


func setup(bank: RegionBank) -> void:
	var look := ShaderMaterial.new()
	look.shader = preload("res://world/lands/lava.gdshader")
	look.set_shader_parameter("ripples", preload("res://assets/bellhaven/env004/ripples.png"))
	for run: Dictionary in bank.plan.lava:
		var points: Array = run.points.map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))
		var it := MeshInstance3D.new()
		it.name = "Flow"
		it.mesh = _ribbon(points, run.half)
		it.material_override = look
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.visibility_range_end = 900.0
		add_child(it, true)
		var gone := 99.0
		for i in points.size():
			gone += points[i].distance_to(points[maxi(i - 1, 0)])
			if gone > 14.0:
				gone = 0.0
				_spots.append(points[i] + Vector3.UP * 1.6)
	for i in mini(6, _spots.size()):
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ff6a24")
		lamp.omni_range = 15.0
		lamp.light_energy = 2.6
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 60.0
		lamp.distance_fade_length = 20.0
		add_child(lamp)
		_lamps.append(lamp)


var _clock := 0.0

func _process(delta: float) -> void:
	_clock -= delta
	var camera := get_viewport().get_camera_3d()
	if _clock > 0.0 or camera == null:
		return
	_clock = 0.4
	var eye := camera.global_position
	_spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(eye) < b.distance_squared_to(eye))
	for i in _lamps.size():
		_lamps[i].position = _spots[i]


func _ribbon(points: Array, half: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	for i in points.size():
		var p: Vector3 = points[i]
		run += p.distance_to(points[maxi(i - 1, 0)])
		var ahead: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := Vector3(-ahead.z, 0, ahead.x).normalized()
		for k in ACROSS + 1:
			var s := k * 2.0 / ACROSS - 1.0
			tool.set_uv(Vector2(s, run))
			tool.set_normal(side.cross(ahead).normalized() * signf(side.cross(ahead).y))
			tool.set_tangent(Plane(side, 1.0))
			tool.add_vertex(p + side * s * half + Vector3.UP * (1.0 - s * s) * 0.16)
	for i in points.size() - 1:
		for k in ACROSS:
			var c := i * (ACROSS + 1) + k
			for q in [c, c + 1, c + ACROSS + 1, c + 1, c + ACROSS + 2, c + ACROSS + 1]:
				tool.add_index(q)
	return tool.commit()
