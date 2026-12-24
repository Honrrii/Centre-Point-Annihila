## Keeps every den in the region: awake while the traveler is near enough to
## meet it, gone otherwise. Listens for noises and passes them to those in reach.
class_name Frontier
extends Node3D

const WAKES := 92.0
const SLEEPS := 124.0
## Camps go up piece by piece from this far, before anybody can see them well.
const PREPARES := 170.0
const FIND := 12
## Short cuts for trying things out: what the button says, where it puts the
## traveler, and what lies ahead there. In Bellhaven, short of the first den.
const SHORT_CUTS := {
	&"bellhaven": ["Go to the edge of the wilds", Vector2(-226, 70), Vector2(-289, 3)],
	&"varkhul": ["Go to the ring of cinders", Vector2(98, -67), Vector2(150, -90)],
	&"sylvaris": ["Go to the shepherd's glade", Vector2(-196, 78), Vector2(-226, 66)],
	&"aster_quay": ["Go to the eastern cove", Vector2(184, 22), Vector2(214, 34)],
}

var dens: Array[FoeDen] = []
var level: Level
var region: Land
var _next := 0


func _ready() -> void:
	name = "Frontier"
	add_to_group(&"frontier")
	level = get_parent()
	region = level.get_node("Region")
	for row: Dictionary in Bestiary.dens(region.id):
		var den := FoeDen.new(row, region)
		add_child(den)
		dens.append(den)
		if row.has("camp"):
			Camp.tread(row.camp, row.x, row.z, region)
	Foes.noise.connect(_on_noise)
	Game.reset_requested.connect(clear)
	region.memory.found.connect(_on_found)
	if region.id in SHORT_CUTS:
		level.hud.add_pause_button(SHORT_CUTS[region.id][0], visit)


## A short cut for trying things out, like the one to the training yard.
func visit() -> void:
	level.hud.resume()
	if level.player.global_position.y < -10.0:
		Game.say("Step outside first.")
		return
	if Foes.hunted() or level.player.combat.opponent or level.player.combat.fighter.is_down():
		Game.say("Not now.")
		return
	var edge: Vector2 = SHORT_CUTS[region.id][1]
	var ahead: Vector2 = SHORT_CUTS[region.id][2]
	var at := Vector3(edge.x, region.height(edge.x, edge.y) + 0.05, edge.y)
	region.settle(at)
	level.player.global_position = at
	level.player.velocity = Vector3.ZERO
	level.player.face_towards(Vector3(ahead.x, at.y, ahead.y))
	level.camera_rig.snap_behind()


func den(id: String) -> FoeDen:
	for d in dens:
		if d.row.id == id:
			return d
	return null


## One den looked at each tick: waking one makes bodies, so never two at once.
func _physics_process(_delta: float) -> void:
	if dens.is_empty():
		return
	_next = (_next + 1) % dens.size()
	tend(dens[_next])


func tend(d: FoeDen) -> void:
	var at := level.player.global_position
	var off := Vector2(at.x - d.position.x, at.z - d.position.z).length()
	var here := at.y > -12.0 and d.about(Game.minutes)
	if off < PREPARES and off > WAKES and d.prepare():
		return
	if not d.awake and here and off < WAKES and off > minf(28.0, WAKES):
		d.wake()
	elif d.awake and (off > SLEEPS or (not here and off > 40.0)):
		d.sleep()


## Every den asleep, as after a jump or a defeat. What fell stays fallen.
func clear() -> void:
	for d in dens:
		for f in d.alive():
			f.mind.over()
		d.sleep()


## Finding a hidden place is worth something, once. Districts are not hidden.
func _on_found(place: String) -> void:
	if region.memory.finds().any(func(f: Array) -> bool: return f[0] == place):
		Progress.pay(StringName("found/" + ("" if region.id == World.HOME else String(region.id) + "/") + place), "Found " + place, FIND)


func _on_noise(at: Vector3, carries: float, _by: Node3D) -> void:
	for d in dens:
		if d.awake and d.position.distance_to(at) < 90.0:
			for f in d.alive():
				f.mind.hear(at, carries)
