## A peaceful giant. Some walk a ring, some sleep as part of the land and get up
## to see who has come, one rings the hours. None of them would harm anybody:
## they stop for whoever stands in their way.
##
## A row may say `does` (a clip it plays at its stops instead of standing about)
## and `talk`: {title, prompt, first: [lines], again: [[lines], ...], toward:
## [x, z]}. Then it can be spoken with: it kneels to listen, and may point the way.
##
## It has a body only while someone is near enough to see it. A walker's place
## follows the clock, so it is never caught starting over.
class_name WildGiant
extends Node3D

const SEEN := 230.0
const NEAR := 46.0       # from here on it is solid and knows about you
const REST_SHARE := 0.28  # of each round, spent standing
const GREETS := 15.0

enum { ASLEEP, WAKING, UP, SETTLING }
enum { SILENT, KNEELING, LISTENING, RISING, POINTING }

var row: Dictionary
var region: GreaterBellhaven
var model: CreatureModel
var legs: Array[GiantLeg] = []
var state := UP
## Seconds it has lost by waiting for people.
var late := 0.0
var _yaw := 0.0
var _was_at := 0.0
var _company := 0.0
var _alone := 0.0
var _power := 1.0
var _hour := -1
var _solid := false
var _said := SILENT
var _ear: Interactable
var _guest_at := Vector3.ZERO


func setup(of: Dictionary, in_region: GreaterBellhaven) -> void:
	row = of
	region = in_region
	name = String(row.id).to_pascal_case()
	_yaw = deg_to_rad(float(row.get("yaw", 0.0)))


func pace() -> float:
	return CreatureModel.kit(row.kind).facts.walk.speed


## [place, heading, whether it is walking] at a moment in seconds.
func stance(seconds: float) -> Array:
	var ring := Vector2(row.round[0], row.round[1])
	var home := Vector2(row.x, row.z)
	if ring.x <= 0.0:
		return [Vector3(home.x, region.height(home.x, home.y), home.y), deg_to_rad(float(row.get("yaw", 0.0))), false]
	var walk := TAU * (ring.x + ring.y) * 0.5 / pace()
	var t := fposmod(seconds, walk / (1.0 - REST_SHARE))
	# Two stops in each round, on opposite sides.
	var half := walk * 0.5
	var pause := walk / (1.0 - REST_SHARE) * REST_SHARE * 0.5
	var gone := minf(t, half) if t < half + pause else minf(half + (t - half - pause), walk)
	var walking := t < half or (t > half + pause and t < walk + pause)
	var a := TAU * gone / walk
	var flat := home + Vector2(cos(a) * ring.x, sin(a) * ring.y)
	var ahead := Vector2(-sin(a) * ring.x, cos(a) * ring.y)
	return [Vector3(flat.x, region.height(flat.x, flat.y), flat.y), atan2(-ahead.x, -ahead.y), walking]


func tend(camera: Camera3D, delta: float, at_once := false) -> void:
	if camera == null or region == null:
		return
	var now := stance(Game.minutes * Game.seconds_per_minute - late)
	var far := camera.global_position.distance_to(now[0])
	if far > SEEN * 1.1 and model:
		_unmake()
	elif far < SEEN and model == null and (at_once or CreatureModel.ready(row.kind)):
		_make(now)
	if model == null:
		return
	var level := 0 if far < 60.0 else (1 if far < 120.0 else 2)
	global_position = now[0]
	var guest := _guest()
	if guest and now[2] and _in_the_way(guest, now[1]):
		late += delta  # it can wait; it has nowhere to be
		now[2] = false
	if _said != SILENT:
		late += delta
		now[2] = false
		now[1] = _facing_to(_toward() if _said == POINTING else _guest_at)
	_yaw = lerp_angle(_yaw, now[1], 1.0 if at_once else clampf(delta * 0.9, 0.0, 1.0))
	if _said != SILENT:
		_converse()
	else:
		_go_on(delta, now, guest)
	basis = CreatureModel.lean(region, global_position, _yaw, 5.0, 4.0, 0.3)
	model.advance(delta, [0.0, 0.05, 0.1][level])
	_set_solid(far < NEAR)
	if _ear:
		_ear.enabled = _solid and state == UP and _said == SILENT
	_weigh(level)
	var want: float = [0.0, 0.8, 1.0, 0.25][state]
	if absf(_power - want) > 0.005:
		_power = move_toward(_power, want, delta * 0.3)
		model.tell(&"power", _power)


func _go_on(delta: float, now: Array, guest: Node3D) -> void:
	match String(row.habit):
		"sleeps": _sleeper(delta, guest)
		"keeps hours": _keeper(now[2], guest)
		_: _walker(now[2], guest)


func _guest() -> Node3D:
	var player := region.level.player
	return player if player.global_position.distance_to(global_position) < NEAR else null


func _in_the_way(who: Node3D, yaw: float) -> bool:
	var to := who.global_position - global_position
	to.y = 0.0
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	return to.length() < 9.0 and (to.length() < 2.5 or to.normalized().dot(ahead) > 0.45)


func _walker(walking: bool, guest: Node3D) -> void:
	if walking:
		model.show_clip("walk", 0.9)
	elif row.has("does") and model.clip == "idle" and fmod(late + Game.minutes, 1.0) > 0.03:
		pass  # looks at what it has done before it goes on
	elif model.clip != "look" or model.finished():
		var watching: bool = not row.has("does") and guest != null and global_position.distance_to(guest.global_position) < 24.0
		if watching:
			model.show_clip("look", 0.8, 1.0, 0.0)
		elif row.has("does") and model.clip != row.does:
			model.show_clip(row.does, 0.9, 1.0, 0.0)
		elif not row.has("does") or model.finished():
			model.show_clip("idle", 0.9)


# --- Talking ----------------------------------------------------------------------------------

func _listen_for_people() -> void:
	_ear = Interactable.new()
	_ear.prompt = row.talk.get("prompt", "Speak with it")
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = float(row.leg) + float(row.talk.get("near", 3.2))
	shape.shape = ball
	shape.position.y = 1.0
	_ear.add_child(shape)
	_ear.interacted.connect(_spoken_to)
	add_child(_ear)


func _spoken_to(by: Node3D) -> void:
	var level := region.level
	if level.hud.in_dialogue() or _said != SILENT or Foes.hunted():
		return
	_guest_at = by.global_position
	_said = KNEELING
	model.show_clip("kneel", 0.7, 1.0, 0.0)
	Tremor.land(self, global_position, 0.3 * float(row.weight), "grind")
	level.player.input_enabled = false
	level.player.face_towards(global_position)


## [title, lines]: who it is the first time, and after that something else each time.
func words() -> PackedStringArray:
	var times := int(_met().get("giant/" + String(row.id), 0))
	var again: Array = row.talk.get("again", [])
	return PackedStringArray(row.talk.first if times == 0 or again.is_empty() else again[(times - 1) % again.size()])


func _met() -> Dictionary:
	var memory: Variant = region.get("memory")
	return memory.met if memory else {}


func _converse() -> void:
	var hud := region.level.hud
	match _said:
		KNEELING:
			if model.finished():
				_said = LISTENING
				model.show_clip("listen", 0.3)
				hud.start_dialogue(row.talk.title, words())
				_met()["giant/" + String(row.id)] = int(_met().get("giant/" + String(row.id), 0)) + 1
		LISTENING:
			if not hud.in_dialogue():
				region.level.player.input_enabled = true
				_said = RISING
				model.show_clip("rise", 0.3, 1.0, 0.0)
		RISING:
			if model.finished():
				_said = POINTING if row.talk.has("toward") else SILENT
				if _said == POINTING:
					model.show_clip("point", 0.7, 1.0, 0.0)
		POINTING:
			if model.finished():
				_said = SILENT


func _toward() -> Vector3:
	return Vector3(row.talk.toward[0], 0, row.talk.toward[1])


func _facing_to(at: Vector3) -> float:
	return atan2(global_position.x - at.x, global_position.z - at.z)


func _keeper(walking: bool, guest: Node3D) -> void:
	var hour := int(Game.minutes / 60.0)
	if _hour >= 0 and hour != _hour:
		model.show_clip("toll", 0.5, 1.0, 0.0)
	_hour = hour
	if model.clip == "toll" and not model.finished():
		late += get_process_delta_time()
		return
	_walker(walking, guest)


## Gets up when somebody has stood by it a while, watches them, and lies down
## once it has been alone.
func _sleeper(delta: float, guest: Node3D) -> void:
	var near := guest != null and global_position.distance_to(guest.global_position) < GREETS
	_company = _company + delta if near else maxf(0.0, _company - delta * 0.5)
	_alone = 0.0 if near else _alone + delta
	match state:
		ASLEEP:
			model.show_clip("sleep", 0.3)
			if _company > 2.5:
				state = WAKING
				model.show_clip("wake", 0.3, 1.0, 0.0)
				Tremor.land(self, global_position, 0.5, "waking")
		WAKING:
			if model.finished():
				state = UP
				model.show_clip("look", 0.6, 1.0, 0.0)
		UP:
			if model.finished():
				model.show_clip("look" if near and fmod(_company, 20.0) < 10.0 else "idle", 0.8)
			elif model.clip == "look" and _alone > 6.0:
				model.show_clip("idle", 1.0)
			if _alone > 16.0:
				state = SETTLING
				model.show_clip("settle", 0.6, 1.0, 0.0)
				Tremor.land(self, global_position, 0.4, "grind")
		SETTLING:
			if model.finished():
				state = ASLEEP
				_company = 0.0


func _make(now: Array) -> void:
	model = CreatureModel.make(row.kind)
	add_child(model)
	state = ASLEEP if row.habit == "sleeps" else UP
	_power = 0.0 if state == ASLEEP else 1.0
	model.tell(&"power", _power)
	model.show_clip("sleep" if state == ASLEEP else ("walk" if now[2] else "idle"), 0.0, 1.0, 0.0)
	model.advance(0.01)
	_yaw = now[1]
	_hour = int(Game.minutes / 60.0)
	legs = GiantLeg.all_of(model, float(row.leg))
	for leg in legs:
		add_child(leg)
	_solid = true
	if row.has("talk"):
		_listen_for_people()


func _unmake() -> void:
	for it: Node in get_children():
		it.queue_free()
	legs.clear()
	model = null
	_ear = null
	if _said in [KNEELING, LISTENING]:
		region.level.player.input_enabled = true
	_said = SILENT


func _set_solid(on: bool) -> void:
	if on != _solid:
		_solid = on
		for leg in legs:
			leg.collision_layer = 2 if on else 0


func _physics_process(_delta: float) -> void:
	if model and _solid:
		for leg in legs:
			leg.follow()


func _weigh(level: int) -> void:
	var now := model.at()
	if level < 2 and model.clip == "walk":
		for i in legs.size():
			if GiantBody.passed(_was_at, now, float(model.facts.falls[i]) * model.length("walk")):
				Tremor.land(self, model.bone(model.facts.legs[i][1]), row.weight)
	elif model.clip == "toll" and _was_at < 1.9 and now >= 1.9:
		Tremor.land(self, global_position + Vector3.UP * 2.0, 0.9, "chime")
	_was_at = now
