# godot --fixed-fps 24 --script tests/run.gd -- creator_film <out_dir> <title|make|land|move|world>
# Frames of the real opening, creator and arrival, for a recording. Needs a
# renderer; on a software one each frame takes seconds, so it comes in parts.
extends Node

var _out := ""
var _n := 0
var o: Opening


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[1].path_join(args[2])
	DirAccess.make_dir_recursive_absolute(_out)
	if args[2] != "world":
		o = (load("res://entry/opening.tscn") as PackedScene).instantiate()
		get_tree().root.add_child.call_deferred(o)
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().current_scene = o
		o.stage.set_quality(int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 2)
		o.room.finish()
	await call(args[2])
	get_tree().leave()


func take(seconds: float) -> void:
	for i in int(seconds * 24.0):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [_out, _n], 0.9)
		_n += 1


## A slider drawn from where it is to somewhere else, as a hand would.
func draw(id: String, to: float, seconds := 1.2) -> void:
	var from: float = o.creator.look.value(id)
	var steps := int(seconds * 24.0)
	for i in steps:
		o.creator._on_chosen(id, lerpf(from, to, smoothstep(0.0, 1.0, (i + 1.0) / steps)), i < steps - 1)
		await take(1.0 / 24.0)


func title() -> void:
	await take(2.5)
	o.make_someone()
	await take(2.5)


func make() -> void:
	o.make_someone()
	o.room.finish()
	o.eye.still = true
	await get_tree().process_frame
	o.eye.still = false
	for who in ["elf", "dwarf", "wolf", "dragonborn"]:
		o.creator.choose_species(who)
		await take(1.1)
	o.creator.go_to("body")
	await draw("fat", 0.9)
	await draw("height", 0.9)
	o.creator.go_to("undead")
	await take(0.8)
	await draw("decay", 1.0, 2.4)
	await draw("decay", 0.0, 0.8)


func land() -> void:
	o.make_someone()
	o.creator.choose_species("strixis")
	o.room.finish()
	o.eye.still = true
	await get_tree().process_frame
	o.eye.still = false
	await take(0.6)
	o.stage.next()
	await take(4.2)
	o.creator.go_to("face")
	await take(1.6)


func move() -> void:
	o.make_someone()
	o.creator.choose_species("lynx")
	o.room.finish()
	o.eye.still = true
	await get_tree().process_frame
	o.eye.still = false
	for motion in ["walk", "run", "jump", "wave"]:
		o.creator.show_motion(motion)
		await take(1.5)
	o.creator.look.name = "Ember"
	o.creator.review()
	await take(1.4)


func world() -> void:
	var l := CharacterLook.of("lynx")
	var p: Dictionary = SpeciesLibrary.species("lynx").presets()[-1]
	for c: String in p.values:
		l.set_value(c, p.values[c])
	Traveler.look = l
	var level := (load("res://world/bellhaven/market.tscn") as PackedScene).instantiate() as Level
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	level.player.avatar.figure().finish()
	for i in 10:
		await get_tree().physics_frame
	level.camera_rig.yaw += 2.6
	await take(0.6)
	Input.action_press("move_forward")
	await take(1.8)
	Input.action_press("sprint")
	await take(1.8)
