## ENV-004: dresses the streamed harbor cell. The graybox boats, buoys, posts and
## sandbars keep their places (harbor_shallows.tscn); this gives them painted
## models. Loaded with the cell on the background thread, placed when it arrives.
extends Node3D

const KIT := preload("res://assets/bellhaven/env004/harbor_kit.glb")
const WATER := -0.55
const SAILS := ["sailboat_teal", "sailboat_red"]
const ROWERS := ["fishing_boat", "rowboat"]
## Boats and moorings close to the boardwalk: [piece, x, z, yaw degrees], here.
const MOORED := [["rowboat", -28.3, 2.75, 84.0], ["fishing_boat", -23.4, -2.95, -94.0]]
const DOLPHINS := [Vector3(-15.8, WATER, 4.6), Vector3(-15.8, WATER, -4.8), Vector3(-25.2, WATER, 6.4)]
const ROWS := [["piling_row_a", -30.0], ["piling_row_b", 0.0], ["piling_row_a", 30.0]]

var _kit := {}
var _afloat := Afloat.new()


func _ready() -> void:
	var source := KIT.instantiate()
	for piece in source.get_children():
		_kit[String(piece.name)] = piece.mesh
	source.free()
	_afloat.name = "Afloat"
	add_child(_afloat)
	var boats := 0
	for item in get_children():
		if item.name.begins_with("Boat"):
			item.hide()
			var masted := item.has_node("Mast")
			var piece: String = (SAILS if masted else ROWERS)[(boats / 3 if masted else boats) % 2]
			var at: Vector3 = item.position
			if absf(at.z - 1.0) < 0.1:
				at.z += 3.4  # clear of the middle row of posts
			_float(piece, at.x, at.z, item.rotation.y)
			boats += 1
		elif item.name.begins_with("Buoy"):
			item.hide()
			_float("buoy_red" if String(item.name).to_int() % 2 else "buoy_ochre", item.position.x, item.position.z, item.position.x, 2.6)
		elif item.name.begins_with("Post"):
			item.hide()
		elif item.name.begins_with("Sandbar"):
			item.material_override = Looks.tinted(13, Color("c9b28a"), 0.3)
			if String(item.name).to_int() % 2 == 0:
				_stand("driftwood", item.position + Vector3(0.4, 0.3, 0.2), item.position.z)
	for m: Array in MOORED:
		_float(m[0], m[1], m[2], deg_to_rad(m[3]))
	for at: Vector3 in DOLPHINS:
		_stand("dolphin", at, at.z)
	for row: Array in ROWS:
		_stand(row[0], Vector3(-16.0, WATER, row[1]), 0.0)


func _piece(id: String) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = _kit[id]
	it.material_override = Looks.painted()
	return it


func _stand(id: String, at: Vector3, yaw: float) -> void:
	var it := _piece(id)
	it.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	add_child(it)


func _float(id: String, x: float, z: float, yaw: float, bob := 1.0) -> void:
	var it := _piece(id)
	it.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, WATER, z))
	_afloat.ride(it, bob)
