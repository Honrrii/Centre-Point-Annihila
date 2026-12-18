## Shared rules for how an asset renders at a distance, from one budget file
## (res://pipeline/asset_budgets.json). The import plugin applies them to every
## imported model; scatter and other generated content can call apply() too,
## so the same distances hold everywhere without per-asset setup.
class_name RenderPolicy
extends RefCounted

const BUDGETS_PATH := "res://pipeline/asset_budgets.json"
const META_CATEGORY := &"cpa_category"

static var _budgets: Dictionary = {}


static func budgets() -> Dictionary:
	if _budgets.is_empty():
		var text := FileAccess.get_file_as_string(BUDGETS_PATH)
		var parsed: Variant = JSON.parse_string(text)
		assert(parsed is Dictionary, "cannot read " + BUDGETS_PATH)
		_budgets = parsed
	return _budgets


static func category_rules(category: String) -> Dictionary:
	return budgets()["categories"].get(category, {})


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
