# godot --headless --path game --script tools/run_tool.gd -- res://tools/dump_core_land.gd <out.bin>
# Writes the heights of the village and North Road land (x -72..20, z -134..40,
# one float per metre, row by row) for pipeline/region/shape_land.py, plus the
# trunks and roads the regional paths must respect.
extends Node


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[1]
	var countryside := Node3D.new()
	countryside.name = "Countryside"
	add_child(countryside)
	var road: NorthRoad = load("res://world/bellhaven/outskirts/north_road.tscn").instantiate()
	road.name = "Outskirts"
	add_child(road)
	await get_tree().process_frame
	var f := FileAccess.open(out, FileAccess.WRITE)
	for z in range(-134, 41):
		for x in range(-72, 21):
			var h := -3.2
			if z < VillageLand.Z0:
				h = road.height(x, z)
			elif x <= VillageLand.X1:
				h = VillageLand.height(x, z)
			f.store_float(h)
	f.close()
	var trees := []
	for t in road.tree_places:
		trees.append([t.x, t.z])
	f = FileAccess.open(out + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"trees": trees}))
	f.close()
	print("wrote ", out)
	road.queue_free()
	countryside.queue_free()
	await get_tree().process_frame
	get_tree().quit()
