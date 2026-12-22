# godot --headless --script tools/build_market_graybox.gd
#
# Bootstraps the prototype's scenes: player, camera rig, NPC template,
# dialogue placeholders, graybox materials, the Bellhaven market graybox, the
# streamed harbor cell and the realm-jump test space (priority 8).
# It exists so the first layout is reproducible from code. Once anyone edits
# market.tscn by hand in the editor, stop rerunning this script (it overwrites).
#
# Layout follows ART_BIBLE.md "Bellhaven • approved village layout" (ENV-001..003)
# from its written description; the paintings themselves are not in the repo.
# Godot axes: -Z is north (up the lane), +X is east (the lake), 1 unit = 1 m.
extends SceneTree

const MAT_DIR := "res://world/bellhaven/materials/"
const PALETTE := {
	"grass": "6f8f4a", "earth": "8a7456", "cobble": "9c9284", "cobble_dark": "7f776c",
	"plaster": "e6dcc4", "plaster_warm": "e8cfa4", "timber": "5b4130", "roof": "8f4a3a",
	"roof_slate": "4f5a66", "stone": "8d8a80", "quay": "a09a8c", "saffron": "e3a72f",
	"awning_teal": "3f7d78", "awning_plum": "6d4a6b", "bronze": "a8743a", "gold_leaf": "d9a93a",
	"bark": "5a4232", "net": "b9ad8c", "fish": "9aa3a6", "crate": "9a7448", "hill": "7c9a55",
	"far_hill": "6f8a8f", "cloth_red": "b8393a",
}

var mats := {}
var scene_root: Node3D
var graybox: Node3D
var collision: StaticBody3D

func _initialize() -> void:
	for dir in ["res://world/bellhaven/materials", "res://npc/dialogues"]:
		DirAccess.make_dir_recursive_absolute(dir)
	_make_materials()
	_save(_player_scene(), "res://player/player.tscn")
	_save(_camera_scene(), "res://player/camera_rig.tscn")
	_save(_npc_scene(), "res://npc/npc.tscn")
	_make_dialogues()
	_save(_market_scene(), "res://world/bellhaven/market.tscn")
	_save(_harbor_cell(), "res://world/bellhaven/cells/harbor_shallows.tscn")
	_save(_realm_test_scene(), "res://world/realm_test/realm_test.tscn")
	quit()

func _save(node: Node, path: String) -> void:
	var packed := PackedScene.new()
	var err := packed.pack(node)
	assert(err == OK, "pack failed for %s" % path)
	err = ResourceSaver.save(packed, path)
	print("saved ", path, " ", error_string(err))
	node.free()

func _own(node: Node, parent: Node, owner_node: Node = null) -> Node:
	parent.add_child(node)
	node.owner = owner_node if owner_node else (scene_root if scene_root else parent)
	return node

# --- Materials --------------------------------------------------------------

func _make_materials() -> void:
	for key in PALETTE:
		var m := StandardMaterial3D.new()
		m.resource_name = key
		m.albedo_color = Color(PALETTE[key])
		m.roughness = 0.9
		if key in ["bronze", "gold_leaf"]:
			m.metallic = 0.75
			m.roughness = 0.35
		var path: String = MAT_DIR + key + ".tres"
		ResourceSaver.save(m, path)
		mats[key] = load(path)
	var water := ShaderMaterial.new()
	water.shader = load("res://world/effects/water.gdshader")
	ResourceSaver.save(water, MAT_DIR + "water.tres")
	mats["water"] = load(MAT_DIR + "water.tres")
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color("c99a3c")
	tint.metallic = 0.8
	tint.roughness = 0.3
	tint.emission_enabled = true
	tint.emission = Color("ffcc66")
	tint.emission_energy_multiplier = 0.4
	ResourceSaver.save(tint, MAT_DIR + "tintinnel.tres")
	mats["tintinnel"] = load(MAT_DIR + "tintinnel.tres")

# --- Small scenes -----------------------------------------------------------

func _player_scene() -> Node:
	var body := CharacterBody3D.new()
	body.name = "Player"
	body.set_script(load("res://player/player_controller.gd"))
	body.collision_layer = 2
	body.collision_mask = 1
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	_own(shape, body, body)
	var avatar := Node3D.new()
	avatar.name = "Avatar"
	avatar.set_script(load("res://character/avatar.gd"))
	_own(avatar, body, body)
	var sensor := Area3D.new()
	sensor.name = "InteractionSensor"
	sensor.set_script(load("res://player/interaction_sensor.gd"))
	_own(sensor, body, body)
	var reach := CollisionShape3D.new()
	reach.name = "Reach"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.5
	reach.shape = sphere
	reach.position.y = 0.9
	_own(reach, sensor, body)
	return body

func _camera_scene() -> Node:
	var rig := Node3D.new()
	rig.name = "CameraRig"
	rig.set_script(load("res://player/third_person_camera.gd"))
	var pitch := Node3D.new()
	pitch.name = "Pitch"
	_own(pitch, rig, rig)
	var arm := SpringArm3D.new()
	arm.name = "Arm"
	_own(arm, pitch, rig)
	var cam := Camera3D.new()
	cam.name = "Camera"
	_own(cam, arm, rig)
	return rig

func _npc_scene() -> Node:
	var npc := CharacterBody3D.new()
	npc.name = "Npc"
	npc.set_script(load("res://npc/npc.gd"))
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	_own(shape, npc, npc)
	var talk := Area3D.new()
	talk.name = "Talk"
	talk.set_script(load("res://interaction/interactable.gd"))
	_own(talk, npc, npc)
	var reach := CollisionShape3D.new()
	reach.name = "Reach"
	var sphere := SphereShape3D.new()
	sphere.radius = 2.0
	reach.shape = sphere
	reach.position.y = 1.0
	_own(reach, talk, npc)
	return npc

func _make_dialogues() -> void:
	var script := load("res://npc/dialogue_lines.gd")
	var mina: Resource = script.new()
	mina.speaker = "Mina"
	mina.lines = PackedStringArray([
		"Twelve clear notes, then a thirteenth. It came from my net!",
		"It's the bright one on the stall. It goes quiet when people shout at it.",
	])
	mina.after_flag = &"thread_revealed"
	mina.lines_after = PackedStringArray([
		"You hummed and it answered! Where does that thread go?",
	])
	ResourceSaver.save(mina, "res://npc/dialogues/mina.tres")
	var jo: Resource = script.new()
	jo.speaker = "Jo, net mender"
	jo.lines = PackedStringArray([
		"That one isn't supper. It's a Tintinnel.",
		"They answer a hum better than a shout. Go gently.",
	])
	jo.after_flag = &"thread_revealed"
	jo.lines_after = PackedStringArray([
		"That thread runs toward the harbor. Mind the wet stones.",
	])
	ResourceSaver.save(jo, "res://npc/dialogues/jo.tres")

# --- Graybox helpers --------------------------------------------------------

func block(name_hint: String, pos: Vector3, size: Vector3, mat: String, solid := true, yaw := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.name = name_hint
	item.mesh = mesh
	item.material_override = mats[mat]
	item.position = pos
	item.rotation.y = yaw
	_own(item, parent if parent else graybox)
	if solid:
		wall(name_hint, pos, size, yaw)
	return item

func wall(name_hint: String, pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	var shape := CollisionShape3D.new()
	shape.name = name_hint + "Col"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	shape.rotation.y = yaw
	_own(shape, collision)

func prism(name_hint: String, pos: Vector3, size: Vector3, mat: String, yaw := 0.0) -> void:
	var mesh := PrismMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.name = name_hint
	item.mesh = mesh
	item.material_override = mats[mat]
	item.position = pos
	item.rotation.y = yaw
	_own(item, graybox)

func cylinder(name_hint: String, pos: Vector3, radius: float, height: float, mat: String, top := -1.0, solid := false, parent: Node3D = null) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	var item := MeshInstance3D.new()
	item.name = name_hint
	item.mesh = mesh
	item.material_override = mats[mat]
	item.position = pos
	_own(item, parent if parent else graybox)
	if solid:
		var shape := CollisionShape3D.new()
		shape.name = name_hint + "Col"
		var cyl := CylinderShape3D.new()
		cyl.radius = radius
		cyl.height = height
		shape.shape = cyl
		shape.position = pos
		_own(shape, collision)
	return item

func sphere(name_hint: String, pos: Vector3, size: Vector3, mat: String) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var item := MeshInstance3D.new()
	item.name = name_hint
	item.mesh = mesh
	item.material_override = mats[mat]
	item.position = pos
	item.scale = size
	_own(item, graybox)

func cottage(name_hint: String, base: Vector3, w: float, d: float, h: float, yaw := 0.0, roof := "roof", walls := "plaster") -> void:
	block(name_hint, base + Vector3(0, h / 2, 0), Vector3(w, h, d), walls, true, yaw)
	prism(name_hint + "Roof", base + Vector3(0, h + 1.1, 0), Vector3(w + 0.6, 2.2, d + 0.6), roof, yaw)
	# Door faces the lane (+X side before rotation).
	var door := Vector3(w / 2 + 0.03, 1.0, 0).rotated(Vector3.UP, yaw)
	block(name_hint + "Door", base + door, Vector3(0.08, 2.0, 1.0), "timber", false, yaw)

# --- The market --------------------------------------------------------------

func _market_scene() -> Node:
	scene_root = Node3D.new()
	scene_root.name = "BellhavenMarket"
	scene_root.set_script(load("res://world/bellhaven/market.gd"))
	_environment()
	graybox = _own(Node3D.new(), scene_root)
	graybox.name = "Graybox"
	collision = _own(StaticBody3D.new(), scene_root)
	collision.name = "Collision"
	collision.collision_layer = 1
	_ground_and_lake()
	_lane_and_plaza()
	_village()
	_hillside_and_landmarks()
	_supper_table_and_tree()
	var stall := _fish_stall()
	_bounds()
	var thread_path := _thread_path()
	var actors := _actors(stall, thread_path)
	scene_root.set("player", actors.player)
	scene_root.set("camera_rig", actors.camera)
	scene_root.set("hud", actors.hud)
	scene_root.set("character_panel", actors.panel)
	scene_root.set("tintinnel", actors.tintinnel)
	scene_root.set("thread_end", actors.thread_end)
	# Harbor shallows beyond the pier stream in and out (priority 8).
	var streamer := Node3D.new()
	streamer.name = "HarborStreamer"
	streamer.set_script(load("res://world/region_streamer.gd"))
	streamer.position = Vector3(45, 0, -36)
	_own(streamer, scene_root)
	streamer.set("cell_path", "res://world/bellhaven/cells/harbor_shallows.tscn")
	streamer.set("target_path", streamer.get_path_to(actors.player))
	scene_root.set("benchmark_route", PackedVector3Array([
		Vector3(1, 0, -5), Vector3(-1, 0, -20), Vector3(-3, 0, -33), Vector3(4, 0, -36),
		Vector3(20, 0, -36), Vector3(5, 0, -36), Vector3(-9, 0, -41), Vector3(-2, 0, -25), Vector3(1, 0, 6),
	]))
	var result := scene_root
	scene_root = null
	return result

func _environment() -> void:
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("5d8fc4")
	sky_mat.sky_horizon_color = Color("e7d9bd")
	sky_mat.ground_horizon_color = Color("c9c1a6")
	sky_mat.ground_bottom_color = Color("4a5a48")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color("cfd8d6")
	env.fog_density = 0.0045
	env.fog_aerial_perspective = 0.4
	world.environment = env
	_own(world, scene_root)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	# Just before noon: high sun from the south-east, warm.
	sun.rotation_degrees = Vector3(-58, 150, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	_own(sun, scene_root)

func _ground_and_lake() -> void:
	# Walkable village ground; the lake lies east of x = 7.
	block("Ground", Vector3(-26.5, -0.5, -20), Vector3(67, 1, 110), "grass")
	var water := MeshInstance3D.new()
	water.name = "Lake"
	var plane := PlaneMesh.new()
	plane.size = Vector2(500, 500)
	plane.subdivide_width = 120
	plane.subdivide_depth = 120
	water.mesh = plane
	water.material_override = mats["water"]
	water.position = Vector3(250, -0.55, -20)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(water, graybox)
	# Quay edge along the waterfront.
	block("QuayNorth", Vector3(7.25, -0.3, -9), Vector3(0.5, 0.6, 42), "quay")
	block("QuayPlaza", Vector3(6.25, -0.3, -40), Vector3(0.5, 0.6, 20), "quay")
	block("Shallows", Vector3(9, -0.9, -20), Vector3(4, 0.4, 70), "earth", false)
	# Far shore across the lake, for scale.
	for i in 9:
		var z := -110.0 + i * 26.0
		var h := 18.0 + (i * 37 % 11) * 2.0
		cylinder("FarHill%d" % i, Vector3(190, h / 2 - 2, z), 26.0, h, "far_hill", 6.0)

func _lane_and_plaza() -> void:
	# Curved cobble lane from the supper table north to the market.
	var points := [Vector3(1, 0, 10), Vector3(1.5, 0, 0), Vector3(0.5, 0, -10), Vector3(-1, 0, -20), Vector3(-2.5, 0, -29)]
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var mid := (a + b) / 2
		var yaw := atan2(b.x - a.x, b.z - a.z)
		# Each segment sits a few millimetres higher than the last so the
		# overlaps don't flicker (z-fighting).
		block("Lane%d" % i, mid + Vector3(0, 0.02 + i * 0.008, 0), Vector3(4.2, 0.04, a.distance_to(b) + 1.6), "cobble" if i % 2 == 0 else "cobble_dark", false, yaw)
	block("Plaza", Vector3(-3, 0.06, -38), Vector3(18, 0.04, 16), "cobble", false)

func _village() -> void:
	# Cottages clustered along the lane's west side, facing it.
	var row := [[-10.5, 6], [-11, -4], [-10, -14], [-11.5, -24]]
	for i in row.size():
		cottage("Cottage%d" % i, Vector3(row[i][0], 0, row[i][1]), 5.0, 4.4, 3.4, 0.0, "roof" if i % 2 == 0 else "roof_slate", "plaster" if i % 2 == 0 else "plaster_warm")
	# Houses closing the north side of the market square.
	cottage("NorthHouseA", Vector3(-9, 0, -49), 6.0, 4.5, 4.0, PI / 2)
	cottage("NorthHouseB", Vector3(-1, 0, -49.5), 5.0, 4.5, 3.6, PI / 2, "roof_slate", "plaster_warm")
	# Waterfront net store beside the pier.
	cottage("NetStore", Vector3(3, 0, -45), 4.0, 3.5, 3.0, PI, "roof_slate")
	# Net drying rack where Jo works.
	for x in [-8.5, -5.5]:
		cylinder("RackPost", Vector3(x, 1.0, -32), 0.08, 2.0, "timber")
	block("RackNet", Vector3(-7, 1.4, -32), Vector3(3.0, 1.0, 0.05), "net", false)

func _hillside_and_landmarks() -> void:
	# Hillside terraces rise to the west, with more cottages on them.
	for i in 4:
		var h := 1.6 * (i + 1)
		block("Terrace%d" % i, Vector3(-19 - i * 6, h / 2, -20), Vector3(6, h, 110), "hill")
	cottage("HillCottageA", Vector3(-20, 1.6, -6), 4.4, 4.0, 3.0, 0.0, "roof_slate")
	cottage("HillCottageB", Vector3(-26, 3.2, -22), 4.4, 4.0, 3.0)
	cottage("HillCottageC", Vector3(-20.5, 1.6, -34), 4.0, 4.0, 3.0, 0.0, "roof_slate", "plaster_warm")
	# Uphill mill and falls, hilltop hall, stone crossing (landmarks only).
	cottage("Mill", Vector3(-38, 6.4, 8), 6.0, 6.0, 6.0, 0.0, "roof", "stone")
	var wheel := cylinder("MillWheel", Vector3(-34.5, 9.5, 8), 3.0, 0.5, "timber")
	wheel.rotation.z = PI / 2
	block("Falls", Vector3(-34.2, 9, 12), Vector3(0.4, 9, 3), "water", false)
	cottage("HilltopHall", Vector3(-40, 6.4, -58), 12.0, 7.0, 7.0, 0.0, "roof_slate", "stone")
	block("StoneCrossing", Vector3(-6, 0.6, -58), Vector3(4, 0.5, 10), "stone", false)
	# Western fields beyond the hill.
	block("Fields", Vector3(-55, 6.5, 0), Vector3(14, 0.1, 40), "earth", false)

func _supper_table_and_tree() -> void:
	# Golden tree and the outdoor supper table near the start (ENV-001).
	cylinder("GoldenTreeTrunk", Vector3(-5.5, 2.0, 4), 0.45, 4.0, "bark", 0.3, true)
	for k in 3:
		sphere("GoldenTreeCrown%d" % k, Vector3(-5.5 + [0.0, 1.2, -1.0][k], 4.6 + k * 0.7, 4 + [0.0, -0.6, 0.7][k]), Vector3(4.2, 3.0, 4.2) * (1.0 - k * 0.18), "gold_leaf")
	block("SupperTable", Vector3(-2.2, 0.8, 4.5), Vector3(1.2, 0.1, 4.6), "timber")
	for x in [-3.2, -1.2]:
		block("Bench", Vector3(x, 0.45, 4.5), Vector3(0.4, 0.1, 4.2), "timber")
	for z in [2.6, 6.4]:
		block("TableLeg", Vector3(-2.2, 0.38, z), Vector3(1.0, 0.75, 0.12), "timber", false)
	block("Tablecloth", Vector3(-2.2, 0.86, 4.5), Vector3(0.6, 0.02, 4.4), "cloth_red", false)

func _fish_stall() -> Node3D:
	var stall := _own(Node3D.new(), graybox) as Node3D
	stall.name = "FishStall"
	stall.position = Vector3(-3, 0, -38)
	# Counter faces south toward the lane.
	block("Counter", stall.position + Vector3(0, 0.5, 0), Vector3(3.4, 1.0, 1.2), "crate")
	for x in [-1.6, 1.6]:
		for z in [-0.5, 0.5]:
			cylinder("StallPost", stall.position + Vector3(x, 1.4, z), 0.07, 2.8, "timber")
	var awning := block("SaffronAwning", stall.position + Vector3(0, 2.9, 0.2), Vector3(3.8, 0.08, 2.0), "saffron", false)
	awning.rotation.x = -0.25
	# Ordinary mullet on ice; the Tintinnel is placed by _actors.
	for i in 7:
		var fish := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.07
		cap.height = 0.42
		fish.mesh = cap
		fish.material_override = mats["fish"]
		fish.name = "Mullet%d" % i
		fish.position = stall.position + Vector3(-1.3 + i * 0.32 + (0.15 if i > 3 else 0.0), 1.06, 0.18 - (i % 2) * 0.32)
		fish.rotation = Vector3(0, 0.3 * (i % 3), PI / 2)
		_own(fish, graybox)
	for i in 3:
		block("Crate%d" % i, stall.position + Vector3(2.3, 0.3 + i * 0.0, -0.6 + i * 0.7), Vector3(0.7, 0.6, 0.6), "crate")
	# Bronze bell on a timber frame above and behind the stall.
	var bell_base := stall.position + Vector3(0, 0, -2.5)
	for x in [-1.4, 1.4]:
		block("BellFramePost", bell_base + Vector3(x, 2.9, 0), Vector3(0.3, 5.8, 0.3), "timber")
	block("BellFrameBeam", bell_base + Vector3(0, 5.9, 0), Vector3(3.4, 0.35, 0.35), "timber", false)
	var pivot := _own(Node3D.new(), graybox) as Node3D
	pivot.name = "BellPivot"
	pivot.position = bell_base + Vector3(0, 5.7, 0)
	cylinder("Bell", Vector3(0, -0.6, 0), 0.65, 1.1, "bronze", 0.32, false, pivot)
	# Two more stalls in muted colours so the saffron one stands out.
	for entry in [[Vector3(-9.5, 0, -40), "awning_teal"], [Vector3(2.5, 0, -40.5), "awning_plum"]]:
		var p: Vector3 = entry[0]
		block("Stall", p + Vector3(0, 0.5, 0), Vector3(2.6, 1.0, 1.0), "crate")
		var a := block("Awning", p + Vector3(0, 2.6, 0.2), Vector3(3.0, 0.08, 1.8), entry[1], false)
		a.rotation.x = -0.25
		for x in [-1.2, 1.2]:
			cylinder("StallPost", p + Vector3(x, 1.3, -0.4), 0.06, 2.6, "timber")
	# Pier into the harbor shallows, where the thread leads.
	block("Pier", Vector3(16, -0.15, -36), Vector3(20, 0.3, 3.0), "timber")
	for x in range(8, 27, 3):
		for z in [-37.4, -34.6]:
			cylinder("Piling", Vector3(x, -0.3, z), 0.15, 1.6, "timber")
	return stall

func _bounds() -> void:
	# Invisible walls keep the player in the playable area for now.
	wall("BoundWest", Vector3(-16.5, 2, -20), Vector3(1, 4, 80))
	wall("BoundSouth", Vector3(-4, 2, 13), Vector3(24, 4, 1))
	wall("BoundNorth", Vector3(-4, 2, -52.5), Vector3(24, 4, 1))
	wall("BoundShoreNorth", Vector3(7.6, 2, -8.5), Vector3(0.6, 4, 43))
	wall("BoundShorePlazaA", Vector3(6.6, 2, -32.2), Vector3(0.6, 4, 3.6))
	wall("BoundShorePlazaB", Vector3(6.6, 2, -45), Vector3(0.6, 4, 14.8))
	wall("BoundPierSouth", Vector3(16, 2, -34.3), Vector3(20, 4, 0.4))
	wall("BoundPierNorth", Vector3(16, 2, -37.7), Vector3(20, 4, 0.4))
	wall("BoundPierEnd", Vector3(26.3, 2, -36), Vector3(0.4, 4, 3.6))

func _thread_path() -> Path3D:
	var path := Path3D.new()
	path.name = "ThreadPath"
	var curve := Curve3D.new()
	# From the Tintinnel on the counter, over the square, along the pier,
	# and down into the water at the pier's end.
	for p in [Vector3(-2.8, 1.12, -37.7), Vector3(-1.5, 1.5, -36.6), Vector3(2.0, 1.3, -36.0), Vector3(6.5, 1.0, -36.0),
			Vector3(13, 1.15, -36.2), Vector3(19, 1.0, -35.8), Vector3(24.5, 0.6, -36.0), Vector3(25.8, -0.6, -36.0)]:
		curve.add_point(p)
	for i in range(1, curve.point_count - 1):
		var tangent := (curve.get_point_position(i + 1) - curve.get_point_position(i - 1)) * 0.22
		curve.set_point_in(i, -tangent)
		curve.set_point_out(i, tangent)
	path.curve = curve
	_own(path, scene_root)
	return path

func _actors(stall: Node3D, thread_path: Path3D) -> Dictionary:
	var out := {}
	var start := Marker3D.new()
	start.name = "Start"
	start.position = Vector3(1, 0, 7.5)
	_own(start, scene_root)
	var player: Node3D = load("res://player/player.tscn").instantiate()
	player.position = start.position
	_own(player, scene_root)
	out.player = player
	var cam: Node3D = load("res://player/camera_rig.tscn").instantiate()
	_own(cam, scene_root)
	cam.set("target_path", cam.get_path_to(player))
	out.camera = cam

	var thread := MeshInstance3D.new()
	thread.name = "BrassThread"
	thread.set_script(load("res://world/effects/brass_thread.gd"))
	_own(thread, scene_root)
	thread.set("path", thread_path)
	var thread_end := Marker3D.new()
	thread_end.name = "ThreadEnd"
	thread_end.position = Vector3(24.5, 0, -36)
	_own(thread_end, scene_root)
	out.thread_end = thread_end

	var tin := Node3D.new()
	tin.name = "Tintinnel"
	tin.set_script(load("res://world/bellhaven/tintinnel.gd"))
	tin.position = stall.position + Vector3(0.2, 1.12, 0.25)
	_own(tin, scene_root)
	var fish := MeshInstance3D.new()
	fish.name = "Fish"
	var cap := CapsuleMesh.new()
	cap.radius = 0.11
	cap.height = 0.62
	fish.mesh = cap
	fish.material_override = mats["tintinnel"]
	fish.rotation.z = PI / 2
	_own(fish, tin)
	var hum := Area3D.new()
	hum.name = "Hum"
	hum.set_script(load("res://interaction/interactable.gd"))
	_own(hum, tin)
	var reach := CollisionShape3D.new()
	reach.name = "Reach"
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 2.4
	reach.shape = sphere_shape
	_own(reach, hum)
	var voice := AudioStreamPlayer3D.new()
	voice.name = "Voice"
	voice.unit_size = 8.0
	_own(voice, tin)
	tin.set("thread", thread)
	tin.set("bell", graybox.get_node("BellPivot"))
	out.tintinnel = tin

	var npc_scene: PackedScene = load("res://npc/npc.tscn")
	var mina: Node3D = npc_scene.instantiate()
	mina.name = "Mina"
	mina.position = stall.position + Vector3(3.2, 0, 1.8)
	mina.set("dialogue", load("res://npc/dialogues/mina.tres"))
	mina.set("height", 1.25)
	mina.set("body_color", Color("3f6f8a"))
	mina.set("accent_color", Color("d9a06b"))
	_own(mina, scene_root)
	var jo: Node3D = npc_scene.instantiate()
	jo.name = "Jo"
	jo.position = Vector3(-7, 0, -33.2)
	jo.set("dialogue", load("res://npc/dialogues/jo.tres"))
	jo.set("body_color", Color("6b5a7a"))
	jo.set("accent_color", Color("c4906a"))
	jo.set("route", PackedVector3Array([Vector3(0, 0, 0), Vector3(2.4, 0, -3.2)]))
	_own(jo, scene_root)

	var hud := CanvasLayer.new()
	hud.name = "Hud"
	hud.set_script(load("res://ui/hud.gd"))
	_own(hud, scene_root)
	var panel := PanelContainer.new()
	panel.name = "CharacterPanel"
	panel.set_script(load("res://ui/character_panel.gd"))
	_own(panel, hud)
	out.hud = hud
	out.panel = panel
	return out

# --- Priority 8: streamed cell and realm-jump test ----------------------------

## Harbor shallows east of the pier: moored boats, buoys, sandbars and posts in
## the lake. Scenery only (out of walking range). Positions are relative to the
## HarborStreamer node at (45, 0, -36).
func _harbor_cell() -> Node:
	scene_root = Node3D.new()
	scene_root.name = "HarborShallows"
	scene_root.set_script(load("res://world/bellhaven/env004/harbor.gd"))
	graybox = scene_root
	for i in 7:
		var c := Vector3(-8 + (i * 13) % 30, -0.75, -22 + i * 7.5)
		sphere("Sandbar%d" % i, c, Vector3(9 + i % 3 * 3, 0.6, 5 + i % 2 * 3), "earth")
	for i in 12:
		var base := Vector3(-12 + (i * 17) % 34, -0.35, -26 + i * 4.5)
		var yaw := (i * 47 % 180) * PI / 180.0
		var boat := Node3D.new()
		boat.name = "Boat%d" % i
		boat.position = base
		boat.rotation.y = yaw
		_own(boat, scene_root)
		block("Hull", Vector3(0, 0.25, 0), Vector3(1.6, 0.6, 4.2), "timber", false, 0.0, boat)
		block("Bench", Vector3(0, 0.5, 0.4), Vector3(1.4, 0.08, 0.35), "crate", false, 0.0, boat)
		if i % 3 == 0:
			cylinder("Mast", Vector3(0, 2.2, -0.6), 0.06, 3.6, "timber", -1.0, false, boat)
			block("Sail", Vector3(0, 2.4, -0.2), Vector3(0.04, 2.4, 1.4), ["saffron", "awning_teal", "awning_plum"][i % 3], false, 0.0, boat)
	for i in 24:
		var a := i * 0.52
		sphere("Buoy%d" % i, Vector3(cos(a) * (14 + i % 4 * 3), -0.35, sin(a) * 18), Vector3(0.5, 0.5, 0.5), "saffron" if i % 2 == 0 else "cloth_red")
	for i in 30:
		cylinder("Post%d" % i, Vector3(-16 + (i % 10) * 1.4, 0.2, -30 + int(i / 10) * 30), 0.12, 2.0, "timber")
	var result := scene_root
	scene_root = null
	graybox = null
	return result

## Plain, deliberately heavy test space for timing a whole-region load:
## about 1,000 pillars with collision, 240 imported crates, its own lighting.
func _realm_test_scene() -> Node:
	scene_root = Node3D.new()
	scene_root.name = "RealmTest"
	scene_root.set_script(load("res://world/realm_test/realm_test.gd"))
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("2b2a4a")
	sky_mat.sky_horizon_color = Color("8a7aa8")
	sky_mat.ground_horizon_color = Color("6a6080")
	sky_mat.ground_bottom_color = Color("22202e")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color("8a7aa8")
	env.fog_density = 0.008
	world.environment = env
	_own(world, scene_root)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-35, 40, 0)
	sun.light_color = Color("d8ccff")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	_own(sun, scene_root)
	graybox = _own(Node3D.new(), scene_root)
	graybox.name = "Graybox"
	collision = _own(StaticBody3D.new(), scene_root)
	collision.name = "Collision"
	block("Ground", Vector3(0, -0.5, 0), Vector3(240, 1, 240), "stone")
	var pillar_mats := ["stone", "roof_slate", "far_hill", "bronze", "plaster", "hill", "awning_plum", "quay"]
	# Pillars share meshes and shapes by size (51 of each), like real props would.
	var meshes := {}
	var shapes := {}
	var n := 0
	for ring in range(1, 26):
		var count := 6 + ring * 3
		for k in count:
			var a := TAU * k / count + ring * 0.37
			var r := 6.0 + ring * 4.2
			var h := 2.0 + float((ring * 7 + k * 13) % 17) * 0.6
			var radius := 0.5 + (k % 3) * 0.15
			var size_key := "%.2f_%.2f" % [radius, h]
			if not meshes.has(size_key):
				var mesh := CylinderMesh.new()
				mesh.top_radius = radius
				mesh.bottom_radius = radius
				mesh.height = h
				mesh.radial_segments = 12
				meshes[size_key] = mesh
				var cyl := CylinderShape3D.new()
				cyl.radius = radius
				cyl.height = h
				shapes[size_key] = cyl
			var pos := Vector3(cos(a) * r, h / 2, sin(a) * r)
			var item := MeshInstance3D.new()
			item.name = "Pillar%d" % n
			item.mesh = meshes[size_key]
			item.material_override = mats[pillar_mats[(ring + k) % pillar_mats.size()]]
			item.position = pos
			_own(item, graybox)
			var shape := CollisionShape3D.new()
			shape.name = "Pillar%dCol" % n
			shape.shape = shapes[size_key]
			shape.position = pos
			_own(shape, collision)
			n += 1
	print("realm test pillars: ", n)
	var crate: PackedScene = load("res://assets/pipeline_test/import_test_crate.glb")
	for i in 240:
		var c: Node3D = crate.instantiate()
		c.name = "Crate%d" % i
		var a := i * 2.399
		var r := 5.0 + sqrt(float(i)) * 6.5
		c.position = Vector3(cos(a) * r, 0, sin(a) * r)
		c.rotation.y = a
		_own(c, graybox)
	var start := Marker3D.new()
	start.name = "Start"
	_own(start, scene_root)
	var player: Node3D = load("res://player/player.tscn").instantiate()
	_own(player, scene_root)
	var cam: Node3D = load("res://player/camera_rig.tscn").instantiate()
	_own(cam, scene_root)
	cam.set("target_path", cam.get_path_to(player))
	# Return gate a few steps ahead of the start.
	var gate := Node3D.new()
	gate.name = "ReturnGate"
	gate.position = Vector3(0, 0, -6)
	_own(gate, scene_root)
	for x in [-1.2, 1.2]:
		block("GatePost", gate.position + Vector3(x, 1.5, 0), Vector3(0.35, 3.0, 0.35), "bronze")
	block("GateLintel", gate.position + Vector3(0, 3.1, 0), Vector3(2.9, 0.3, 0.4), "bronze", false)
	var portal := Area3D.new()
	portal.name = "Use"
	portal.set_script(load("res://interaction/interactable.gd"))
	portal.set("prompt", "Return to Bellhaven")
	portal.position = Vector3(0, 1.2, 0)
	_own(portal, gate)
	var reach := CollisionShape3D.new()
	reach.name = "Reach"
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 2.4
	reach.shape = sphere_shape
	_own(reach, portal)
	var hud := CanvasLayer.new()
	hud.name = "Hud"
	hud.set_script(load("res://ui/hud.gd"))
	_own(hud, scene_root)
	var panel := PanelContainer.new()
	panel.name = "CharacterPanel"
	panel.set_script(load("res://ui/character_panel.gd"))
	_own(panel, hud)
	scene_root.set("player", player)
	scene_root.set("camera_rig", cam)
	scene_root.set("hud", hud)
	scene_root.set("character_panel", panel)
	scene_root.set("return_gate", portal)
	scene_root.set("reset_message", "Back to the start of the test space.")
	var result := scene_root
	scene_root = null
	return result
