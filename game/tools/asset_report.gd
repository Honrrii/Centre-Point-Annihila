## Asset report: every imported model under res://assets checked against
## res://pipeline/asset_budgets.json. Lists triangles per LOD level, materials,
## texture sizes, collision, and the visibility range the import policy set.
##   godot --headless --editor --import          (once, so imports are current)
##   godot --headless --script tools/asset_report.gd [-- OUTPUT.md]
## Exit code 0 when every asset is within budget, 1 otherwise.
extends SceneTree

const ROOT := "res://assets"


func _initialize() -> void:
	var rows := collect(ROOT)
	var md := to_markdown(rows)
	print(md)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var f := FileAccess.open(args[0], FileAccess.WRITE)
		f.store_string(md)
	quit(0 if rows.all(func(r: Dictionary) -> bool: return r["problems"].is_empty()) else 1)


static func collect(dir: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for path in _files(dir, ["glb", "gltf", "blend", "fbx"]):
		var packed := load(path) as PackedScene
		if packed == null:
			rows.append({"path": path, "problems": ["did not import"]})
			continue
		var root := packed.instantiate()
		rows.append(inspect(path, root))
		root.free()
	return rows


static func inspect(path: String, root: Node) -> Dictionary:
	var category := str(root.get_meta(RenderPolicy.META_CATEGORY, ""))
	var rules := RenderPolicy.category_rules(category)
	var lods: Array[int] = []  # triangles at LOD 0, 1, 2 ... summed over meshes
	var materials := {}
	var max_tex := 0
	var collision := 0
	var vis_end := -1.0
	for node in [root] + RenderPolicy._descendants(root):
		if node is CollisionShape3D:
			collision += 1
		if not node is MeshInstance3D or (node as MeshInstance3D).mesh == null:
			continue
		var mi := node as MeshInstance3D
		vis_end = mi.visibility_range_end
		var mesh := mi.mesh
		for s in mesh.get_surface_count():
			var surf := RenderingServer.mesh_get_surface(mesh.get_rid(), s)
			var tris := mesh_surface_triangles(surf)
			for level in tris.size():
				if lods.size() <= level:
					lods.append(lods[level - 1] if level > 0 else 0)
				lods[level] += tris[level]
			for level in range(tris.size(), lods.size()):  # surface with fewer LODs keeps its last
				lods[level] += tris[-1]
			var mat := mi.get_active_material(s)
			if mat:
				materials[mat.get_rid()] = mat
				for tex in _textures(mat):
					max_tex = maxi(max_tex, maxi(tex.get_width(), tex.get_height()))
	var problems: Array[String] = []
	if rules.is_empty():
		problems.append("no category (is the cpa_pipeline plugin enabled?)")
	else:
		if not lods.is_empty() and lods[0] > int(rules["max_triangles"]):
			problems.append("%d triangles > %d" % [lods[0], rules["max_triangles"]])
		if materials.size() > int(rules["max_materials"]):
			problems.append("%d materials > %d" % [materials.size(), rules["max_materials"]])
		if max_tex > int(rules["max_texture_px"]):
			problems.append("texture %d px > %d" % [max_tex, rules["max_texture_px"]])
		if not is_equal_approx(vis_end, float(rules["visibility_end_m"])):
			problems.append("visibility range %.0f m, policy says %s" % [vis_end, rules["visibility_end_m"]])
	return {"path": path, "category": category, "lods": lods, "materials": materials.size(),
		"max_texture": max_tex, "collision": collision, "visibility_end": vis_end,
		"size": RenderPolicy.visual_aabb(root).size, "problems": problems}


## Triangles at each LOD level of one RenderingServer surface (LOD 0 first).
static func mesh_surface_triangles(surf: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var index_count := int(surf.get("index_count", 0))
	if index_count == 0:
		out.append(int(surf.get("vertex_count", 0)) / 3)
		return out
	out.append(index_count / 3)
	var bytes_per_index := float((surf["index_data"] as PackedByteArray).size()) / index_count
	for lod: Dictionary in surf.get("lods", []):
		out.append(int((lod["index_data"] as PackedByteArray).size() / bytes_per_index) / 3)
	return out


static func to_markdown(rows: Array[Dictionary]) -> String:
	var lines := PackedStringArray([
		"| Asset | Category | Triangles by LOD | Materials | Largest texture | Collision shapes | Hidden beyond | Size (m) | Status |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- |"])
	for r in rows:
		if not r.has("lods"):
			lines.append("| %s | | | | | | | | %s |" % [r["path"], ", ".join(r["problems"])])
			continue
		var size: Vector3 = r["size"]
		lines.append("| %s | %s | %s | %d | %s | %d | %s | %.1f x %.1f x %.1f | %s |" % [
			r["path"].trim_prefix(ROOT + "/"), r["category"], " / ".join(r["lods"].map(func(n: int) -> String: return str(n))),
			r["materials"], ("%d px" % r["max_texture"]) if r["max_texture"] else "none (vertex colour)",
			r["collision"], ("%.0f m" % r["visibility_end"]) if r["visibility_end"] > 0 else "never",
			size.x, size.y, size.z, "OK" if r["problems"].is_empty() else ", ".join(r["problems"])])
	return "\n".join(lines)


static func _textures(mat: Material) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	if mat is BaseMaterial3D:
		for p in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ROUGHNESS,
				BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_EMISSION, BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION]:
			var t := (mat as BaseMaterial3D).get_texture(p)
			if t:
				out.append(t)
	elif mat is ShaderMaterial:
		for u in (mat as ShaderMaterial).shader.get_shader_uniform_list():
			var v: Variant = (mat as ShaderMaterial).get_shader_parameter(u["name"])
			if v is Texture2D:
				out.append(v)
	return out


static func _files(dir: String, exts: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() in exts:
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d), exts))
	return out
