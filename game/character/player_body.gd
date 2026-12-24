## A traveler's body made from a CharacterLook: the same one in the creator and in
## the world. Offers what LioraBody offers, so Avatar can wear either.
class_name PlayerBody
extends Node3D

## What was shown is now what was asked for.
signal shown

var look: CharacterLook
var villager: Villager
var motion: BodyMotion
var materials: Array[ShaderMaterial] = []
var _arms := HeldArms.new()
var _back: Node3D
var poise := Poise.new()
var _lean := 0.0
var _last_yaw := 0.0


func _init(of: CharacterLook) -> void:
	look = of


func _ready() -> void:
	villager = Villager.new()
	villager.name = "Body"
	villager.recipe = LookRecipe.from(look)
	villager.fine = true
	villager.built.connect(func() -> void: shown.emit())
	add_child(villager)
	villager.set_process(true)
	poise.name = "Poise"
	villager.skeleton.add_child(poise)
	villager.skeleton.move_child(poise, villager.carriage.get_index() + 1)
	var family: String = PeopleKit.shared().builds[villager.recipe.build].family
	var moves := SpeciesDefinition.fight_library(family)
	motion = BodyMotion.new(villager.animation, villager.skeleton, "Skeleton", load(moves) if ResourceLoader.exists(moves) else null)
	motion.leg = villager._leg * villager.scale.y


## Metres from the soles to the crown, without ears, horns or hats.
func height() -> float:
	var top := villager.skeleton.get_bone_global_rest(villager.skeleton.find_bone("head")).origin.y
	var plain: float = PeopleKit.shared().builds[villager.recipe.build].height
	var plain_head := villager._plain[villager.skeleton.find_bone("head")].y
	var head: float = villager._figure.stretch[villager.skeleton.find_bone("head")].y.y
	return (top + (plain - plain_head) * head) * villager.scale.y


## Changes what is shown as cheaply as the change allows. Returns false when it
## needs another build or head, and so another body.
func wear(to: CharacterLook) -> bool:
	var next := LookRecipe.from(to)
	var now := villager._next if villager._next else villager.recipe
	if next.build != now.build or next.head != now.head or to.species != look.species:
		return false
	look = to
	villager.scale = Vector3.ONE * next.stature
	if JSON.stringify(next.physique) != JSON.stringify(now.physique):
		villager.set_physique(next.physique)
	motion.leg = villager._leg * villager.scale.y
	if _back:
		_seat_back()
	if next.decay != now.decay:
		villager.set_decay(next.decay)
	if _mesh_key(next) != _mesh_key(now):
		villager.change(next)
	else:
		now.decay = next.decay
		now.stature = next.stature
		now.physique = next.physique
		var moved := {}
		for id: String in next.shapes:
			if not is_equal_approx(next.shapes[id], now.shapes.get(id, 0.0)):
				moved[id] = next.shapes[id]
		if moved:
			villager.set_shapes(moved)
		if next.marks != now.marks or next.ink != now.ink:
			now.marks = next.marks
			now.ink = next.ink
			villager.show_marks()
	return true


## Everything the merged mesh depends on.
static func _mesh_key(r: VillagerRecipe) -> String:
	return var_to_str([r.hair, r.beard, r.hat, r.face, r.outfit, r.colors, r.eye_right, r.iris_ring, r.undead.bone, r.undead.socket_light, r.undead.flesh_tint])


func finish() -> void:
	while villager._task >= 0:
		villager.finish()


# --- As LioraBody ----------------------------------------------------------------------------

func set_decay(value: float) -> void:
	villager.set_decay(value)


## A place between the shoulders. Placed for a body as deep as this one.
func back_socket(_at: Transform3D) -> Node3D:
	_back = Node3D.new()
	_back.name = "SocketBack"
	villager.socket("spine_03").add_child(_back)
	_seat_back()
	return _back


func _seat_back() -> void:
	var size: float = villager._build.size
	var bone := villager.skeleton.find_bone("spine_03")
	var deep: float = villager._figure.stretch[bone].z.z
	var rest := villager.skeleton.get_bone_global_rest(bone).origin
	var neck := villager.skeleton.get_bone_global_rest(villager.skeleton.find_bone("neck_01")).origin
	_back.transform = Transform3D(Basis.from_scale(Vector3.ONE * clampf(size, 0.75, 1.15)), Vector3(0, neck.y - rest.y - 0.30 * size, 0.085 * size * deep + 0.10 * size * (deep - 1.0)))


func reach() -> void:
	motion.reach()


## `item` and `shield` name things in the Armory; without one, the plain weapon of its family.
func arm(weapon: String, item := &"", shield := &"") -> void:
	motion.arm(weapon, shield != &"")
	_arms.show_on(villager.skeleton, Basis.IDENTITY, weapon, item, shield)


func held() -> MeshInstance3D:
	return _arms.weapon()


func arms() -> HeldArms:
	return _arms


func blow(clip: String, fade: float) -> void:
	motion.blow(clip, fade)


func rest() -> void:
	motion.rest()


func hold_stance(delta: float, way: Vector2, guarding: bool, running: bool, tempo: float) -> void:
	motion.hold_stance(delta, way, guarding, running, tempo)


func animate(delta: float, speed: float, airborne: bool) -> void:
	motion.advance(delta, speed, airborne)
	if villager.serpent:
		villager.serpent.wary = motion.fighting()
		villager.serpent.advance(delta, speed, airborne)
	if villager.wings:
		villager.wings.wary = motion.fighting()
		villager.wings.advance(delta, speed, airborne, villager._lying())
	villager._clock += delta
	villager._speed = speed
	villager._small_motions(delta)
	villager.feet.pace = motion.pace()
	villager.feet.grip = motion.grounded() * (1.0 - (motion.busy_with() if motion.activity() in Villager.SITTING else 0.0))
	if villager._tool.visible:
		villager._place_tool()
	var yaw := global_rotation.y
	var turn := wrapf(yaw - _last_yaw, -PI, PI) / maxf(delta, 0.001)
	_last_yaw = yaw
	poise.amount = 1.0 - 0.8 * motion.fighting()
	poise.advance(delta, speed, turn)
	_lean = lerpf(_lean, clampf(turn * speed * 0.0065, -0.22, 0.22), 1.0 - exp(-8.0 * delta))
	rotation.z = _lean


## Shows an activity while standing still; "" ends it.
func perform(activity: String) -> void:
	motion.do(activity)
	villager.hold(Villager.TOOLS.get(activity, ""))


## Highest point of the head and what grows from it, in the skeleton's metres.
func top() -> float:
	return _extent().x


## Furthest reach to the side at rest: shoulders, horns and ears.
func reach_across() -> float:
	return _extent().y


func _extent() -> Vector2:
	var kit := PeopleKit.shared()
	var head: Dictionary = villager._head
	var bone := villager.skeleton.find_bone("head")
	var at := villager.skeleton.get_bone_global_rest(bone).origin
	var stretch: Basis = villager._figure.stretch[bone]
	var size: float = villager._build.head_scale * head.get("scale", 1.0)
	var out := Vector2(at.y, 0.0)
	for id: String in head.pieces:
		if id.ends_with("_skull"):
			continue
		var points: PackedVector3Array = head.pieces[id][-1][0]  # the coarsest is plenty
		for i in range(0, points.size(), 5):
			var p := stretch * (points[i] * size)
			out.x = maxf(out.x, at.y + p.y)
			out.y = maxf(out.y, absf(p.x))
	if head.has("fits") and kit.pieces.has("hair_" + villager.recipe.hair):
		out.x += 0.05
	return out
