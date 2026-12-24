## Shared rules for how an asset renders at a distance, from one budget file
## (res://pipeline/asset_budgets.json). The import plugin applies them to every
## imported model; scatter and other generated content can call apply() too,
## so the same distances hold everywhere without per-asset setup.
##
## Three ways an asset gets its category, first match wins:
##   1. The "cpa/category" option in Godot's Import dock (anything but auto).
##   2. Its entry under "assets" in the budget file. An entry can split a kit
##      (several pieces in one .glb, like Petra's market_art.glb) into groups
##      with a category each, and can turn distance culling off for approved
##      art until it has been compared and reviewed ("apply_ranges": false).
##   3. glTF extras written by pipeline/blender/cpa_asset.py, else its size.
## Pieces named <name>_LOD0, _LOD1 ... and <name>_Impostor switch by distance
## whatever the category came from (see apply_manual_lods).
class_name RenderPolicy
extends RefCounted

const BUDGETS_PATH := "res://pipeline/asset_budgets.json"
const META_CATEGORY := &"cpa_category"
const META_GROUP := &"cpa_group"
const META_LOD := &"cpa_lod"  # 0, 1, 2 ... or -1 for an impostor
const DEFAULT_LOD_SWITCH := [30.0, 90.0]
const LOD_MARGIN_FRACTION := 0.1
const AUTHORED_LOD_BIAS := 100.0
const IMPOSTOR_DIR := "res://assets/impostors"
const IMPOSTOR_SHADER := "res://pipeline/impostor.gdshader"

static var _budgets: Dictionary = {}
static var _lod_regex: RegEx


static func budgets() -> Dictionary:
	if _budgets.is_empty():
		var text := FileAccess.get_file_as_string(BUDGETS_PATH)
		var parsed: Variant = JSON.parse_string(text)
		assert(parsed is Dictionary, "cannot read " + BUDGETS_PATH)
		_budgets = parsed
	return _budgets


static func category_rules(category: String) -> Dictionary:
	return budgets()["categories"].get(category, {})


## The budget file's entry for an asset, matched on the file name without
## extension (the importer names the scene root after the file).
static func asset_entry(path_or_name: String) -> Dictionary:
	var stem := path_or_name.get_file().get_basename()
	for key: String in budgets().get("assets", {}):
		if key.get_file().get_basename() == stem:
			var entry: Dictionary = budgets()["assets"][key]
			entry["path"] = key
			return entry
	return {}


## The category an asset declares (glTF extras from cpa_asset.py export), or
## one inferred from its size.
static func category_for(root: Node) -> String:
	for node: Node in [root] + _descendants(root):
		var extras: Variant = node.get_meta(&"extras") if node.has_meta(&"extras") else null
		if extras is Dictionary and extras.has("cpa_category"):
			return str(extras["cpa_category"])
	var extent := visual_aabb(root).get_longest_axis_size()
	for rule: Dictionary in budgets()["infer_by_size"]:
		if extent <= float(rule["max_extent_m"]):
			return str(rule["category"])
	return "building"


## Everything the import plugin does to one imported scene. chosen is the
## Import dock option ("auto" or a category). Returns meshes changed.
static func apply_asset(root: Node, chosen := "auto") -> int:
	var changed := 0
	var entry := asset_entry(root.name)
	if entry.is_empty():
		# A mesh named like its file has taken the name, and the root got a number.
		var plain := String(root.name).rstrip("0123456789")
		if root.has_node(plain) or root.find_child(plain, true, false):
			entry = asset_entry(plain)
	if chosen not in ["", "auto", "<null>"]:
		changed = apply(root, chosen)
	elif entry.has("groups"):
		changed = apply_groups(root, entry)
	else:
		changed = apply(root, category_for(root))
	attach_impostor(root, entry)
	apply_manual_lods(root)
	return changed


## Split a kit into its groups. Each top-level piece gets the category of the
## group that lists it; a group with "pieces": "*" takes every piece no other
## group lists. Distance culling is applied only when the entry allows it.
static func apply_groups(root: Node, entry: Dictionary) -> int:
	var ranges := bool(entry.get("apply_ranges", true))
	var changed := 0
	var first_category := ""
	for piece in pieces_of(root):
		var group := group_of(piece.name, entry)
		var category := str(entry["groups"][group]["category"]) if group != "" else category_for(piece)
		piece.set_meta(META_GROUP, group if group != "" else str(piece.name))
		piece.set_meta(META_CATEGORY, category)
		if first_category == "":
			first_category = category
		if ranges:
			changed += apply(piece, category)
	root.set_meta(META_CATEGORY, first_category if entry["groups"].size() == 1 else "kit")
	return changed


## Top-level pieces of an imported scene (the root itself for a single mesh).
static func pieces_of(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	for child in root.get_children():
		if child is Node3D:
			out.append(child)
	if out.is_empty():
		out.append(root)
	return out


static func group_of(piece_name: String, entry: Dictionary) -> String:
	var wildcard := ""
	var base := lod_base_name(piece_name)
	for group: String in entry["groups"]:
		var pieces: Variant = entry["groups"][group]["pieces"]
		if pieces is String and pieces == "*":
			wildcard = group
		elif pieces is Array and (piece_name in pieces or base in pieces):
			return group
	return wildcard


## Apply the category's visibility range and LOD bias to every mesh under root.
## Returns the number of meshes changed.
static func apply(root: Node, category: String) -> int:
	var rules := category_rules(category)
	if rules.is_empty():
		push_warning("RenderPolicy: unknown category '%s' on %s" % [category, root.name])
		return 0
	root.set_meta(META_CATEGORY, category)
	var changed := 0
	for node in [root] + _descendants(root):
		if node is GeometryInstance3D:
			var g := node as GeometryInstance3D
			g.visibility_range_end = float(rules["visibility_end_m"])
			g.visibility_range_end_margin = float(rules["visibility_margin_m"])
			# Disabled = instant switch with hysteresis: cheapest, no transparency pass.
			g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			g.lod_bias = float(rules["lod_bias"])
			changed += 1
	return changed


# --- Manual LODs and impostors ---------------------------------------------

## "Cottage_LOD1" -> "Cottage"; names without a LOD suffix come back unchanged.
static func lod_base_name(node_name: String) -> String:
	var m := _lod_match(node_name)
	return m.get_string(1) if m else node_name


## 0, 1, 2 ... for _LOD0, _LOD1 ..., -1 for _Impostor, -2 for anything else.
static func lod_level(node_name: String) -> int:
	var m := _lod_match(node_name)
	if m == null:
		return -2
	return -1 if m.get_string(2).to_lower() == "impostor" else int(m.get_string(3))


static func _lod_match(node_name: String) -> RegExMatch:
	if _lod_regex == null:
		_lod_regex = RegEx.create_from_string("(?i)^(.+?)[_-](impostor|lod(\\d+))$")
	return _lod_regex.search(node_name)


## Distance switching for authored LOD sets. Siblings sharing a base name form
## one set; with distances [d1, d2] LOD0 shows to d1, LOD1 from d1 to d2 and
## the last level (an impostor if there is one) from there to the category's
## visibility end (never, if 0). Returns the number of sets found.
static func apply_manual_lods(root: Node) -> int:
	var sets := {}  # "parent path|base" -> {level: GeometryInstance3D}
	for node in [root] + _descendants(root):
		if not node is GeometryInstance3D:
			continue
		var level := lod_level(node.name)
		if level == -2:
			continue
		var key := "%s|%s" % [root.get_path_to(node.get_parent()), lod_base_name(node.name).to_lower()]
		if not sets.has(key):
			sets[key] = {}
		sets[key][level] = node
	for key: String in sets:
		var levels: Dictionary = sets[key]
		var order: Array = levels.keys().filter(func(l: int) -> bool: return l >= 0)
		order.sort()
		if levels.has(-1):
			order.append(-1)
		var any: GeometryInstance3D = levels[order[0]]
		var rules := category_rules(_category_above(any, root))
		var distances: Array = rules.get("lod_switch_m", DEFAULT_LOD_SWITCH)
		var far := float(rules.get("visibility_end_m", 0.0))
		var begin := 0.0
		for i in order.size():
			var g: GeometryInstance3D = levels[order[i]]
			var last := i == order.size() - 1
			var end := far
			if not last:
				end = float(distances[i]) if i < distances.size() \
					else float(distances[-1]) * (i - distances.size() + 2)
				if far > 0.0 and end >= far * 0.9:  # keep every level inside the culling distance
					end = far * (i + 1) / order.size()
			g.visibility_range_begin = begin
			g.visibility_range_begin_margin = begin * LOD_MARGIN_FRACTION
			g.visibility_range_end = end
			g.visibility_range_end_margin = end * LOD_MARGIN_FRACTION
			g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			g.set_meta(META_LOD, order[i])
			# The artist chose these levels, so Godot's own simplification stays out of the way.
			g.lod_bias = AUTHORED_LOD_BIAS
			if order[i] == -1:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			begin = end
	return sets.size()


## Add a baked distant card to a model once tools/bake_impostor.gd has made one
## (res://assets/impostors/<model>.json and its two atlases). If the model has
## one authored LOD set, the card joins it as <name>_Impostor and
## apply_manual_lods places it after the last level. Otherwise the model's
## meshes end at the category's last lod_switch_m distance and the card takes
## over from there to the visibility end. Nothing happens without a bake, for
## a model that already has an authored _Impostor, or for an entry marked
## "apply_ranges": false (approved art waiting for a visual review).
## Returns true when a card was added.
static func attach_impostor(root: Node, entry := {}) -> bool:
	var stem := str(root.name)
	var info_path := "%s/%s.json" % [IMPOSTOR_DIR, stem]
	if not FileAccess.file_exists(info_path) or not bool(entry.get("apply_ranges", true)):
		return false
	var bases := {}  # base name -> parent of its levels
	for node in [root] + _descendants(root):
		if node is GeometryInstance3D:
			var level := lod_level(node.name)
			if level == -1:
				return false
			if level >= 0:
				bases[lod_base_name(node.name)] = node.get_parent()
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(info_path))
	var albedo := load("%s/%s_albedo.png" % [IMPOSTOR_DIR, stem]) as Texture2D
	var normal := load("%s/%s_normal.png" % [IMPOSTOR_DIR, stem]) as Texture2D
	if not info is Dictionary or albedo == null or normal == null:
		push_warning("RenderPolicy: impostor bake for %s is incomplete; rebake it." % stem)
		return false
	var card := _impostor_card(info, albedo, normal)
	if bases.size() == 1:
		var parent: Node = bases.values()[0]
		card.name = "%s_Impostor" % bases.keys()[0]
		if parent != root and parent is Node3D:
			card.transform = _transform_to(parent, root).affine_inverse()
		parent.add_child(card)
		card.owner = root
		return true
	var rules := category_rules(_category_above(root, root))
	var distances: Array = rules.get("lod_switch_m", DEFAULT_LOD_SWITCH)
	var switch := float(distances[-1])
	var far := float(rules.get("visibility_end_m", 0.0))
	if far > 0.0 and switch >= far * 0.9:
		switch = far * 0.5
	for node in [root] + _descendants(root):
		if node is GeometryInstance3D:
			var g := node as GeometryInstance3D
			if g.visibility_range_end == 0.0 or g.visibility_range_end > switch:
				g.visibility_range_end = switch
				g.visibility_range_end_margin = switch * LOD_MARGIN_FRACTION
	card.name = "%s_Impostor" % stem
	card.visibility_range_begin = switch
	card.visibility_range_begin_margin = switch * LOD_MARGIN_FRACTION
	card.visibility_range_end = far
	card.visibility_range_end_margin = far * LOD_MARGIN_FRACTION
	card.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	card.set_meta(META_LOD, -1)
	root.add_child(card)
	card.owner = root
	return true


static func _impostor_card(info: Dictionary, albedo: Texture2D, normal: Texture2D) -> MeshInstance3D:
	var c: Array = info["center"]
	var center := Vector3(c[0], c[1], c[2])
	var material := ShaderMaterial.new()
	material.shader = load(IMPOSTOR_SHADER)
	material.set_shader_parameter("albedo_atlas", albedo)
	material.set_shader_parameter("normal_atlas", normal)
	material.set_shader_parameter("views", int(info["views"]))
	material.set_shader_parameter("center", center)
	material.set_shader_parameter("card_size", float(info["card_size"]))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	# The card turns in the shader, so give it bounds that hold every turn.
	var half := float(info["card_size"]) * 0.75
	quad.custom_aabb = AABB(center - Vector3.ONE * half, Vector3.ONE * half * 2.0)
	var card := MeshInstance3D.new()
	card.mesh = quad
	card.material_override = material
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return card


static func _category_above(node: Node, root: Node) -> String:
	var n := node
	while n != null:
		if n.has_meta(META_CATEGORY):
			return str(n.get_meta(META_CATEGORY))
		if n == root:
			break
		n = n.get_parent()
	return category_for(root)


# --- Geometry helpers -------------------------------------------------------

static func visual_aabb(root: Node) -> AABB:
	var box := AABB()
	var first := true
	for node in [root] + _descendants(root):
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			var mi := node as MeshInstance3D
			var local := _transform_to(mi, root) * mi.mesh.get_aabb()
			box = local if first else box.merge(local)
			first = false
	return box


static func _transform_to(node: Node3D, root: Node) -> Transform3D:
	if node == root:
		return Transform3D.IDENTITY
	var t := node.transform
	var p := node.get_parent()
	while p != null and p != root:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


static func _descendants(node: Node) -> Array[Node]:
	var out: Array[Node] = []
	for child in node.get_children():
		out.append(child)
		out.append_array(_descendants(child))
	return out
