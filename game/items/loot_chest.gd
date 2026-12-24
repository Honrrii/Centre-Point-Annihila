## Something to open once: a chest, a satchel left in a hollow, a bundle. What is
## inside is decided by its own id, so loading never changes it, and it stays
## empty for the rest of the journey. If the pack is full, the rest waits in it.
##
##   add_child(LootChest.new(&"inn_cellar_1", &"household"))
##
## Faces +z. `look` is "chest", "satchel" or "stone".
class_name LootChest
extends Node3D

const OPENS := 0.7
const WHAT := {"chest": "chest", "satchel": "satchel", "stone": "stones"}

var id: StringName
var table: StringName
var look: String
## Who it belongs to; empty when nobody would mind. For the day that matters.
var owner_name := ""
var use := Interactable.new()
var _lid: Node3D
static var _meshes := {}


func _init(own_id: StringName, of_table: StringName, looks := "chest") -> void:
	id = own_id
	table = of_table
	look = looks
	name = "Loot_" + String(own_id).validate_node_name()


func _ready() -> void:
	var base := MeshInstance3D.new()
	base.mesh = _mesh(look + "_base")
	add_child(base)
	_lid = Node3D.new()
	_lid.position = {"chest": Vector3(0, 0.36, -0.22), "satchel": Vector3(0, 0.27, -0.09), "stone": Vector3(0, 0.24, 0)}[look]
	add_child(_lid)
	var top := MeshInstance3D.new()
	top.mesh = _mesh(look + "_lid")
	_lid.add_child(top)
	if look == "chest":
		var solid := StaticBody3D.new()
		var box := CollisionShape3D.new()
		box.shape = BoxShape3D.new()
		(box.shape as BoxShape3D).size = Vector3(0.80, 0.55, 0.46)
		box.position.y = 0.275
		solid.add_child(box)
		add_child(solid)
	var reach := CollisionShape3D.new()
	reach.shape = SphereShape3D.new()
	(reach.shape as SphereShape3D).radius = 0.85
	reach.position = Vector3(0, 0.5, 0.25)
	use.add_child(reach)
	use.interacted.connect(_open)
	add_child(use)
	Belongings.changed.connect(_show)
	_show(true)


func key() -> String:
	return "chest:" + String(id)


func is_empty() -> bool:
	return Belongings.looted.has(key())


func _show(at_once := false) -> void:
	var opened := is_empty() or Belongings.piles.has(key())
	use.enabled = not is_empty()
	use.prompt = ("Take the rest" if opened else "Move the stones" if look == "stone" else "Open the " + WHAT[look]) + ("  •  %s's" % owner_name if owner_name else "")
	if at_once:
		_swing(1.0 if opened else 0.0)


func _open(_by: Node3D) -> void:
	var was := Belongings.piles.has(key())
	Belongings.open(key(), String(table))
	if not was:
		create_tween().tween_method(_swing, 0.0, 1.0, OPENS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _swing(u: float) -> void:
	if look == "stone":
		_lid.position = Vector3(0.42 * u, 0.24 - 0.17 * u, 0.10 * u)
		_lid.rotation.z = -0.5 * u
	else:
		_lid.rotation.x = -u * (1.9 if look == "chest" else 2.4)


## Boxes and barrels are enough at this size: a few planks, straps and a lock.
static func _mesh(part: String) -> ArrayMesh:
	if not _meshes.has(part):
		_meshes[part] = LootShapes.make(part)
	return _meshes[part]
