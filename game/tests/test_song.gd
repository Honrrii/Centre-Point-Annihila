extends Node
var market
var song
var player
var errors:=0
func verify(ok:bool, what:String):
	print("ok " if ok else "FAIL ", what)
	if not ok: errors+=1
func visit(id:String,position:Vector3):
	player.global_position=position+Vector3.UP*.03
	player.velocity=Vector3.ZERO
	player.face_towards(song.targets[id].global_position)
	for i in 9:await get_tree().physics_frame
	verify(player.sensor.focus==song.targets[id],id)
	market.interact()
	while market.hud.in_dialogue():market.interact()
	for i in 9:await get_tree().physics_frame
	verify(player.is_on_floor(),id+" grounded")
func _ready():
	market=load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene=market
	player=market.player
	song=market.get_node("LakeSong")
	song.save_path="user://lake_test_only.cfg"
	song.memory.clear()
	await visit("fisher",Vector3(9.4,0,-35.74))
	await visit("door",Vector3(-7.99,0,-22.8))
	verify(player.global_position.y < -17,"entered")
	await visit("cat",song.HOME+Vector3(1.86,0,-2.31))
	await visit("stairs",song.HOME+Vector3(3,0,1.74))
	verify(player.global_position.y < -31,"upstairs")
	await visit("chest",song.LOFT+Vector3(2.7,0,3.39))
	verify(not song.seen("letter"),"closed")
	await visit("book",song.LOFT+Vector3(-2.6,0,-2.07))
	await visit("portrait",song.LOFT+Vector3(0,0,-2.9))
	await visit("down",song.LOFT+Vector3(0,0,2.91))
	await visit("leave",song.HOME+Vector3(0,0,2.92))
	verify(player.global_position.y > -1,"outside")
	await visit("listen",Vector3(24.84,0,-36))
	await visit("chest",song.LOFT+Vector3(2.7,0,3.39))
	var saved:=ConfigFile.new()
	verify(saved.load(song.save_path)==OK and saved.get_value("lake","letter",false),"saved")
	verify(not Game.has_flag(Tintinnel.FLAG),"market independent")
	Game.reset_scene_state()
	verify(song.seen("letter"),"memory")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(song.save_path))
	song.audio.stop()
	# The song is worth a level, and the level's chime outlasts the test.
	for effects:BlowEffects in market.find_children("*","BlowEffects",true,false):effects.hush()
	await get_tree().create_timer(.5).timeout
	get_tree().leave(errors)
