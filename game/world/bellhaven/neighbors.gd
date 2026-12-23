extends Node3D
@onready var level: Level = get_parent()
@onready var song = $"../LakeSong"
const BED := Vector3(1.91,-17.77,-3.14)
const HEARTH := Vector3(.93,-18,-1.37)
const DOOR := Vector3(-8.25,0,-22.8)
const LANE := Vector3(-3,0,-23)
const TURN := Vector3(-2.65,.08,-33.9)
const COUNTER := Vector3(-3.7,.08,-37.02)
const MOOR := Vector3(9.4,.01,-34.92)
const EDGE := Vector3(4.8,.08,-36)
const ORREN := [[0,HEARTH],[360,HEARTH],[360.01,DOOR],[363,LANE],[368,TURN],[372,EDGE],[375,MOOR],[730,MOOR],[733,EDGE],[736,Vector3(-1.65,.08,-35.5)],[757,Vector3(-1.65,.08,-35.5)],[761,EDGE],[764,MOOR],[1170,MOOR],[1173,EDGE],[1177,TURN],[1182,LANE],[1185,DOOR],[1185.01,HEARTH],[1440,HEARTH]]
const MISO := [[0,BED],[430,BED],[430.01,DOOR],[432,LANE],[436,TURN],[439,EDGE],[441,Vector3(8.3,0,-35.65)],[497,Vector3(8.3,0,-35.65)],[500,EDGE],[503,TURN],[507,LANE],[510,DOOR],[510.01,BED],[720,BED],[720.01,DOOR],[722,LANE],[726,TURN],[728,COUNTER],[731,COUNTER],[733,TURN],[736,EDGE],[738,Vector3(8.55,0,-35.5)],[772,Vector3(8.55,0,-35.5)],[774,EDGE],[777,TURN],[781,LANE],[784,DOOR],[784.01,BED],[1440,BED]]
const STOPS = [358,429,719,727,732,1079,1139,1169,1186,1270]
var people := {}
var clock := 0.
var fish:Node3D
var lake:=AudioStreamPlayer.new()
var foot:=AudioStreamPlayer.new()
var mute:=false
var step_left:=0.
var next_line:=4.
var exchange:=0
var caption:=Label.new()
var until:=0.
var purr:=AudioStreamPlayer.new()

## Orren, Nell and Iva live here; Jo and Mina are Npcs and move themselves.
var bodies:={}
var routines:={}  # what they do while nobody needs them
var speaker:=""
var last_at:=Vector3.ZERO

func _ready():
	var art:=preload("res://assets/bellhaven/neighbors.glb").instantiate()
	add_child(art)
	for id in ["Orren","Nell","Iva","Jo","Mina","Miso"]:
		if id in ["Mina","Jo"]:
			var local:Npc=level.get_node(id)
			local.wear(load("res://npc/recipes/%s.tres"%id.to_lower()))
			people[id]=local.body
			continue
		var actor:=Node3D.new()
		actor.name=id
		add_child(actor)
		people[id]=actor
		if id=="Miso":
			for piece in art.get_children():
				if piece.name.begins_with(id) or piece.name.begins_with("Paw"):
					piece.reparent(actor,false)
		else:
			var body:=Villager.new()
			body.recipe=load("res://npc/recipes/%s.tres"%id.to_lower())
			body.rotation.y=PI  # routes here face +Z, bodies -Z
			actor.add_child(body)
			bodies[id]=body
	for row in [["Nell","baker","work_counter"],["Iva","florist","idle"],["Orren","fisher","fish"]]:
		var routine:=VillagerRoutine.new(bodies[row[0]],row[1],45,absi(hash(row[0]))%1000)
		routine.moves=false
		routine.settle(row[2],Vector3.ZERO,0.)
		routines[row[0]]=routine
	fish=art.get_node("Minnow")
	fish.reparent(people.Miso.get_node("MisoHead"),false)
	fish.position=Vector3(0,-.041,.241)
	art.queue_free()  # the old bodies stay in the file, unused
	song.spot("baker",Vector3(-9.5,1,-39.35),"Talk to Nell")
	song.spot("florist",Vector3(2.5,1,-39.85),"Talk to Iva")
	var ui:=CanvasLayer.new()
	add_child(ui)
	caption.anchor_left=.5
	caption.anchor_right=.5
	caption.offset_left=-415
	caption.offset_right=415
	caption.position.y=168
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_constant_override("outline_size",5)
	caption.add_theme_color_override("font_outline_color",Color("23192b"))
	caption.add_theme_font_size_override("font_size",19)
	ui.add_child(caption)
	add_child(lake)
	add_child(foot)
	add_child(purr)
	lake.stream=preload("res://assets/bellhaven/lakeside.wav")
	lake.finished.connect(lake.play)
	foot.stream=Synth._render(.117,func(t:float):return .24*exp(-36*t)*(sin(376*t)+.61*sin(845*t)+.34*sin(1937*t)))
	purr.stream=Synth._render(.61,func(t:float):return .1*sin(t*912.+5.*sin(16.*t))*sin(5.1*t)*sin(5.1*t))
	if DisplayServer.get_name()!="headless":lake.play()
	update_day(0.)

func say(text:String):
	caption.text=text
	until=clock+3.7

func _unhandled_input(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return
	if e.keycode==KEY_M:
		mute=not mute
		lake.stream_paused=mute
		say("Village sounds off" if mute else "Village sounds on")
	if e.keycode==KEY_F12 and not level.hud.in_dialogue() and not level.hud.is_paused() and not Perf.benchmark_running():
		var minute:=fmod(Game.minutes,1440.)
		var dest:float=1440.+STOPS[0]
		for m in STOPS:
			if m>minute:
				dest=m
				break
		Game.minutes+=dest-minute
		update_day(0.)
		say("Time passes  •  "+Game.clock_text())

func at(route:Array,m:float)->Vector3:
	for i in range(1,route.size()):
		if m<=route[i][0]:
			var a:Vector3=route[i-1][1]
			var b:Vector3=route[i][1]
			if absf(a.y-b.y)>5:return a if m<route[i][0] else b
			return a.lerp(b,(m-route[i-1][0])/(route[i][0]-route[i-1][0]))
	return route[0][1]

func animate_actor(id:String,dt:float,speed:=0.):
	var body:Villager=bodies[id]
	if not people[id].visible:return
	var camera:=get_viewport().get_camera_3d()
	if camera:body.set_detail(Villager.detail_for(camera.global_position.distance_to(body.global_position)))
	var close:bool=level.player.global_position.distance_to(body.global_position)<3.2
	body.look_toward(level.player.global_position+Vector3.UP*1.5 if close else null)
	# LakeSong speaks for Orren itself, so he is known by who stands with him.
	body.talking=level.hud.in_dialogue() and (speaker==id or (id=="Orren" and speaker.is_empty() and close))
	body.animate(dt,speed)

func update_day(dt:float):
	var m:=fmod(Game.minutes,1440.)
	for id in ["Orren","Miso"]:
		var body:Node3D=people[id]
		var cat:bool=id=="Miso"
		var route:Array=MISO if cat else ORREN
		body.position=at(route,m)
		var v:=at(route,minf(m+.001,1440.))-body.position
		var walk:=Vector2(v.x,v.z).length()>.0001 and absf(v.y)<1.
		var facing:=0. if cat else PI
		if body.position.y < -5:facing=-1.1
		elif body.position.x>7:facing=-.55
		if walk:facing=atan2(v.x,v.z)
		elif body.position.distance_to(level.player.position)<2.2:
			var to:=level.player.position-body.position
			facing=atan2(to.x,to.z)
		body.rotation.y=lerp_angle(body.rotation.y,facing,clampf(dt*7.,0.,1.)) if dt>0 else facing
		var point:Interactable=song.targets["cat" if cat else "fisher"]
		point.position=body.position+Vector3.UP*(.65 if cat else 1.)
		if cat:
			var asleep:=body.position.y< -5
			point.prompt="Greet Miso" if asleep else "Pet Miso"
			body.scale.y=(.68+.025*sin(clock*2.7)) if asleep else 1.
			body.get_node("MisoTail").rotation.z=sin(clock*2.)*.54
			body.get_node("MisoHead").rotation.x=.31 if asleep else .09*sin(clock*3.)
			for j in 4:body.get_node("Paw%d"%j).rotation.x=.5*sin(clock*11.)*([1,-1,-1,1][j]) if walk else 0.
			fish.visible=m>=730 and m<738
		else:
			var moored:bool=body.position==MOOR
			if moored:routines.Orren.step(dt)
			bodies.Orren.play(routines.Orren.doing if moored else "idle")
			var gone:=Vector2(body.position.x-last_at.x,body.position.z-last_at.z).length()
			animate_actor(id,dt,gone/dt if walk and dt>0. and gone<3. else 0.)
			last_at=body.position
	for id in ["Nell","Iva"]:
		var baker:bool=id=="Nell"
		var open:bool=(m>=360 and m<1080) if baker else (m>=480 and m<1140)
		var actor:Node3D=people[id]
		actor.visible=open
		actor.position=Vector3(-9.5,.08,-40.84) if baker else Vector3(2.5,.08,-41.34)
		var to:=level.player.position-actor.position
		var facing:=clampf(atan2(to.x,to.z),-.8,.8) if to.length()<3.5 else .22*sin(clock*.67)
		actor.rotation.y=lerp_angle(actor.rotation.y,facing,clampf(dt*5.,0.,1.)) if dt>0. else facing
		var alone:=to.length()>3.5
		if open and alone:routines[id].step(dt)
		bodies[id].play(routines[id].doing if alone else "idle")
		animate_actor(id,dt)
		var target:Interactable=song.targets["baker" if baker else "florist"]
		target.enabled=open
		target.unavailable_prompt="Bakery  •  06:00–18:00" if baker else "Flowers  •  08:00–19:00"

func chat(id:String):
	speaker={"baker":"Nell","florist":"Iva"}.get(id,"")
	match id:
		"cat":
			if not mute:purr.play()
			if fish.visible:
				song.remember("minnow")
				song.read("Miso",["A little silver tail sticks out of his mouth. He looks you square in the eye and purrs."])
			elif people.Miso.position.y< -5:
				song.read("Miso",["One ear turns toward you. The rest of the cat stays asleep."])
			else:song.read("Miso",["He rubs his cheek against your boot, then checks the other one for fish."])
		"baker":
			if song.seen("bread"):song.read("Nell",["I kept the heel of the loaf for you. Still warm."])
			else:
				song.remember("bread")
				song.read("Nell",["Come early if you like the crust. Come late if you want to hear Iva argue with the gulls.","I’ll put a heel aside for you."])
		"florist":
			if song.seen("minnow"):song.read("Iva",["You saw him too? That orange menace owes Mina three minnows and me a whole pot of mint."])
			elif song.seen("letter"):song.read("Iva",["The ferry steps? My gran grew Chimecups there. She swore they rang before the boats came in."])
			else:song.read("Iva",["The purple ones by the lane are Chimecups. See the little gold rims?","Miso sleeps through the noon bell, unless there’s fish on the counter."])

func _process(dt):
	clock+=dt
	var talking:=level.hud.in_dialogue()
	if not talking:
		speaker=""
		update_day(dt)
	else:
		for id in bodies:animate_actor(id,dt)
	caption.visible=not talking and clock<until
	var p:=level.player
	if p.position.distance_to(COUNTER)<10 and not talking and clock>=next_line and people.Nell.visible and people.Iva.visible:
		var lines:=["Nell:  Iva, has anyone claimed that basket?","Iva:  Miso’s sitting in it. I’d say he has.","Nell:  That was for my rolls.","Iva:  I’ll trade you a basket for two of them."]
		say(lines[exchange])
		exchange=(exchange+1)%lines.size()
		next_line=clock+(36. if exchange==0 else 5.)
	lake.volume_db=-34. if song.inside else (-4. if p.position.x>4 else -9.)
	step_left-=dt
	if DisplayServer.get_name()!="headless" and not mute and p.is_on_floor() and p.velocity.length()>1. and step_left<=0:
		foot.pitch_scale=1.24 if song.inside or p.position.x>7 else .94
		foot.volume_db=-13.
		foot.play()
		step_left=.29 if p.velocity.length()>5 else .42
