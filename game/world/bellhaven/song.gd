extends Node3D
const HOME := Vector3(0,-18,0)
const LOFT := Vector3(0,-32,0)
const PIER := Vector3(9.4,.01,-34.92)
var save_path := "user://lake_song.cfg"
@onready var level: Level = get_parent()
var memory := ConfigFile.new()
var fire: OmniLight3D
var last_night := -1
var age := 0.0
var audio := AudioStreamPlayer.new()
var targets := {}
var inside := false
var rooms := Cottage.new()
var old_far := 0.
var old_distance := 3.4
var old_shoulder := .62

func _ready():
	if FileAccess.file_exists(save_path):
		memory.load(save_path)
	else:
		var previous := ConfigFile.new()
		var old_file := OS.get_user_data_dir().get_base_dir().path_join("Bellhaven - The Lake That Sings v0.8/lake_song.cfg")
		var recent := OS.get_user_data_dir().get_base_dir().path_join("Bellhaven - Living Village v0.9/lake_song.cfg")
		if FileAccess.file_exists(recent) and previous.load(recent)==OK:
			memory = previous
		elif FileAccess.file_exists(old_file) and previous.load(old_file)==OK:
			for flag in ["heard","book","letter","met"]:
				if previous.get_value("lake",flag,false)==true:
					memory.set_value("lake",flag,true)
	add_child(rooms)
	rooms.place(HOME,LOFT)
	fire=rooms.fire
	add_child(audio)
	Game.reset_requested.connect(_outside)
	for floor_pos in [HOME,LOFT]:
		solid(floor_pos+Vector3.DOWN*.12,Vector3(8.3,.24,8.3))
		solid(floor_pos+Vector3.UP*3.67,Vector3(8.3,.24,8.3))
		for side in [-1,1]:
			solid(floor_pos+Vector3(side*4,1.8,0),Vector3(.3,3.6,8))
			solid(floor_pos+Vector3(0,1.8,side*4),Vector3(8,3.6,.3))
	solid(HOME+Vector3(0,1.6,-3.29),Vector3(2.65,3.2,1.45))
	solid(HOME+Vector3(-1.53,.48,-.42),Vector3(1.95,.96,1.16))
	solid(HOME+Vector3(3.15,1.,-.8),Vector3(1.55,2.,3.17))
	solid(HOME+Vector3(-2.76,.46,3.37),Vector3(2,.92,.9))
	solid(HOME+Vector3(-3.72,1.15,-.52),Vector3(.62,2.3,3.24))
	solid(LOFT+Vector3(-2.76,.47,-3.14),Vector3(2.12,.94,1.11))
	solid(LOFT+Vector3(2.73,.54,-1.21),Vector3(1.97,1.08,3.38))
	solid(LOFT+Vector3(2.7,.48,2.42),Vector3(1.68,.96,.96))
	solid(HOME+Vector3(-3.3,.5,1.95),Vector3(1.05,1.,.95))
	solid(HOME+Vector3(3.4,.6,3.4),Vector3(.8,1.2,.8))
	solid(LOFT+Vector3(-3.6,.5,.55),Vector3(.5,1.,2.1))
	solid(LOFT+Vector3(-2.5,.6,3.),Vector3(.9,1.2,.9))
	solid(LOFT+Vector3(1.42,.3,-3.4),Vector3(.5,.6,.8))
	for side in [-1,1]:
		# The roof comes down to the eaves: keeps heads and the camera inside it.
		solid(LOFT+Vector3(side*2.93,2.75,0),Vector3(2.9,.1,8)).rotation.z=-side*atan2(1.75,2.11)
	spot("fisher",PIER+Vector3.UP,"Talk to Orren")
	spot("door",Vector3(-8.73,1.11,-22.8),"Enter the fisherman's cottage")
	spot("leave",HOME+Vector3(0,1,3.64),"Step outside")
	spot("stairs",HOME+Vector3(3,1,.94),"Climb to the loft")
	spot("down",LOFT+Vector3(0,1,3.64),"Go downstairs")
	spot("book",LOFT+Vector3(-2.63,1,-2.83),"Read the salt-stained journal")
	spot("chest",LOFT+Vector3(2.68,1,2.77),"Examine the brass lock")
	spot("portrait",LOFT+Vector3(0,1.3,-3.62),"Look at the portrait")
	spot("cat",HOME+Vector3(1.9,.6,-3.03),"Greet the sleeping cat")
	spot("listen",Vector3(25.55,.87,-36),"Listen beneath the planks")

func solid(p:Vector3,size:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	var col:=CollisionShape3D.new()
	col.shape=box
	body.add_child(col)
	add_child(body)
	body.position=p
	return body

func _process(dt):
	age+=dt
	var night:=floori((Game.minutes-360.)/1440.)
	var hour:=fmod(Game.minutes/60.,24.)
	if night%8==0 and last_night!=night and (hour>=20. or hour<5.) and level.player.global_position.distance_to(Vector3(22,0,-36))<10. and not audio.playing:
		last_night=night
		melody()
	fire.light_energy=2.9+.31*sin(age*9.3)+.17*sin(age*16.7)

func spot(id:String,p:Vector3,title:String):
	var area:=Interactable.new()
	area.name=id
	area.prompt=title
	var col:=CollisionShape3D.new()
	var ball:=SphereShape3D.new()
	ball.radius=.48
	col.shape=ball
	area.add_child(col)
	add_child(area)
	area.position=p
	area.interacted.connect(func(_who): discover(id))
	targets[id]=area

func _outside():
	if inside:
		level.camera_rig.distance=old_distance
		level.camera_rig.shoulder=old_shoulder
		level.camera_rig._apply_arm()
		level.camera_rig.camera.far=old_far
	inside=false
	_show_rooms()

## Indoors nothing past the walls is drawn, and hours.gd puts out the sun.
func _show_rooms():
	rooms.visible=inside
	var hours:=get_node_or_null("../GoldenHours")
	if hours and hours.is_node_ready():hours.apply_time()

func travel(p:Vector3,yaw:=0.0):
	var rig:=level.camera_rig
	if p.y < -5:
		if not inside:
			old_distance=rig.distance
			old_shoulder=rig.shoulder
			old_far=rig.camera.far
		inside=true
		rig.camera.far=16.
		_show_rooms()
		rig.distance=1.78
		rig.shoulder=.23
		rig._apply_arm()
	else:
		_outside()
	level.player.velocity=Vector3.ZERO
	level.player.global_position=p+Vector3.UP*.06
	level.player.face_towards(p+Vector3.FORWARD.rotated(Vector3.UP,yaw))
	rig.snap_behind()
	rig.yaw=yaw
	rig._apply_rotation()
	level.player.sensor.focus=null
	level.hud.set_prompt("")
	audio.stream=Synth.bell(146.83,.48,.12)
	audio.play()

func seen(key:String)->bool:
	return memory.get_value("lake",key,false)

func remember(key:String):
	memory.set_value("lake",key,true)
	if memory.save(save_path)!=OK:
		Game.say("Could not save the lake story. Progress lasts for this session.")

func read(who:String,lines:Array):
	level.player.input_enabled=false
	level.hud.start_dialogue(who,PackedStringArray(lines))

func melody():
	audio.stream=preload("res://assets/bellhaven/echo.wav")
	audio.play()

func discover(id:String):
	if level.hud.in_dialogue() or Perf.benchmark_running():return
	match id:
		"door":travel(HOME+Vector3(0,0,2.27))
		"leave":travel(Vector3(-7.32,0,-22.8),-PI/2)
		"stairs":travel(LOFT+Vector3(0,0,2.22))
		"down":travel(HOME+Vector3(2.88,0,1.74),PI/2)
		"cat","baker","florist":get_node("../Neighbors").chat(id)
		"portrait":read("On the back of the frame",["Orren and his father, first catch of spring.","Someone has scratched a tiny bell into the painted water."])
		"fisher":
			if seen("letter"):
				read("Orren",["He marked the old ferry steps? We used to sit there and count minnows.","Leave the letter with me a while, would you? I’d forgotten his handwriting."])
			elif seen("heard") and seen("book"):
				read("Orren",["You heard the low note too? Dad built that tune into his sea chest.","Try humming it to the brass lock upstairs. I never could get the last note right."])
			elif seen("heard"):
				read("Orren",["You heard it too! My father wrote the first few notes down.","Red door, brass fish. His journal’s upstairs by the window."])
			elif seen("book"):
				read("Orren",["Found Dad’s book, did you? He always left a space for the last note.","Try the very end of this pier. Put your ear to the planks."])
			else:
				read("Orren",["My red boat’s got a habit of leaving without me.","Every eighth night the lake sings. Dad said it was the mountain remembering its children.","His notebook’s still upstairs at mine. Red door with a brass fish. You’re welcome to take a look."])
			remember("met")
		"book":
			remember("book")
			read("Orren’s father • unfinished entry",["Eighth night. Three notes under the boat. High, low, higher. Then a space big enough for a breath.","The last planks of the long pier hold the echo even in daylight. I’ll listen there tomorrow.","The same three marks are cut into the lock on my sea chest. One space left."])
		"listen":
			remember("heard")
			melody()
			read("Beneath the boards",["Three clear notes. A pause. Then a fourth so low you feel it in your wrists.","The boards hum back under your hands." if not seen("book") else "The missing note. You can hum the whole phrase now."])
		"chest":
			if not (seen("heard") and seen("book")):
				read("Brass lock",["Four grooves, worn smooth. The first three look like the marks on a musical staff."])
				return
			if not seen("letter"):melody()
			remember("letter")
			Progress.award(&"lake_that_sings")
			read("A letter folded around a ferry token",["Orren, you always sang the fourth note too high. I did too, at your age.","When they flooded the valley, the bell stayed in its tower. The old ferry steps still lead down to it.","If you ever hear it answer, bring two cups. I owe you tea."])
