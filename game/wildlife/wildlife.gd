## All the wild animals of one land (homes/<land>.json). Herds near the traveler are
## made and moved; the rest exist only as a count. What is killed stays killed
## for some days, by the traveler or by hunters, and the count goes with the
## journey. Part of GreaterBellhaven.
class_name Wildlife
extends Node3D

const HOMES := "res://wildlife/homes/%s.json"
const FILE := "wildlife.json"
const VERSION := 1
const RETURNS := 2.0   # game days until one lost is replaced
const MOST := 40       # animals with bones at one time

var region: GreaterBellhaven
var herds: Array[Herd] = []
var swarms: Array[Swarm] = []
## Beasts that are about, for the animals to fear.
var hunters: Array[Foe] = []
## herd id -> {number: the minute it was lost}
var gone := {}
var _next := 0
var _swarm_clock := 0.0
var _slow := 0.0
var _unseen_day := -1


func setup(of: GreaterBellhaven) -> void:
	region = of
	add_to_group(&"journey")
	var homes := homes_of(region)
	if homes.is_empty():
		return
	for row: Dictionary in homes.herds:
		var h := Herd.new()
		h.setup(row, region, self)
		add_child(h)
		herds.append(h)
	for i in (homes.swarms as Array).size():
		var s := Swarm.new()
		s.setup(homes.swarms[i], region, i)
		add_child(s, true)
		swarms.append(s)
	restore()


## Everything that lives in a land and is not in the bestiary: herds, swarms and
## peaceful giants. Empty for a land nobody has written a file for.
static func homes_of(land: Node) -> Dictionary:
	var path := HOMES % land_id(land)
	return (load(path) as JSON).data if ResourceLoader.exists(path) else {}


static func land_id(land: Node) -> StringName:
	var id: Variant = land.get("id")
	return id if id else &"bellhaven"


func _exit_tree() -> void:
	CreatureModel.settle()


func herd(id: String) -> Herd:
	for h in herds:
		if h.row.id == id:
			return h
	return null


func about() -> int:
	var n := 0
	for h in herds:
		n += h.animals.size()
	return n


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if region == null or camera == null or not visible:
		return
	tend(camera.global_position, delta)


func tend(eye: Vector3, delta: float, all := false) -> void:
	var hour := fmod(Game.minutes / 60.0, 24.0)
	if eye.y < -10.0:
		return
	if herds.is_empty():
		return
	for i in (herds.size() if all else 1):
		_next = (_next + 1) % herds.size()
		_wake_or_not(herds[_next], eye, hour, all)
	for h in herds:
		if h.awake:
			h.tend(delta, eye)
	_swarm_clock += delta
	if _swarm_clock >= 0.03 or all:
		var dry: bool = region.weather.now.y < 0.3
		for s in swarms:
			s.tend(_swarm_clock, eye, hour, dry)
		_swarm_clock = 0.0
	_slow -= delta
	if _slow <= 0.0 or all:
		_slow = 0.5
		var much := 1.0 - FoeMind.daylight()
		CreatureModel.set_dark(much)
		Swarm.set_dark(much)
		hunters.assign(get_tree().get_nodes_in_group(Fighter.GROUP).filter(func(f: Node) -> bool: return f is Foe and Sides.hunts(f.kind.side, Sides.PREY)))
		_pass_time()


func _wake_or_not(h: Herd, eye: Vector3, hour: float, at_once := false) -> void:
	var far := Vector2(eye.x - float(h.row.x), eye.z - float(h.row.z)).length()
	var here := h.about(hour)
	var seen := h.seen_from()
	if not at_once and far < seen + 70.0:
		for k: String in h.row.who:
			CreatureModel.warm(k)
	if not h.awake and here and far < seen and about() + h.head_count() <= MOST:
		if at_once or h.row.who.keys().all(func(k: String) -> bool: return CreatureModel.ready(k)):
			h.wake()
	elif h.awake and (far > seen + 18.0 or (not here and far > 30.0)):
		h.sleep()


# --- The count -----------------------------------------------------------------------------------

func is_lost(id: String, number: int) -> bool:
	var them: Dictionary = gone.get(id, {})
	if not them.has(str(number)):
		return false
	if Game.minutes - float(them[str(number)]) < RETURNS * 1440.0:
		return true
	them.erase(str(number))
	return false


func lost(id: String, number: int) -> void:
	if not gone.has(id):
		gone[id] = {}
	gone[id][str(number)] = Game.minutes
	keep()


## Once each game day, dens of hunters thin the herds that share their ground
## where nobody is looking, and never below half.
func _pass_time() -> void:
	var day := int(Game.minutes / 1440.0)
	if day == _unseen_day:
		return
	var first := _unseen_day < 0
	_unseen_day = day
	if first:
		return
	for h in herds:
		if h.awake or not _hunted_ground(h):
			continue
		var n := h.head_count()
		var left := range(1, n + 1).filter(func(i: int) -> bool: return not is_lost(h.row.id, i))
		if left.size() > ceili(n * 0.5) and fposmod(hash([h.row.id, day]) * 0.618, 1.0) < 0.35:
			lost(h.row.id, left[-1])


func _hunted_ground(h: Herd) -> bool:
	for d: Dictionary in Bestiary.dens(land_id(region)):
		if d.who.any(func(k: StringName) -> bool: return Sides.hunts(Bestiary.kind(k).side, Sides.PREY)):
			if Vector2(d.x - h.row.x, d.z - h.row.z).length() < float(d.roam) + float(h.row.roam) + 45.0:
				return true
	return false


# --- Keeping it (see Traveler) ----------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"version": VERSION, "gone": gone}


func from_dict(d: Dictionary) -> bool:
	gone = {}
	if int(d.get("version", 0)) != VERSION or not d.get("gone") is Dictionary:
		return false
	for id: String in d.gone:
		if d.gone[id] is Dictionary:
			gone[id] = {}
			for n: String in d.gone[id]:
				gone[id][n] = float(d.gone[id][n])
	return true


func forget() -> void:
	gone = {}
	_unseen_day = -1
	for h in herds:
		h.sleep()


func keep() -> void:
	Traveler.write(FILE, to_dict())


func restore() -> bool:
	forget()
	return from_dict(Traveler.read(FILE))
