# godot --fixed-fps 30 --script tests/run.gd -- creator_pictures <out_dir> <creator|bellhaven> [people,people] [preset,preset]
# The same travelers in the creator and standing in Bellhaven, seen by the same lens
# from the same side. Needs a renderer. Quality as in user://graphics.cfg.
extends Node

# Turn to the side, and distance for somebody 1.7 m tall.
const VIEWS := {"figure": [0.35, 4.2], "face": [0.35, 1.15], "front": [0.0, 0.75], "side": [1.2, 0.85]}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[1])
	for id in (args[3].split(",") if args.size() > 3 else SpeciesLibrary.playable()):
		var presets := SpeciesLibrary.species(id).presets()
		var wanted := Array(args[4].split(",")) if args.size() > 4 else [presets[-1].id]
		for p: Dictionary in presets:
			if p.id in wanted:
				await picture(args, id, p)
	get_tree().leave()


func picture(args: PackedStringArray, id: String, p: Dictionary) -> void:
	var l := CharacterLook.of(id)
	for c: String in p.values:
		l.set_value(c, p.values[c])
	l.set_value("fat", 0.35)
	l.set_value("height", 0.3)
	var who: Avatar
	var place: Node
	if args[2] == "creator":
		var o := (load("res://entry/opening.tscn") as PackedScene).instantiate() as Opening
		place = o
		get_tree().root.add_child(o)
		o.set_process(false)
		o.title.visible = false
		o.room.show_look(l)
		o.room.finish()
		who = o.room.avatar
		o.eye.set_process(false)
		who.rotation.y = PI
		o.stage.view_camera = null
	else:
		Traveler.look = l
		place = (load("res://world/bellhaven/market.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(place)
		get_tree().current_scene = place
		(place as Level).hud.visible = false
		who = (place as Level).player.avatar
		who.figure().finish()
		for i in 6:
			await get_tree().physics_frame
	var lens := Camera3D.new()
	add_child(lens)
	lens.fov = 30.0
	lens.current = true
	if args[2] == "creator":
		place.stage.view_camera = lens
	var front := -who.global_basis.z
	var tall := who.figure_height()
	for view: String in VIEWS:
		var mid := who.global_position + Vector3.UP * (tall * 0.52 if view == "figure" else tall * 0.93)
		lens.look_at_from_position(mid + front.rotated(Vector3.UP, VIEWS[view][0]) * VIEWS[view][1] * tall / 1.7, mid)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(args[1].path_join("%s_%s_%s_%s.jpg" % [id, p.id, view, args[2]]), 0.92)
		print(id, " ", p.id, " ", view)
	lens.free()
	place.free()
