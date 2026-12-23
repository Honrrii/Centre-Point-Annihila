# godot --headless --path game --script tools/run_tool.gd -- res://tools/<tool>.gd [args]
# Runs a tool node after the autoloads exist, so tools can use typed game classes.
extends SceneTree


func _initialize() -> void:
	var tool: Node = (load(OS.get_cmdline_user_args()[0]) as GDScript).new()
	tool.name = "Tool"
	root.add_child.call_deferred(tool)
