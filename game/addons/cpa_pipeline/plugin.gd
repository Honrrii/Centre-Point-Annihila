@tool
extends EditorPlugin

var _import := preload("res://addons/cpa_pipeline/post_import.gd").new()


func _enter_tree() -> void:
	add_scene_post_import_plugin(_import)


func _exit_tree() -> void:
	remove_scene_post_import_plugin(_import)
