## Gives a townsperson a life around one spot: a mix of things to do that suits
## their trade, age and temper, a few steps to somewhere else nearby, and company
## when there is any. Some people hardly move; that is a temper too.
##
## Whoever owns the body still decides the spot. This only fills the time there:
##
##     routine = VillagerRoutine.new(villager, "baker", 41, 77)
##     routine.settle("work_counter", place, yaw)      # each time the spot changes
##     routine.step(delta, VillagerRoutine.ALONE)      # every frame
##     villager.play(routine.doing)                    # and use .offset, .yaw, .speed
##
## Steps are only taken where physics says there is floor and room.
class_name VillagerRoutine
extends RefCounted

enum { ALONE, LISTENING, SPEAKING }

## What a job adds. The first row with a word found in the job counts. "@" means:
## at another spot nearby. Doubled entries come up twice as often.
const JOBS := [
	[["musician", "piper", "fiddler"], ["play_music", "play_music", "play_music", "drink"]],
	[["storyteller", "singer"], ["argue", "point", "laugh", "@clap", "drink"]],
	[["cook", "innkeeper", "smoker", "alchemist", "cider", "cheese", "tea", "dye"], ["stir", "stir", "wipe", "@inspect", "drink"]],
	[["bak", "bread"], ["knead", "knead", "wipe", "@inspect"]],
	[["tailor", "seamstress", "weaver", "cloth", "sailmaker", "leather", "net "], ["inspect", "write", "wipe", "@inspect", "count"]],
	[["porter", "deckhand", "cooper", "carter", "caravan"], ["stack", "@stack", "@stack", "drink", "stretch"]],
	[["carpenter", "joiner", "boat", "stone", "miller", "mason", "potter"], ["inspect", "wipe", "@stack", "@inspect"]],
	[["forester", "ranger", "wood"], ["chop", "chop", "look_out", "@look_out", "stretch"]],
	[["garden", "flor", "flower", "herb", "irrigation", "fountain"], ["water_plants", "@water_plants", "pick", "@pick", "inspect"]],
	[["shepherd", "goat", "drover", "egg", "dairy", "bee"], ["feed", "@feed", "look_out", "@look_out", "lean"]],
	[["farm", "plough", "orchard", "grower"], ["@pick", "pick", "@water_plants", "look_out", "stretch"]],
	[["seller", "merchant", "chandler", "monger", "jewel", "pearl", "shop", "counter"], ["count", "count", "wipe", "point", "inspect", "write"]],
	[["smith", "tool", "metal"], ["wipe", "inspect", "@inspect", "drink"]],
	[["ward", "keeper", "ringer", "lamplighter", "sailor", "carrier", "courier"], ["look_out", "@look_out", "@lean", "@inspect", "write"]],
	[["master", "clerk", "librar", "survey", "map", "teacher", "judge", "student", "council", "clock", "midwife"], ["write", "write", "read", "@inspect", "point"]],
	[["helper", "apprentice"], ["wipe", "@sweep", "stack", "@stack", "inspect"]],
]
## What a spot is for. Names that are not here are done as they are, with pauses.
const SPOTS := {
	"idle": ["idle", "lean", "@look_out", "@idle", "stretch", "@inspect"],
	"talk": ["inspect", "@inspect", "count", "idle", "lean"],
	"work_counter": ["work_counter", "work_counter"],
	"work_hammer": ["work_hammer", "work_hammer", "work_hammer", "inspect"],
	"farm": ["farm", "farm", "@farm", "@pick", "stretch", "drink"],
	"sweep": ["sweep", "@sweep", "@sweep", "lean", "stretch"],
	"fish": ["fish", "fish", "fish", "stretch", "look_out"],
	"carry": ["stack", "@stack", "@stack", "drink", "stretch"],
	"read": ["read", "read", "write", "inspect"],
	"sit": ["sit", "sit", "eat"],
}
const CHILD := ["play_ground", "@play_ground", "skip", "@skip", "@skip", "clap", "@look_out", "dance", "sit_ground"]
const QUIET := ["idle", "idle", "lean", "look_out", "drink"]
const HEARING := ["idle", "idle_hands", "lean", "laugh", "drink"]
const SAYING := ["talk", "talk", "argue", "talk_both", "point", "laugh"]
const STAY := ["sit", "fish"]  # the body belongs exactly where it was put
const SEATED := ["sit", "eat", "doze", "sew", "sit_talk"]
## Beats that make sense only once or twice through; the rest go on for a while.
const LOOPS := {"stretch": 1, "laugh": 2, "point": 2, "clap": 3, "look_out": 2, "argue": 2, "inspect": 2, "drink": 2, "lean": 3}
## Some work needs something to do it on, standing on the ground in front.
const SETS := {"chop": "chopping_block", "wash": "wash_tub", "stir": "cooking_pot", "stack": "crate_pile", "water_plants": "flower_tub"}
const SPARE := {"chop": "look_out", "stack": "inspect", "wash": "wipe", "stir": "inspect", "water_plants": "inspect"}
const WALLS := 3  # physics layers that stop a step: world and characters
const MUSIC := 7.0

## Nobody wades in after a beat. Set by whoever knows where the water is.
static var water := -INF
static var _music := {}

var doing := "idle"
## From the spot to where the body stands now.
var offset := Vector3.ZERO
var yaw := 0.0
var speed := 0.0
var moves := true

var _body: Villager
var _rng := RandomNumberGenerator.new()
var _job: Array = []
var _child := false
var _old := false
var _quiet := false
var _sews := false
var _spot := "idle"
var _home := Vector3.ZERO
var _home_yaw := 0.0
var _beats: Array = []
var _beat := ""
var _left := 0.0
var _company := ALONE
var _stations: Array[Dictionary] = []  # {at: offset, yaw, set}
var _station := {}
var _probed := false
var _sets: Array[MeshInstance3D] = []
var _loaded := false
var _id := get_instance_id()  # out of reach once this is being deleted

func _init(body: Villager, job := "", age := 30, seed_ := 0) -> void:
	_body = body
	_rng.seed = seed_ * 7919 + 13
	_child = age < 14
	_old = age >= 60
	_quiet = not _child and _rng.randf() < (0.45 if _old else 0.2)
	_sews = ["tailor", "seamstress", "weaver", "cloth", "sail", "leather", "net "].any(func(w: String) -> bool: return job.contains(w))
	for row: Array in JOBS:
		if row[0].any(func(w: String) -> bool: return job.contains(w)):
			_job = row[1]
			break

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_music.erase(_id)

## A new spot, and what it is for. Call again when either changes.
func settle(spot: String, at: Vector3, facing: float) -> void:
	clear()
	_spot = spot
	_home = at
	_home_yaw = facing
	_beats = _choices()
	_beat = ""
	_left = 0.0
	doing = spot
	yaw = facing
	speed = 0.0
	_company = ALONE

## Leaving: whatever was set up here is gone, and the body drifts back onto its way.
func clear() -> void:
	for s in _sets:
		s.queue_free()
	_sets.clear()
	_stations.clear()
	_station = {}
	_probed = false
	_loaded = false
	_music.erase(_id)

func walk_on(delta: float) -> void:
	offset = offset.move_toward(Vector3.ZERO, delta * 0.8)

func _choices() -> Array:
	if _spot == "sit":
		var seat: Array = SPOTS.sit.duplicate()
		if _old:
			seat.append_array(["doze", "doze"])
		if _sews:
			seat.append_array(["sew", "sew", "sew"])
		return seat
	if _child and _spot in ["idle", "talk"]:
		return CHILD
	if _spot in ["idle", "talk"] and _quiet:
		return QUIET
	var out: Array = SPOTS.get(_spot, [_spot, _spot, _spot, "stretch"]).duplicate()
	if _spot not in ["read", "sweep", "fish", "farm", "carry"]:
		out.append_array(_job)
	if _spot == "farm" and not _job.is_empty():
		out.append(_job[_rng.randi() % _job.size()])
	return out

## `wait`: somebody wants a word, so no walking off.
func step(delta: float, company := ALONE, wait := false) -> void:
	speed = 0.0
	if _body.detail >= 2:
		return
	if not _probed:
		_probe()
	if company != _company:
		_company = company
		if _spot in ["talk", "idle", "sit"]:
			_left = 0.0
	_left -= delta
	if _left <= 0.0:
		_next()
	if not _station.is_empty() and moves:
		var to: Vector3 = _station.at - offset
		to.y = 0.0
		if to.length() > 0.06:
			_go(to, delta, wait)
			return
	yaw = _station.get("yaw", _home_yaw)
	doing = _beat

func _go(to: Vector3, delta: float, wait: bool) -> void:
	_left += delta  # the beat starts on arrival
	doing = "carry" if _loaded else "idle"
	yaw = atan2(-to.x, -to.z)
	if wait:
		return
	speed = minf(2.3 if _child else 1.05, maxf(0.35, to.length() * 1.6))
	offset += to.normalized() * minf(speed * delta, to.length())
	var y := _floor(_home + offset, 0.7)
	offset.y = lerpf(offset.y, y - _home.y if not is_nan(y) else offset.y, minf(1.0, delta * 10.0))

func _next() -> void:
	var sort := _beats
	if _spot in ["talk", "idle"] and _company != ALONE:
		sort = SAYING if _company == SPEAKING else HEARING
		if _hears_music():
			sort = ["dance", "clap", "dance", "idle"]
	elif _spot == "idle" and _hears_music() and not _quiet:
		sort = ["dance", "clap", "lean", "@dance"]
	var pick: String = sort[_rng.randi() % sort.size()]
	for i in 6:
		if pick.trim_prefix("@") != _beat:
			break
		pick = sort[_rng.randi() % sort.size()]
	var was := _beat
	_beat = pick.trim_prefix("@")
	_choose_station(pick.begins_with("@"))
	_loaded = was == "stack" and _beat == "stack" and not _loaded
	if not _body.animation.has_animation(_beat):
		_beat = "idle"
	var long := _body.animation.get_animation(_beat).length
	_left = long * float(LOOPS.get(_beat, ceilf(_rng.randf_range(9.0, 20.0) / long)))
	if _company != ALONE and _spot in ["talk", "idle", "sit"]:
		_left = minf(_left, 9.0)
	if _beat == "play_music":
		_music[_id] = _home + offset
	else:
		_music.erase(_id)

func _hears_music() -> bool:
	return _music.values().any(func(at: Vector3) -> bool: return at.distance_to(_home) < MUSIC)

func _choose_station(away: bool) -> void:
	if _spot in STAY or not moves:
		_station = {}
		return
	if SETS.has(_beat):
		for s in _stations:
			if s.set == _beat and (not away or s != _station):
				_station = s
				return
		if not _stations.any(func(s: Dictionary) -> bool: return s.set == _beat):
			_beat = SPARE[_beat]
	var free := _stations.filter(func(s: Dictionary) -> bool: return s.set == "" and s != _station)
	if away and not free.is_empty():
		_station = free[_rng.randi() % free.size()]
	elif not away and (_station.is_empty() or _station.set != "" or _beat in ["work_counter", "work_hammer", "knead", "count", "write", "read", "sweep", "farm"]):
		_station = {at = Vector3.ZERO, yaw = _home_yaw, set = ""}

# --- Where there is room ------------------------------------------------------------------------

func _floor(at: Vector3, reach := 0.45) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * reach, at + Vector3.DOWN * reach, 1)
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit and hit.normal.y > 0.8 else NAN

func _room(at: Vector3, radius: float) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = maxf(1.1, radius * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform.origin = at + Vector3.UP * (0.30 + shape.height * 0.5)
	q.collision_mask = WALLS
	var own: Array[RID] = []
	for solid in _body.find_children("*", "CollisionObject3D", true, false):
		own.append((solid as CollisionObject3D).get_rid())
	q.exclude = own
	return _body.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

## Can somebody walk there from the spot in a straight line? Returns the way as an offset, or null.
func _reach(to: Vector3) -> Variant:
	var steps := ceili(to.length() / 0.4)
	var y := _home.y
	for i in range(1, steps + 1):
		var at := _home + to * (float(i) / steps)
		at.y = y
		var ground := _floor(at)
		if is_nan(ground) or absf(ground - y) > 0.16 or ground < water + 0.1:
			return null
		at.y = ground
		if not _room(at, 0.27):
			return null
		y = ground
	return Vector3(to.x, y - _home.y, to.z)

func _probe() -> void:
	_probed = true
	if _spot in STAY or not moves or not _body.is_inside_tree():
		return
	var size: float = _body.stature()
	var wants: Array[String] = []
	for b: String in _beats:
		b = b.trim_prefix("@")
		if SETS.has(b) and b not in wants:
			wants.append(b)
	if "stack" in wants:
		wants.append("stack")  # from one pile to the other
	var plain := 0
	var at_counter := _spot.begins_with("work")
	for i in 22:
		if wants.is_empty() and plain >= 3:
			break
		var a := _rng.randf() * TAU
		var far := _rng.randf_range(0.7, 1.7) if at_counter else _rng.randf_range(1.1, 3.4)
		var to := Vector3(sin(a), 0, cos(a)) * far
		if i == 0 and not at_counter and not wants.is_empty():
			to = Vector3.ZERO  # right here, if the ground in front is free
		var way: Variant = Vector3.ZERO if to == Vector3.ZERO else _reach(to)
		if way == null or _stations.any(func(s: Dictionary) -> bool: return s.at.distance_to(way) < 0.9):
			continue
		if wants.is_empty():
			plain += 1
			_stations.append({at = way, yaw = _home_yaw if at_counter else _rng.randf() * TAU, set = ""})
			continue
		var prop: Dictionary = PeopleKit.shared().pieces["prop_" + str(SETS[wants[0]])]
		for k in 4:
			var facing := (_home_yaw if to == Vector3.ZERO else a + PI) + k * PI / 2
			var ahead := Vector3(-sin(facing), 0, -cos(facing)) * float(prop.ahead) * size
			var at: Vector3 = _home + way + ahead
			var ground := _floor(at)
			if is_nan(ground) or absf(ground - _home.y - way.y) > 0.07 or ground < water + 0.1:
				continue
			at.y = ground
			if not _room(at, 0.42 * size) or _stations.any(func(s: Dictionary) -> bool: return (_home + s.at).distance_to(at) < 0.8):
				continue
			var piece := MeshInstance3D.new()
			piece.mesh = Villager.prop_mesh(SETS[wants[0]])
			piece.visibility_range_end = 70.0
			_body.get_parent().add_child(piece)
			piece.global_transform = Transform3D(Basis(Vector3.UP, facing).scaled(Vector3.ONE * size), at)
			_sets.append(piece)
			_stations.append({at = way, yaw = facing, set = wants.pop_front()})
			break
