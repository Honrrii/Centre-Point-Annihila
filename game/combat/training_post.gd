## Something to hit that does not mind. Rocks on its foot and settles.
class_name TrainingPost
extends StaticBody3D

signal took(blow: Dictionary)

var _lean := Vector2.ZERO
var _rate := Vector2.ZERO
var _model := MeshInstance3D.new()


func _ready() -> void:
	add_to_group(Fighter.GROUP)
	collision_layer = 1
	collision_mask = 0
	_model.mesh = YardArt.piece("post")
	_model.visibility_range_end = 120.0
	add_child(_model)
	var shape := CollisionShape3D.new()
	var body := CylinderShape3D.new()
	body.radius = 0.22
	body.height = 1.8
	shape.shape = body
	shape.position.y = 0.9
	add_child(shape)
	set_process(false)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.27
	hoop.outer_radius = 0.33
	hoop.rings = 32
	hoop.ring_segments = 8
	_ring.mesh = hoop
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = _glow
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 1.92
	_ring.hide()
	add_child(_ring)


var _ring := MeshInstance3D.new()
var _glow := StandardMaterial3D.new()

## A ring of light above it, for drills. Transparent takes it away.
func mark(colour: Color) -> void:
	_ring.visible = colour.a > 0.0
	_glow.albedo_color = colour


func blow_side() -> int:
	return Sides.YARD


func blow_radius() -> float:
	return 0.22


func blow_material() -> String:
	return "post"


func take_blow(blow: Dictionary) -> String:
	var way := global_basis.inverse() * (global_position - (blow.by as Node3D).global_position).normalized()
	_rate += Vector2(way.x, way.z) * clampf(float(blow.poise) * 0.05, 0.4, 2.4)
	set_process(true)
	took.emit(blow)
	return "hit"


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_rate += (-_lean * 160.0 - _rate * 7.0) * delta
	_lean = (_lean + _rate * delta).limit_length(0.22)
	if _lean.length() < 0.0005 and _rate.length() < 0.005:
		_lean = Vector2.ZERO
		_rate = Vector2.ZERO
		set_process(false)
	_model.rotation = Vector3(_lean.y, 0, -_lean.x)
