## People about a landing: hands, traders, fishers and passers-by of a land across
## the sea. They have work and hours but no names yet, for nobody has approved any
## (docs/lands.md). Rows are in the land's plan:
##   [x, z, turn, what they do there, trade, species, age, from hour, till hour, far x, far z]
## The last two make somebody stroll between two points. Only those near enough to
## see have a body, one new one at a time.
class_name LandFolk
extends Node3D

const NEAR := 62.0
const MOST := 14
const PACE := 1.25
## What each trade wears (VillagerCasting.TRADES).
const WEARS := {"deckhand": "porter", "porter": "porter", "sailor": "traveller", "fisher": "fisher", "seller": "merchant", "merchant": "merchant",
	"sailmaker": "smith", "pilot": "scholar", "keeper": "scholar", "courier": "traveller"}


class Someone:
	var row: Array
	var number := 0
	var home := Vector3.ZERO
	var at := Vector3.ZERO
	var yaw := 0.0
	var body: Villager
	var routine: VillagerRoutine
	var toward := 1
	var rest := 0.0
	var greeted := 0.0


var land: Land
var people: Array[Someone] = []
var sayings: Array = []
var _said := 0
var _clock := 0.0


func setup(of: Land) -> void:
	land = of
	sayings = of.bank.plan.get("sayings", [])
	for row: Array in of.bank.plan.get("folk", []):
		var s := Someone.new()
		s.row = row
		s.number = people.size()
		s.home = Vector3(row[0], of.height(row[0], row[1]), row[1])
		s.at = s.home
		s.yaw = deg_to_rad(row[2])
		people.append(s)
	set_process(not people.is_empty())


func strolls(s: Someone) -> bool:
	return s.row.size() > 10


func out_now(s: Someone) -> bool:
	var hour := fmod(Game.minutes / 60.0, 24.0)
	return hour >= s.row[7] and hour < s.row[8]


## Who is due a body gets one; the rest lose theirs once nobody is close.
func gather(eye: Vector3, all := false) -> void:
	var due := people.filter(func(s: Someone) -> bool: return out_now(s) and s.at.distance_to(eye) < NEAR)
	due.sort_custom(func(a: Someone, b: Someone) -> bool: return a.at.distance_to(eye) < b.at.distance_to(eye))
	due = due.slice(0, int(MOST * clampf(Flora.reach, 0.5, 1.2)))
	for s in people:
		if s.body and s not in due and (s.at.distance_to(eye) > 24.0 or all):
			s.routine.clear()
			s.routine = null
			s.body.queue_free()
			s.body = null
	for s: Someone in due:
		if s.body == null:
			_embody(s)
			if all:
				s.body.finish()
			else:
				return


func _embody(s: Someone) -> void:
	s.body = Villager.new()
	s.body.name = "Someone%d" % s.number
	s.body.recipe = VillagerCasting.varied(9000 + s.number * 131, WEARS.get(s.row[4], "resident"), s.row[5])
	add_child(s.body)
	s.at.y = _floor(s.at)
	s.body.global_position = s.at
	s.body.rotation.y = s.yaw
	var solid := AnimatableBody3D.new()
	solid.name = "Solid"
	solid.sync_to_physics = false
	solid.collision_layer = 2
	solid.collision_mask = 0
	solid.add_child(RegionPeople._capsule(0.3, 1.6))
	s.body.add_child(solid)
	var talk := Interactable.new()
	talk.name = "Talk"
	talk.prompt = "Greet the " + String(s.row[4])
	talk.rank = -1
	talk.add_child(RegionPeople._capsule(0.75, 2.0))
	talk.interacted.connect(_greet.bind(s))
	s.body.add_child(talk)
	s.routine = VillagerRoutine.new(s.body, s.row[4], int(s.row[6]), 9000 + s.number)
	if not strolls(s):
		s.routine.settle(s.row[3], s.at, s.yaw)


func _greet(_by: Node3D, s: Someone) -> void:
	s.greeted = 4.0
	if sayings:
		Game.say("“%s”" % sayings[(s.number + _said) % sayings.size()], 4.5)
		_said += 1


## Floor under a point: a pier or a step counts, a roof does not.
func _floor(at: Vector3) -> float:
	var ground := land.height(at.x, at.z)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, maxf(maxf(ground, at.y), float(land.bank.plan.water) + 2.0) + 1.2, at.z), Vector3(at.x, ground - 0.5, at.z), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position.y if hit else ground


func _process(delta: float) -> void:
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.12
		gather(land.level.player.global_position)
	var player := land.level.player.global_position
	for s in people:
		if s.body == null:
			continue
		s.greeted -= delta
		var to := player - s.body.global_position
		var near := to.length()
		var speed := 0.0
		var facing := s.yaw
		if strolls(s):
			var goal := Vector3(s.row[9], 0, s.row[10]) if s.toward > 0 else s.home
			var way := Vector3(goal.x - s.at.x, 0, goal.z - s.at.z)
			var blocked := near < 1.5 and to.normalized().dot(way.normalized()) > 0.3
			if way.length() < 0.4:
				s.toward = -s.toward
				s.rest = 5.0 + fposmod(s.number * 3.7, 6.0)
			elif s.rest > 0.0:
				s.rest -= delta
			elif not blocked and s.greeted <= 0.0:
				speed = PACE
				s.at += way.normalized() * minf(speed * delta, way.length())
				s.yaw = atan2(-way.x, -way.z)
				facing = s.yaw
			s.at.y = lerpf(s.at.y, _floor(s.at), clampf(delta * 10.0, 0.0, 1.0))
			s.body.global_position = s.at
			if s.body.activity != "idle":
				s.body.play("idle")
		else:
			s.routine.step(delta, VillagerRoutine.ALONE, near < 2.4)
			s.body.global_position = s.at + s.routine.offset
			facing = s.routine.yaw
			speed = s.routine.speed
			if s.body.activity != s.routine.doing:
				s.body.play(s.routine.doing)
		if s.greeted > 0.0 and speed == 0.0 and s.row[3] != "sit":
			facing = atan2(-to.x, -to.z)
		s.body.rotation.y = lerp_angle(s.body.rotation.y, facing, clampf(delta * 6.0, 0.0, 1.0))
		s.body.talking = s.greeted > 1.5
		s.body.look_toward(player + Vector3.UP * 1.5 if near < 3.5 else null)
		s.body.set_detail(Villager.detail_for(near))
		s.body.animate(delta, speed)
