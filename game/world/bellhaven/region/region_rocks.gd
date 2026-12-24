## The rock pieces of a land: cliffs, ledges, spires, arches and shore stones from
## its bank (kind -> transforms, twelve numbers each), drawn in broad batches that
## thin out with distance, solid only near whoever walks here.
class_name RegionRocks
extends Node3D

const PIECE := "res://assets/bellhaven/region/rocks/%s.res"
const CELL := 64.0
const SOLID_REACH := 34.0
## Small pieces are not drawn from across the lake.
const ENDS := {"slab_a": 260.0, "slab_b": 200.0, "stones_a": 220.0, "stones_b": 160.0}

var count := 0
var _places := {}  # Vector2i of 32 m -> Array of [kind, Transform3D]
var _solids := {}  # the same row -> StaticBody3D
var _seen := -1.0


func setup(bank: RegionBank, land: RegionLand) -> void:
	var look := land.look_of_rock()
	for kind: String in bank.rocks:
		var rows: PackedFloat32Array = bank.rocks[kind]
		var cells := {}
		for i in range(0, rows.size(), 12):
			var at := Transform3D(Vector3(rows[i], rows[i + 4], rows[i + 8]), Vector3(rows[i + 1], rows[i + 5], rows[i + 9]), Vector3(rows[i + 2], rows[i + 6], rows[i + 10]), Vector3(rows[i + 3], rows[i + 7], rows[i + 11]))
			cells.get_or_add(Vector2i((Vector2(at.origin.x, at.origin.z) / CELL).floor()), []).append(at)
			_places.get_or_add(Vector2i((Vector2(at.origin.x, at.origin.z) / 32.0).floor()), []).append([kind, at])
			count += 1
		for key: Vector2i in cells:
			var middle := Vector3((key.x + 0.5) * CELL, 0, (key.y + 0.5) * CELL)
			var items := MultiMesh.new()
			items.transform_format = MultiMesh.TRANSFORM_3D
			items.mesh = load(PIECE % kind)
			items.instance_count = cells[key].size()
			for i in items.instance_count:
				var at: Transform3D = cells[key][i]
				at.origin -= middle
				items.set_instance_transform(i, at)
			var it := MultiMeshInstance3D.new()
			it.name = "%s_%d_%d" % [kind.to_pascal_case(), key.x, key.y]
			it.multimesh = items
			it.material_override = look
			it.position = middle
			it.lod_bias = 0.2  # a shape this rough can lose a good deal before it shows
			if kind.begins_with("stones"):
				it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			it.set_meta("ends", ENDS.get(kind, 0.0))
			add_child(it, true)
	tend(Vector3.INF)


## Collision for what is near the walker, and how far small pieces are seen.
func tend(walker: Vector3, all := false) -> void:
	if _seen != Flora.reach:
		_seen = Flora.reach
		for it: Node in get_children():
			if it is MultiMeshInstance3D and it.get_meta("ends") > 0.0:
				it.visibility_range_end = it.get_meta("ends") * _seen + CELL * 0.7
	if not walker.is_finite():
		return
	for row: Array in _solids.keys():
		if (row[1] as Transform3D).origin.distance_to(walker) > SOLID_REACH + 14.0:
			_solids[row].queue_free()
			_solids.erase(row)
	var made := 0
	var here := Vector2i((Vector2(walker.x, walker.z) / 32.0).floor())
	for z in range(-2, 3):
		for x in range(-2, 3):
			for row: Array in _places.get(here + Vector2i(x, z), []):
				if _solids.has(row) or (row[1] as Transform3D).origin.distance_to(walker) > SOLID_REACH:
					continue
				var body := StaticBody3D.new()
				body.name = "RockSolid"
				var holder := CollisionShape3D.new()
				holder.shape = load(PIECE % (String(row[0]) + "_solid"))
				body.transform = row[1]
				body.add_child(holder)
				add_child(body)
				_solids[row] = body
				made += 1
				if made > 1 and not all:
					return
