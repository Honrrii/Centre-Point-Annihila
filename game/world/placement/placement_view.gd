## A builder's view of what stands badly: Ctrl+F6 in a debug build marks every
## placed thing within eighty metres, green where all is well, red with the reason
## where it isn't. Again to take it away.
class_name PlacementView
extends Node3D

const REACH := 80.0
var land: Node
var shown := 0
var wrong := 0


func _init(of: Node = null) -> void:
	land = of


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F6 and key.ctrl_pressed and OS.is_debug_build():
		if get_child_count():
			clear()
		else:
			var eye := get_viewport().get_camera_3d()
			show_round(eye.global_position if eye else Vector3.ZERO)
		get_viewport().set_input_as_handled()


func clear() -> void:
	for c in get_children():
		c.queue_free()


func show_round(eye: Vector3) -> void:
	clear()
	var near := get_tree().get_nodes_in_group(Placement.GROUP).filter(func(n: Node3D) -> bool: return n.global_position.distance_to(eye) < REACH)
	var bad := {}
	for t in PlacementCheck.look(land, near):
		var key := t.at.snapped(Vector3.ONE * 0.01)
		bad[key] = bad.get(key, "") + t.words() + "\n"
	shown = near.size()
	wrong = bad.size()
	for n: Node3D in near:
		var why: String = bad.get(n.global_position.snapped(Vector3.ONE * 0.01), "")
		_mark(n, Color("ff4a3a") if why else Color("4cd07a"), why)


func _mark(n: Node3D, colour: Color, why: String) -> void:
	var box := (n as MeshInstance3D).mesh.get_aabb() if n is MeshInstance3D else AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	var it := MeshInstance3D.new()
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in 8:
		for bit: int in [1, 2, 4]:
			if i & bit == 0:
				lines.surface_add_vertex(_corner(box, i))
				lines.surface_add_vertex(_corner(box, i | bit))
	lines.surface_end()
	it.mesh = lines
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	m.no_depth_test = true
	it.material_override = m
	add_child(it)
	it.global_transform = n.global_transform
	if why:
		var label := Label3D.new()
		label.text = why.strip_edges()
		label.modulate = colour
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.pixel_size = 0.008
		add_child(label)
		label.global_position = n.global_transform * Vector3(box.get_center().x, box.end.y + 0.4, box.get_center().z)


static func _corner(box: AABB, i: int) -> Vector3:
	return box.position + box.size * Vector3(i & 1, i >> 1 & 1, i >> 2 & 1)
