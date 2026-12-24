## A quay where ships put in: a post with a ship's bell. Ringing it shows where
## the next ships are bound; choosing one sails there. Any land can have one.
class_name Harbor
extends Node3D

var land: Land
var post := Interactable.new()
var bell := AudioStreamPlayer3D.new()
var board: SailingBoard


func _init(of: Land, at: Vector3) -> void:
	name = "Harbor"
	land = of
	position = Vector3(at.x, 0, at.y)
	rotation.y = deg_to_rad(at.z)


func _ready() -> void:
	add_to_group(&"harbor")
	position.y = land.height(position.x, position.z)
	var wood := Looks.tinted(4, Color("7a5233"), 0.8)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("c79a4b")
	brass.metallic = 0.85
	brass.roughness = 0.38
	_part(_box(Vector3(0.2, 3.1, 0.2)), Vector3(0, 1.45, 0), wood)
	_part(_box(Vector3(0.14, 0.14, 1.1)), Vector3(0, 2.72, 0.42), wood)
	_part(_box(Vector3(0.09, 0.09, 0.78)), Vector3(0, 2.42, 0.32), wood, Vector3(-0.75, 0, 0))
	_part(_box(Vector3(0.07, 0.72, 1.15)), Vector3(-0.13, 1.72, 0), wood)
	var cup := CylinderMesh.new()
	cup.top_radius = 0.07
	cup.bottom_radius = 0.18
	cup.height = 0.26
	_part(cup, Vector3(0, 2.46, 0.82), brass)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.155
	rim.outer_radius = 0.205
	_part(rim, Vector3(0, 2.33, 0.82), brass)
	var words := Label3D.new()
	words.text = "SHIPS"
	words.font = HouseStyle.titles()
	words.font_size = 64
	words.pixel_size = 0.0042
	words.modulate = Color("f0d9a4")
	words.outline_size = 0
	words.position = Vector3(-0.172, 1.86, 0)
	words.rotation.y = -PI / 2
	words.shaded = true
	words.visibility_range_end = 40.0
	add_child(words)
	var body := StaticBody3D.new()
	var trunk := CollisionShape3D.new()
	trunk.shape = BoxShape3D.new()
	trunk.shape.size = Vector3(0.3, 3.0, 1.1)
	trunk.position.y = 1.5
	body.add_child(trunk)
	add_child(body)
	var reach := CollisionShape3D.new()
	reach.shape = SphereShape3D.new()
	reach.shape.radius = 1.7
	reach.position.y = 1.2
	post.name = "Post"
	post.prompt = "Ring for a ship"
	post.add_child(reach)
	add_child(post)
	post.interacted.connect(_ring)
	bell.stream = preload("res://assets/bellhaven/env004/audio/bells.ogg")
	bell.position.y = 2.4
	bell.unit_size = 6.0
	bell.max_distance = 60.0
	add_child(bell)


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _part(mesh: Mesh, at: Vector3, look: Material, turn := Vector3.ZERO) -> void:
	var it := MeshInstance3D.new()
	it.mesh = mesh
	it.position = at
	it.rotation = turn
	it.material_override = look
	it.visibility_range_end = 120.0
	add_child(it)


func _ring(_by: Node3D) -> void:
	if DisplayServer.get_name() != "headless":
		bell.play()
		get_tree().create_timer(2.6).timeout.connect(bell.stop)
	if Foes.hunted():
		Game.say("No captain casts off with that at your heels.")
		return
	open_board()


func open_board() -> void:
	if board:
		return
	board = SailingBoard.new(land)
	board.tree_exited.connect(func() -> void: board = null)
	land.level.hud.add_child(board)
