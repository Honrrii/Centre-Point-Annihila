## The world beyond one land (autoload "World"): which lands there are and which
## can be walked in, where the traveler is, what they have found, and the ships
## between. Only the land underfoot is ever in memory; the others are kept here
## as a few numbers, so a journey costs the same however large the world grows.
##
## Lands come from lands.json (pipeline/lands/chart.py, from the atlas). What the
## traveler learns goes with the journey in world.json. See docs/lands.md.
extends Node

signal learned

const LANDS := "res://world/lands/lands.json"
const FILE := "world.json"
const VERSION := 1
const HOME := &"bellhaven"
const CELL := 32.0       # metres to a side of one explored square
const SIGHT := 58.0      # how far around the traveler counts as seen
const MOST_MARKERS := 60
const KEEP_EVERY := 15.0

## [{name, at, type, great}] in the atlas's order.
var lands: Array = []
## id -> {chart, scene, part, mark}: the lands that can be walked in.
var open := {}
## [from, to, hours, course over the chart]; every one is sailed both ways.
var routes: Array = []
var chart_size := Vector2(1200, 800)

var here := HOME
var known := {}     # id -> the minute it was first set foot in
var heard := {}     # chart name -> true, once somebody has spoken of it
var found := {}     # "land/place" -> the minute
var explored := {}  # id -> {Vector2i: true}
var markers: Array = []  # [{land, x, z, word}]; the traveler's own
## What a land remembers while the traveler is in another, by id.
var kept := {}
var sailing := false
var last_voyage := {}
var _dirty := false
var _clock := KEEP_EVERY


func _ready() -> void:
	add_to_group(&"journey")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LANDS))
	lands = d.lands
	open = d.open
	routes = d.routes
	chart_size = Vector2(d.size[0], d.size[1])
	restore()


func _process(delta: float) -> void:
	_clock -= delta
	if _clock <= 0.0:
		_clock = KEEP_EVERY
		if _dirty:
			keep()


func _exit_tree() -> void:
	if _dirty:
		keep()


# --- Lands ---------------------------------------------------------------------------------

func title(id: StringName) -> String:
	return "Greater Bellhaven" if id == HOME else String(open[String(id)].chart)


func is_open(id: StringName) -> bool:
	return open.has(String(id))


func scene_of(id: StringName) -> String:
	return open[String(id)].scene


## The land of a saved moment. Saves from before there were other lands say
## nothing and mean Bellhaven; so does a land this version does not know.
func land_of(moment: Dictionary) -> StringName:
	var id := StringName(moment.get("land", HOME))
	return id if is_open(id) else HOME


## Is this place on the chart named for the traveler yet?
func is_named(land: Dictionary) -> bool:
	return land.great or heard.has(land.name)


## The land's own scene calls this as it wakes.
func arrive(id: StringName) -> void:
	here = id
	heard[open[String(id)].chart] = true
	if not known.has(String(id)):
		known[String(id)] = int(Game.minutes)
		touch()


func hear_of(chart_name: String) -> bool:
	if heard.has(chart_name) or not lands.any(func(l: Dictionary) -> bool: return l.name == chart_name):
		return false
	heard[chart_name] = true
	touch()
	return true


# --- What has been seen ----------------------------------------------------------------------

func walk(id: StringName, at: Vector3) -> void:
	var seen: Dictionary = explored.get_or_add(String(id), {})
	var reach := ceili(SIGHT / CELL)
	var mid := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	var fresh := false
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var key := mid + Vector2i(x, z)
			if not seen.has(key) and ((Vector2(key) + Vector2(0.5, 0.5)) * CELL).distance_to(Vector2(at.x, at.z)) < SIGHT:
				seen[key] = true
				fresh = true
	if fresh:
		touch()


func has_seen(id: StringName, x: float, z: float) -> bool:
	return explored.get(String(id), {}).has(Vector2i(floori(x / CELL), floori(z / CELL)))


func find(id: StringName, place: String) -> bool:
	var key := "%s/%s" % [id, place]
	if found.has(key):
		return false
	found[key] = int(Game.minutes)
	touch()
	return true


func has_found(id: StringName, place: String) -> bool:
	return found.has("%s/%s" % [id, place])


func mark(id: StringName, at: Vector2, word: String) -> bool:
	if markers.size() >= MOST_MARKERS:
		return false
	markers.append({"land": String(id), "x": at.x, "z": at.y, "word": word})
	touch()
	return true


func unmark(marker: Dictionary) -> void:
	markers.erase(marker)
	touch()


func touch() -> void:
	_dirty = true
	learned.emit()


# --- Ships -----------------------------------------------------------------------------------

## [to, hours, course] for every ship that leaves a land, course from here to there.
func ships_from(id: StringName) -> Array:
	var out := []
	for r: Array in routes:
		if r[0] == String(id):
			out.append([StringName(r[1]), float(r[2]), r[3]])
		elif r[1] == String(id):
			var back: Array = r[3].duplicate()
			back.reverse()
			out.append([StringName(r[0]), float(r[2]), back])
	return out


## Takes ship. The land behind is let go before the one ahead is made; what it
## remembers waits in `kept`. False, with nothing changed, if it can't be done.
func sail(to: StringName) -> bool:
	var ships := ships_from(here).filter(func(s: Array) -> bool: return s[0] == to)
	if ships.is_empty() or sailing or Realms.busy:
		return false
	var land := Land.here(get_tree())
	if land:
		if Foes.hunted() or land.level.player.combat.fighter.is_down():
			Game.say("No captain casts off with that at your heels.")
			return false
		land.memory.put_by()
		land.level.player.input_enabled = false
	sailing = true
	var began := Time.get_ticks_msec()
	var left := Game.minutes
	Game.clock_running = false
	var voyage := Voyage.new(ships[0][2], here, to, ships[0][1])
	add_child(voyage)
	var arrived := func(scene: Node) -> void:
		Game.minutes = left + ships[0][1] * 60.0
		var there: Land = scene.get_node("Region")
		there.memory.come_home()
		there.step_ashore()
	var ok := await Realms.enter(scene_of(to), arrived, " ")
	Game.clock_running = true
	sailing = false
	if ok:
		last_voyage = {"to": to, "ms": Time.get_ticks_msec() - began, "report": Realms.last_report}
		keep()
	elif land and is_instance_valid(land):
		land.level.player.input_enabled = true
	voyage.finish()
	return ok


## Opens the land a saved moment was kept in, at that moment.
func go_to_moment(moment: Dictionary) -> bool:
	return await Realms.enter(scene_of(land_of(moment)), func(scene: Node) -> void: _resume(scene, moment), "Back where you were…")


func _resume(scene: Node, moment: Dictionary) -> void:
	(scene.get_node("Region") as Land).memory.from_dict(moment)


## The scene and settling for whoever continues a journey from the title.
func scene_for(moment: Dictionary) -> String:
	return scene_of(land_of(moment))


# --- Keeping it (see Traveler) ------------------------------------------------------------------

func to_dict() -> Dictionary:
	var seen := {}
	for id: String in explored:
		var cells := []
		for key: Vector2i in explored[id]:
			cells.append(key.x)
			cells.append(key.y)
		seen[id] = cells
	return {"version": VERSION, "known": known, "heard": heard.keys(), "found": found, "markers": markers, "explored": seen}


## Takes in only what makes sense: a hand-edited or half-written file must not
## stop anyone from playing.
func from_dict(d: Dictionary) -> bool:
	forget()
	if int(d.get("version", 0)) != VERSION:
		return false
	for part: Array in [["known", known], ["found", found]]:
		if d.get(part[0]) is Dictionary:
			for key: String in d[part[0]]:
				if d[part[0]][key] is float or d[part[0]][key] is int:
					part[1][key] = int(d[part[0]][key])
	if d.get("heard") is Array:
		for n: Variant in d.heard:
			if n is String:
				heard[n] = true
	if d.get("markers") is Array:
		for m: Variant in d.markers:
			if m is Dictionary and m.get("land") is String and is_open(m.land) and (m.get("x") is float or m.get("x") is int) and (m.get("z") is float or m.get("z") is int) and markers.size() < MOST_MARKERS:
				markers.append({"land": m.land, "x": float(m.x), "z": float(m.z), "word": String(m.get("word", "")).left(40)})
	if d.get("explored") is Dictionary:
		for id: String in d.explored:
			if d.explored[id] is Array:
				var cells: Array = d.explored[id]
				var seen := {}
				for i in range(0, cells.size() - 1, 2):
					seen[Vector2i(int(cells[i]), int(cells[i + 1]))] = true
				explored[id] = seen
	return true


func keep() -> void:
	_dirty = false
	Traveler.write(FILE, to_dict())


func forget() -> void:
	here = HOME
	for part: Dictionary in [known, heard, found, explored, kept]:
		part.clear()
	markers = []
	_dirty = false


func restore() -> bool:
	forget()
	return from_dict(Traveler.read(FILE))
