## A hostile body out of the people kit: outlaws, the dead, shades. Same clips and
## same rules of motion as the partners in the training yard.
##
## In the row: cast = {species, occupation, looks (seeds to pick from), decay,
## outfit, dye (slot -> colour), light (in dead sockets), stature, hat}, weapon,
## items (shapes from the Armory to pick from; without them the plain one),
## and doing: activities for quiet hours.
class_name PersonBody
extends FoeBody

const WALK := 1.9

var villager := Villager.new()
var _arms := HeldArms.new()
var _item := &""
var _clip := ""
var _saved := 0.0
var _mood := ""
var _doing := "idle"
var _doing_left := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = dice
	villager.recipe = recipe()
	add_child(villager)
	villager.animation.add_animation_library("fight", load(PeopleKit.PATH + "combat/%s.res" % villager._build.family))
	var items: Array = kind.get("items", [&""])
	_item = items[absi(dice / 11) % items.size()]
	_arms.show_on(villager.skeleton, Basis.IDENTITY, kind.weapon, _item)
	if held():
		held().visibility_range_end = 70.0


func recipe() -> VillagerRecipe:
	var cast: Dictionary = kind.cast
	var looks: Array = cast.looks
	var species: Variant = cast.get("species", "human")
	if species is Array:
		species = species[absi(dice / 7) % (species as Array).size()]
	var seed_: int = looks[absi(dice) % looks.size()]
	var r := VillagerCasting.varied(seed_, cast.get("occupation", "traveller"), species)
	while r.build.begins_with("elder"):  # nobody's grandparents take to the hills
		seed_ += 100
		r = VillagerCasting.varied(seed_, cast.get("occupation", "traveller"), species)
	if cast.has("outfit"):
		r.outfit = PackedStringArray(cast.outfit)
	for slot: int in cast.get("dye", {}):
		var c := Color(cast.dye[slot])
		c.v *= _rng.randf_range(0.88, 1.12)
		r.colors[slot] = PackedColorArray([c, c.lightened(0.16), c.darkened(0.35)])
	r.hat = cast.get("hat", "")
	r.stature = clampf(r.stature * float(cast.get("stature", 1.0)), 0.85, 1.15)
	r.decay = cast.get("decay", 0.0)
	if r.decay > 0.0:
		r.undead = DecayProfile.new()
		r.undead.socket_light = Color(cast.get("light", "40f2d9"))
		r.undead.opens_at = _rng.randf_range(0.3, 0.6)
	return r


func held() -> MeshInstance3D:
	return _arms.weapon()


func held_item() -> String:
	return _item


func work_weapon(fighter: Fighter) -> void:
	if kind.weapon == "bow":
		_arms.bend(fighter)


func warn_point(_move: Dictionary) -> Vector3:
	return villager.skeleton.global_transform * villager.skeleton.get_bone_global_pose(villager.skeleton.find_bone("hand_r")).origin


func keep_to(post: Dictionary) -> void:
	_post = post


var _post := {}

## Down onto the log they stand before, and up off it again.
func _sit_down(delta: float, still: bool) -> void:
	var want := Vector3.ZERO
	if still and _post.has("seat"):
		want = to_local(_post.seat)
		want.y = 0.0
		var hips := villager.skeleton.find_bone("pelvis")
		if hips >= 0 and villager.animation.current_animation.get_file() in Villager.SITTING:
			want.y = clampf(to_local(_post.seat).y - (villager.skeleton.get_bone_global_pose(hips).origin.y * villager.scale.y - 0.1), -0.25, 0.4)
	villager.position = villager.position.move_toward(want, delta * (1.1 if want else 2.4))


func look_toward(point: Variant) -> void:
	villager.look_toward(point)


func set_detail(level: int) -> void:
	villager.set_detail(level)


func play(clip: String, fade: float) -> void:
	if clip == "threaten":
		clip = "guard"
	_start("fight/" + Moves.clip_name(kind.weapon, clip), fade)


func _start(clip: String, fade: float) -> void:
	if villager.animation.current_animation == clip:
		villager.animation.seek(0.0)
	else:
		villager.animation.play(clip, fade)
	_clip = clip


func show_motion(delta: float, way: Vector3, mood: String, guarding: bool, busy: bool, tempo: float) -> void:
	var speed := Vector2(way.x, way.z).length()
	if not busy and mood == "calm" or (not busy and speed > 2.6):
		# Out of a fight, and at a run, they move like anybody else.
		_clip = ""
		_doing_left -= delta
		if _doing_left <= 0.0:
			_doing_left = _rng.randf_range(8.0, 20.0)
			var doings: Array = kind.get("doing", ["idle"])
			_doing = doings[_rng.randi() % doings.size()]
		var doing: String = _post.get("doing", _doing)
		var still := not busy and speed < 0.15
		villager.activity = doing if still and villager.animation.has_animation(doing) else "idle"
		_sit_down(delta, still)
		villager.animate(delta, speed)
		_mood = mood
		return
	_sit_down(delta, false)
	if villager.detail >= 2:
		return
	var rate := tempo
	if not busy:
		var want := "guard" if guarding else "stance"
		rate = 1.0
		if speed > 0.25:
			want = "step_" + (("f" if way.z < 0.0 else "b") if absf(way.z) >= absf(way.x) else ("r" if way.x > 0.0 else "l"))
			rate = clampf(speed / WALK, 0.5, 1.7)
		want = "fight/" + Moves.clip_name(kind.weapon, want)
		if _clip != want:
			_start(want, 0.18)
	_saved += delta
	if villager.detail == 1 and _saved < 0.066:
		return
	villager.feet.grip = 0.0 if "fall" in _clip or "yield" in _clip else (0.4 if "dodge" in _clip else 1.0)
	villager.animation.speed_scale = rate
	villager.animation.advance(_saved)
	if villager.detail <= 0:
		villager._small_motions(_saved)
	_saved = 0.0


## The dead do not lie about: what held them together lets go.
func go(gone: Callable) -> void:
	if kind.cast.get("decay", 0.0) <= 0.0:
		super(gone)
		return
	var t := create_tween()
	t.tween_method(villager.set_decay, float(kind.cast.decay), 1.0, 1.0)
	t.tween_property(self, "position:y", position.y - 0.5, 2.2).set_ease(Tween.EASE_IN)
	t.tween_callback(gone)
