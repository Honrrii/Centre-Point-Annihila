extends Node
var n
var world
var song
var failures:=0
func check(ok:bool,what:String):
	print("ok " if ok else "FAIL ",what)
	if not ok:failures+=1
func move_to(p:Vector3,id:String):
	world.player.global_position=p
	world.player.velocity=Vector3.ZERO
	world.player.face_towards(song.targets[id].position)
	for i in 9:await get_tree().physics_frame
	check(world.player.sensor.focus==song.targets[id],id+" reachable")
	world.interact()
	check(world.hud.in_dialogue(),id+" dialogue")
	while world.hud.in_dialogue():world.interact()
func time(m:int):
	Game.minutes=m
	n.update_day(0.)
func _ready():
	Game.clock_running=false
	world=load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(world)
	get_tree().current_scene=world
	n=world.get_node("Neighbors")
	song=world.get_node("LakeSong")
	song.save_path="user://neighbors_scratch.cfg"
	song.memory.clear()
	time(705)
	check(n.people.Miso.position==n.BED and n.people.Orren.position==n.MOOR,"opening positions")
	await move_to(Vector3(-9.5,.1,-38.78),"baker")
	check(song.seen("bread"),"Nell remembers")
	await move_to(Vector3(2.5,.1,-39.1),"florist")
	var e:=InputEventKey.new()
	e.keycode=KEY_F12
	e.pressed=true
	n._unhandled_input(e)
	check(Game.minutes==719,"skip to before noon")
	time(724)
	check(n.people.Miso.position.z < -23 and n.people.Miso.position.z > -34,"lane crossing")
	time(730)
	check(n.fish.visible,"minnow")
	await move_to(Vector3(-3.7,.12,-36.32),"cat")
	check(song.seen("minnow"),"Miso memory")
	time(1176)
	check(not n.people.Nell.visible and not n.people.Iva.visible and not song.targets.baker.enabled,"closed")
	time(1210)
	check(n.people.Orren.position==n.HEARTH,"Orren home")
	await move_to(n.HEARTH+Vector3(0,.03,.83),"fisher")
	time(1440+705)
	check(n.people.Orren.position==n.MOOR and n.people.Nell.visible,"next day")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(song.save_path))
	await get_tree().create_timer(.7).timeout
	get_tree().leave(failures)
