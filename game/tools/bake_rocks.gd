## Packs the rock pieces of pipeline/region/rock_kit.py: one mesh each, thinner with
## distance by itself, and a coarse one to stand on.
##   run_tool.gd -- res://tools/bake_rocks.gd <work folder>
extends Node

const OUT := "res://assets/bellhaven/region/rocks/"


func _ready() -> void:
	var work := OS.get_cmdline_user_args()[1]
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(work + "/rocks.json"))
	var blob := FileAccess.get_file_as_bytes(work + "/rocks.bin")
	for id: String in head:
		var h: Dictionary = head[id]
		var at := int(h.at)
		var points := blob.slice(at, at + int(h.points) * 12).to_vector3_array()
		at += int(h.points) * 12
		var ids := blob.slice(at, at + int(h.faces) * 12).to_int32_array()
		at += int(h.faces) * 12
		var stand := blob.slice(at, at + int(h.solid_points) * 12).to_vector3_array()
		at += int(h.solid_points) * 12
		var stand_ids := blob.slice(at, at + int(h.solid_faces) * 12).to_int32_array()
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in points:
			tool.set_smooth_group(0)
			tool.add_vertex(p)
		for i in ids:
			tool.add_index(i)
		tool.generate_normals()
		tool.optimize_indices_for_cache()
		var mesh := ImporterMesh.new()
		mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
		mesh.generate_lods(40.0, 0.0, [])
		var made := mesh.get_mesh()
		made.resource_name = id
		assert(ResourceSaver.save(made, OUT + id + ".res", ResourceSaver.FLAG_COMPRESS) == OK)
		var faces := PackedVector3Array()
		for i in stand_ids:
			faces.append(stand[i])
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		assert(ResourceSaver.save(shape, OUT + id + "_solid.res", ResourceSaver.FLAG_COMPRESS) == OK)
		print("%s: %d triangles, %d steps of detail" % [id, ids.size() / 3, mesh.get_surface_lod_count(0)])
	get_tree().quit()
