extends "res://legacy/first_steps/shapes.gd"

var joints: Array[Node3D] = []
var cape: MeshInstance3D
var stride := 0.0

func _ready():
	for side in [-1,1]:
		for arm in [false,true]:
			var limb := Node3D.new()
			add_child(limb)
			joints.append(limb)
			if arm:
				limb.position = Vector3(side*0.32,1.31,0)
				part(limb,"trunk",Vector3(0,-0.27,0),Vector3(0.2,0.62,0.2),"352a34")
				part(limb,"orb",Vector3.ZERO,Vector3(0.32,0.28,0.36),"b58345")
			else:
				limb.position = Vector3(side*0.15,0.83,0)
				part(limb,"trunk",Vector3(0,-0.3,0),Vector3(0.23,0.62,0.26),"282338")
				part(limb,"box",Vector3(0,-0.69,-0.04),Vector3(0.23,0.28,0.32),"432c26")
	part(self,"trunk",Vector3(0,1,0),Vector3(0.73,0.77,0.53),"263145")
	part(self,"trunk",Vector3(0,0.92,0),Vector3(0.8,0.11,0.56),"a17844")
	part(self,"orb",Vector3(0,1.61,0),Vector3(0.61,0.65,0.62),"87243b")
	part(self,"orb",Vector3(0,1.59,-0.16),Vector3(0.48,0.48,0.39),"110f23")
	part(self,"orb",Vector3(0,1.39,0),Vector3(0.83,0.23,0.66),"c63136")
	cape = part(self,"trunk",Vector3(0,0.92,0.29),Vector3(0.93,1.02,0.18),"ad2036")
	var clasp := part(self,"box",Vector3(0,1.22,0.39),Vector3(0.17,0.17,0.06),"*ffce79")
	clasp.rotation.z = PI/4

func pose(delta: float, speed: float, airborne: bool, dodge: bool):
	stride += delta*speed*1.95
	var swing := sin(stride)*minf(speed*0.115,0.85)
	for i in joints.size():
		var sign_dir := 1 if i in [0,3] else -1
		joints[i].rotation.x = sign_dir*(0.53 if airborne else swing)
	cape.rotation.x = -0.18-speed*0.035+0.055*sin(Time.get_ticks_msec()*0.005)
	rotation.x = -0.55 if dodge else -speed*0.015
