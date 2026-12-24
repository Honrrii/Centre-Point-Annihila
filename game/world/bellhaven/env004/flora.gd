## Places plants and stones from plant_kit.glb in cells the camera can skip.
##
## grove.gd (the village's own trees), north_road.gd and village.gd (baked
## scatter) all plant through here, so wind, detail levels, draw distance and
## the quality setting work the same everywhere.
class_name Flora

const GROUP := &"env004_flora"
## kind -> [pieces from near to far, distance each one hands over at, casts shadows]
const KINDS := {
	"oak": [["oak_LOD0", "oak_LOD1", "oak_LOD2"], [36.0, 84.0, 420.0], true],
	"maple": [["maple_LOD0", "maple_LOD1", "maple_LOD2"], [36.0, 84.0, 420.0], true],
	"birch": [["birch_LOD0", "birch_LOD1", "birch_LOD2"], [36.0, 84.0, 420.0], true],
	"pine": [["pine_LOD0", "pine_LOD1", "pine_LOD2"], [42.0, 90.0, 420.0], true],
	"willow": [["willow_LOD0", "willow_LOD1"], [44.0, 300.0], true],
	"far_oak": [["oak_LOD2"], [0.0], false],
	"far_maple": [["maple_LOD2"], [0.0], false],
	"far_pine": [["pine_LOD2"], [0.0], false],
	"bell_tree": [["bell_tree"], [220.0], true],
	"oak_ancient": [["oak_ancient_LOD0", "oak_ancient_LOD1", "oak_ancient_LOD2"], [48.0, 120.0, 420.0], true],
	"snag": [["snag"], [150.0], true],
	"trunk_fallen": [["trunk_fallen"], [130.0], true],
	"sapling_maple": [["sapling_maple"], [80.0], true],
	"sapling_birch": [["sapling_birch"], [80.0], true],
	"fern_great": [["fern_great"], [64.0], false],
	"bracken": [["bracken"], [52.0], false],
	"roots": [["roots"], [40.0], false],
	"branches": [["branches"], [34.0], false],
	"stones_moss": [["stones_moss"], [60.0], true],
	"path_stones": [["path_stones"], [60.0], false],
	"grass_tuft": [["grass_tuft"], [34.0], false],
	"grass_tall": [["grass_tall"], [44.0], false],
	"clover": [["clover"], [26.0], false],
	"herb_white": [["herb_white"], [46.0], false],
	"herb_violet": [["herb_violet"], [46.0], false],
	"herb_gold": [["herb_gold"], [46.0], false],
	"fern": [["fern"], [52.0], false],
	"reeds": [["reeds"], [70.0], false],
	"fallen_leaves": [["fallen_leaves"], [30.0], false],
	"shrub_green": [["shrub_green"], [100.0], true],
	"shrub_blossom": [["shrub_blossom"], [100.0], true],
	"shrub_ember": [["shrub_ember"], [100.0], true],
	"boulder_a": [["boulder_a"], [170.0], true],
	"boulder_b": [["boulder_b"], [130.0], true],
	"boulder_c": [["boulder_c"], [220.0], true],
	"crag": [["crag"], [320.0], true],
	"gold_vein": [["gold_vein"], [140.0], true],
	"mushrooms": [["mushrooms"], [60.0], true],
	"stump": [["stump"], [70.0], true],
	"hollow_log": [["hollow_log"], [80.0], true],
	"bell_lily": [["bell_lily"], [60.0], false],
	"horn_fern": [["horn_fern"], [60.0], false],
	"crystals": [["crystals"], [140.0], true],
	"coral": [["coral"], [40.0], false],
}
## Small plants thinned out by the quality setting.
const THIN := ["grass_tuft", "grass_tall", "clover", "herb_white", "herb_violet", "herb_gold", "fern", "fallen_leaves"]

## Cell size in metres. Dense kinds get small cells, so culling and detail levels
## follow the camera closely; sparse kinds share a draw over a wider patch.
static func cell_of(kind: String) -> float:
	if kind.begins_with("far_"):
		return 420.0
	if kind in THIN:
		return 24.0
	return 40.0 if KINDS[kind][0].size() > 1 else 64.0


static var density := 1.0
static var reach := 1.0
static var _meshes := {}
static var _fading := {}


## A kit mesh with the ENV-004 materials on its surfaces.
static func mesh(piece: String, fade_end := 0.0) -> Mesh:
	if _meshes.is_empty():
		for from: PackedScene in [preload("res://assets/bellhaven/env004/plant_kit.glb"), preload("res://assets/bellhaven/env004/forest_kit.glb")]:
			var kit := from.instantiate()
			for child in kit.get_children():
				if child is MeshInstance3D:
					_meshes[String(child.name)] = child.mesh
			kit.free()
	var m: Mesh = _meshes.get(piece)
	if m == null:
		push_error("No plant kit has a piece " + piece)
		return null
	for i in m.get_surface_count():
		var leaf := m.surface_get_material(i).resource_name.contains("foliage") or m.surface_get_material(i).resource_path.contains("foliage") or m.surface_get_material(i).has_meta("foliage")
		m.surface_set_material(i, _leaves(fade_end) if leaf else preload("res://world/bellhaven/env004/painted.tres"))
	return m


static func _leaves(fade_end: float) -> ShaderMaterial:
	if fade_end <= 0.0:
		return preload("res://world/bellhaven/env004/foliage.tres")
	if not _fading.has(fade_end):
		var m: ShaderMaterial = preload("res://world/bellhaven/env004/foliage.tres").duplicate()
		m.set_shader_parameter("fade_end", fade_end * reach)
		m.set_meta("foliage", true)
		_fading[fade_end] = m
	return _fading[fade_end]


## Let go of shared meshes and materials (call when the village unloads).
static func release() -> void:
	_meshes.clear()
	_fading.clear()


## Plants a list of transforms, joined with any ready-made buffers of the same
## kind so each cell stays one draw. Returns the batches it made.
static func plant(parent: Node3D, kind: String, places: Array, baked: Array = []) -> Array[GeometryInstance3D]:
	var cell := cell_of(kind)
	var cells := {}
	for buffer: PackedFloat32Array in baked:
		cells[Vector2i(floori(buffer[3] / cell), floori(buffer[11] / cell))] = buffer.duplicate()
	for t: Transform3D in places:
		var key := Vector2i(floori(t.origin.x / cell), floori(t.origin.z / cell))
		if not cells.has(key):
			cells[key] = PackedFloat32Array()
		var b := t.basis
		var wobble := fposmod(t.origin.x * 7.13 + t.origin.z * 3.71, 1.0) * 0.14 - 0.07
		cells[key].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y,
			b.x.z, b.y.z, b.z.z, t.origin.z, 0.5 + wobble, 0.5, 0.5 - wobble * 0.6, 1.0]))
	return plant_buffers(parent, kind, cells.values())


## Plants ready-made MultiMesh buffers, one per cell.
static func plant_buffers(parent: Node3D, kind: String, buffers: Array) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	var rule: Array = KINDS[kind]
	for buffer: PackedFloat32Array in buffers:
		var from := 0.0
		for level in rule[0].size():
			var to: float = rule[1][level]
			var small: bool = kind in THIN
			var items := MultiMesh.new()
			items.transform_format = MultiMesh.TRANSFORM_3D
			items.use_custom_data = true
			items.mesh = mesh(rule[0][level], to if small else 0.0)
			items.instance_count = buffer.size() / 16
			items.buffer = buffer
			var batch := MultiMeshInstance3D.new()
			batch.name = "%s_%d_%d" % [rule[0][level], parent.get_child_count(), level]
			batch.multimesh = items
			batch.set_meta("range", Vector3(from, to, cell_of(kind) * 0.72 if small else 0.0))
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if rule[2] and level < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.add_to_group(GROUP)
			fit(batch)
			parent.add_child(batch)
			out.append(batch)
			from = to
	return out


## Applies the quality setting to one batch. Its "range" is where it starts and
## ends, plus slack for thinned plants, whose cells are measured from the middle.
static func fit(batch: MultiMeshInstance3D) -> void:
	var r: Vector3 = batch.get_meta("range")
	batch.visibility_range_begin = r.x * reach
	batch.visibility_range_end = r.y * reach + r.z if r.y > 0.0 else 0.0
	batch.multimesh.visible_instance_count = ceili(batch.multimesh.instance_count * density) if r.z > 0.0 else -1


static func set_quality(tree: SceneTree, new_density: float, new_reach: float) -> void:
	density = new_density
	reach = new_reach
	for end: float in _fading:
		_fading[end].set_shader_parameter("fade_end", end * reach)
	for batch in tree.get_nodes_in_group(GROUP):
		fit(batch)
