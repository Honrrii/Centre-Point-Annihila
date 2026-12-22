## Splits one MultiMeshInstance3D that spans a whole region (like each plant in
## Petra's countryside, world/bellhaven/grove.gd) into square cells.
##
## Why: Godot culls and picks mesh LODs per MultiMeshInstance3D, using the
## bounds of all its instances. One batch covering the region is never off
## screen and the camera is always inside its bounds, so every instance is
## drawn at full detail every frame, including in each shadow pass. Cells let
## frustum culling skip what is behind the camera and, if allowed, let LOD work.
##
## With lod_bias at FULL_DETAIL the cells draw exactly the same meshes as the
## original batch, so the look is unchanged. Lower it only after a visual
## comparison has been reviewed.
class_name ScatterCells
extends RefCounted

const FULL_DETAIL := 100.0
const META_SOURCE := &"cpa_cells_of"


## Replace batch with cells of cell_size metres. The original is hidden, not
## freed, so restore() can bring it back. Returns the new cell nodes.
static func split(batch: MultiMeshInstance3D, cell_size := 16.0, lod_bias := FULL_DETAIL) -> Array[MultiMeshInstance3D]:
	var source := batch.multimesh
	var cells := {}  # Vector2i -> PackedInt32Array of instance indices
	for i in source.instance_count:
		var p := source.get_instance_transform(i).origin
		var key := Vector2i(floori(p.x / cell_size), floori(p.z / cell_size))
		if not cells.has(key):
			cells[key] = PackedInt32Array()
		cells[key].append(i)
	var out: Array[MultiMeshInstance3D] = []
	for key: Vector2i in cells:
		var indices: PackedInt32Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = source.transform_format
		mm.use_colors = source.use_colors
		mm.use_custom_data = source.use_custom_data
		mm.mesh = source.mesh
		mm.instance_count = indices.size()
		for j in indices.size():
			mm.set_instance_transform(j, source.get_instance_transform(indices[j]))
			if source.use_colors:
				mm.set_instance_color(j, source.get_instance_color(indices[j]))
			if source.use_custom_data:
				mm.set_instance_custom_data(j, source.get_instance_custom_data(indices[j]))
		var cell := MultiMeshInstance3D.new()
		cell.name = "%s_cell_%d_%d" % [batch.name, key.x, key.y]
		cell.multimesh = mm
		cell.transform = batch.transform
		cell.material_override = batch.material_override  # shared: lighting can still drive it
		cell.cast_shadow = batch.cast_shadow
		cell.gi_mode = batch.gi_mode
		cell.layers = batch.layers
		cell.lod_bias = lod_bias
		cell.set_meta(META_SOURCE, batch.name)
		batch.get_parent().add_child(cell)
		out.append(cell)
	batch.visible = false
	return out


## Split every visible MultiMeshInstance3D directly under parent.
static func split_all(parent: Node, cell_size := 16.0, lod_bias := FULL_DETAIL) -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	for child in parent.get_children():
		if child is MultiMeshInstance3D and child.visible and not child.has_meta(META_SOURCE) \
				and not child.is_in_group(&"env004_flora"):  # flora.gd already plants in cells
			out.append_array(split(child, cell_size, lod_bias))
	return out


## Undo split_all: free the cells and show the original batches again.
static func restore(parent: Node) -> void:
	for child in parent.get_children():
		if child.has_meta(META_SOURCE):
			var original := parent.get_node_or_null(NodePath(str(child.get_meta(META_SOURCE))))
			if original is Node3D:
				(original as Node3D).visible = true
			parent.remove_child(child)
			child.queue_free()
