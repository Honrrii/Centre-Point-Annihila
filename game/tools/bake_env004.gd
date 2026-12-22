# godot --headless --path game --script tools/bake_env004.gd [-- land|map|flora]
# Starts env004_baker.gd once the autoloads exist (its classes use Perf).
extends SceneTree

func _initialize() -> void:
	var script := load("res://tools/env004_baker.gd") as GDScript
	if script == null or not script.can_instantiate():
		printerr("env004_baker.gd failed to compile")
		quit(2)
		return
	root.add_child.call_deferred(script.new())
