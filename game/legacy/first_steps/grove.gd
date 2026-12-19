extends "res://legacy/first_steps/shapes.gd"

const START := Vector3(0,0.18,19)
const LIGHTS := [Vector3(-11,0,10), Vector3(11,0,10), Vector3(0,0,-10)]
const SHRINE := Vector3(0,0,-19)
var forest := preload("res://legacy/first_steps/forest.gd").new()
var avatar := preload("res://legacy/first_steps/traveler.gd").new()
var player := CharacterBody3D.new()
var pivot := Node3D.new()
var arm := SpringArm3D.new()
var camera := Camera3D.new()
var hp := 100.0
var stamina := 100.0
var dodge := 0.0
var dash := Vector3.ZERO
var jump_request := false
var roll_request := false
var lights: Array[Node3D] = []
var collected := 0
var complete := false
var health_bar := ProgressBar.new()
var energy_bar := ProgressBar.new()
var status := Label.new()
var hint := Label.new()
var goal: Node3D
var music: AudioStreamPlayer
var message := ""
var message_time := 0.0

func _ready():
	add_child(forest)
	setup_sky()
	add_child(player)
	player.position = START
	var hit := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.86
	hit.shape = capsule
	hit.position.y = 0.93
	player.add_child(hit)
	player.add_child(avatar)
	add_child(pivot)
	pivot.add_child(arm)
	arm.add_child(camera)
	arm.add_excluded_object(player.get_rid())
	arm.spring_length = 5.2
	arm.margin = 0.25
	arm.rotation.x = -0.23
	camera.fov = 64
	camera.current = true
	pivot.position = START+Vector3.UP*1.52
	for p in LIGHTS:
		lights.append(beacon(p,"*ffdf70"))
	goal = beacon(SHRINE,"*81faff")
	setup_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if DisplayServer.get_name() != "headless":
		play_music()
	var party := preload("res://legacy/first_steps/party.gd").new()
	party.name = "Party"
	add_child(party)

func setup_sky():
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	sky.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("b1e1cd")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ccdcee")
	env.ambient_light_energy = 0.73
	env.fog_enabled = true
	env.fog_light_color = Color("74ab9f")
	env.fog_density = 0.017
	add_child(sky)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-54,-32,0)
	sun.light_color = Color("ffedbd")
	sun.light_energy = 1.09
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42

func beacon(pos: Vector3, color: String) -> Node3D:
	for i in 3:
		var d := 1.45-i*0.27
		part(self,"trunk",pos+Vector3.UP*(0.16+i*0.34),Vector3(d,0.33,d),"415153")
	solid(forest.terrain,pos+Vector3.UP*0.5,Vector3(1,1,1))
	var gem := Node3D.new()
	add_child(gem)
	gem.position = pos+Vector3.UP*1.85
	for s in [-1,1]:
		var half := part(gem,"cone",Vector3.UP*0.28*s,Vector3(0.62,0.56,0.62),color)
		half.rotation.x = PI if s<0 else 0.0
	var lamp := OmniLight3D.new()
	gem.add_child(lamp)
	lamp.light_color = Color(color.substr(1))
	lamp.light_energy = 4.0
	lamp.omni_range = 6
	return gem

func caption(layer: CanvasLayer, label: Label, pos: Vector2, size: int):
	layer.add_child(label)
	label.position = pos
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",Color("fff1c6"))
	label.add_theme_color_override("font_outline_color",Color("151b29"))
	label.add_theme_constant_override("outline_size",6)

func bar(layer: CanvasLayer, meter: ProgressBar, y: float, color: String):
	layer.add_child(meter)
	meter.position = Vector2(34,y)
	meter.show_percentage = false
	meter.add_theme_font_size_override("font_size",1)
	for style in ["background","fill"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(color if style=="fill" else "151722")
		meter.add_theme_stylebox_override(style,box)
	meter.size = Vector2(244,9)

func setup_hud():
	var layer := CanvasLayer.new()
	add_child(layer)
	var heading := Label.new()
	caption(layer,heading,Vector2(32,18),25)
	heading.text = "S Y L V A R I S"
	bar(layer,health_bar,61,"cf4656")
	bar(layer,energy_bar,76,"8edd6c")
	caption(layer,status,Vector2(32,98),18)
	caption(layer,hint,Vector2(32,645),18)
	var controls := Label.new()
	caption(layer,controls,Vector2(32,677),15)
	controls.text = "WASD   Move     •     Shift   Sprint     •     Space   Jump     •     Q   Dodge     •     E   Interact     •     Esc   Cursor     •     R   Return"

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		pivot.rotation.y -= event.relative.x*0.003
		arm.rotation.x = clampf(arm.rotation.x-event.relative.y*0.003,-1.15,0.46)
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_SPACE: jump_request = true
			KEY_Q: roll_request = true
			KEY_E: interact()
			KEY_R: respawn()

func respawn():
	player.position = START
	player.velocity = Vector3.ZERO
	pivot.rotation.y = 0
	arm.rotation.x = -0.23
	dodge = 0
	hp = 100
	stamina = 100
	message = "The roots return you to the path. Your lights remain."
	message_time = 3

func nearby() -> int:
	for i in lights.size():
		if lights[i].visible and player.position.distance_to(LIGHTS[i]) < 2.7:
			return i
	return -1

func interact():
	var i := nearby()
	if i>=0:
		lights[i].hide()
		collected += 1
		message = ["The west root remembers rain.","The east root remembers fire.","The north root remembers your footsteps."][i]
		message_time = 3
	elif collected==3 and player.position.distance_to(SHRINE)<3 and not complete:
		complete = true
		goal.scale *= 2
		message = "The shrine answers. Somewhere beyond the trees, a thirteenth bell rings."
		message_time = 12

func _physics_process(delta):
	var x := int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	var z := int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	var direction := pivot.basis*Vector3(x,0,z).normalized()
	var moving := direction.length_squared()>0.01
	var sprint := moving and Input.is_physical_key_pressed(KEY_SHIFT) and stamina>1
	var on_ground := player.is_on_floor()
	dodge = maxf(0,dodge-delta)
	if roll_request and dodge<=0 and stamina>=28 and on_ground:
		dash = direction if moving else -avatar.basis.z.normalized()
		dash.y = 0
		dodge = 0.29
		stamina -= 28
	player.velocity.y -= 23*delta
	if jump_request and on_ground and dodge<=0 and stamina>=12:
		player.velocity.y = 8
		stamina -= 12
	jump_request = false
	roll_request = false
	var speed := 7.6 if sprint else 4.4
	if dodge>0:
		direction = dash
		speed = 13
	elif sprint:
		stamina = maxf(0,stamina-21*delta)
	else:
		stamina = minf(100,stamina+16*delta)
	player.velocity.x = direction.x*speed
	player.velocity.z = direction.z*speed
	player.move_and_slide()
	if moving or dodge>0:
		avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(-direction.x,-direction.z),minf(1,delta*16))
	avatar.pose(delta,Vector2(player.velocity.x,player.velocity.z).length(),not player.is_on_floor(),dodge>0)
	pivot.position = player.position+Vector3.UP*1.52
	var danger := forest.wet(player.position)
	if danger and dodge<=0:
		hp -= delta*38
		if hp<=0:
			respawn()
	health_bar.value = hp
	energy_bar.value = stamina
	status.text = "Gather the gold lights   %d / 3   ·   Left, right, across the bridge" % collected
	if collected==3:
		status.text = "Return the lights to the blue shrine" if not complete else "The Root Assembly   ·   Shrine awakened"
	message_time -= delta
	hint.text = message if message_time>0 else ""
	if nearby()>=0:
		hint.text = "E    Gather rootlight"
	elif not complete and player.position.distance_to(SHRINE)<3:
		hint.text = "E    Awaken the shrine" if collected==3 else "The shrine awaits three lights."
	elif danger:
		hint.text = "Blighted water! Reach the bank."
	for gem in lights+[goal]:
		gem.rotate_y(delta*1.4)
		gem.position.y = 1.85+sin(Time.get_ticks_msec()*0.002)*0.16

func play_music():
	get_tree().auto_accept_quit = false
	music = AudioStreamPlayer.new()
	add_child(music)
	music.stream = preload("res://legacy/first_steps/canopy.ogg")
	music.volume_db = -9
	music.play()

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(music):
		music.stop()
		# Let the mixer release the active stream before tearing down the scene.
		await get_tree().create_timer(0.15).timeout
		get_tree().quit()
