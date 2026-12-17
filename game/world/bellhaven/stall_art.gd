## Keep the original collisions, logical catch and animated bell pivot.
extends Node3D

func _ready() -> void:
	var gray := get_parent()
	var display := preload("res://assets/bellhaven/fish_stall/fish_stall.glb").instantiate()
	add_child(display)
	for child in display.get_children():
		if child is StaticBody3D:
			display.remove_child(child)
			child.free()
	var pivot := gray.get_node("BellPivot")
	var bronze := display.get_node("bronze_bell") as Node3D
	assert(bronze.global_position.is_equal_approx(pivot.global_position))
	bronze.reparent(pivot)
	pivot.get_node("Bell").hide()
	for item in gray.get_children():
		if not item is MeshInstance3D:
			continue
		var p: Vector3 = item.position - position
		var post := absf(absf(p.x)-1.6)<0.01 and absf(absf(p.z)-0.5)<0.01 and is_equal_approx(p.y,1.4)
		var tower := absf(absf(p.x)-1.4)<0.01 and is_equal_approx(p.z,-2.5) and is_equal_approx(p.y,2.9)
		if post or tower or item.name in [&"Counter",&"BellFrameBeam",&"SaffronAwning"] or item.name.begins_with("Mullet"):
			item.hide()
