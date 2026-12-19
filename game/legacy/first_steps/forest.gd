extends "res://legacy/first_steps/shapes.gd"

var terrain := StaticBody3D.new()
var rng := RandomNumberGenerator.new()
var flies := MultiMeshInstance3D.new()
var sparks: Array[Vector3] = []

func river(x: float) -> float:
	return 1.8*sin(x*0.28)

func wet(pos: Vector3) -> bool:
	return absf(pos.z-river(pos.x)) < 2.1 and absf(pos.x)>1.9 and pos.y<0.2

func tree(x: float,z: float, height: float):
	var p := Vector3(x,0,z)
	var d := height*0.084
	stamp("trunk", p+Vector3.UP*height*0.46, Vector3(d,height,d),"453134")
	if absf(x)<27 and absf(z)<27:
		solid(terrain,p+Vector3.UP*3,Vector3(d*0.7,6,d*0.7))
	for k in 3:
		var angle := k*TAU/3
		var offset := Vector3(sin(angle),0,cos(angle))
		stamp("trunk",p+offset*d*0.42,Vector3(d*0.6,d*1.6,d*0.6),"503a31")
		var bough := p+offset*height*0.12+Vector3.UP*height*(0.52+0.13*k)
		stamp("orb",bough,Vector3(0.54,0.31,0.55)*height,["114739","227049","54963b"][k])
	stamp("orb",p+Vector3.UP*height*0.94,Vector3(0.49,0.34,0.5)*height,"82ae43")

func _ready():
	add_child(terrain)
	rng.seed = 582
	# The water is shallow enough to wade across at a cost.
	solid(terrain,Vector3(0,-0.5,0),Vector3(60,1,60))
	stamp("box",Vector3(0,-0.51,0),Vector3(120,1,120),"446d35")
	for s in [-1,1]:
		solid(terrain,Vector3(27*s,3,0),Vector3(1,7,56))
		solid(terrain,Vector3(0,3,27*s),Vector3(56,7,1))
	for i in 64:
		var a := TAU*i/64
		var p := Vector3(sin(a),0,cos(a))
		var h := rng.randf_range(17,45)
		stamp("cone",p*55,Vector3(24,h*2,26),"415269")
		stamp("orb",p*29,Vector3(7,rng.randf_range(4,13),8),"475349")
	for i in range(-55,56):
		var x := i*0.5
		stamp("box",Vector3(x,0.02,river(x)),Vector3(0.51,0.08,4.2),"298687")
		stamp("box",Vector3(x,0.066,river(x)+rng.randf_range(-2,2)),Vector3(0.48,0.01,0.06),"92cfc0")
		if absf(x)>3:
			stamp("orb",Vector3(x,0,river(x)+2.15),Vector3(0.8,0.55,0.85),"647063")
	for z in range(-22,24):
		if abs(z)>3:
			stamp("orb",Vector3(sin(z*0.31)*0.6,0,z),Vector3(3.6+0.45*sin(z*1.7),0.075,3.8),"947544")
	for i in range(-9,10):
		stamp("box",Vector3(0,0.06,i*0.4),Vector3(3.85,0.14,0.37),"75472a" if i%2 else "895d38")
	for s in [-1,1]:
		for z in [-3,0,3]:
			stamp("trunk",Vector3(1.85*s,0.5,z),Vector3(0.32,1.3,0.32),"483832")
			stamp("orb",Vector3(1.85*s,1.2,z),Vector3.ONE*0.23,"*ffda78")
		stamp("box",Vector3(1.85*s,0.8,0),Vector3(0.12,0.16,6.4),"634338")
		solid(terrain,Vector3(1.85*s,0.45,0),Vector3(0.22,0.9,6.4))
	for i in 400:
		var x := rng.randf_range(-36,36)
		var z := rng.randf_range(-36,36)
		if absf(x)<3.6 or absf(z-river(x))<3 or absf(absf(x)-11)<2.3 or absf(absf(z)-10)<2.3:
			continue
		tree(x,z,rng.randf_range(7,18))
	for i in 7800:
		var x := rng.randf_range(-27,27)
		var z := rng.randf_range(-27,27)
		if absf(x)<2 or absf(z-river(x))<2.3:
			continue
		var p := Vector3(x,0,z)
		var h := rng.randf_range(0.15,0.65)
		stamp("cone",p+Vector3.UP*h*0.45,Vector3(0.21,h,0.2),["3f8938","8ca838","18623c"][i%3],sin(i)*0.4)
		if i%14==0:
			stamp("orb",p+Vector3.UP*h,Vector3(0.17,0.13,0.17),["*ffbf52","*f898c7","*fff6c2"][i%3])
		if i%24==0:
			sparks.append(p+Vector3.UP*rng.randf_range(0.4,3.0))
	# Ruined gateway at the far end of the pilgrim road.
	for s in [-1,1]:
		for i in 6:
			stamp("box",Vector3(s*2.7,i+0.5,-20),Vector3(1.3,0.96,1.7),"627269")
		solid(terrain,Vector3(s*2.7,3,-20),Vector3(1.3,6,1.7))
		for k in 5:
			stamp("box",Vector3(s*(4.2+k*1.45),0,-20),Vector3(1.4,7-k,1.4),"485a55")
		solid(terrain,Vector3(s*7,1,-20),Vector3(7,2,1.4))
	for i in range(-5,6):
		var a := i*0.285
		stamp("box",Vector3(2.7*sin(a),5.7+2.7*cos(a),-20),Vector3(0.94,1.42,1.8),"718171",a)
	bake()
	flies.multimesh = MultiMesh.new()
	flies.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	flies.multimesh.mesh = geometry("orb","*fff588")
	flies.multimesh.instance_count = sparks.size()
	add_child(flies)

func _process(_delta):
	var t := Time.get_ticks_msec()*0.001
	for i in sparks.size():
		var p := sparks[i]+Vector3(sin(t+i),0.42*sin(t*1.3+i),cos(i+t))
		var size := 0.045+0.03*sin(t*3+i)
		flies.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),p))
