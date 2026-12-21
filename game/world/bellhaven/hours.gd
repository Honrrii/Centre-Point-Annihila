extends Node3D
@onready var sun: DirectionalLight3D = $"../Sun"
@onready var env: Environment = $"../WorldEnvironment".environment
var heavens := ShaderMaterial.new()
var lamps: Array[OmniLight3D] = []
var glass := StandardMaterial3D.new()
var preview := -1
var economy := false
var mist := false
var elapsed := 0.0
var timer := 0.0
var label := Label.new()
const TIMES = [6.25,12.0,17.5,18.45,22.5]
const NAMES = ["Sunrise","Midday","Golden hour","Dusk","Moonlight"]
var groups := {}
func block(p: Vector3, size: Vector3, key: String):
	if not groups.has(key): groups[key] = []
	groups[key].append(Transform3D(Basis.from_scale(size),p))

func _ready():
	env.sky = Sky.new()
	heavens.shader = preload("res://world/bellhaven/heavens.gdshader")
	env.sky.sky_material = heavens
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_density = .0028
	glass.albedo_color = Color("ffc466")
	glass.emission_enabled = true
	glass.emission = Color("ffad44")
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(label)
	label.position = Vector2(30,118)
	label.add_theme_constant_override("outline_size",5)
	label.add_theme_color_override("font_outline_color",Color("242031"))
	for pos in [Vector3(-3.65,0,-11),Vector3(2.55,0,-21),Vector3(-5.85,0,-29),Vector3(5.45,0,-33.4),Vector3(-5.32,0,-37.7),Vector3(5.38,0,-39.2)]:
		var p: Vector3 = pos
		block(p+Vector3.UP*1.12,Vector3(.115,2.24,.115),"oak")
		for y in [.18,2.21,2.73]:
			block(p+Vector3.UP*y,Vector3(.39,.09,.39),"iron")
		block(p+Vector3.UP*2.47,Vector3(.27,.46,.27),"glass")
		for x in [-.15,.15]:
			for z in [-.15,.15]: block(p+Vector3(x,2.47,z),Vector3(.038,.5,.038),"iron")
		block(p+Vector3.UP*2.83,Vector3(.24,.13,.24),"iron")
		block(p+Vector3.UP*2.95,Vector3(.085,.14,.085),"brass")
		light(p+Vector3.UP*2.44)
	light(Vector3(-8,2,-22))
	for i in 3:
		var house: Node3D = get_node("../Graybox/Cottage%d"%i)
		var p := house.position
		for y in [-1.46,.95,1.64]:
			block(p+Vector3.UP*y,Vector3(5.16,.155,4.56),"oak")
		for x in [-2.5,2.5]:
			for z in [-2.2,2.2]:
				block(p+Vector3(x,0,z),Vector3(.19,3.4,.19),"oak")
		for side in [-1,1]:
			var q := p+Vector3(2.55,0,side*1.36)
			window(q,false)
			window(p+Vector3(side*1.12,0,2.24),true)
		block(p+Vector3(2.59,.36,0),Vector3(.19,.16,1.28),"oak")
		for side in [-1,1]:block(p+Vector3(2.56,-.7,side*.55),Vector3(.14,2.02,.12),"oak")
		block(p+Vector3(2.64,-.59,.34),Vector3(.12,.1,.12),"brass")
	for key in groups:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		var mat := StandardMaterial3D.new()
		if key=="glass": mat=glass
		else: mat.albedo_color = Color({"iron":"37313a","oak":"6b3925","brass":"de9141"}[key])
		mesh.material=mat
		var batch := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=groups[key].size()
		for i in mm.instance_count: mm.set_instance_transform(i,groups[key][i])
		batch.multimesh=mm
		if key=="glass" or key=="iron": batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
	apply_time()

func window(q:Vector3,front:bool):
	var across := Vector3.RIGHT if front else Vector3.BACK
	var out := Vector3.BACK if front else Vector3.RIGHT
	block(q,across*.84+Vector3.UP*1.14+out*.06,"glass")
	for n in [-1,0,1]:
		block(q+out*.05+across*n*.43,across*.07+Vector3.UP*1.25+out*.11,"oak")
		block(q+out*.05+Vector3.UP*n*.57,across*1.01+Vector3.UP*.08+out*.11,"oak")
	block(q+Vector3.DOWN*.68,across*1.07+Vector3.UP*.14+out*.36,"oak")

func light(p:Vector3):
	var lamp := OmniLight3D.new()
	lamp.position=p
	lamp.light_color=Color("ffad5c")
	lamp.omni_range=6.6
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=22.
	lamp.distance_fade_length=9.
	add_child(lamp)
	lamps.append(lamp)

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F2: preview=(preview+1)%TIMES.size()
			KEY_F3: preview=-1
			KEY_F4: economy=not economy
			KEY_F6: mist=not mist
			_: return
		apply_time()

func _process(delta):
	elapsed+=delta
	timer-=delta
	if timer<=0:
		timer=.25 if not economy else 1.
		apply_time()

func apply_time():
	var hour:float=TIMES[preview] if preview>=0 else fmod(Game.minutes/60.,24.)
	var a:float=(hour-6.)*PI/12.
	var h:=sin(a)
	var day:=smoothstep(-.21,.23,h)
	var gold:=1.-smoothstep(.05,.49,absf(h-.07))
	var phase:=floorf(Game.minutes/1440.)*TAU/8.
	var solar:=Vector3(cos(a),h,-.49).normalized()
	var lunar:=Vector3(-cos(a),-h,-.66).normalized()
	heavens.set_shader_parameter("solar",solar)
	heavens.set_shader_parameter("lunar",lunar)
	heavens.set_shader_parameter("phase",phase)
	heavens.set_shader_parameter("daylight",day)
	heavens.set_shader_parameter("amber",gold)
	heavens.set_shader_parameter("drift",elapsed*.004 if not economy else 0.)
	var dir:=solar if h>=0. else lunar
	dir.y=maxf(.14,dir.y)
	sun.look_at(-dir,Vector3.UP)
	sun.light_color=Color("9ebaff").lerp(Color("fff1d7").lerp(Color("ff974f"),gold),day)
	sun.light_energy=lerpf(.22+.13*cos(phase),1.56,day)*(.56+.44*smoothstep(.0,.26,absf(h)))
	sun.directional_shadow_max_distance=35. if economy else 70.
	env.ambient_light_color=Color("8aabff").lerp(Color("ffccba") if gold>.999 else Color("d6e7ff").lerp(Color("ffccba"),gold),day)
	env.ambient_light_energy=lerpf(.32,.65,day)
	env.fog_light_color=Color("48558b").lerp(Color("aedbff").lerp(Color("ffb779"),gold),day)
	env.ssao_enabled=not economy
	env.glow_enabled=not economy
	var warmth:=1.-smoothstep(-.1,.32,h)
	glass.emission_energy_multiplier=.17+warmth*2.5
	for lamp in lamps:
		lamp.visible=not economy and warmth>.02
		lamp.light_energy=warmth*3.4
	label.text=("Lighting preview • "+NAMES[preview]+"   F3 return" if preview>=0 else "")+("   F4 • Economy" if economy else "")
	env.fog_density=.014 if mist else .0028
	if mist:
		label.text+="   F6 • Lake mist"
		sun.light_energy*=.68
	var blooms := get_node_or_null("../Countryside/Chimecup") as MultiMeshInstance3D
	if blooms:
		blooms.material_override.set_shader_parameter("bloom",warmth*(.41+.16*cos(phase)))
