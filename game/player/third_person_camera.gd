## Over-the-shoulder third-person camera, framed after ENV-003: the character
## sits left of centre and the camera looks past the right shoulder.
## A spring arm casts from the head to the camera so walls and roofs push it
## in instead of letting it clip through.
class_name ThirdPersonCamera
extends Node3D

@export var target_path: NodePath
@export var distance := 3.4
@export var min_distance := 1.6
@export var max_distance := 6.5
## Sideways offset to the right of the head, metres. Negative for left shoulder.
@export var shoulder := 0.62
@export var pivot_height := 1.55
@export var fov := 62.0
@export var mouse_sensitivity := 0.0025
@export var stick_speed := 2.6
@export var min_pitch := deg_to_rad(-68.0)
@export var max_pitch := deg_to_rad(38.0)
## Higher is snappier. Smooths vertical motion such as jumps and stairs.
@export var follow_sharpness := 14.0

var yaw := 0.0
var pitch := deg_to_rad(-12.0)
var target: Node3D

@onready var pitch_node: Node3D = $Pitch
@onready var arm: SpringArm3D = $Pitch/Arm
@onready var camera: Camera3D = $Pitch/Arm/Camera

func _ready() -> void:
	top_level = true
	target = get_node_or_null(target_path)
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	arm.shape = sphere
	arm.margin = 0.08
	arm.collision_mask = 1  # world only; characters never push the camera
	camera.fov = fov
	camera.current = true
	if target is PlayerController:
		target.camera_rig = self
		target.body_changed.connect(set_target_height)
		set_target_height(target.body_height)
		arm.add_excluded_object(target.get_rid())
	_apply_arm()
	snap_behind()

func set_target_height(height: float) -> void:
	pivot_height = clampf(height * 0.86, 0.6, 2.4)

func snap_behind() -> void:
	if target:
		global_position = target.global_position + Vector3.UP * pivot_height
	yaw = 0.0
	pitch = deg_to_rad(-12.0)
	_apply_rotation()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sensitivity
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, min_pitch, max_pitch)
	elif event.is_action_pressed("zoom_in"):
		distance = maxf(min_distance, distance - 0.4)
		_apply_arm()
	elif event.is_action_pressed("zoom_out"):
		distance = minf(max_distance, distance + 0.4)
		_apply_arm()

func _process(delta: float) -> void:
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	look /= maxf(Engine.time_scale, 0.05)  # slowed time slows the world, not the eye
	yaw -= look.x * stick_speed * delta
	pitch = clampf(pitch - look.y * stick_speed * delta, min_pitch, max_pitch)
	_apply_rotation()
	if target:
		var goal := target.global_position + Vector3.UP * pivot_height
		var t := 1.0 - exp(-follow_sharpness * delta)
		# Follow sideways at once, ease vertically so jumps do not jolt the view.
		global_position = Vector3(goal.x, lerpf(global_position.y, goal.y, t), goal.z)

func _apply_rotation() -> void:
	rotation = Vector3(0, yaw, 0)
	pitch_node.rotation = Vector3(pitch, 0, 0)

## Points the arm from the head toward the shoulder position, so the cast
## covers the whole line the camera would travel along.
func _apply_arm() -> void:
	if not is_node_ready():
		return
	var angle := atan2(shoulder, distance)
	arm.rotation = Vector3(0, angle, 0)
	arm.spring_length = Vector2(shoulder, distance).length()
	camera.rotation = Vector3(0, -angle, 0)

## True when the spring arm is shorter than asked, i.e. something is in the way.
func is_obstructed() -> bool:
	return arm.get_hit_length() < arm.spring_length - 0.05
