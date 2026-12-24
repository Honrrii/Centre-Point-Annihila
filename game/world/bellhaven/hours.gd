## Bellhaven's day: sun, moon, sky, fog, lamps and water colour from Game.minutes.
## The only lighting system. env004/surroundings.gd supplies the lamp positions,
## env004/quality.gd says which effects this machine should pay for.
extends Node3D
@onready var sun: DirectionalLight3D = $"../Sun"
@onready var env: Environment = $"../WorldEnvironment".environment
var heavens := ShaderMaterial.new()
var lamps: Array[OmniLight3D] = []
var preview := -1
var economy := false
var mist := false
var elapsed := 0.0
var timer := 0.0
var label := Label.new()
const TIMES = [6.25,12.0,17.5,18.45,22.5]
const NAMES = ["Sunrise","Midday","Golden hour","Dusk","Moonlight"]
## Set by quality.gd.
var volumetric := true
var occlusion := true
var fine_shadows := true
var bounce := false
## Distant haze by clear day; Greater Bellhaven's long views ask for less.
var haze := .0021
## Set by the region's weather; all 0 is the clear sky ENV-004 was painted for.
var cloud := 0.0
var rain := 0.0
var murk := 0.0
## 1 while the player stands in one of the region's open buildings.
var roofed := 0.0
## Another land's own light, laid over the hour: `sun`, `shade` and `air` are colours
## to lean towards, their alpha how far; `strength` and `fill` multiply. Empty here.
var mood := {}
## What a window shows from inside, for whoever paints rooms.
var outside := Color.WHITE
@onready var surroundings: Surroundings = $"../Surroundings"
@onready var song: Node3D = get_node_or_null("../LakeSong")

func _ready():
	env.sky = Sky.new()
	heavens.shader = preload("res://world/bellhaven/heavens.gdshader")
	env.sky.sky_material = heavens
	# Only distant haze reads the sky's radiance, so a small, gradual one will do.
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_density = .0021
	env.fog_aerial_perspective = .55
	env.fog_sky_affect = .0
	env.fog_sun_scatter = .22
	env.volumetric_fog_length = 90.
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_anisotropy = .55
	env.volumetric_fog_ambient_inject = .35
	env.volumetric_fog_sky_affect = 0.
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssao_power = 1.5
	env.ssao_light_affect = .12
	env.ssil_radius = 4.
	env.tonemap_exposure = 1.06
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	sun.shadow_blur = 1.3
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_split_1 = .09
	sun.directional_shadow_split_2 = .22
	sun.directional_shadow_split_3 = .5
	sun.light_angular_distance = .5
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(label)
	label.position = Vector2(30,118)
	label.add_theme_constant_override("outline_size",5)
	label.add_theme_color_override("font_outline_color",Color("242031"))
	for at in surroundings.lamp_posts():
		light(at+Vector3(.42 if at.x<0 else -.42,2.0,0))
	if not surroundings.lamp_posts().is_empty():
		light(Vector3(-8,2,-22))
	for hearth in surroundings.hearths():
		var lamp := light(hearth[0])
		lamp.set_meta("strength",hearth[1])
		lamp.omni_range=hearth[2]
	apply_time()

func light(p:Vector3)->OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position=p
	lamp.light_color=Color("ffad5c")
	lamp.omni_range=6.6
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=22.
	lamp.distance_fade_length=9.
	add_child(lamp)
	lamps.append(lamp)
	return lamp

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
	# Low sun turns amber, noon stays cream; shade takes the sky's blue so light
	# and shadow differ in colour, not only in brightness.
	sun.light_color=Color("8fb0ff").lerp(Color("fff0d2").lerp(Color("ff8f45"),gold),day)
	sun.light_energy=lerpf(.26+.15*cos(phase),1.75,day)*(.56+.44*smoothstep(.0,.26,absf(h)))
	sun.directional_shadow_max_distance=35. if economy else (90. if fine_shadows else 55.)
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if fine_shadows and not economy else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	env.ambient_light_color=Color("6f8fe0").lerp(Color("b9d2ff").lerp(Color("d9a8b4"),gold*.8),day)
	env.ambient_light_energy=lerpf(.34,.62+.2*gold,day)
	env.fog_light_color=Color("35467f").lerp(Color("a9cdea").lerp(Color("f0a878"),gold*.85),day)
	env.ssao_enabled=occlusion and not economy
	env.ssil_enabled=bounce and not economy
	env.glow_enabled=not economy
	var warmth:=1.-smoothstep(-.1,.32,h)
	for lamp in lamps:
		lamp.visible=not economy and warmth>.02
		lamp.light_energy=warmth*(lamp.get_meta("strength",1.)*3.4)
	surroundings.night=1.-smoothstep(-.12,.1,h)
	var rim:=Color(.088,.107,.235).lerp(Color(.76,.89,1.),day).lerp(Color(1.25,.55,.28),gold*.8)
	var top:=Color(.012,.018,.07).lerp(Color(.06,.32,.74),day).lerp(Color(.16,.13,.36),gold*.75)
	Looks.set_time(smoothstep(.05,.85,warmth),lerpf(.0,1.,day)*(1.-.35*gold),rim,top)
	outside=Color(.05,.08,.2).lerp(Color(.86,.93,1.).lerp(Color(1.3,.62,.3),gold*.8),day)
	var indoors:bool=song!=null and song.inside
	sun.visible=not indoors
	if indoors:
		song.rooms.set_outside(outside)
		env.ambient_light_color=Color("7f86b8").lerp(Color("c9b8b0"),day)
		env.ambient_light_energy=lerpf(.24,.62,day)
	# Mist gathers over the lake at both ends of the day and burns off by noon.
	var dawn:=gold*(1.25 if a<PI*.5 or a>PI*1.5 else .7)
	env.volumetric_fog_enabled=volumetric and not economy and not indoors
	env.volumetric_fog_density=.0035+.009*dawn+.003*(1.-day)+(.035 if mist else 0.)
	env.volumetric_fog_albedo=Color("8fa4d8").lerp(Color("eef4ff").lerp(Color("ffdcc0"),gold),day)
	label.text=("Lighting preview • "+NAMES[preview]+"   F3 return" if preview>=0 else "")+("   F4 • Economy" if economy else "")
	env.fog_density=.014 if mist else haze+.0012*dawn*haze/.0021
	if mist:
		label.text+="   F6 • Lake mist"
		sun.light_energy*=.68
	heavens.set_shader_parameter("overcast",cloud)
	if not mood.is_empty():
		_mood(day)
	# Fair-weather clouds draw their shadows over the land (sky_shade.gdshaderinc).
	RenderingServer.global_shader_parameter_set("cloud_dark",0. if indoors else .42*day*(1.-cloud)*(1.-murk))
	if cloud+rain+murk>.001:
		_weather(day,gold)
	if roofed>.001:
		env.ambient_light_color=env.ambient_light_color.lerp(Color("b08a78").lerp(Color("d2c2b4"),day),roofed*.85)
		env.ambient_light_energy=lerpf(env.ambient_light_energy,lerpf(.62,.95,day),roofed)
	var blooms := get_node_or_null("../Countryside/Chimecup") as MultiMeshInstance3D
	if blooms:
		blooms.material_override.set_shader_parameter("bloom",warmth*(.41+.16*cos(phase)))

func _mood(day:float):
	var by:=lerpf(.35,1.,day)
	for part in [["sun",sun,"light_color"],["shade",env,"ambient_light_color"],["air",env,"fog_light_color"]]:
		if mood.has(part[0]):
			var c:Color=mood[part[0]]
			var was:Color=part[1].get(part[2])
			# The hour keeps its brightness, the land gives the colour.
			part[1].set(part[2],was.lerp(Color(c,1.)*(was.get_luminance()/maxf(c.get_luminance(),.05)),c.a*by))
	sun.light_energy*=mood.get("strength",1.)
	env.ambient_light_energy*=mood.get("fill",1.)

## Cloud takes the sun's edge and colour and gives some of it back as even sky
## light; rain and fog close the distance.
func _weather(day:float,gold:float):
	sun.light_energy*=1.-.8*cloud
	sun.light_color=sun.light_color.lerp(Color("c9d6e4"),cloud*.7)
	env.ambient_light_color=env.ambient_light_color.lerp(Color("64789f").lerp(Color("c3ccd6"),day),cloud*.75)
	env.ambient_light_energy*=1.+.42*cloud*day
	var grey:=Color("2c3652").lerp(Color("aab4bf").lerp(Color("c0a79c"),gold*.6),day)
	env.fog_light_color=env.fog_light_color.lerp(grey,maxf(cloud,murk)*.9)
	env.fog_density=lerpf(env.fog_density,.0032,rain)
	env.fog_density=maxf(env.fog_density,lerpf(0.,.021,murk*murk))
	env.volumetric_fog_density+=.03*murk*murk
	env.fog_sky_affect=.85*murk
	if murk<=.001:env.fog_sky_affect=0.
