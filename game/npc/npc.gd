## A townsperson: walks a short route on a loop, turns to face the player when
## they come close, and talks when the player interacts.
## On-screen behaviour only. Schedules and memory belong to the world model later.
class_name Npc
extends CharacterBody3D

@export var dialogue: DialogueLines
## Who they are to look at. Without one the body is a grey-box capsule.
@export var recipe: VillagerRecipe
@export var body_color := Color("8a6a4a")
@export var accent_color := Color("c0a060")
@export var height := 1.75
## Local positions relative to the start; empty means stand still.
@export var route: PackedVector3Array = []
@export var walk_speed := 1.1
@export var pause_seconds := 3.0
@export var notice_distance := 4.0

## Long enough at each stop to finish something.
const STOP := 8.0

signal talked

var player: Node3D
var talking := false
var _home: Vector3
var _route_index := 0
var _wait := 0.0
var _model := Node3D.new()
var body: Villager
var routine: VillagerRoutine

@onready var talk: Interactable = $Talk

func _ready() -> void:
	_home = global_position
	collision_layer = 2  # characters
	collision_mask = 1
	add_child(_model)
	if recipe:
		wear(recipe)
	else:
		_build_body()
	talk.prompt = "Talk to %s" % (dialogue.speaker if dialogue else name)
	talk.rank = -1
	talk.interacted.connect(_on_talk)
	Game.reset_requested.connect(_reset)

func _reset() -> void:
	global_position = _home
	_route_index = 0
	_wait = 0.0
	talking = false

## Gives them a body from the people kit in place of whatever they had.
func wear(look: VillagerRecipe) -> void:
	recipe = look
	for old in _model.get_children():
		old.queue_free()
	body = Villager.new()
	body.recipe = look
	_model.add_child(body)
	# They keep to their route; this only fills the stops.
	routine = VillagerRoutine.new(body, "", 30, absi(hash(str(name))) % 1000)
	routine.moves = false
	routine.settle("idle", Vector3.ZERO, 0.0)

func _build_body() -> void:
	var body := StandardMaterial3D.new()
	body.albedo_color = body_color
	var accent := StandardMaterial3D.new()
	accent.albedo_color = accent_color
	var torso := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.28 * height / 1.75
	capsule.height = height * 0.8
	torso.mesh = capsule
	torso.material_override = body
	torso.position.y = height * 0.41
	_model.add_child(torso)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16 * height / 1.75
	sphere.height = sphere.radius * 2.1
	head.mesh = sphere
	head.material_override = accent
	head.position.y = height * 0.9
	_model.add_child(head)
	var nose := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.06, 0.06, 0.12)
	nose.mesh = box
	nose.material_override = accent
	nose.position = Vector3(0, height * 0.9, -sphere.radius)
	_model.add_child(nose)

func _on_talk(by: Node3D) -> void:
	if dialogue == null:
		return
	talking = true
	player = by
	face(by.global_position)
	talked.emit()
	var level := get_tree().current_scene
	if level.has_method("start_dialogue"):
		level.start_dialogue(self, dialogue.speaker, dialogue.current())

func end_talk() -> void:
	talking = false

func face(point: Vector3) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-to.x, -to.z), 1.0)

func _physics_process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	var near := player != null and player.global_position.distance_to(global_position) < notice_distance
	velocity = Vector3.ZERO
	if talking or near:
		if player:
			var to := player.global_position - global_position
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 6.0))
	elif not route.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			var goal := _home + route[_route_index]
			var to := goal - global_position
			to.y = 0
			if to.length() < 0.15:
				_route_index = (_route_index + 1) % route.size()
				_wait = maxf(pause_seconds, STOP) if body else pause_seconds
			else:
				velocity = to.normalized() * walk_speed
				_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 5.0))
	if not is_on_floor():
		velocity.y = -9.0
	move_and_slide()
	if body:
		var camera := get_viewport().get_camera_3d()
		if camera:
			body.set_detail(Villager.detail_for(camera.global_position.distance_to(global_position)))
		var busy := not talking and not near and velocity.is_zero_approx()
		if busy:
			routine.step(delta)
		body.play(routine.doing if busy else "idle")
		body.talking = talking
		body.look_toward(player.global_position + Vector3.UP * 1.5 if player and (talking or near) else null)
		body.animate(delta, Vector2(velocity.x, velocity.z).length())
