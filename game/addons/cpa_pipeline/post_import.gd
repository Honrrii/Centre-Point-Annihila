## Runs on every .glb/.blend/.fbx import. Adds one option to the Import dock,
## "cpa/category" (auto = glTF extras from cpa_asset.py, else size), and applies
## RenderPolicy so distance culling and LOD bias need no per-asset setup.
## Godot's importer already builds the mesh LOD chain itself (generate_lods).
@tool
extends EditorScenePostImportPlugin

const OPTION := "cpa/category"


func _get_import_options(_path: String) -> void:
	add_import_option_advanced(TYPE_STRING, OPTION, "auto", PROPERTY_HINT_ENUM,
		",".join(["auto"] + RenderPolicy.budgets()["categories"].keys()))


func _post_process(scene: Node) -> void:
	var chosen := str(get_option_value(OPTION))
	var category := RenderPolicy.category_for(scene) if chosen in ["", "auto", "<null>"] else chosen
	var meshes := RenderPolicy.apply(scene, category)
	print_verbose("CPA import: %s -> %s, %d meshes" % [scene.name, category, meshes])
