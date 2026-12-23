## The stone, everything that grows on it, and the ground under a character's feet.
## Made by pipeline/horizon/cliff.py; the plants are Bellhaven's own plant kit.
class_name HorizonCliff
extends Node3D

const ART := "res://assets/first_horizon/"
const FLOWERS := ["herb_white", "herb_violet", "herb_gold", "shrub_blossom"]

## The kit's sizes suit a landscape; here they stand beside a person.
const SPECIAL_SIZE := {"crystals": 0.42, "coral": 0.5, "mushrooms": 0.5, "bell_lily": 0.5, "horn_fern": 0.5}

var clock := 0.0
var calm := false

var _rock: ShaderMaterial
var _leaves: ShaderMaterial
var _spots: Array = []
var _specials: Node3D  # what only the present land has
var _leaving: Node3D
var _plants := {}  # kind -> MultiMeshInstance3D
var _look := {}
var _crystal := ShaderMaterial.new()
var _share := 1.0
var _heights: Array = []
var _from := -3.0
var _step := 0.1


func _init() -> void:
	_crystal.shader = preload("res://world/first_horizon/crystal.gdshader")
	name = "Cliff"


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ART + "cliff.json"))
	_heights = data.heights
	_from = data.from
	_step = data.step
	var kit := (load(ART + "cliff.glb") as PackedScene).instantiate()
	var source := kit.find_child("cliff", true, false) as MeshInstance3D
	var stone := MeshInstance3D.new()
	stone.name = "Stone"
	stone.mesh = source.mesh
	kit.free()
	_rock = ShaderMaterial.new()
	_rock.shader = preload("res://world/first_horizon/cliff.gdshader")
	_rock.set_shader_parameter("rock", load(ART + "rock_colour.webp"))
	_rock.set_shader_parameter("relief", load(ART + "rock_relief.png"))
	_rock.set_shader_parameter("surface_colour", Looks.COLOUR)
	stone.material_override = _rock
	add_child(stone)
	var body := StaticBody3D.new()
	body.name = "Ground"
	var shape := CollisionShape3D.new()
	shape.shape = stone.mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)

	_leaves = preload("res://world/bellhaven/env004/foliage.tres").duplicate()
	_spots = data.plants.spots
	data.plants.erase("spots")
	for kind: String in data.plants:
		_plant(kind, data.plants[kind])
	Flora.release()


func _plant(kind: String, places: Array) -> void:
	var mesh := Flora.mesh(Flora.KINDS[kind][0][0]).duplicate() as Mesh
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as ShaderMaterial
		if m and m.shader.resource_path.ends_with("foliage.gdshader"):
			mesh.surface_set_material(i, _leaves)
	var items := MultiMesh.new()
	items.transform_format = MultiMesh.TRANSFORM_3D
	items.use_custom_data = true
	items.mesh = mesh
	items.instance_count = places.size()
	for i in places.size():
		var p: Array = places[i]
		var basis := Basis(Vector3.UP, p[3]).scaled(Vector3.ONE * p[4])
		items.set_instance_transform(i, Transform3D(basis, Vector3(p[0], p[1] + (0.03 if kind == "fallen_leaves" else 0.0), p[2])))
		var wobble := fposmod(p[0] * 7.13 + p[2] * 3.71, 1.0) * 0.14 - 0.07
		items.set_instance_custom_data(i, Color(0.5 + wobble, 0.5, 0.5 - wobble * 0.6, 1.0))
	var item := MultiMeshInstance3D.new()
	item.name = kind.to_pascal_case()
	item.multimesh = items
	if kind == "fallen_leaves" or kind == "clover":
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	_plants[kind] = item


## Crystals, coral and the like sink away with one land and rise with the next.
func set_specials(kinds: Array[String]) -> void:
	if _leaving:
		_leaving.free()
	_leaving = _specials
	_specials = Node3D.new()
	_specials.name = "Specials"
	add_child(_specials)
	for i in _spots.size() if not kinds.is_empty() else 0:
		var kind := kinds[i % kinds.size()]
		if not Flora.KINDS.has(kind):
			push_warning("The plant kit has no " + kind)
			continue
		var item := MeshInstance3D.new()
		item.mesh = Flora.mesh(Flora.KINDS[kind][0][0])
		if kind == "crystals":
			item.material_override = _crystal
		var p: Array = _spots[i]
		item.transform = Transform3D(Basis(Vector3.UP, p[3]).scaled(Vector3.ONE * p[4] * SPECIAL_SIZE.get(kind, 0.5)), Vector3(p[0], p[1], p[2]))
		_specials.add_child(item)
	Flora.release()


func set_arrival(amount: float) -> void:
	if _specials:
		_specials.position.y = lerpf(-1.3, 0.0, smoothstep(0.4, 1.0, amount))
	if _leaving:
		_leaving.position.y = lerpf(0.0, -1.3, smoothstep(0.0, 0.6, amount))
		if amount >= 1.0:
			_leaving.free()
			_leaving = null


func set_look(look: Dictionary) -> void:
	_look = look
	for key in ["rock_color", "moss_color", "moss", "snow", "growth", "plant_wash"]:
		_rock.set_shader_parameter(key, look[key])
	_rock.set_shader_parameter("damp", look.wet)
	_rock.set_shader_parameter("caustics", look.underwater)
	_leaves.set_shader_parameter("wash", _vector(look.plant_wash))
	_leaves.set_shader_parameter("bleach", look.plant_bleach)
	_apply_wind()
	_count()


func thin(share: float) -> void:
	_share = share
	_count()


func _count() -> void:
	if _look.is_empty():
		return
	for kind: String in _plants:
		var amount: float = _look.growth
		if kind == "fallen_leaves":
			amount = _look.fallen_leaves
		elif kind in FLOWERS:
			amount *= _look.flowers
		elif kind.begins_with("shrub"):
			amount = 1.0 if amount > 0.3 else 0.0
		var items: MultiMesh = _plants[kind].multimesh
		var share := 1.0 if kind.begins_with("shrub") and amount > 0.0 else _share
		items.visible_instance_count = roundi(items.instance_count * clampf(amount, 0.0, 1.0) * share)


func _apply_wind() -> void:
	_leaves.set_shader_parameter("wind", (0.12 if calm else 0.85) * _look.get("wind", 1.0))


func _process(_delta: float) -> void:
	_rock.set_shader_parameter("clock", clock)
	_apply_wind()


func ground_height(x: float, z: float) -> float:
	var last := _heights.size() - 1
	var gx := clampf((x - _from) / _step, 0.0, last)
	var gz := clampf((z - _from) / _step, 0.0, last)
	var ix := mini(int(gx), last - 1)
	var iz := mini(int(gz), last - 1)
	var a: float = lerpf(_heights[iz][ix], _heights[iz][ix + 1], gx - ix)
	var b: float = lerpf(_heights[iz + 1][ix], _heights[iz + 1][ix + 1], gx - ix)
	return lerpf(a, b, gz - iz)


static func _vector(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)
