## Bellhaven's own trees and flowers, from Petra's placements in grove.json, plus
## the birds, butterflies and falling leaves. Since ENV-004 the plants are drawn
## with env004/flora.gd; the Chimecups are still Petra's grove.glb flowers.
extends Node3D

## grove.json names -> flora.gd kinds.
const PLANTS := {"HoneyOak": "oak", "RiverBirch": "birch", "EmberMaple": "maple", "Sedge": "grass_tall", "Rush": "reeds", "Bank": "boulder_a"}
var moved_trees := 0
var bank: FloraBank  # what tools/bake_env004.gd scattered around Petra's plants
var joined := []


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/bellhaven/grove.json"))
	bank = preload("res://world/bellhaven/env004/baked/flora.res")
	for id: String in data:
		if id == "Summit":
			continue  # the distant peaks are part of env004/baked/vista.res now
		var tree: bool = id in ["HoneyOak","RiverBirch","EmberMaple"]
		var places: Array[Transform3D] = []
		for row: Array in data[id]:
			var pos := Vector3(row[0],row[1],row[2])
			var trunk_here: bool = tree and pos.y==0 and pos.z > -52 and pos.x > -16 and pos != Vector3(-5.5,0,4)
			if tree and NorthRoad.CROSSING.has_point(Vector2(pos.x, pos.z)):
				pos = NorthRoad.BIRCH_MOVED_TO
				moved_trees += 1
			elif pos.z > NorthRoad.SEAM_Z and id not in ["Rush", "Bank", "Skiff"]:
				pos.y = VillageLand.height(pos.x, pos.z)
			if id == "Sedge" and VillageLand.cobble_distance(Vector2(pos.x, pos.z)) < 0.15 and pos.z > NorthRoad.SEAM_Z:
				continue
			places.append(Transform3D(Basis(Vector3.UP,row[4]).scaled(Vector3.ONE*row[3]),pos))
			if trunk_here:
				var trunk := StaticBody3D.new()
				var shape := CollisionShape3D.new()
				var cylinder := CylinderShape3D.new()
				cylinder.radius = (.19 if id=="RiverBirch" else .33)*row[3]
				cylinder.height = 3.6
				shape.shape = cylinder
				trunk.add_child(shape)
				add_child(trunk)
				trunk.position = pos+Vector3.UP*1.8
		match id:
			"Chimecup":
				chimecups(self, places)
			"Skiff":
				var kit := preload("res://assets/bellhaven/env004/harbor_kit.glb").instantiate()
				var skiff := MeshInstance3D.new()
				skiff.name = id
				skiff.mesh = kit.get_node("orren_boat").mesh
				skiff.material_override = Looks.painted()
				skiff.transform = Transform3D(places[0].basis.rotated(Vector3.UP, PI / 2), places[0].origin)
				var mooring := Afloat.new()
				mooring.name = "Mooring"
				add_child(mooring)
				mooring.ride(skiff)
				kit.free()
			"Litter":
				_leaf_fall(places)
			"Bank":
				# Low stones along the water: small enough to see the lake over.
				for i in places.size():
					places[i] = Transform3D(places[i].basis * .55, places[i].origin + Vector3.DOWN * .3)
				_join(PLANTS[id], places)
			_:
				_join(PLANTS[id], places)
	for kind: String in bank.cells:
		if kind not in joined and not kind.begins_with("far_"):
			Flora.plant_buffers(self, kind, bank.cells[kind])
	_fliers_and_leaves()


## Petra's plants and the baked ones of the same kind, cell by cell.
func _join(kind: String, places: Array) -> void:
	joined.append(kind)
	Flora.plant(self, kind, places, bank.cells.get(kind, []))


## Petra's Chimecups. hours.gd finds the village batch by name and lights the bells.
static func chimecups(parent: Node3D, places: Array) -> Array[GeometryInstance3D]:
	var library := preload("res://assets/bellhaven/grove.glb").instantiate()
	var items := MultiMesh.new()
	items.transform_format = MultiMesh.TRANSFORM_3D
	items.mesh = library.get_node("Chimecup").mesh
	library.free()
	items.instance_count = places.size()
	for i in places.size():
		items.set_instance_transform(i, places[i])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/bellhaven/leaves.gdshader")
	mat.set_shader_parameter("amount", .042)
	mat.set_shader_parameter("height", .47)
	var batch := MultiMeshInstance3D.new()
	batch.name = "Chimecup"
	batch.multimesh = items
	batch.material_override = mat
	parent.add_child(batch)
	return [batch]


## Each of Petra's litter patches becomes a scatter of single painted leaves.
func _leaf_fall(patches: Array[Transform3D]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var leaves: Array[Transform3D] = []
	for patch in patches:
		for i in 9:
			var p := patch.origin + Vector3(rng.randf_range(-1.1, 1.1), 0, rng.randf_range(-1.1, 1.1))
			if p.z > NorthRoad.SEAM_Z:
				p.y = VillageLand.height(p.x, p.z)
			var lie := Basis.from_euler(Vector3(rng.randf_range(-.25, .25), rng.randf() * TAU, rng.randf_range(-.25, .25)))
			leaves.append(Transform3D(lie.scaled(Vector3.ONE * rng.randf_range(.45, .95)), p + Vector3.UP * .025))
	Flora.plant(self, "fallen_leaves", leaves)


func _fliers_and_leaves() -> void:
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
