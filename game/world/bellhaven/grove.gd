extends Node3D
func _ready() -> void:
	var library := preload("res://assets/bellhaven/grove.glb").instantiate()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/bellhaven/grove.json"))
	for id in data:
		var source := library.get_node(id) as MeshInstance3D
		var tree: bool = id in ["HoneyOak","RiverBirch","EmberMaple"]
		var batch := MultiMeshInstance3D.new()
		batch.name = id
		var items := MultiMesh.new()
		items.transform_format = MultiMesh.TRANSFORM_3D
		items.mesh = source.mesh
		items.instance_count = data[id].size()
		for i in items.instance_count:
			var row: Array = data[id][i]
			var pos := Vector3(row[0],row[1],row[2])
			items.set_instance_transform(i,Transform3D(Basis(Vector3.UP,row[4]).scaled(Vector3.ONE*row[3]),pos))
			if tree and pos.y==0 and pos.z > -52 and pos.x > -16 and pos != Vector3(-5.5,0,4):
				var trunk := StaticBody3D.new()
				var shape := CollisionShape3D.new()
				var cylinder := CylinderShape3D.new()
				cylinder.radius = (.19 if id=="RiverBirch" else .33)*row[3]
				cylinder.height = 3.6
				shape.shape = cylinder
				trunk.add_child(shape)
				add_child(trunk)
				trunk.position = pos+Vector3.UP*1.8
		batch.multimesh = items
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://world/bellhaven/leaves.gdshader")
		if tree or id in ["Sedge","Chimecup","Rush"]:
			mat.set_shader_parameter("amount",.075 if tree else .042)
			mat.set_shader_parameter("height",6.0 if tree else .47)
		batch.material_override = mat
		if id in ["Sedge","Litter","Summit"]:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
	library.free()
	for i in 13:
		var body := Node3D.new()
		add_child(body)
		fliers.append(body)
		var bird := i>=8
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("fff2d6") if bird else [Color("ffc13d"),Color("58d8fa")][i%2]
		var wing := SphereMesh.new()
		wing.radius = .5
		wing.height = 1
		wing.radial_segments = 8
		wing.rings = 4
		wing.material = mat
		for side in [-1,1]:
			var joint := Node3D.new()
			body.add_child(joint)
			var tip := MeshInstance3D.new()
			joint.add_child(tip)
			tip.mesh = wing
			tip.scale = Vector3(.85,.062,.25) if bird else Vector3(.074,.009,.101)
			tip.position.x = tip.scale.x*.48*side
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var autumn := BoxMesh.new()
	autumn.size = Vector3(.105,.005,.057)
	var amber := StandardMaterial3D.new()
	amber.albedo_color = Color("ee8c22")
	autumn.material = amber
	for i in 18:
		var leaf := MeshInstance3D.new()
		add_child(leaf)
		leaf.mesh = autumn
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drift.append(leaf)

var fliers: Array[Node3D] = []
var drift: Array[MeshInstance3D] = []
var clock := 0.0

func _process(delta: float) -> void:
	clock += delta
	for i in fliers.size():
		var t := clock + i*6.93
		var body := fliers[i]
		var bird := i>=8
		var a := t*.21 if bird else t
		body.position = Vector3(27+17*cos(a),10+sin(t*.6)+i*.25,-32+17*sin(a)) if bird else Vector3((-4.8 if i%2==0 else 2.6)+cos(a),.92+.32*sin(2.5*t),-7-i*2.75+sin(a))
		body.rotation.y = -a
		var flap := .21+.32*sin(t*4.) if bird else .64+.68*sin(t*27.)
		body.get_child(0).rotation.z = -flap
		body.get_child(1).rotation.z = flap
	for i in drift.size():
		var t := clock+i*3.73
		var p: Vector3 = [Vector3(-5.5,0,4),Vector3(-7.35,0,-19),Vector3(4.6,0,-26)][i%3]
		drift[i].position = p+Vector3(sin(t)+cos(i)*1.6,5.25-fmod(t*.64,5.4),cos(t*.7)+sin(i)*1.6)
		drift[i].rotation = Vector3(t*.8,t*.6,t*1.28)
