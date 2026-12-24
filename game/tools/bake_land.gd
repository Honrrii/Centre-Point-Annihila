## Packs the work folder of pipeline/lands into one land's bank and its own kit.
##
##   godot --headless --path game --script tools/run_tool.gd -- res://tools/bake_land.gd aster_quay [/tmp/lands]
##
## Writes world/lands/<id>/land.res and, if the land has pieces of its own,
## assets/lands/<id>/<mesh>.res with kit.json. See docs/lands.md.
extends Node

const CELL := 64.0
const PLANT_CELL := 32.0

var id := ""
var work := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	id = args[1]
	work = (args[2] if args.size() > 2 else "/tmp/lands") + "/" + id
	var own := "res://assets/lands/" + id
	if FileAccess.file_exists(work + "/region_kit.glb"):
		_kit(own)
	_land(own)
	get_tree().quit()


func _kit(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for old in DirAccess.get_files_at(out):
		if old.get_extension() == "res":
			DirAccess.remove_absolute(ProjectSettings.globalize_path(out + "/" + old))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	assert(doc.append_from_file(work + "/region_kit.glb", state) == OK)
	var bytes := 0
	var looks := {"painted": preload("res://world/bellhaven/env004/painted.tres"), "foliage": preload("res://world/bellhaven/env004/foliage.tres")}
	for m in state.get_meshes():
		var source: ImporterMesh = m.mesh
		var mesh := ArrayMesh.new()
		for s in source.get_surface_count():
			var arrays := source.get_surface_arrays(s)
			arrays[Mesh.ARRAY_TANGENT] = null
			var tool := SurfaceTool.new()
			tool.create_from_arrays(arrays)
			tool.optimize_indices_for_cache()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			var leaf := source.get_surface_material(s) != null and source.get_surface_material(s).resource_name.contains("foliage")
			mesh.surface_set_material(s, looks.foliage if leaf else looks.painted)
		var name_ := source.resource_name if source.resource_name else String(m.resource_name)
		name_ = name_.trim_prefix("region_kit_")
		mesh.resource_name = name_
		var path := "%s/%s.res" % [out, name_]
		assert(ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS) == OK)
		bytes += FileAccess.get_file_as_bytes(path).size()
	DirAccess.copy_absolute(work + "/kit.json", ProjectSettings.globalize_path(out + "/kit.json"))
	print("%s kit: %d meshes, %.1f MB" % [id, state.get_meshes().size(), bytes / 1e6])


func _land(own: String) -> void:
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(work + "/places.json"))
	var bank := RegionBank.new()
	var r: Array = places.region
	bank.area = Rect2i(r[0], r[2], r[1] - r[0], r[3] - r[2])
	bank.core = Rect2i(100000, 100000, 0, 0)
	bank.heights = FileAccess.get_file_as_bytes(work + "/heights.bin").to_float32_array()
	bank.normals = Image.load_from_file(work + "/normals.png")
	bank.cover_a = Image.load_from_file(work + "/cover_a.png")
	bank.cover_b = Image.load_from_file(work + "/cover_b.png")
	for map in [bank.normals, bank.cover_a]:
		map.generate_mipmaps()
	bank.shore = Image.load_from_file(work + "/shore.png")
	bank.far_heights = FileAccess.get_file_as_bytes(work + "/far.bin").to_float32_array()
	bank.far_grid = Vector4(places.far[0], places.far[1], places.far[2], places.far[3])
	for b: Dictionary in places.buildings:
		bank.buildings.append([b.piece, _at(b.at[0], b.at[1], b.at[2], b.yaw, b.by), b.district])
	for p: Array in places.props:
		var cells: Dictionary = bank.props.get_or_add(p[0], {})
		(cells.get_or_add(Vector2i(floori(p[1] / CELL), floori(p[3] / CELL)), []) as Array).append(_at(p[1], p[2], p[3], p[4], p[5], p[6], p[7]))
	for kind: String in places.flora:
		var all := FileAccess.get_file_as_bytes(work + "/flora_%s.bin" % kind).to_float32_array()
		var cells := {}
		for i in range(0, all.size(), 16):
			var key := Vector2i(floori(all[i + 3] / PLANT_CELL), floori(all[i + 11] / PLANT_CELL))
			if not cells.has(key):
				cells[key] = PackedFloat32Array()
			cells[key].append_array(all.slice(i, i + 16))
		bank.flora[kind] = cells
	bank.plan = places.plan
	bank.look = _colours(places.look)
	for key in ["fresh", "shore", "level", "forest", "road", "building"]:
		bank.habitat[key] = Image.create_from_data((r[1] - r[0]) / 4 + 1, (r[3] - r[2]) / 4 + 1, false, Image.FORMAT_RH, FileAccess.get_file_as_bytes(work + "/habitat_%s.bin" % key))
	if FileAccess.file_exists(own + "/kit.json"):
		bank.own_kit = own
	var out := "res://world/lands/%s/land.res" % id
	assert(ResourceSaver.save(bank, out, ResourceSaver.FLAG_COMPRESS) == OK)
	print("%s: %.1f MB" % [id, FileAccess.get_file_as_bytes(out).size() / 1e6])


## Words that start with # are colours; lists of numbers become vectors.
func _colours(from: Variant) -> Variant:
	if from is String and from.begins_with("#"):
		return Color(from)
	if from is Dictionary:
		var out := {}
		for key: String in from:
			out[key] = _colours(from[key])
		return out
	if from is Array:
		if from.all(func(v: Variant) -> bool: return v is float):
			match from.size():
				2: return Vector2(from[0], from[1])
				3: return Vector3(from[0], from[1], from[2])
				4: return Vector4(from[0], from[1], from[2], from[3])
		return from.map(_colours)
	return from


func _at(x: float, y: float, z: float, yaw: float, by := 1.0, tilt := 0.0, pitch := 0.0) -> Transform3D:
	return Transform3D((Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, deg_to_rad(tilt)) * Basis(Vector3.RIGHT, deg_to_rad(pitch))).scaled_local(Vector3.ONE * by), Vector3(x, y, z))
