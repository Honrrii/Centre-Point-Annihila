## The walking giant of the wilds: a construct about nine metres tall that
## circles the clearing where the stone one rests. Constructs in town stay near
## 2.5 m; Honri asked for huge ones in the open lands (22 Dec 2026).
##
## It borrows the town construct's body until the people kit has a larger one.
## It has a body only while someone is near enough to see it, and where it
## stands follows the clock, so it is never caught starting over.
class_name RegionColossus
extends Node3D

const HEART := Vector2(-430.0, 46.0)
const ROUND := Vector2(15.0, 11.0)
const SIZE := 3.6
const PACE := 1.5      # metres per second on the ground
const SEEN := 210.0
const LOOPS_PAUSE := 0.28  # share of each round spent standing still

var region: GreaterBellhaven
var body: Villager
var _solid: AnimatableBody3D


func setup(from: GreaterBellhaven) -> void:
	region = from


## [place, heading, whether it is walking] at a moment in seconds.
func stance(seconds: float) -> Array:
	var around := TAU * (ROUND.x + ROUND.y) * 0.5
	var walk := around / PACE
	var t := fposmod(seconds, walk / (1.0 - LOOPS_PAUSE))
	var a := TAU * minf(t / walk, 1.0)
	var flat := HEART + Vector2(cos(a) * ROUND.x, sin(a) * ROUND.y)
	var ahead := Vector2(-sin(a) * ROUND.x, cos(a) * ROUND.y)
	return [Vector3(flat.x, region.height(flat.x, flat.y), flat.y), atan2(-ahead.x, -ahead.y), t < walk]


func _process(delta: float) -> void:
	tend(get_viewport().get_camera_3d(), delta)


func tend(camera: Camera3D, delta: float, at_once := false) -> void:
	if camera == null or region == null:
		return
	var now := stance(Game.minutes * Game.seconds_per_minute)
	var far := camera.global_position.distance_to(now[0])
	if far > SEEN * 1.1 and body:
		body.queue_free()
		body = null
	elif far < SEEN and body == null:
		_make()
		if at_once:
			body.finish()
	if body == null:
		return
	body.global_position = now[0]
	body.rotation.y = lerp_angle(body.rotation.y, now[1], 1.0 if at_once else clampf(delta * 1.5, 0.0, 1.0))
	body.look_toward(camera.global_position if far < 26.0 and not now[2] else null)
	body.set_detail(0 if far < 60.0 else 1)
	# Long legs cover the same ground in fewer, slower strides.
	body.animate(delta * 0.6, PACE / SIZE / 0.6 if now[2] else 0.0)


func _make() -> void:
	body = Villager.new()
	body.name = "WalkingGiant"
	body.recipe = VillagerCasting.varied(4, "resident", "construct")
	add_child(body)
	body.scale = Vector3.ONE * SIZE * body.scale.x
	_solid = AnimatableBody3D.new()
	_solid.sync_to_physics = false
	_solid.collision_layer = 2
	_solid.collision_mask = 0
	_solid.add_child(RegionPeople._capsule(0.45, 2.3))
	body.add_child(_solid)
