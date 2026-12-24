## The sea round a land: one sheet that keeps with the viewer, fine near by and
## coarse to the horizon. It is Bellhaven's lake water with the land's own colours
## and a longer swell, so every quality setting already works on it.
class_name LandSea
extends Node3D

const FINE := 5.0
const HALF := 300.0
const OUT := [380.0, 520.0, 800.0, 1400.0, 2600.0, 5000.0]
const SETS := ["shallow", "deep", "wave_height"]

var sheet := MeshInstance3D.new()
var _was := {}


func setup(bank: RegionBank) -> void:
	var lines: Array[float] = []
	for i in range(OUT.size() - 1, -1, -1):
		lines.append(-OUT[i])
	var x := -HALF
	while x <= HALF:
		lines.append(x)
		x += FINE
	lines.append_array(OUT)
	var n := lines.size()
	var points := PackedVector3Array()
	var ids := PackedInt32Array()
	for a in lines:
		for b in lines:
			points.append(Vector3(b, 0, a))
	for j in n - 1:
		for i in n - 1:
			var c := j * n + i
			ids.append_array([c, c + 1, c + n, c + 1, c + n + 1, c + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = ids
	var ups := PackedVector3Array()
	ups.resize(points.size())
	ups.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = ups
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var water := Looks.lake()
	for key: String in SETS:
		_was[key] = water.get_shader_parameter(key)
	var look: Dictionary = bank.look.get("sea", {})
	for key: String in look:
		water.set_shader_parameter(key, look[key])
	sheet.name = "Sheet"
	sheet.mesh = mesh
	sheet.material_override = water
	sheet.position.y = bank.plan.water
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)


func follow(eye: Vector3) -> void:
	sheet.position.x = snappedf(eye.x, FINE)
	sheet.position.z = snappedf(eye.z, FINE)


## The water's material is shared: hand it back as the lake had it.
func _exit_tree() -> void:
	for key: String in _was:
		Looks.lake().set_shader_parameter(key, _was[key])
