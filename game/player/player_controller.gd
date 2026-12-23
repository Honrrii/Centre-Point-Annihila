## Third-person character controller: camera-relative movement, sprint, jump.
## Body type changes only the look and the collision capsule. Speed, jump and
## reach stay the same for every body, as PROJECT_VISION.md asks.
class_name PlayerController
extends CharacterBody3D

signal body_changed(height: float)

@export var walk_speed := 4.2
@export var sprint_speed := 7.2
@export var acceleration := 26.0
@export var air_acceleration := 7.0
@export var deceleration := 32.0
@export var jump_velocity := 6.2
@export var gravity := 20.0
@export var turn_speed := 12.0
## Seconds after leaving a ledge when a jump still counts.
@export var coyote_time := 0.12
## Seconds a jump press is remembered before landing.
@export var jump_buffer := 0.12

@onready var avatar: Node3D = $Avatar
@onready var shape: CollisionShape3D = $Shape
@onready var sensor: InteractionSensor = $InteractionSensor

var camera_rig: ThirdPersonCamera
## False while talking or during scripted moments.
var input_enabled := true
## Set by tests and the benchmark: a world-space direction in place of input.
var scripted_move := Vector3.ZERO
var scripted_sprint := false
## Fighting, when there is any (combat/player_combat.gd adds itself here).
var combat: PlayerCombat
var spawn: Transform3D
var body_height := 1.8
var _since_floor := 0.0
var _jump_queued := 0.0

func _ready() -> void:
	spawn = global_transform
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(46)
	Game.reset_requested.connect(respawn)

func _unhandled_input(event: InputEvent) -> void:
	if input_enabled and event.is_action_pressed("jump") and not (combat and combat.busy()):
		_jump_queued = jump_buffer

func move_input() -> Vector3:
	if scripted_move != Vector3.ZERO:
		return scripted_move.limit_length(1.0)
	if not input_enabled:
		return Vector3.ZERO
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if stick.length_squared() < 0.0001:
		return Vector3.ZERO
	var yaw := camera_rig.yaw if camera_rig else 0.0
	return Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)

func _physics_process(delta: float) -> void:
	var wish := move_input()
	var sprinting := scripted_sprint or (input_enabled and Input.is_action_pressed("sprint"))
	var target_speed := sprint_speed if sprinting else walk_speed
	var horizontal := Vector3(velocity.x, 0, velocity.z)
	var target := wish * target_speed
	if combat:
		target = combat.steer(delta, wish, target, sprinting)
	var rate := acceleration if is_on_floor() else air_acceleration
	if wish == Vector3.ZERO and is_on_floor():
		rate = deceleration
	horizontal = horizontal.move_toward(target, rate * delta)
	if combat and combat.busy():
		horizontal = combat.fighter.drive

	if is_on_floor():
		_since_floor = 0.0
	else:
		_since_floor += delta
		velocity.y -= gravity * delta
	_jump_queued = maxf(0.0, _jump_queued - delta)
	if _jump_queued > 0.0 and _since_floor <= coyote_time:
		velocity.y = jump_velocity
		_jump_queued = 0.0
		_since_floor = coyote_time + 1.0

	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()

	if combat and combat.faces():
		avatar.rotation.y = lerp_angle(avatar.rotation.y, combat.yaw, minf(1.0, turn_speed * 1.6 * delta))
	elif wish.length_squared() > 0.01:
		var facing := atan2(-wish.x, -wish.z)
		avatar.rotation.y = lerp_angle(avatar.rotation.y, facing, minf(1.0, turn_speed * delta))
	if combat:
		combat.show_body(delta, horizontal)
	if avatar.has_method("animate"):
		avatar.animate(delta, horizontal.length(), not is_on_floor())

## Forward direction the character is facing, for interaction checks.
func facing() -> Vector3:
	return -avatar.global_basis.z

func face_towards(point: Vector3) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.01:
		avatar.rotation.y = atan2(-to.x, -to.z)

func respawn() -> void:
	global_transform = spawn
	velocity = Vector3.ZERO
	avatar.rotation.y = 0.0
	if camera_rig:
		camera_rig.snap_behind()

## Called by the character module when the body plan changes.
func set_capsule(radius: float, height: float) -> void:
	var collider := get_node("Shape") as CollisionShape3D
	var capsule := collider.shape as CapsuleShape3D
	capsule.radius = radius
	capsule.height = height
	collider.position.y = height * 0.5
	body_height = height
	body_changed.emit(height)
