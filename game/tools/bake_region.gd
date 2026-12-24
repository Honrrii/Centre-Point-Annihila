## Packs the work folder of pipeline/region into game resources.
##
##   godot --headless --path game --script tools/run_tool.gd -- res://tools/bake_region.gd /tmp/region [kit|land]
##
## Writes assets/bellhaven/region/kit/<mesh>.res (compressed meshes, loaded one by
## one as the player nears them) and world/bellhaven/region/baked/region.res.
extends Node

const KIT_OUT := "res://assets/bellhaven/region/kit/"
const BANK_OUT := "res://world/bellhaven/region/baked/region.res"
const CELL := 64.0
const PLANT_CELL := 32.0
## Built where they stand or used once: these get their own node, like buildings.
const SINGLE := ["grand_bridge", "stair_market", "stair_scholars", "stair_bell", "cog", "sky_ring", "far_town"]

var work := "/tmp/region"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		work = args[1]
	var only := args[2] if args.size() > 2 else ""
	if only != "land":
		_kit()
	if only != "kit":
		_land()
	get_tree().quit()


func _kit() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(KIT_OUT))
	for old in DirAccess.get_files_at(KIT_OUT):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(KIT_OUT + old))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	assert(doc.append_from_file(work + "/region_kit.glb", state) == OK)
	var bytes := 0
	var count := 0
	for m in state.get_meshes():
		var source: ImporterMesh = m.mesh
		var arrays := source.get_surface_arrays(0)
		arrays[Mesh.ARRAY_TANGENT] = null
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.optimize_indices_for_cache()
		arrays = tool.commit_to_arrays()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		var id := source.resource_name if source.resource_name else String(m.resource_name)
		id = id.trim_prefix("region_kit_")
		mesh.resource_name = id
		var path := KIT_OUT + id + ".res"
		assert(ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS) == OK)
		bytes += FileAccess.get_file_as_bytes(path).size()
		count += 1
	print("kit: %d meshes, %.1f MB" % [count, bytes / 1e6])


func _land() -> void:
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(work + "/places.json"))
	var bank := RegionBank.new()
	var r: Array = places.region
	bank.area = Rect2i(r[0], r[2], r[1] - r[0], r[3] - r[2])
	var c: Array = places.core
	bank.core = Rect2i(c[0], c[2], c[1] - c[0], c[3] - c[2])
	bank.heights = FileAccess.get_file_as_bytes(work + "/heights.bin").to_float32_array()
	if FileAccess.file_exists(work + "/normals.bin"):
		bank.normals = Image.create_from_data(bank.area.size.x + 1, bank.area.size.y + 1, false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes(work + "/normals.bin"))
	bank.cover_a = Image.load_from_file(work + "/cover_a.png")
	bank.cover_b = Image.load_from_file(work + "/cover_b.png")
	else:  # a land shaped before there were finer maps
		bank.normals = Image.load_from_file(work + "/normals.png")
	if FileAccess.file_exists(work + "/cover_c.png"):
		bank.cover_c = Image.load_from_file(work + "/cover_c.png")
	for map in [bank.normals, bank.cover_a, bank.cover_c].filter(func(m: Image) -> bool: return m != null):
		map.generate_mipmaps()
	bank.far_heights = FileAccess.get_file_as_bytes(work + "/far.bin").to_float32_array()
	if FileAccess.file_exists(work + "/far_normals.png"):
		bank.far_normals = Image.load_from_file(work + "/far_normals.png")
		bank.far_normals.generate_mipmaps()
	bank.far_grid = Vector4(places.far[0], places.far[1], places.far[2], places.far[3])
	for b: Dictionary in places.buildings:
		bank.buildings.append([b.piece, _at(b.at[0], b.at[1], b.at[2], b.yaw, 1.0, 0.0), b.district])
	for p: Array in places.props:
		var t := _at(p[1], p[2], p[3], p[4], p[5], p[6], p[7] if p.size() > 7 else 0.0)
		if p[0] == "terrace_wall":  # stretched a touch to meet its neighbours
			t.basis = Basis(Vector3.UP, deg_to_rad(p[4])).scaled_local(Vector3(p[5], 1, 1))
		if p[0] in SINGLE:
			bank.buildings.append([p[0], t, "land"])
			continue
		var cells: Dictionary = bank.props.get_or_add(p[0], {})
		(cells.get_or_add(Vector2i(floori(p[1] / CELL), floori(p[3] / CELL)), []) as Array).append(t)
	for kind: String in places.flora:
		var all := FileAccess.get_file_as_bytes(work + "/flora_%s.bin" % kind).to_float32_array()
		var cells := {}
		for i in range(0, all.size(), 16):
			var key := Vector2i(floori(all[i + 3] / PLANT_CELL), floori(all[i + 11] / PLANT_CELL))
			if not cells.has(key):
				cells[key] = PackedFloat32Array()
			cells[key].append_array(all.slice(i, i + 16))
		bank.flora[kind] = cells
	for key in ["roads", "stream", "pond", "quay", "boats", "crops", "falls", "water", "rivers", "tarns", "beyond", "ford", "lake_end"]:
		bank.plan[key] = places[key]
	for key in ["fresh", "shore", "level", "forest", "road", "building"]:
		bank.habitat[key] = Image.create_from_data((r[1] - r[0]) / 4 + 1, (r[3] - r[2]) / 4 + 1, false, Image.FORMAT_RH, FileAccess.get_file_as_bytes(work + "/habitat_%s.bin" % key))
	bank.plan["far_woods"] = {}
	for kind: String in places.far_woods:
		bank.plan.far_woods[kind] = FileAccess.get_file_as_bytes(work + "/far_%s.bin" % kind).to_float32_array()
	bank.shore = Image.load_from_file(work + "/shore.png")
	bank.kit = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bellhaven/region/region_kit.json"))
	assert(ResourceSaver.save(bank, BANK_OUT, ResourceSaver.FLAG_COMPRESS) == OK)
	print("land: %.1f MB" % (FileAccess.get_file_as_bytes(BANK_OUT).size() / 1e6))


func _at(x: float, y: float, z: float, yaw: float, by: float, tilt: float, pitch := 0.0) -> Transform3D:
	return Transform3D((Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, deg_to_rad(tilt)) * Basis(Vector3.RIGHT, deg_to_rad(pitch))).scaled_local(Vector3.ONE * by), Vector3(x, y, z))
