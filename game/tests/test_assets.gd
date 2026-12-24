## Every imported model is inside its category budget and carries the render
## policy (category, visibility range, LOD bias). Fails on any problem the
## asset report finds. Run: godot --headless --script tests/run.gd -- assets
extends Node

const Report := preload("res://tools/asset_report.gd")


func _ready() -> void:
	var rows := Report.collect(Report.ROOT)
	print(Report.to_markdown(rows))
	var failed := rows.filter(func(r: Dictionary) -> bool: return not r["problems"].is_empty())
	if rows.is_empty():
		print("FAIL assets: nothing found under ", Report.ROOT)
		get_tree().leave(1)
	elif not _manual_lods_switch():
		print("FAIL assets: authored LOD set and impostor in pipeline_test/lod_test.glb do not switch by distance")
		get_tree().leave(1)
	elif failed.is_empty():
		print("PASS assets (%d models or kit groups within budget or approved, render policy applied)" % rows.size())
		get_tree().leave(0)
	else:
		print("FAIL assets: ", ", ".join(failed.map(func(r: Dictionary) -> String: return r["path"])))
		get_tree().leave(1)


## pillar_lod0/1/2 and the baked pillar_Impostor (res://assets/impostors/lod_test.*)
## must hand over at the same distances with no gap or overlap, and the card
## must cast no shadow.
func _manual_lods_switch() -> bool:
	var root := (load("res://assets/pipeline_test/lod_test.glb") as PackedScene).instantiate()
	var levels: Array[GeometryInstance3D] = []
	for n in ["pillar_lod0", "pillar_lod1", "pillar_lod2", "pillar_Impostor"]:
		levels.append(root.find_child(n, true, false) as GeometryInstance3D)
	var ok := levels.all(func(g: GeometryInstance3D) -> bool: return g != null)
	if ok:
		ok = levels[0].visibility_range_begin == 0.0 and levels[0].visibility_range_end > 0.0 \
			and levels[-1].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in range(1, levels.size()):
			ok = ok and is_equal_approx(levels[i].visibility_range_begin, levels[i - 1].visibility_range_end)
		print("LOD switch (m): ", levels.map(func(g: GeometryInstance3D) -> String:
			return "%s %.0f-%.0f" % [g.name, g.visibility_range_begin, g.visibility_range_end]))
	root.free()
	return ok
