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
		get_tree().quit(1)
	elif failed.is_empty():
		print("PASS assets (%d models within budget, render policy applied)" % rows.size())
		get_tree().quit(0)
	else:
		print("FAIL assets: ", ", ".join(failed.map(func(r: Dictionary) -> String: return r["path"])))
		get_tree().quit(1)
