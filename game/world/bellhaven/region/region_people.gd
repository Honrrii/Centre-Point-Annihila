## The residents of Greater Bellhaven.
##
## Nobody here is simulated step by step. Each person's day was planned ahead
## (pipeline/region/people_plan.py), so where they are is looked up from the
## clock: someone across the region costs one lookup, and walking over to them
## finds them exactly where their day says. Only the nearest few get a body.
##
## People stop for the player, which puts them behind; `lag` holds how many
## minutes late they run, and they lose it again at their next stop.
class_name RegionPeople
extends Node3D

const FILE := "res://world/bellhaven/region/baked/residents.json"
const BODIES := 26
const NEAR := 66.0
const NOTICE := 2.4
const CHILD := 17
const PATIENCE := 1.6
## Our word for a species where the people kit has another.
const KIT_NAMES := {"cattle": "highland", "estuary": "aquatic"}
## How much room the broad peoples take up, as a radius in metres.
const WIDE := {"bear": 0.4, "cattle": 0.42, "construct": 0.55, "dragonborn": 0.34}


class Resident:
	var data: Dictionary
	var day: Array
	var at := Vector3.ZERO
	var yaw := 0.0
	var speed := 0.0
	var act := "home"
	var place := 0
	var hidden := true
	var lag := 0.0
	var side := 0.0
	var waited := 0.0  # seconds stopped by someone in the way
	var seat := 0.0  # how far the body is lifted onto a seat
	var body: Villager
	var talk: Interactable
	var solid: AnimatableBody3D
	var routine: VillagerRoutine
	var settled := -1
	var distance := INF


var people: Array[Resident] = []
var by_name := {}
var level: Level
var shops: RegionShops
var memory: RegionMemory
## Set once the houses are up; null in tests that only want people.
var interiors: RegionInteriors
var _places: Array
var _walks: Array
var _lengths := {}
var _clock := 0.0
var _speaking: Resident
var _made := 0


func setup(for_level: Level, known: RegionMemory) -> void:
	level = for_level
	memory = known
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_places = file.places
	_walks = file.walks
	for row: Dictionary in file.people:
		var r := Resident.new()
		r.data = row
		r.day = row.day
		people.append(r)
		by_name[row.name] = r
	shops = RegionShops.new(self)
	level.hud.dialogue_finished.connect(_hushed)
	look_up()


# --- Where everyone is -------------------------------------------------------------------

func _walk(i: int) -> Array:
	var k := i if i >= 0 else ~i
	if not _lengths.has(k):
		var flat: Array = _walks[k]
		var points := PackedVector3Array()
		for j in range(0, flat.size(), 3):
			points.append(Vector3(flat[j], flat[j + 1], flat[j + 2]))
		var run := PackedFloat32Array([0.0])
		for j in range(1, points.size()):
			run.append(run[-1] + points[j].distance_to(points[j - 1]))
		_lengths[k] = [points, run]
	return _lengths[k]


## The point `far` metres along walk `i`.
func _along(i: int, far: float) -> Vector3:
	var w := _walk(i)
	var points: PackedVector3Array = w[0]
	var run: PackedFloat32Array = w[1]
	if i < 0:
		far = run[-1] - far
	if points.size() < 2:  # from one spot to the next beside it
		return points[0]
	far = clampf(far, 0.0, run[-1])
	var j := clampi(run.bsearch(far), 1, points.size() - 1)
	return points[j - 1].lerp(points[j], (far - run[j - 1]) / maxf(run[j] - run[j - 1], 0.001))


## Puts a resident where their day has them at `minute` (of the day).
func locate(r: Resident, minute: float) -> void:
	var k := 0
	while k + 1 < r.day.size() and r.day[k + 1][0] <= minute:
		k += 1
	var row: Array = r.day[k]
	r.place = int(row[1])
	r.speed = 0.0
	var foot := 0.0
	if k > 0:
		var walk := int(row[2])
		var whole: float = (_walk(walk)[1] as PackedFloat32Array)[-1]
		var pace: float = r.data.pace
		var gone: float = (minute - row[0]) * Game.seconds_per_minute * pace
		if gone < whole:
			r.at = _along(walk, gone)
			var ahead := _along(walk, gone + 0.7) - r.at
			if Vector2(ahead.x, ahead.z).length() > 0.05:
				r.yaw = atan2(-ahead.x, -ahead.z)
			r.speed = pace
			r.act = "walk"
			r.hidden = false
			return
		foot = _along(walk, whole).y
	var p: Array = _places[r.place]
	r.at = Vector3(p[0], foot if k > 0 else p[1], p[2])
	r.yaw = deg_to_rad(p[3]) + PI
	r.act = p[4]
	r.seat = p[1] - r.at.y if r.act == "sit" else 0.0
	r.hidden = r.act == "home"  # upstairs, or in a house nobody has furnished
	if r.hidden:
		r.act = "idle"


## Everyone's whereabouts now. Two hundred lookups take well under a millisecond.
func look_up() -> void:
	var minute := fmod(Game.minutes, 1440.0)
	for r in people:
		locate(r, maxf(0.0, minute - r.lag))


## The address someone is at home in right now, or "".
func home_of(r: Resident) -> String:
	if r.act == "walk":
		return ""
	return r.data.home if r.hidden or _places[r.place][5] == r.data.home else ""


## A few words on where someone can be found, for others to pass on.
func whereabouts(who: String) -> String:
	var r: Resident = by_name.get(who)
	if r == null:
		return "over in the old village"
	var minute := fmod(Game.minutes, 1440.0)
	if home_of(r) != "":
		return "at home by now" if minute > 1000.0 else "still at home"
	if r.act == "walk":
		return "on the road somewhere"
	if r.place == int(r.data.work):
		return "at work, " + _workplace(r)
	return "sitting down for once, " + _near(r.at) if r.act == "sit" else "out on an errand, " + _near(r.at)


func _workplace(r: Resident) -> String:
	return _near(r.at)


static func _near(at: Vector3) -> String:
	return "at the " + RegionMemory.landmark(at) if RegionMemory.landmark(at) != "" else "not far off"


# --- Bodies --------------------------------------------------------------------------------

func _cast(r: Resident) -> VillagerRecipe:
	var kind: String = KIT_NAMES.get(r.data.species, r.data.species)
	if not VillagerCasting.SPECIES.has(kind):
		kind = "human"
	var old: bool = r.data.age >= 60
	var best: VillagerRecipe
	var base := absi(hash(r.data.name)) % 100000
	for i in 48:
		var recipe := VillagerCasting.varied(base + i * 7, r.data.trade, kind)
		if best == null:
			best = recipe
		# Only the human-shaped peoples have separate heads for men and women.
		if not (recipe.head.begins_with("f_") or recipe.head.begins_with("m_") or recipe.head.ends_with("_f") or recipe.head.ends_with("_f2") or recipe.head.contains("_m")):
			break
		var woman: bool = recipe.head.begins_with("f_") or recipe.head.ends_with("_f") or recipe.head.ends_with("_f2")
		if r.data.gender != "n" and woman != (r.data.gender == "f"):
			continue
		best = recipe
		if kind != "human" or recipe.head.contains("_old") == old:
			break
	if r.data.age < CHILD:
		best.beard = ""
		best.stature = lerpf(0.62, 0.92, clampf((r.data.age - 6.0) / 10.0, 0.0, 1.0))
	return best


func _embody(r: Resident, at_once := false) -> void:
	r.body = Villager.new()
	r.body.name = r.data.name
	r.body.recipe = _cast(r)
	add_child(r.body)
	r.body.global_position = r.at
	r.body.rotation.y = r.yaw
	var solid := AnimatableBody3D.new()
	solid.name = "Solid"
	solid.sync_to_physics = false
	solid.collision_layer = 2
	solid.collision_mask = 0
	solid.add_child(_capsule(WIDE.get(r.data.species, 0.27), 1.6))
	r.body.add_child(solid)
	r.solid = solid
	r.talk = Interactable.new()
	r.talk.name = "Talk"
	r.talk.prompt = _prompt(r)
	r.talk.rank = -1
	r.talk.add_child(_capsule(0.75, 2.0))
	r.talk.interacted.connect(_talk.bind(r))
	r.body.add_child(r.talk)
	r.routine = VillagerRoutine.new(r.body, r.data.job, int(r.data.age), absi(hash(r.data.name)) % 100000)
	r.settled = -1
	if at_once:
		r.body.finish()


func _prompt(r: Resident) -> String:
	var out := "Talk to %s  •  %s" % [r.data.name, r.data.job]
	return out + "    [B]  Trade" if Shop.serves(r.data.name) and shops.open(r.data.name) else out


## B trades with whoever is in front, while they are at work.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("trade") or event.is_echo() or not level.player.input_enabled or level.hud.in_dialogue() or level.hud.is_paused():
		return
	for r in people:
		if r.talk and r.talk == level.player.sensor.focus and Shop.serves(r.data.name):
			get_viewport().set_input_as_handled()
			trade(r.data.name)
			return


## Opens one keeper's trade. Returns false, and says why, if they are not at work.
func trade(who: String) -> bool:
	var r: Resident = by_name[who]
	if not shops.open(who):
		Game.say("%s trades at work, from %d until %d." % [who, int(r.data.hours[0] / 60), int(r.data.hours[1] / 60)])
		return false
	if r.body:
		level.player.face_towards(r.body.global_position)
	(level.hud.get_node("TradePanel") as TradePanel).open(Shop.new(who, shops))
	return true


static func _capsule(radius: float, height: float) -> CollisionShape3D:
	var holder := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	holder.shape = shape
	holder.position.y = height * 0.5
	return holder


func _disembody(r: Resident) -> void:
	if r == _speaking:
		return
	r.routine.clear()
	r.routine = null
	r.body.queue_free()
	r.body = null
	r.talk = null
	r.solid = null


## Chooses who has a body. With `all`, everyone due gets one now, fully built.
func gather(eye: Vector3, all := false) -> void:
	if all:
		look_up()
	var most := int(BODIES * clampf(Flora.reach, 0.5, 1.2))
	var seen: Array[Resident] = []
	for r in people:
		r.distance = r.at.distance_to(eye)
		if not r.hidden and _in_sight(r) and r.distance < NEAR * clampf(Flora.reach, 0.6, 1.2):
			seen.append(r)
	seen.sort_custom(func(a: Resident, b: Resident) -> bool: return a.distance < b.distance)
	var chosen := {}
	for r in seen.slice(0, most):
		chosen[r] = true
	for r in people:
		if r.body and not chosen.has(r) and (r.hidden or not _in_sight(r) or r.distance > NEAR * 0.5 or seen.size() > most + 4):
			if not (r.hidden and _watched(r)):
				_disembody(r)
	_made = 0
	for r: Resident in chosen:
		if r.talk:
			r.talk.prompt = _prompt(r)
		if r.body == null and (all or _made < 1):
			_embody(r, all)
			_made += 1
	if all:
		_move(0.3)


## People behind a shut door, in a house the player is not in, need no body.
func _in_sight(r: Resident) -> bool:
	return interiors == null or r.act == "walk" or interiors.in_view(_places[r.place][5])


## Nobody vanishes in the room you are standing in.
func _watched(r: Resident) -> bool:
	return r.distance < 7.0 and String(_places[r.place][5]) != "" and level.player.global_position.distance_to(r.at) < 7.0


func _process(delta: float) -> void:
	if level == null:
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.2
		look_up()
		var camera := get_viewport().get_camera_3d()
		if camera and camera.global_position.y > -10.0:
			gather(camera.global_position)
	_move(delta)


func _move(delta: float) -> void:
	var player := level.player.global_position
	var minute := fmod(Game.minutes, 1440.0)
	for r in people:
		if r.body == null:
			continue
		var before := r.place
		locate(r, maxf(0.0, minute - r.lag))
		var to := player - r.at
		var near := to.length()
		var ahead := Vector3(-sin(r.yaw), 0, -cos(r.yaw))
		var facing_off := r.speed > 0.0 and near < 1.5 and to.normalized().dot(ahead) > 0.35
		# Polite for a few seconds, then they squeeze past, so no doorway stays blocked.
		if facing_off:
			r.waited += delta
		elif near > 1.7:
			r.waited = 0.0
		var squeezing := r.waited > PATIENCE and r != _speaking
		r.solid.collision_layer = 0 if squeezing else 2
		var held := r == _speaking or (facing_off and not squeezing)
		if held:
			r.lag += delta / Game.seconds_per_minute
			r.speed = 0.0
		elif r.lag > 0.0:
			if r.speed > 0.0:
				r.lag = maxf(0.0, r.lag - delta * 0.12)
				r.speed *= 1.24
			else:
				r.lag = maxf(0.0, r.lag - delta * 2.0) if before == r.place else r.lag
		_step_aside(r, delta)
		var life := r.routine
		var company := VillagerRoutine.ALONE
		if r.speed > 0.0 or r.act == "walk":
			if r.settled >= 0:
				life.clear()
				r.settled = -1
			life.walk_on(delta)
		else:
			if r.settled != r.place:
				life.settle(r.act, r.at, r.yaw)
				r.settled = r.place
			company = _company(r)
			life.step(delta, company, r == _speaking or near < NOTICE)
		var right := Vector3(cos(r.yaw), 0, -sin(r.yaw)) * r.side
		var body := r.body
		if r.act == "sleep" and r != _speaking:
			_lie_down(r, delta)
			continue
		if body.has_meta(&"covers"):
			_get_up(body)
		body.global_position = r.at + life.offset + right + Vector3.UP * _lift(r)
		var facing := life.yaw if r.settled >= 0 else r.yaw
		if held or r == _speaking:
			var here := player - body.global_position
			facing = atan2(-here.x, -here.z)
		body.rotation.y = lerp_angle(body.rotation.y, facing, clampf(delta * 6.0, 0.0, 1.0)) if delta < 0.25 else facing
		var doing := life.doing if r.settled >= 0 else ("carry" if r.data.trade == "porter" else "idle")
		if body.activity != doing:
			body.play(doing)
		var pace := maxf(r.speed, life.speed)
		body.talking = r == _speaking or (company == VillagerRoutine.SPEAKING and pace == 0.0)
		body.look_toward(player + Vector3.UP * 1.5 if near < 3.5 else null)
		body.set_detail(Villager.detail_for(r.distance))
		body.animate(delta, pace)


## Keep right when someone comes the other way.
func _step_aside(r: Resident, delta: float) -> void:
	var want := 0.0
	if r.speed > 0.0:
		for o in people:
			if o.body and o != r and o.at.distance_squared_to(r.at) < 5.0 and (o.at - r.at).dot(Vector3(-sin(r.yaw), 0, -cos(r.yaw))) > 0.0:
				want = 0.45
				break
	r.side = move_toward(r.side, want, delta * 0.8)


## Two people taking turns: one talks while the other listens.
func _company(r: Resident) -> int:
	if r.act not in ["talk", "sit", "idle"]:
		return VillagerRoutine.ALONE
	for o in people:
		if o.body and o != r and o.speed == 0.0 and o.act in ["talk", "sit", "idle", "work_counter"] and o.at.distance_squared_to(r.at) < 6.8:
			var turn := (int(Game.minutes / 3.0) + int(r.data.name < o.data.name)) % 2 == 0
			return VillagerRoutine.SPEAKING if turn else VillagerRoutine.LISTENING
	return VillagerRoutine.ALONE


## Seats come in three heights and people in many more: raise the body to its seat.
func _lift(r: Resident) -> float:
	if r.act != "sit" or r.seat <= 0.0:
		return 0.0
	var skeleton := r.body.skeleton
	var hips := skeleton.find_bone("pelvis")
	if hips < 0 or r.body.animation.current_animation not in VillagerRoutine.SEATED:
		return 0.0
	return clampf(r.seat - (skeleton.get_bone_global_pose(hips).origin.y * r.body.scale.y - 0.1), -0.1, 0.6)


## In bed: on their back with the head on the pillow, under a quilt of their own
## size. There is no sleeping clip yet, so the body rests in its idle pose.
func _lie_down(r: Resident, delta: float) -> void:
	var body := r.body
	if body.activity != "idle":
		body.play("idle")
	var p: Array = _places[r.place]
	var foot := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(p[3]))
	var tall: float = 1.68 * body.stature()
	body.global_transform = Transform3D(Basis(Vector3.DOWN.cross(-foot) * -1.0, -foot, Vector3.DOWN).orthonormalized().scaled(Vector3.ONE * body.scale.x),
		Vector3(p[0], p[1] + 0.02, p[2]) + foot * (tall - 0.98))
	body.look_toward(null)
	body.talking = false
	body.set_detail(maxi(1, Villager.detail_for(r.distance)))
	body.animate(delta, 0.0)
	r.talk.enabled = false
	if not body.has_meta(&"covers"):
		body.set_meta(&"covers", true)
		var quilt := MeshInstance3D.new()
		quilt.name = "Covers"
		add_child(quilt)
		quilt.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])).scaled(Vector3(1.0 + 0.35 * float(WIDE.has(r.data.species)), 1.0, tall / 1.68)), Vector3(p[0], p[1] - 0.12, p[2]) + foot * 0.12)
		quilt.material_override = Looks.painted()
		if interiors:
			interiors.region.places.fetch("covers", func(mesh: Mesh) -> void:
				if is_instance_valid(quilt):
					quilt.mesh = mesh)
		body.tree_exiting.connect(quilt.queue_free)
		body.set_meta(&"quilt", quilt)


func _get_up(body: Villager) -> void:
	body.remove_meta(&"covers")
	var quilt: Node = body.get_meta(&"quilt")
	body.tree_exiting.disconnect(quilt.queue_free)
	quilt.queue_free()
	body.rotation = Vector3(0, body.rotation.y, 0)
	for r in people:
		if r.body == body:
			r.talk.enabled = true


# --- Talking -----------------------------------------------------------------------------------

func _talk(by: Node3D, r: Resident) -> void:
	if level.hud.in_dialogue():
		return
	_speaking = r
	level.player.input_enabled = false
	level.player.face_towards(r.body.global_position)
	level.hud.start_dialogue("%s, %s" % [r.data.name, r.data.job], words(r))
	memory.met[r.data.name] = int(memory.met.get(r.data.name, 0)) + 1


func _hushed() -> void:
	if _speaking:
		_speaking = null
		level.player.input_enabled = true


## What someone says next: first who they are, then what they know about today.
func words(r: Resident) -> PackedStringArray:
	var times := int(memory.met.get(r.data.name, 0))
	var out: PackedStringArray = []
	if times == 0:
		out.append(r.data.lines[0])
	elif times == 1:
		out.append(r.data.lines[1])
	else:
		out.append([_of_someone(r), _of_the_day(r), r.data.lines[times % 2], _of_likes(r)][(times - 2) % 4])
	var goods := shops.counter(r)
	if goods != "":
		out.append(goods)
	if r.data.species == "construct":
		for i in out.size():
			out[i] = out[i].to_upper()
	return out


const TIE := {"spouse": "my {m}", "parent": "my {p}", "child": "my {c}", "friend": "my friend", "rival": "that rascal", "kin": "my cousin", "mentor": "my teacher",
	"apprentice": "my apprentice", "housemate": "my housemate"}


func _of_someone(r: Resident) -> String:
	var names: Array = r.data.ties.keys()
	if names.is_empty():
		return r.data.lines[0]
	var who: String = names[int(Game.minutes / 40.0) % names.size()]
	var other: Resident = by_name.get(who)
	var g: String = other.data.gender if other else "n"
	var tie: String = TIE[r.data.ties[who]].format({"m": {"m": "husband", "f": "wife"}.get(g, "other half"), "p": {"m": "father", "f": "mother"}.get(g, "parent"),
		"c": {"m": "son", "f": "daughter"}.get(g, "youngest")})
	return "If you're looking for %s, %s: %s, I should think." % [who, tie, whereabouts(who)]


func _of_the_day(r: Resident) -> String:
	var minute := fmod(Game.minutes, 1440.0)
	var sky: String = memory.sky.call() if memory.sky.is_valid() else "clear"
	if sky == "rain":
		return "Good weather for ducks, and for staying under somebody's arcade."
	if sky == "fog":
		return "Can't see the far shore. Keep to the lamps and you'll do."
	if minute < 480.0:
		return "Early, aren't you? The town belongs to bakers at this hour."
	if minute > r.data.hours[1]:
		return "I'm done for the day. Come by after %d in the morning if it's about work." % int(r.data.hours[0] / 60)
	return "I'm here until %d. After that, I'm nobody's %s." % [int(r.data.hours[1] / 60), r.data.job]


func _of_likes(r: Resident) -> String:
	var like: String = r.data.likes[int(Game.minutes / 200.0) % r.data.likes.size()]
	return "Ask me about %s sometime. Bring a chair." % like
