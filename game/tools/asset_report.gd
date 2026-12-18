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
		rows.append_array(inspect_asset(path, root))
		root.free()
	return rows


## One row per asset, or one per group for a kit or library listed under
## "assets" in the budget file. Over-budget groups of approved art are listed
## as notes, not problems: they need review, not an automatic fix.
static func inspect_asset(path: String, root: Node) -> Array[Dictionary]:
	var entry := RenderPolicy.asset_entry(path)
	if not entry.has("groups") or entry.get("kind", "asset") == "asset":
		var row := inspect(path, [root], str(root.get_meta(RenderPolicy.META_CATEGORY, "")),
			bool(entry.get("apply_ranges", true)))
		return [_approve(row, entry)]
	var by_group := {}
	for piece in RenderPolicy.pieces_of(root):
		var group := str(piece.get_meta(RenderPolicy.META_GROUP, RenderPolicy.group_of(piece.name, entry)))
		if not by_group.has(group):
			by_group[group] = []
		by_group[group].append(piece)
	var placed := _placements(str(entry.get("instances", "")))
	var rows: Array[Dictionary] = []
	for group: String in entry["groups"]:
		if not by_group.has(group):
			rows.append({"path": "%s : %s" % [path, group], "problems": ["no pieces found for this group"]})
			continue
		var pieces: Array[Node] = []
		pieces.assign(by_group[group])
		var category := str(pieces[0].get_meta(RenderPolicy.META_CATEGORY, entry["groups"][group]["category"]))
		var row := inspect("%s : %s" % [path, group], pieces, category, bool(entry.get("apply_ranges", true)))
		row["pieces"] = pieces.size()
		if placed.has(group):
			row["placed"] = placed[group]
		rows.append(_approve(row, entry))
	return rows


static func _approve(row: Dictionary, entry: Dictionary) -> Dictionary:
	row["notes"] = [] as Array[String]
	if entry.has("approved") and row.has("lods"):
		var keep: Array[String] = []
		for p: String in row["problems"]:
			if p.contains(">"):
				row["notes"].append(p)
			else:
				keep.append(p)
		row["problems"] = keep
		row["approved"] = str(entry["approved"])
	return row


## How many times each library piece is placed (grove.json style:
## {"PieceName": [[x, y, z, scale, yaw], ...]}).
static func _placements(json_path: String) -> Dictionary:
	if json_path == "" or not FileAccess.file_exists(json_path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	var out := {}
	if data is Dictionary:
		for key: String in data:
			out[key] = (data[key] as Array).size()
	return out


static func inspect(path: String, roots: Array[Node], category: String, ranges_expected := true) -> Dictionary:
	var rules := RenderPolicy.category_rules(category)
	var nodes: Array[Node] = []
	for r in roots:
		nodes.append(r)
		nodes.append_array(RenderPolicy._descendants(r))
	var lods: Array[int] = []  # triangles at LOD 0, 1, 2 ... summed over meshes
	var materials := {}
	var max_tex := 0
	var collision := 0
	var vis_end := -1.0
	var manual_lods := 0
	var surfaces: Array = []  # triangles per LOD level, one list per surface
	for node in nodes:
		if node is CollisionShape3D:
			collision += 1
		if not node is MeshInstance3D or (node as MeshInstance3D).mesh == null:
			continue
		var mi := node as MeshInstance3D
		var authored := RenderPolicy.lod_level(mi.name)
		if authored != -2:
			manual_lods += 1
			if authored != 0:
				continue  # budgets count LOD0; the other levels are listed by count
		else:
			vis_end = mi.visibility_range_end
		var mesh := mi.mesh
		for s in mesh.get_surface_count():
			var surf := RenderingServer.mesh_get_surface(mesh.get_rid(), s)
			surfaces.append(mesh_surface_triangles(surf))
			var mat := mi.get_active_material(s)
			if mat:
				materials[mat.get_rid()] = mat
				for tex in _textures(mat):
					max_tex = maxi(max_tex, maxi(tex.get_width(), tex.get_height()))
	# A surface with fewer LOD levels than another keeps drawing its last one.
	var levels := 0
	for tris: Array[int] in surfaces:
		levels = maxi(levels, tris.size())
	for level in levels:
		var total := 0
		for tris: Array[int] in surfaces:
			total += tris[mini(level, tris.size() - 1)]
		lods.append(total)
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
		var expected := float(rules["visibility_end_m"]) if ranges_expected else 0.0
		if vis_end >= 0.0 and not is_equal_approx(vis_end, expected):
			problems.append("visibility range %.0f m, policy says %s" % [vis_end, expected])
	var size := AABB()
	for i in roots.size():
		var box := RenderPolicy._transform_to(roots[i], roots[i].get_parent()) * RenderPolicy.visual_aabb(roots[i]) \
			if roots[i] is Node3D and roots[i].get_parent() != null else RenderPolicy.visual_aabb(roots[i])
		size = box if i == 0 else size.merge(box)
	return {"path": path, "category": category, "lods": lods, "materials": materials.size(),
		"max_texture": max_tex, "collision": collision, "visibility_end": vis_end, "manual_lods": manual_lods,
		"size": size.size, "problems": problems}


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
		"| Asset | Category | Triangles by LOD | Placed | Materials | Largest texture | Collision shapes | Hidden beyond | Size (m) | Status |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"])
	for r in rows:
		if not r.has("lods"):
			lines.append("| %s | | | | | | | | | %s |" % [r["path"].trim_prefix(ROOT + "/"), ", ".join(r["problems"])])
			continue
		var size: Vector3 = r["size"]
		var lod_text := " / ".join(r["lods"].map(func(n: int) -> String: return str(n)))
		if r.get("manual_lods", 0) > 0:
			lod_text += " (authored LOD set)"
		var placed := ""
		if r.has("placed") and not r["lods"].is_empty():
			placed = "%d (%d tris)" % [r["placed"], r["placed"] * int(r["lods"][0])]
		var status := "OK"
		if not r["problems"].is_empty():
			status = ", ".join(r["problems"])
		elif not r.get("notes", []).is_empty():
			status = "Over budget, approved art: %s. Review before reuse" % ", ".join(r["notes"])
		lines.append("| %s | %s | %s | %s | %d | %s | %d | %s | %.1f x %.1f x %.1f | %s |" % [
			r["path"].trim_prefix(ROOT + "/"), r["category"], lod_text, placed,
			r["materials"], ("%d px" % r["max_texture"]) if r["max_texture"] else "none (vertex colour)",
			r["collision"], ("%.0f m" % r["visibility_end"]) if r["visibility_end"] > 0 else "never",
			size.x, size.y, size.z, status])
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
