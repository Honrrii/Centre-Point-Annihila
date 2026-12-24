## What grows in Greater Bellhaven. Trees and stones come from the bake, one
## 32 m cell at a time near the player and as single far batches beyond. Grass,
## flowers and standing crops are a few shared patches that follow the viewer
## and read the land in their shader (meadow.gdshader).
class_name RegionGrowth
extends Node3D

const SECTOR := 128.0
const CELL := 32.0
const CLOSE := 104.0
const TREES := {"oak": "far_oak", "maple": "far_maple", "pine": "far_pine", "birch": "birch_LOD2", "willow": "willow_LOD1", "oak_ancient": "oak_ancient_LOD2"}
## Seen from far off, so they are always planted, in broad batches.
const ROCKS := ["crag", "boulder_a", "boulder_b", "boulder_c"]
const LANDMARKS := ["crag", "boulder_c", "bell_tree"]
const PATCH := 24.0
## kind -> [habit, plants per patch, smallest, largest, tint, metres seen]
const MEADOW := {
	"sward": [9, 1500, 0.8, 1.3, Vector3(.5, .5, .5), 30.0], "sward_wide": [9, 800, 0.8, 1.3, Vector3(.5, .5, .5), 78.0],
	"grass_tuft": [0, 200, 0.8, 1.35, Vector3(.5, .5, .5), 34.0], "grass_tall": [1, 260, 0.8, 1.3, Vector3(.52, .5, .46), 44.0],
	"clover": [2, 90, 0.8, 1.3, Vector3(.5, .5, .5), 26.0], "herb_white": [3, 60, 0.8, 1.2, Vector3(.5, .5, .5), 46.0],
	"herb_violet": [4, 60, 0.8, 1.3, Vector3(.5, .5, .5), 46.0], "herb_gold": [5, 60, 0.8, 1.3, Vector3(.5, .5, .5), 46.0],
	"fern": [6, 60, 0.8, 1.4, Vector3(.5, .5, .5), 52.0], "fallen_leaves": [7, 160, 0.8, 1.4, Vector3(.52, .5, .46), 30.0],
}
## The turf's own blades: [blades, tuft radius, height, width] near, then far.
const BLADES := {"sward": [15, 0.36, 0.23, 0.03, 5], "sward_wide": [10, 0.8, 0.3, 0.085, 0]}
## crop -> [plant piece, metres between rows, metres between plants, scale, tint]
const CROPS := {
	"wheat": ["grass_tall", 0.62, 0.34, 1.5, Vector3(.98, .62, .22)], "sunflower": ["herb_gold", 1.15, 0.8, 2.7, Vector3(.62, .5, .3)],
	"flax": ["herb_violet", 0.7, 0.45, 1.35, Vector3(.46, .52, .72)],
}
const FIELD_TILE := 16.0
const CROP_REACH := 96.0

var bank: RegionBank
var land: RegionLand
var enabled := true
var _far := {}  # sector -> Array of batches
var _close := {}  # sector -> {"holder": Node3D, "todo": Array}
var _patches := {}  # Vector2i -> Node3D
var _spare: Array[Node3D] = []
var _layouts := {}
var _looks := {}
var _trunks: StaticBody3D
var _trunk_at := Vector3.INF


func setup(from: RegionBank, on: RegionLand) -> void:
	bank = from
	land = on
	for kind: String in TREES:
		var piece: String = Flora.KINDS[TREES[kind]][0][0] if TREES[kind].begins_with("far_") else TREES[kind]
		for key: Vector2i in _sectors(kind):
			_far.get_or_add(key, []).append(_batch(piece, _sectors(kind)[key]))
	_beyond()
	for kind: String in LANDMARKS:
		Flora.plant_buffers(self, kind, _sectors(kind).values())
	for kind: String in MEADOW:
		var rule: Array = MEADOW[kind]
		_layouts[kind] = _scatter(rule[1], PATCH, rule[2], rule[3], rule[4], hash(kind))
		_looks[kind] = _look(rule[0], rule[5])
	_crops()


var _rock: ShaderMaterial
var _by_sector := {}

## A kind's baked cells joined into sectors.
func _sectors(kind: String) -> Dictionary:
	if _by_sector.has(kind):
		return _by_sector[kind]
	var out := {}
	for cell: Vector2i in bank.flora.get(kind, {}):
		var key := Vector2i((Vector2(cell) * CELL / SECTOR).floor())
		if not out.has(key):
			out[key] = PackedFloat32Array()
		out[key].append_array(bank.flora[kind][cell])
	_by_sector[kind] = out
	return out


## Woods on the far land, in quarters so that those behind the eye cost nothing.
func _beyond() -> void:
	var middle := Vector2(bank.area.get_center())
	for kind: String in bank.plan.get("far_woods", {}):
		var all: PackedFloat32Array = bank.plan.far_woods[kind]
		var parts := {}
		for i in range(0, all.size(), 16):
			var way := (Vector2(all[i + 3], all[i + 11]) - middle).angle()
			var key := wrapi(floori((way + PI) / TAU * 8.0), 0, 8)
			if not parts.has(key):
				parts[key] = PackedFloat32Array()
			parts[key].append_array(all.slice(i, i + 16))
		for key: int in parts:
			_batch(Flora.KINDS[TREES[kind]][0][0], parts[key]).name = "Beyond_%s_%d" % [kind, key]


func _batch(piece: String, buffer: PackedFloat32Array) -> MultiMeshInstance3D:
	var items := MultiMesh.new()
	items.transform_format = MultiMesh.TRANSFORM_3D
	items.use_custom_data = true
	items.mesh = Flora.mesh(piece)
	items.instance_count = buffer.size() / 16
	items.buffer = buffer
	var it := MultiMeshInstance3D.new()
	it.name = "Far" + piece.to_pascal_case()
	it.multimesh = items
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ROCKS.any(func(kind: String) -> bool: return piece.begins_with(kind)):
		_stain(it)
	add_child(it, true)
	return it


## Loose rock takes the land's own colour (RegionBank.look.rocks).
func _stain(it: GeometryInstance3D) -> void:
	if not bank.look.has("rocks"):
		return
	if _rock == null:
		var c: Vector3 = bank.look.rocks
		_rock = Looks.painted().duplicate()
		_rock.set_shader_parameter("stain", c)
	it.material_override = _rock


# --- Woods ----------------------------------------------------------------------------

## Plants or clears one slice of nearby cells; all = finish everything now.
func tend(eye: Vector3, all := false) -> void:
	var here := Vector2i(floori(eye.x / SECTOR), floori(eye.z / SECTOR))
	for z in range(-2, 3):
		for x in range(-2, 3):
			var key := here + Vector2i(x, z)
			if not _close.has(key) and _reach(eye, key) < CLOSE * maxf(Flora.reach, 0.8):
				_open(key)
	var budget := 1000 if all else 2
	for key: Vector2i in _close.keys():
		var sector: Dictionary = _close[key]
		if _reach(eye, key) > CLOSE * maxf(Flora.reach, 0.8) + 40.0:
			for far: Node3D in _far.get(key, []):
				far.show()
			sector.holder.queue_free()
			_close.erase(key)
			continue
		while budget > 0 and not sector.todo.is_empty():
			var job: Array = sector.todo.pop_back()
			var had: int = sector.holder.get_child_count()
			Flora.plant_buffers(sector.holder, job[0], [job[1]])
			if job[0] in ROCKS:
				for it: Node in sector.holder.get_children().slice(had):
					_stain(it)
			budget -= 1
			if sector.todo.is_empty():
				for far: Node3D in _far.get(key, []):
					far.hide()
	_follow_meadow(eye, all)


## Bushes, ferns and stumps make way for what people set down: [middle, radius]
## each. Trees and rocks stay. Asked before anybody is near enough to see it.
func clear(rounds: Array) -> void:
	for kind: String in bank.flora:
		if TREES.has(kind) or kind in ROCKS or kind in LANDMARKS:
			continue
		var cells: Dictionary = bank.flora[kind]
		for round_: Array in rounds:
			var at: Vector2 = round_[0]
			var far: float = round_[1]
			var lo := Vector2i(((at - Vector2.ONE * far) / CELL).floor())
			var hi := Vector2i(((at + Vector2.ONE * far) / CELL).floor())
			for z in range(lo.y, hi.y + 1):
				for x in range(lo.x, hi.x + 1):
					var had: PackedFloat32Array = cells.get(Vector2i(x, z), PackedFloat32Array())
					var kept := PackedFloat32Array()
					for i in range(0, had.size(), 16):
						if Vector2(had[i + 3], had[i + 11]).distance_to(at) > far:
							kept.append_array(had.slice(i, i + 16))
					if kept.size() == had.size():
						continue
					if kept.is_empty():
						cells.erase(Vector2i(x, z))
					else:
						cells[Vector2i(x, z)] = kept


static func _reach(eye: Vector3, key: Vector2i) -> float:
	return RegionLand._gap(eye, Vector3(key.x, 0, key.y) * SECTOR, SECTOR)


func _open(key: Vector2i) -> void:
	var holder := Node3D.new()
	holder.name = "Woods_%d_%d" % [key.x, key.y]
	add_child(holder)
	var todo := []
	var per := int(SECTOR / CELL)
	for z in per:
		for x in per:
			var cell := key * per + Vector2i(x, z)
			for kind: String in bank.flora:
				if kind not in LANDMARKS and bank.flora[kind].has(cell):
					todo.append([kind, bank.flora[kind][cell]])
	_close[key] = {"holder": holder, "todo": todo}


## Trunks near the walker stop them, like the village's own.
func firm(at: Vector3) -> void:
	if at.distance_squared_to(_trunk_at) < 36.0:
		return
	_trunk_at = at
	if _trunks:
		_trunks.queue_free()
	_trunks = StaticBody3D.new()
	_trunks.name = "Trunks"
	var here := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	for z in range(-1, 2):
		for x in range(-1, 2):
			for kind: String in ["oak", "maple", "pine", "birch", "willow", "crag", "boulder_c", "boulder_a", "stump", "oak_ancient", "snag", "trunk_fallen"]:
				var b: PackedFloat32Array = bank.flora.get(kind, {}).get(here + Vector2i(x, z), PackedFloat32Array())
				for i in range(0, b.size(), 16):
					var p := Vector3(b[i + 3], b[i + 7], b[i + 11])
					if p.distance_squared_to(at) > 484.0:
						continue
					var by := b[i + 5]
					var shape := CollisionShape3D.new()
					if kind == "trunk_fallen":  # long and low: a box as it lies
						var log_ := BoxShape3D.new()
						log_.size = Vector3(9.4, 1.0, 1.0) * by
						shape.shape = log_
						var lie := Basis(Vector3(b[i], b[i + 4], b[i + 8]), Vector3(b[i + 1], b[i + 5], b[i + 9]), Vector3(b[i + 2], b[i + 6], b[i + 10]))
						shape.transform = Transform3D(lie.orthonormalized(), p + lie * Vector3(0, .52, .1))
						_trunks.add_child(shape)
						continue
					var tree: bool = TREES.has(kind)
					var post := CylinderShape3D.new()
					post.radius = by * {"birch": .2, "pine": .3, "crag": 1.5, "boulder_c": 1.35, "boulder_a": .85, "stump": .45, "oak_ancient": 1.3, "snag": .5}.get(kind, .36)
					post.height = 4.0 if tree else by * {"snag": 6.0, "crag": 6.0, "boulder_c": 4.6, "boulder_a": 1.7}.get(kind, 1.4)
					shape.shape = post
					shape.position = p + Vector3.UP * (1.8 if tree else 0.0)
					_trunks.add_child(shape)
	add_child(_trunks)


# --- Meadow and crops ------------------------------------------------------------------------

func _look(habit: int, end: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if habit == 9:
		m.shader = preload("res://world/bellhaven/region/sward.gdshader")
		m.set_shader_parameter("surface_colour", Looks.COLOUR)
		m.set_shader_parameter("cover_c", land.cover_c)
		for key: String in bank.look.get("ground", {}):
			if key in ["turf", "tint_grass", "tint_heath", "layer_grass"]:
				m.set_shader_parameter(key, bank.look.ground[key])
	else:
		m.shader = preload("res://world/bellhaven/region/meadow.gdshader")
		m.set_shader_parameter("cards", preload("res://assets/bellhaven/env004/foliage.png"))
	m.set_shader_parameter("heights", land.heights_map)
	m.set_shader_parameter("ground_map", land.cover_a)
	m.set_shader_parameter("cover_b", land.cover_b)
	m.set_shader_parameter("normals", land.normals_map)
	m.set_shader_parameter("packed_normals", land.packed())
	m.set_shader_parameter("map_area", land.area4())
	var c := bank.core
	m.set_shader_parameter("core", Vector4(c.position.x, c.position.y, c.size.x, c.size.y))
	m.set_shader_parameter("habit", habit)
	for key: String in bank.look.get("meadow", {}):
		m.set_shader_parameter(key, bank.look.meadow[key])
	m.set_shader_parameter("fade_end", end)
	m.set_meta("end", end)
	return m


## One tuft of the sward: tapered blades that lean outwards. The first few bend, with three
## triangles; the rest are one each, which nobody can tell among so many.
static func _tuft(kind: String) -> ArrayMesh:
	var rule: Array = BLADES[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var lights := PackedVector2Array()  # how far up the blade, and a number of its own
	var ids := PackedInt32Array()
	for i in int(rule[0]):
		var a := rng.randf() * TAU
		var foot: Vector3 = Vector3(cos(a), 0, sin(a)) * rule[1] * sqrt(rng.randf())
		var turn := rng.randf() * TAU
		var side: Vector3 = Vector3(cos(turn), 0, sin(turn)) * rule[3] * 0.5
		var lean: Vector3 = (Vector3(-sin(turn), 0, cos(turn)) * rng.randf_range(0.15, 0.6) + foot * 0.25) * rule[2]
		var tall: float = rule[2] * rng.randf_range(0.6, 1.25)
		var own := rng.randf()
		var first := points.size()
		points.append_array([foot - side - Vector3.UP * 0.04, foot + side - Vector3.UP * 0.04, foot - side * 0.75 + lean * 0.35 + Vector3.UP * tall * 0.55,
			foot + side * 0.75 + lean * 0.35 + Vector3.UP * tall * 0.55, foot + lean + Vector3.UP * tall])
		if i >= int(rule[4]):
			for k in [3, 2]:
				points.remove_at(first + k)
		var facing: Vector3 = side.cross(Vector3.UP).normalized() * 0.6 + Vector3.UP
		for up: float in [0.0, 0.0, 0.55, 0.55, 1.0] if i < int(rule[4]) else [0.0, 0.0, 1.0]:
			normals.append(facing.normalized())
			lights.append(Vector2(up, own))
		ids.append_array([first, first + 1, first + 2])
		if i < int(rule[4]):
			ids.append_array([first + 1, first + 3, first + 2, first + 2, first + 3, first + 4])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = lights
	arrays[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _row(out: PackedFloat32Array, at: Vector3, yaw: float, by: float, tint: Vector3) -> void:
	var c := cos(yaw) * by
	var s := sin(yaw) * by
	out.append_array([c, 0, s, at.x, 0, by, 0, at.y, -s, 0, c, at.z, tint.x, tint.y, tint.z, 1.0])


func _scatter(count: int, side: float, low: float, high: float, tint: Vector3, dice: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	var out := PackedFloat32Array()
	for i in count:
		var w := rng.randf_range(-.07, .07)
		_row(out, Vector3(rng.randf() * side, 0, rng.randf() * side), rng.randf() * TAU, rng.randf_range(low, high), tint + Vector3(w, 0, -w * .6))
	return out


func _patch() -> Node3D:
	if not _spare.is_empty():
		return _spare.pop_back()
	var holder := Node3D.new()
	add_child(holder)
	for kind: String in MEADOW:
		var it := _planted(kind, _layouts[kind], _looks[kind])
		it.set_meta("kind", kind)
		holder.add_child(it)
	return holder


func _planted(piece: String, layout: PackedFloat32Array, look: Material) -> MultiMeshInstance3D:
	var items := MultiMesh.new()
	items.transform_format = MultiMesh.TRANSFORM_3D
	items.use_custom_data = true
	items.mesh = _tuft(piece) if BLADES.has(piece) else Flora.mesh(piece)
	items.instance_count = layout.size() / 16
	items.buffer = layout
	var it := MultiMeshInstance3D.new()
	it.name = piece.to_pascal_case()
	it.multimesh = items
	it.material_override = look
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it


## Patches of meadow leapfrog along with the viewer.
func _follow_meadow(eye: Vector3, all: bool) -> void:
	var most := 100 if all else 3
	var span := 80.0 * Flora.reach
	var lo := Vector2i(floori((eye.x - span) / PATCH), floori((eye.z - span) / PATCH))
	var hi := Vector2i(floori((eye.x + span) / PATCH), floori((eye.z + span) / PATCH))
	var core := Rect2(bank.core)
	for key: Vector2i in _patches.keys():
		if key.x < lo.x - 1 or key.y < lo.y - 1 or key.x > hi.x + 1 or key.y > hi.y + 1:
			_patches[key].hide()
			_spare.append(_patches[key])
			_patches.erase(key)
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var key := Vector2i(x, z)
			if _patches.has(key) or most <= 0:
				continue
			var plot := Rect2(Vector2(key) * PATCH, Vector2.ONE * PATCH)
			if core.encloses(plot) or RegionLand._gap(eye, Vector3(plot.position.x, 0, plot.position.y), PATCH) > span:
				continue
			most -= 1
			var patch := _patch()
			patch.position = Vector3(plot.position.x, 0, plot.position.y)
			patch.show()
			_patches[key] = patch
			var floor_ := INF
			var top := -INF
			for i in 9:
				var h := bank.height(plot.position.x + (i % 3) * PATCH * .5, plot.position.y + (i / 3) * PATCH * .5)
				floor_ = minf(floor_, h)
				top = maxf(top, h)
			for it: MultiMeshInstance3D in patch.get_children():
				it.custom_aabb = AABB(Vector3(-1, floor_ - 3.0, -1), Vector3(PATCH + 2, top - floor_ + 7.0, PATCH + 2))
	if _density != Flora.density or _seen != Flora.reach:
		_density = Flora.density
		_seen = Flora.reach
		for kind: String in _looks:
			_looks[kind].set_shader_parameter("fade_end", _looks[kind].get_meta("end") * _seen)
			if kind == "sward_wide":
				_looks[kind].set_shader_parameter("fade_start", MEADOW.sward[5] * 0.8 * _seen)
		for patch: Node3D in _patches.values() + _spare:
			for it: MultiMeshInstance3D in patch.get_children():
				_fit(it)


var _density := -1.0
var _seen := -1.0

func _fit(it: MultiMeshInstance3D) -> void:
	it.multimesh.visible_instance_count = ceili(it.multimesh.instance_count * Flora.density)
	it.visibility_range_end = MEADOW[it.get_meta("kind")][5] * Flora.reach + PATCH * .72


func _crops() -> void:
	for f: Array in bank.plan.get("crops", []):
		var rule: Array = CROPS[f[0]]
		var id: String = "crop_" + String(f[0])
		if not _looks.has(id):
			_looks[id] = _look(8, CROP_REACH)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(id)
			var layout := PackedFloat32Array()
			var x: float = rule[1] * .5
			while x < FIELD_TILE:
				var z: float = rule[2] * .5
				while z < FIELD_TILE:
					var w := rng.randf_range(-.06, .06)
					_row(layout, Vector3(x + rng.randf_range(-.1, .1), 0, z + rng.randf_range(-.12, .12)), rng.randf() * TAU, rule[3] * rng.randf_range(.85, 1.15), (rule[4] as Vector3) + Vector3(w, w * .5, 0))
					z += rule[2]
				x += rule[1]
			_layouts[id] = layout
		var turned := Basis(Vector3.UP, deg_to_rad(f[5]))
		var nx := ceili(f[3] / FIELD_TILE)
		var nz := ceili(f[4] / FIELD_TILE)
		for j in nz:
			for i in nx:
				var it := _planted(rule[0], _layouts[id], _looks[id])
				it.name = id.to_pascal_case()
				var at := Vector3(f[1], 0, f[2]) + turned * Vector3(-f[3] * .5 + i * FIELD_TILE, 0, -f[4] * .5 + j * FIELD_TILE)
				it.transform = Transform3D(turned, at)
				var mid := it.transform * Vector3(FIELD_TILE * .5, 0, FIELD_TILE * .5)
				var y := bank.height(mid.x, mid.z)
				it.custom_aabb = AABB(Vector3(0, y - 4.0, 0), Vector3(FIELD_TILE, 9.0, FIELD_TILE))
				it.visibility_range_end = CROP_REACH + 12.0
				add_child(it, true)
