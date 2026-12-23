## The part of a giant's leg that people can walk into, and hit. The leg follows
## the bones; what is done to it is done to the giant. A peaceful giant's legs
## are only in the way.
class_name GiantLeg
extends AnimatableBody3D

var model: CreatureModel
var from_bone: int
var to_bone: int
var radius: float
var whole: Foe  # null for a peaceful one
var fighter: Fighter:
	get: return whole.fighter if is_instance_valid(whole) else null


static func all_of(of: CreatureModel, radius_: float, owner_: Foe = null) -> Array[GiantLeg]:
	var out: Array[GiantLeg] = []
	for pair: Array in of.facts.get("legs", []):
		var leg := GiantLeg.new()
		leg.model = of
		leg.from_bone = of.skeleton.find_bone(pair[0])
		leg.to_bone = of.skeleton.find_bone(pair[1])
		leg.radius = radius_
		leg.whole = owner_
		out.append(leg)
	return out


func _init() -> void:
	sync_to_physics = false
	collision_layer = 2
	collision_mask = 0
	top_level = true


func _ready() -> void:
	name = "Leg"
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = maxf(3.2, radius * 2.0)
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	if whole:
		add_to_group(Fighter.GROUP)
	follow()


## Stands where the foot is, upright: nobody meets the leg above head height.
func follow() -> void:
	var s := model.skeleton
	var place := s.global_transform
	var foot := place * s.get_bone_global_pose(to_bone).origin
	var knee := place * s.get_bone_global_pose(from_bone).origin
	var at := foot.lerp(knee, 0.15)
	at.y = foot.y - 0.4
	global_position = at


func blow_side() -> int:
	return whole.blow_side()


func blow_open() -> bool:
	return is_instance_valid(whole) and whole.blow_open()


func blow_radius() -> float:
	return radius


func blow_height() -> float:
	return 1.4


func blow_material() -> String:
	return whole.blow_material()


func blow_owner() -> Node3D:
	return whole


func take_blow(blow: Dictionary) -> String:
	return whole.take_blow(blow)
