## Placeholder character body with two body plans for the feasibility spike:
## an upright biped and a quadruped. Both wear the same shared equipment item
## (a travel pack on a "back" socket) and share the decomposition slider.
## Built from primitives until Petra's rigged meshes exist; the controller,
## camera and interaction code do not care which plan is active.
class_name Avatar
extends Node3D

const DECAY_SHADER := preload("res://character/decay.gdshader")

## name: [capsule radius, capsule height, label]
const PLANS := {
	"biped": [0.34, 1.80, "Upright biped (human proportions)"],
	"quadruped": [0.48, 1.25, "Quadruped (lynx-like proportions)"],
}

@export var plan := "biped"
@export_range(0.0, 1.0) var decay := 0.0:
	set(value):
		decay = value
		for m in _materials:
			m.set_shader_parameter("decay", decay)

var _materials: Array[ShaderMaterial] = []
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _body: Node3D
var _pack: Node3D
var _stride := 0.0

func _ready() -> void:
	build(plan)

func plan_label() -> String:
	return PLANS[plan][2]

func build(new_plan: String) -> void:
	plan = new_plan
	for child in get_children():
		child.free()
	_materials.clear()
	_legs.clear()
	_arms.clear()
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	if plan == "quadruped":
		_build_quadruped()
	else:
		_build_biped()
	decay = decay
	var controller := get_parent() as PlayerController
	if controller:
		controller.set_capsule(PLANS[plan][0], PLANS[plan][1])

func _material(color: String, organic := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DECAY_SHADER
	m.set_shader_parameter("base_color", Color(color))
	m.set_shader_parameter("organic", organic)
	_materials.append(m)
	return m

func _part(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, size: Vector3, mat: Material, name_hint := "") -> MeshInstance3D:
	var item := MeshInstance3D.new()
	if name_hint:
		item.name = name_hint
	parent.add_child(item)
	item.mesh = mesh
	item.material_override = mat
	item.position = pos
	item.scale = size
	return item

func _capsule() -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = 0.5
	c.height = 1.0
	c.radial_segments = 12
	c.rings = 4
	return c

func _sphere() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 14
	s.rings = 7
	return s

func _box() -> BoxMesh:
	return BoxMesh.new()

func _cone() -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 8
	return c

## Shared equipment: the same pack scene on both plans, placed on a socket.
func _attach_pack(socket_pos: Vector3, socket_rot: Vector3) -> void:
	var socket := Node3D.new()
	socket.name = "SocketBack"
	_body.add_child(socket)
	socket.position = socket_pos
	socket.rotation = socket_rot
	_pack = Node3D.new()
	_pack.name = "TravelPack"
	socket.add_child(_pack)
	var canvas := _material("7a5a3a", 0.0)
	var strap := _material("b23a3a", 0.0)
	var clasp := _material("e2b04a", 0.0)
	_part(_pack, _box(), Vector3(0, 0, 0.02), Vector3(0.42, 0.46, 0.22), canvas, "Bag")
	_part(_pack, _capsule(), Vector3(0, 0.3, 0.02), Vector3(0.18, 0.5, 0.18), strap, "Bedroll").rotation.z = PI / 2
	_part(_pack, _sphere(), Vector3(0, 0.02, 0.15), Vector3(0.08, 0.08, 0.05), clasp, "Clasp")

func _build_biped() -> void:
	var skin := _material("c9906b")
	var cloth := _material("2f5f63", 0.0)
	var scarf := _material("b8393a", 0.0)
	var boots := _material("4a3326", 0.0)
	var hair := _material("5a3524")
	_part(_body, _capsule(), Vector3(0, 1.18, 0), Vector3(0.5, 0.62, 0.32), cloth, "Torso")
	_part(_body, _sphere(), Vector3(0, 1.63, 0), Vector3(0.3, 0.34, 0.3), skin, "Head")
	_part(_body, _sphere(), Vector3(0, 1.72, 0.04), Vector3(0.33, 0.22, 0.33), hair, "Hair")
	_part(_body, _capsule(), Vector3(0, 1.43, 0), Vector3(0.42, 0.16, 0.34), scarf, "Scarf").rotation.z = PI / 2
	# Nose shows which way the character faces (-Z).
	_part(_body, _sphere(), Vector3(0, 1.62, -0.15), Vector3(0.07, 0.08, 0.08), skin, "Nose")
	for side in [-1, 1]:
		var leg := Node3D.new()
		_body.add_child(leg)
		leg.position = Vector3(0.13 * side, 0.86, 0)
		_part(leg, _capsule(), Vector3(0, -0.4, 0), Vector3(0.2, 0.82, 0.2), skin, "Leg")
		_part(leg, _box(), Vector3(0, -0.8, -0.04), Vector3(0.2, 0.14, 0.3), boots, "Boot")
		_legs.append(leg)
		var arm := Node3D.new()
		_body.add_child(arm)
		arm.position = Vector3(0.31 * side, 1.4, 0)
		_part(arm, _capsule(), Vector3(0, -0.32, 0), Vector3(0.15, 0.68, 0.15), skin, "Arm")
		_arms.append(arm)
	_attach_pack(Vector3(0, 1.18, 0.2), Vector3.ZERO)

func _build_quadruped() -> void:
	var fur := _material("b98a54")
	var fur_dark := _material("6b4a2e")
	var cloth := _material("2f5f63", 0.0)
	_part(_body, _capsule(), Vector3(0, 0.78, 0), Vector3(0.5, 1.3, 0.5), fur, "Torso").rotation.x = PI / 2
	_part(_body, _sphere(), Vector3(0, 1.02, -0.78), Vector3(0.36, 0.34, 0.38), fur, "Head")
	_part(_body, _sphere(), Vector3(0, 0.96, -0.98), Vector3(0.2, 0.15, 0.2), fur_dark, "Muzzle")
	for side in [-1, 1]:
		var ear := _part(_body, _cone(), Vector3(0.12 * side, 1.24, -0.76), Vector3(0.09, 0.2, 0.06), fur_dark, "Ear")
		ear.rotation.z = -0.25 * side
		var tuft := _part(_body, _cone(), Vector3(0.14 * side, 1.38, -0.76), Vector3(0.025, 0.1, 0.025), fur_dark, "Tuft")
		tuft.rotation.z = -0.25 * side
	_part(_body, _capsule(), Vector3(0, 0.92, 0.72), Vector3(0.12, 0.3, 0.12), fur_dark, "Tail").rotation.x = 0.9
	# Cloth mantle stays on as gear, like the ranger's fern cloak.
	_part(_body, _box(), Vector3(0, 1.0, -0.25), Vector3(0.56, 0.08, 0.5), cloth, "Mantle")
	for z in [-0.5, 0.48]:
		for side in [-1, 1]:
			var leg := Node3D.new()
			_body.add_child(leg)
			leg.position = Vector3(0.19 * side, 0.62, z)
			_part(leg, _capsule(), Vector3(0, -0.3, 0), Vector3(0.15, 0.66, 0.15), fur, "Leg")
			_part(leg, _sphere(), Vector3(0, -0.6, -0.04), Vector3(0.17, 0.09, 0.22), fur_dark, "Paw")
			_legs.append(leg)
	_attach_pack(Vector3(0, 1.12, 0.12), Vector3(-PI / 2, 0, 0))

## Procedural walk cycle. Replaced by Blender clips per skeleton family.
func animate(delta: float, speed: float, airborne: bool) -> void:
	_stride += delta * speed * (2.2 if plan == "biped" else 2.8)
	var amount := minf(speed * 0.12, 0.8)
	for i in _legs.size():
		var phase := PI if (plan == "biped" and i == 1) or (plan == "quadruped" and i in [1, 2]) else 0.0
		_legs[i].rotation.x = 0.5 if airborne else sin(_stride + phase) * amount
	for i in _arms.size():
		_arms[i].rotation.x = -sin(_stride + PI * i) * amount * 0.8
	_body.position.y = absf(sin(_stride)) * 0.04 * minf(speed, 1.0)
