## The player's body. A traveler made in the character creator is worn with
## wear(), from the same record the creator edited (see PlayerBody). Without one
## there are two plans: an upright biped (Liora, see liora.gd) and a quadruped
## that is still a placeholder built from primitives. All wear the same
## shared equipment item (a travel pack on a "back" socket) and share the
## decomposition slider. The controller, camera and interaction code do not care
## which plan is active.
class_name Avatar
extends Node3D

const DECAY_SHADER := preload("res://character/decay.gdshader")

## The gameplay body is one width for everyone (DR-04.22) and as tall as the
## traveler, within what doors and the camera were made for.
const RADIUS := 0.34
const HEIGHTS := [1.05, 2.15]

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
		if _figure:
			_figure.set_decay(decay)

## Who this is, when made in the creator; null for the two plans.
var look: CharacterLook
var _materials: Array[ShaderMaterial] = []
var _legs: Array[Node3D] = []
var _body: Node3D
var _figure: Node3D  # LioraBody or PlayerBody; they answer to the same calls
var _stride := 0.0
var _lunge := 0.0  # the quadruped has no fighting clips yet, so it leans into a blow

func _ready() -> void:
	build(plan)

func plan_label() -> String:
	return PLANS[plan][2]

## Puts on a created character. The same record always gives the same body.
func wear(new_look: CharacterLook) -> void:
	look = new_look.copy()
	plan = "biped"
	_clear()
	if look.model() == "liora":
		_build_biped()
		(_figure as LioraBody).set_physique(LookRecipe.only("physique", look, "liora"))
		(_figure as LioraBody).set_shapes(LookRecipe.only("shape", look, "liora"))
		_figure.scale = Vector3.ONE * LookRecipe.stature(look.value("height"))
	else:
		var body := PlayerBody.new(look)
		body.name = "Traveler"
		_figure = body
		_body.add_child(body)
		if look.value("wear_bag") == "pack":
			_attach_pack(body.back_socket(Transform3D.IDENTITY))
	decay = look.value("decay")
	var controller := get_parent() as PlayerController
	if controller:
		controller.set_capsule(RADIUS, clampf(figure_height(), HEIGHTS[0], HEIGHTS[1]))

## Changes what is worn without a new body, when the change allows it. Returns
## false, with nothing changed, when it does not: then wear() is the way.
func adjust(to: CharacterLook) -> bool:
	if look == null or to.species != look.species or to.model() != look.model():
		return false
	if _figure is PlayerBody:
		if to.value("wear_bag") != look.value("wear_bag") or not _figure.wear(to):
			return false
	else:
		(_figure as LioraBody).set_physique(LookRecipe.only("physique", to, "liora"))
		(_figure as LioraBody).set_shapes(LookRecipe.only("shape", to, "liora"))
		_figure.scale = Vector3.ONE * LookRecipe.stature(to.value("height"))
	look = to.copy()
	decay = look.value("decay")
	return true

## Shows an activity by name while standing; "" ends it.
func perform(activity: String) -> void:
	if _figure is PlayerBody:
		_figure.perform(activity)

## Crown to sole, in metres.
func figure_height() -> float:
	return _figure.height() if _figure is PlayerBody else float(PLANS[plan][1]) * (_figure.scale.y if _figure else 1.0)

func figure() -> Node3D:
	return _figure

func _clear() -> void:
	for child in get_children():
		child.free()
	_materials.clear()
	_legs.clear()
	_figure = null
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)

func build(new_plan: String) -> void:
	plan = new_plan
	look = null
	_clear()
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

## Shared equipment: the same pack model on both plans, placed on a socket.
func _attach_pack(socket: Node3D) -> void:
	var pack := (load(LioraBody.ART + "travel_pack.glb") as PackedScene).instantiate() as Node3D
	pack.name = "TravelPack"
	socket.add_child(pack)
	var m := ShaderMaterial.new()
	m.shader = LioraBody.ONE_SIDED
	m.set_shader_parameter("paint", load(LioraBody.ART + "travel_pack.webp"))
	m.set_shader_parameter("gloss", 0.06)
	for mesh in pack.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = m
	_materials.append(m)

func _build_biped() -> void:
	_figure = LioraBody.new()
	_figure.name = "Liora"
	_body.add_child(_figure)
	_materials.append_array(_figure.materials)
	_attach_pack(_figure.back_socket(Transform3D(Basis.IDENTITY, Vector3(0, 1.17, 0.085))))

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
	var socket := Node3D.new()
	socket.name = "SocketBack"
	_body.add_child(socket)
	socket.position = Vector3(0, 1.0, 0.12)
	socket.rotation.x = -PI / 2
	_attach_pack(socket)

## Called when the player uses something in reach.
func reach() -> void:
	if _figure:
		_figure.reach()

# --- Fighting, see combat/player_combat.gd ---------------------------------------------

## "" puts the weapon away. The placeholder quadruped has no hands to hold one.
func arm(weapon: String, item := &"", shield := &"") -> void:
	if _figure:
		_figure.arm(weapon, item, shield)

func can_hold_weapons() -> bool:
	return _figure is LioraBody or (_figure is PlayerBody and _figure.motion.can_fight)

## What the hands hold, or null for a body without any.
func arms() -> HeldArms:
	return _figure.arms() if _figure else null

func held() -> MeshInstance3D:
	return _figure.held() if _figure else null

func blow(clip: String, fade: float) -> void:
	if _figure:
		_figure.blow(clip, fade)
	else:
		_lunge = {"light1": 0.5, "light2": 0.5, "light3": 0.7, "heavy": 1.0, "flinch": -0.4, "stagger": -0.8, "block": -0.2}.get(clip, 0.0)

func rest() -> void:
	if _figure:
		_figure.rest()

func hold_stance(delta: float, way: Vector2, guarding: bool, running: bool, tempo: float) -> void:
	if _figure:
		_figure.hold_stance(delta, way, guarding, running, tempo)

func animate(delta: float, speed: float, airborne: bool) -> void:
	if _figure:
		_figure.animate(delta, speed, airborne)
		return
	# The quadruped still walks procedurally.
	_stride += delta * speed * 2.8
	var amount := minf(speed * 0.12, 0.8)
	for i in _legs.size():
		var phase := PI if i in [1, 2] else 0.0
		_legs[i].rotation.x = 0.5 if airborne else sin(_stride + phase) * amount
	_lunge = move_toward(_lunge, 0.0, delta * 3.0)
	_body.position.z = lerpf(_body.position.z, -_lunge * 0.6, minf(1.0, delta * 16.0))
	_body.position.y = absf(sin(_stride)) * 0.04 * minf(speed, 1.0)
