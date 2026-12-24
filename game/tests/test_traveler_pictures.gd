# godot --fixed-fps 60 --script tests/run.gd -- traveler_pictures <out_dir> <creator|town> species:preset
# Somebody made in the creator, seen as the player sees them: every view and motion
# of the creator's own screen, then the way through Bellhaven, a fall and a rest.
# Needs a renderer. Not a pass/fail test.
extends Node

var _out := ""
var _who := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	_out = args[1]
	_who = args[3].replace(":", "_")
	DirAccess.make_dir_recursive_absolute(_out)
	var look := CharacterLook.of(args[3].get_slice(":", 0))
	var preset: Dictionary = SpeciesLibrary.species(look.species).presets()[args[3].get_slice(":", 1).to_int()]
	for id: String in preset.values:
		look.set_value(id, preset.values[id])
	get_viewport().scaling_3d_scale = 0.75
	RenderingServer.render_loop_enabled = false
	await call(args[2], look)
	get_tree().leave()


## Drawing in software is slow, so only the frames that are kept are drawn.
func shoot(id: String) -> void:
	get_tree().paused = true
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_out.path_join("%s_%s.jpg" % [_who, id]), 0.92)
	RenderingServer.render_loop_enabled = false
	get_tree().paused = false
	print("picture: ", id)


func wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await get_tree().process_frame


func creator(look: CharacterLook) -> void:
	var o := (load("res://entry/opening.tscn") as PackedScene).instantiate() as Opening
	get_tree().root.add_child.call_deferred(o)
	await wait(0.1)
	get_tree().current_scene = o
	o.room.finish()
	o.make_someone()
	o.creator.choose_species(look.species)
	o.creator.wear(look)
	o.room.finish()
	await wait(1.5)
	await shoot("creator_species")
	o.creator.go_to("body")
	for view: String in ["full", "back", "lower", "upper", "portrait"]:
		o.creator.take_view(view)
		await wait(2.5)
		await shoot("creator_" + view)
	for motion: String in ["walk", "sprint", "jump", "turn", "sit_ground", "dance"]:
		o.creator.take_view("full")
		o.eye.turn = 0.9
		o.room.move_as(motion)
		await wait(0.45 if motion == "jump" else 2.5)
		await shoot("motion_" + motion)
	o.room.move_as("stand")


func town(look: CharacterLook) -> void:
	Traveler.look = look
	var level := (load("res://world/bellhaven/market.tscn") as PackedScene).instantiate() as Level
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	var player := level.player
	player.avatar.figure().finish()
	Game.clock_running = false
	await wait(2.0)
	await shoot("arrival")
	level.hud.visible = false
	level.camera_rig.yaw += 2.4
	await wait(1.0)
	await shoot("standing")
	player.scripted_move = Vector3.FORWARD
	await wait(1.2)
	await shoot("gliding")
	player.scripted_sprint = true
	await wait(0.8)
	await shoot("sprinting")
	player.scripted_move = Vector3.ZERO
	player.scripted_sprint = false
	await wait(0.5)
	await shoot("stopping")
	await wait(2.0)
	await shoot("resting")
	var combat := player.combat
	combat.raise("longsword")
	await wait(1.0)
	await shoot("armed")
	combat.fighter.mortal = false
	player.avatar.blow("fall_b", 0.1)
	for t: Array in [["falling", 0.5], ["fallen", 1.2]]:
		await wait(t[1])
		await shoot(t[0])
