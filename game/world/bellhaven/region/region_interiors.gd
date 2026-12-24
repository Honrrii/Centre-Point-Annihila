## Every building with an inside: its doors, who may go in and when, the room of
## that one address, and what can be handled there.
##
## Rooms are part of the world, not scenes of their own: a door opens on them.
## A room is loaded as someone comes near and drawn only while a door stands open
## or the player is in it, so a street of furnished houses costs what a street of
## shut ones did.
##
## What the player changes (doors, lamps, chests, keys, who has let them in) is
## kept in homes.json with the rest of the journey, written as it happens.
class_name RegionInteriors
extends Node3D

const FILE := "res://assets/bellhaven/region/interiors.json"
const KIT := "res://assets/bellhaven/region/region_kit.json"
const SAVE := "homes.json"
const VERSION := 1
const LOOT := "res://items/loot_chest.gd"
const LOAD_AT := 34.0  # metres from a building at which its room is fetched
const DOORS_AT := 70.0
const WAKE := 7.0 * 60.0  # private houses: when callers are welcome
const LOCK := 21.5 * 60.0
const FOLDED := 2.75  # radians a shop's leaves turn, back against the wall
const AJAR := 1.65
const KEYS := {"up25": ["up22", "the empty house, 25 Upper Bellhaven"]}

## The boxes that filled the old village's houses while they were scenery.
const FILLED := ["Cottage0Col", "Cottage1Col", "Cottage2Col", "NorthHouseACol", "NorthHouseBCol", "NetStoreCol", "HillCottageACol", "HillCottageBCol", "HillCottageCCol", "MillCol", "HilltopHallCol"]

signal door_moved(address: String, open: bool)
signal chest_opened(id: String, table: String, at: Transform3D)


class Door:
	var home: Home
	var at := Transform3D.IDENTITY  # middle of the sill, +Z out of the house
	var size := Vector2.ONE
	var leaves: Array[Node3D] = []
	var solid: CollisionShape3D
	var use: Interactable
	var swing := 0.0  # radians now; inwards is positive
	var want := 0.0
	var by_player := false  # opened by hand, so it waits to be shut by hand
	var passing := 0.0  # seconds it still stays open for a resident

	func is_open() -> bool:
		return absf(swing) > 0.35


class Home:
	var id := ""
	var info: Dictionary
	var at := Transform3D.IDENTITY
	var middle := Vector3.ZERO
	var building: Dictionary  # RegionPlaces' record, or empty in the old village
	var doors: Array[Door] = []
	var room: Node3D  # everything that exists only while someone is near
	var asked := false
	var shown := false
	var kept_dark := false
	var distance := INF

	func kind() -> String:
		return info.kind

	func private() -> bool:
		return info.kind in ["home", "lodging", "vacant"]


var homes: Array[Home] = []
var by_id := {}
var inside: Home  # where the player is, or null
var region: GreaterBellhaven
var state := {}
var _look: ShaderMaterial
var _kit: Dictionary
var _clock := 0.0
var _dirty := 0.0
var _reading := false
var _afoot: Array[RegionPeople.Resident] = []  # residents near enough to be seen, and walking
var _voice := AudioStreamPlayer3D.new()
static var _sounds := {}


func setup(of: GreaterBellhaven) -> void:
	region = of
	add_to_group(&"journey")
	_look = region.places.inside_look
	_kit = region.bank.kit
	add_child(_voice)
	_voice.max_distance = 30.0
	region.level.hud.dialogue_finished.connect(_read_out)
	var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for id: String in rows:
		_register(id, rows[id])
	for id: String in FILLED:
		(region.level.get_node("Collision/" + id) as CollisionShape3D).disabled = true
	forget()
	restore()
	tend(region.level.player.global_position, true)


func _register(id: String, info: Dictionary) -> void:
	var h := Home.new()
	h.id = id
	h.info = info
	var piece: Dictionary
	if info.has("place"):  # the old village stands where surroundings.gd puts it
		var p: Array = info.place
		h.at = Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])), Vector3(p[0], region.surroundings.ground(p[0], p[2]) if p[1] == null else p[1], p[2]))
		piece = info
		_wall_in(h)
	else:
		var near := INF
		for b in region.places.buildings:
			var d := Vector2(b.at.origin.x - info.at[0], b.at.origin.z - info.at[1]).length()
			if b.piece == info.piece and d < near:
				near = d
				h.building = b
		if near > 6.0:
			push_error("No %s stands near %s; rebuild the kit (docs/buildings.md)" % [info.piece, id])
			return
		h.at = h.building.at
		h.building.home = h
		h.building.extra = info.get("solids", [])
		piece = _kit[info.piece]
	h.middle = h.at.origin
	if info.has("bounds"):
		h.middle = h.at * Vector3(info.bounds[0], info.bounds[1], info.bounds[2])
	for row: Array in piece.get("doors", []):
		var d := Door.new()
		d.home = h
		d.at = h.at * Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])), Vector3(row[0], row[1], row[2]))
		d.size = Vector2(row[4], row[5])
		d.set_meta(&"leaf", row[6])
		d.set_meta(&"leaves", int(row[7]))
		h.doors.append(d)
	homes.append(h)
	by_id[id] = h
	region.places.note_lights(info.get("lights", []), h.at, h)


## The solid walls, floor and ceiling of a house of the old village, in place of the
## one box that used to fill it. They stay whether or not its room is loaded.
func _wall_in(h: Home) -> void:
	var body := StaticBody3D.new()
	body.name = "Walls_" + h.id
	for s: Array in _kit[h.info.shell].get("solids", []):
		body.add_child(RegionPlaces.solid_box(s, Transform3D.IDENTITY))
	add_child(body)
	body.global_transform = h.at
	for row: Array in h.info.doors:
		var sill := h.at * Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])), Vector3(row[0], row[1], row[2]))
		var foot := sill * Vector3(0, 0, 1.3)
		var drop := sill.origin.y - 0.12 - region.surroundings.ground(foot.x, foot.z)
		if h.info.piece != "warehouse" and drop > 0.1:
			_steps(sill, float(row[4]), drop)


## Where a house stands on a slope: steps from the doorstone down to the grass.
func _steps(sill: Transform3D, width: float, drop: float) -> void:
	var n := ceili(drop / 0.17)
	var run := n * 0.3
	for i in n:
		var step := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(width + 0.4, 0.5, 0.34)
		step.mesh = box
		step.material_override = Looks.tinted(10, Color("a59a8a"), 0.7)
		add_child(step)
		step.global_transform = sill * Transform3D(Basis.IDENTITY, Vector3(0, -0.12 - drop * (i + 0.8) / n - 0.25, 0.9 + i * 0.3))
	var body := StaticBody3D.new()
	var slope := rad_to_deg(atan2(drop, run))
	body.add_child(RegionPlaces.solid_box([0, -0.12 - drop * 0.5 - 0.1, 0.74 + run * 0.5, width + 0.4, 0.2, Vector2(drop, run).length() + 0.1, 0, slope], Transform3D.IDENTITY))
	add_child(body)
	body.global_transform = sill


# --- What others may ask -------------------------------------------------------------------

## Is this place open to callers at this hour? (Whether a given door stands open is
## another matter.)
func is_open(id: String, minute := -1.0) -> bool:
	var h: Home = by_id.get(id)
	if h == null:
		return false
	if minute < 0.0:
		minute = fmod(Game.minutes, 1440.0)
	if h.kind() == "vacant":
		return state.keys.has(id)
	if h.kind() == "home":
		return minute >= WAKE and minute < LOCK
	return minute >= h.info.hours[0] * 60.0 and minute < h.info.hours[1] * 60.0


## Where trade happens in a building: {title, kind, keeper, open, counter, customer}
## with world positions, or null where there is no counter.
func trade_at(id: String) -> Dictionary:
	var h: Home = by_id.get(id)
	if h == null:
		return {}
	var out := {"title": h.info.title, "kind": h.kind(), "keeper": h.info.keepers[0] if h.info.keepers else "", "open": is_open(id), "counter": null, "customer": null}
	for s: Array in spots(h):
		var what: String = {"work_counter": "counter", "customer": "customer"}.get(s[0], "")
		if what and out[what] == null:
			out[what] = h.at * Vector3(s[1], s[2], s[3])
	return out


func spots(h: Home) -> Array:
	var piece: Dictionary = _kit.get(h.info.get("piece", ""), {})
	return h.info.get("spots", []) + piece.get("in_spots", [])


## Every chest: {id, address, owner, table, at}. `table` suggests what it may hold.
func chests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h in homes:
		for i in (h.info.get("chests", []) as Array).size():
			var c: Array = h.info.chests[i]
			var table: String = {"home": "household", "lodging": "household", "shop": "shop_store", "tavern": "shop_store", "work": "workshop", "store": "warehouse", "guard": "guard",
				"vacant": "hidden"}.get(h.kind(), "household")
			out.append({"id": "%s_chest%d" % [h.id, i], "address": h.id, "owner": h.info.owners[0] if h.info.owners else "", "table": table,
				"at": h.at * Transform3D(Basis(Vector3.UP, deg_to_rad(c[3])), Vector3(c[0], c[1], c[2]))})
	return out


## The building whose room holds this point.
func at_point(p: Vector3) -> Home:
	for h in homes:
		if h.info.has("bounds") and h.middle.distance_squared_to(p) < 200.0:
			var q := h.at.affine_inverse() * p
			var b: Array = h.info.bounds
			if absf(q.x - b[0]) < b[3] and absf(q.z - b[2]) < b[4] and q.y > b[1] - 0.4 and q.y < b[1] + b[5]:
				return h
	return null


## Can anybody see into this room now? People inside shut houses need no body.
func in_view(id: String) -> bool:
	var h: Home = by_id.get(id)
	return h == null or h.doors.is_empty() or h.shown


# --- Remembering ------------------------------------------------------------------------------

func forget() -> void:
	state = {"version": VERSION, "doors": {}, "dark": {}, "keys": {}, "friends": {}, "chests": {}, "candles": {}}


func restore() -> void:
	forget()
	var path: String = Traveler.folder + SAVE
	if Traveler.folder == "" or not FileAccess.file_exists(path):
		return
	read(path)


func read(path: String) -> bool:
	var reader := JSON.new()
	if reader.parse(FileAccess.get_file_as_string(path)) != OK or reader.data is not Dictionary or int(reader.data.get("version", 0)) != VERSION:
		push_warning("homes.json can't be read, so every door is as it was on the first day.")
		return false
	for key: String in state:
		if typeof(reader.data.get(key)) == typeof(state[key]):
			state[key] = reader.data[key]
	for h in homes:
		for i in h.doors.size():
			var kept := float(state.doors.get("%s/%d" % [h.id, i], 0.0))
			h.doors[i].by_player = kept != 0.0
			h.doors[i].want = kept
			h.doors[i].swing = kept
		_drop_room(h)
	return true


func write(path := "") -> Error:
	_dirty = 0.0
	if path == "":
		if Traveler.folder == "":
			return OK
		path = Traveler.folder + SAVE
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(state, "\t"))
	file.close()
	return DirAccess.rename_absolute(path + ".new", path)


func _changed() -> void:
	_dirty = 0.6


func _exit_tree() -> void:
	_voice.stop()
	if _dirty > 0.0:
		write()


# --- Every frame -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if region == null:
		return
	var walker := region.level.player.global_position
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.2
		tend(walker)
	for h in homes:
		if h.distance < DOORS_AT:
			for d in h.doors:
				_turn(d, delta)
	if _dirty > 0.0:
		_dirty -= delta
		if _dirty <= 0.0:
			var trouble := write()
			if trouble != OK:
				push_warning("homes.json could not be written: " + error_string(trouble))


## Doors, rooms and prompts around the player. `now` skips the swinging.
func tend(walker: Vector3, now := false) -> void:
	inside = at_point(walker)
	region.places.within = inside
	_afoot = region.people.people.filter(func(r: RegionPeople.Resident) -> bool: return r.body != null and r.speed > 0.0)
	var minute := fmod(Game.minutes, 1440.0)
	for h in homes:
		h.distance = h.middle.distance_to(walker)
		if h.distance < DOORS_AT:
			for d in h.doors:
				_hang(d, now)
				_decide(d, minute, walker)
				if now:
					_turn(d, 9.0)
		elif h.distance > DOORS_AT + 20.0:
			for d in h.doors:
				_unhang(d)
		if h.distance < LOAD_AT and h.room == null:
			_furnish(h)
		elif h.distance > LOAD_AT + 16.0 and h.room:
			_drop_room(h)
		if h.distance < DOORS_AT + 25.0 or h.shown:
			_show(h)


func _show(h: Home) -> void:
	h.kept_dark = state.dark.has(h.id)
	h.shown = h == inside or h.doors.is_empty() or h.doors.any(func(d: Door) -> bool: return absf(d.swing) > 0.01 or absf(d.want) > 0.01)
	if h.room:
		h.room.visible = h.shown and h.distance < LOAD_AT + 10.0
	if h.building and h.building.inside:
		h.building.inside.visible = h.shown
	var things := h.room != null and (h == inside or h.shown and h.distance < 14.0)
	if h.room and h.room.get_meta(&"live") != things:
		h.room.set_meta(&"live", things)
		for it: Interactable in h.room.find_children("*", "Interactable", true, false):
			it.monitorable = things


# --- Doors ----------------------------------------------------------------------------------------

func _hang(d: Door, now: bool) -> void:
	if not d.leaves.is_empty():
		return
	var n: int = d.get_meta(&"leaves")
	var leaf: String = d.get_meta(&"leaf")
	for i in n:
		var pivot := Node3D.new()
		pivot.name = "Leaf"
		add_child(pivot)
		var side := -1.0 if i == 0 else 1.0
		pivot.global_transform = d.at * Transform3D(Basis(Vector3.UP, 0.0 if i == 0 else PI), Vector3(side * d.size.x * 0.5, 0, -0.06))
		pivot.set_meta(&"rest", pivot.transform)
		d.leaves.append(pivot)
		var dress := func(mesh: Mesh) -> void:
			if is_instance_valid(pivot) and pivot.get_child_count() == 0:
				var it := MeshInstance3D.new()
				it.mesh = mesh
				it.material_override = Looks.painted()
				it.visibility_range_end = 120.0
				pivot.add_child(it)
		if now:
			dress.call(region.places.mesh_now(leaf))
		else:
			region.places.fetch(leaf, dress)
	var body := StaticBody3D.new()
	body.name = "Door_%s" % d.home.id
	d.solid = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(d.size.x, d.size.y, 0.14)
	d.solid.shape = box
	body.add_child(d.solid)
	add_child(body)
	body.global_transform = d.at * Transform3D(Basis.IDENTITY, Vector3(0, d.size.y * 0.5, -0.06))
	d.use = _handle(body, Vector3(0, 1.05 - d.size.y * 0.5, 0.0), 1.05, _use_door.bind(d))
	d.use.rank = 1
	_turn(d, 0.0)


func _unhang(d: Door) -> void:
	for leaf in d.leaves:
		leaf.queue_free()
	d.leaves.clear()
	if d.solid:
		d.solid.get_parent().queue_free()
		d.solid = null
		d.use = null


## Where a door ought to be, given the hour, who is passing and who last touched it.
func _decide(d: Door, minute: float, walker: Vector3) -> void:
	var h := d.home
	var open := is_open(h.id, minute)
	d.passing = maxf(0.0, d.passing - 0.2)
	for r in _afoot:
		if r.at.distance_squared_to(d.at.origin) < 3.2:
			if d.passing <= 0.0 and absf(d.want) < 0.1:
				d.want = _away(d, r.at)
				_sound("latch", d.at.origin)
			d.passing = 2.4
	if h.private():
		# Whoever lives here shuts up for the night; a guest already in is no prisoner.
		if h.kind() != "vacant" and not open and d.by_player and h != inside and walker.distance_squared_to(d.at.origin) > 9.0:
			_leave_shut(d)
		if d.passing <= 0.0 and not d.by_player:
			_shut(d)
	elif open:
		if not d.by_player:  # in the old village an open door shows its room or nothing
			d.want = -FOLDED if h.building or h.room else 0.0
	elif d.passing <= 0.0 and walker.distance_squared_to(d.at.origin) > 4.0:
		_leave_shut(d)
	if d.use:
		d.use.prompt = _prompt(d)


func _away(d: Door, who: Vector3) -> float:
	return AJAR if (d.at.affine_inverse() * who).z > -0.06 else -AJAR


func _shut(d: Door) -> void:
	d.want = 0.0


func _leave_shut(d: Door) -> void:
	if d.by_player:
		d.by_player = false
		_note_door(d, 0.0)
	_shut(d)


func _note_door(d: Door, swing: float) -> void:
	var key := "%s/%d" % [d.home.id, d.home.doors.find(d)]
	if swing == 0.0:
		state.doors.erase(key)
	else:
		state.doors[key] = swing
	_changed()


func _turn(d: Door, delta: float) -> void:
	if d.leaves.is_empty():
		return
	var was := d.swing
	d.swing = move_toward(d.swing, d.want, delta * 2.6)
	if delta > 0.0 and was == d.swing:
		return
	for i in d.leaves.size():
		var rest: Transform3D = d.leaves[i].get_meta(&"rest")
		d.leaves[i].transform = rest * Transform3D(Basis(Vector3.UP, d.swing if i == 0 else -d.swing), Vector3.ZERO)
	d.solid.set_deferred(&"disabled", d.is_open())
	if was != 0.0 and d.swing == 0.0:
		_sound("shut", d.at.origin)
	if (absf(was) > 0.01) != (absf(d.swing) > 0.01):
		_show(d.home)
		door_moved.emit(d.home.id, absf(d.swing) > 0.01)


## May the player simply open this door?
func welcome(h: Home) -> bool:
	if h == inside or h.kind() == "vacant" and state.keys.has(h.id):
		return true
	if not is_open(h.id):
		return false
	return h.kind() != "home" or state.friends.has(h.id) or h.info.has("place") or h.info.owners.any(func(n: String) -> bool: return region.memory.met.has(n))


func _prompt(d: Door) -> String:
	var h := d.home
	if absf(d.want) > 0.1:
		return "Close the door"
	if welcome(h):
		return "Open the door" if h == inside else "Open the door  •  %s" % h.info.title
	if h.kind() == "home" and is_open(h.id):
		return "Knock  •  %s" % h.info.title
	return "Try the door  •  %s" % h.info.title


func _use_door(by: Node3D, d: Door) -> void:
	var h := d.home
	if absf(d.want) > 0.1:
		d.by_player = not h.private() and is_open(h.id)  # shut by hand in open hours: it stays so
		_shut(d)
		_note_door(d, 0.0)
	elif welcome(h):
		_open(d, by)
	elif h.kind() == "home" and is_open(h.id):
		_knock(d, by)
	else:
		_sound("rattle", d.at.origin)
		Game.say(refusal(h), 4.5)
	_turn(d, 0.001)
	d.use.prompt = _prompt(d)


func _open(d: Door, by: Node3D) -> void:
	d.want = _away(d, by.global_position)
	d.by_player = true
	_note_door(d, d.want)
	_sound("latch", d.at.origin)


## Why a door stays shut, in words that say how it might open.
func refusal(h: Home) -> String:
	match h.kind():
		"vacant":
			return "Locked. The notice says the key is kept at the council house."
		"home":
			return "The door is locked for the night. Come back after seven in the morning."
		"lodging":
			return "The lodging house is locked. The door opens again at %d:00." % h.info.hours[0]
	return "%s is closed. It opens at %d:00." % [h.info.title, h.info.hours[0]]


func _knock(d: Door, by: Node3D) -> void:
	var h := d.home
	_sound("knock", d.at.origin)
	var host: RegionPeople.Resident
	for n: String in h.info.owners:
		var r: RegionPeople.Resident = region.people.by_name[n]
		if region.people.home_of(r) == h.id and (host == null or r.data.age > host.data.age):
			host = r
	if host:
		state.friends[h.id] = int(Game.minutes)
		Game.say("%s opens. \"%s\"" % [host.data.name, ["Come in, mind the step.", "Oh! A visitor. In you come.", "It's open now. Wipe your feet."][absi(hash(host.data.name)) % 3]], 4.0)
		_open(d, by)
		return
	var who: String = h.info.owners[absi(int(Game.minutes / 30.0)) % h.info.owners.size()]
	Game.say("Nobody answers. %s must be %s. The people who live here would let a friend in." % [who, region.people.whereabouts(who)], 6.0)


# --- Rooms -------------------------------------------------------------------------------------------

func _furnish(h: Home) -> void:
	h.room = Node3D.new()
	h.room.name = "Room_" + h.id
	h.room.set_meta(&"live", true)
	add_child(h.room)
	h.room.global_transform = h.at
	var room := h.room
	for id: String in [h.info.get("mesh", ""), h.info.get("shell", "")]:
		if id:
			region.places.fetch(id, func(mesh: Mesh) -> void:
				if is_instance_valid(room):
					room.add_child(_piece(mesh, _look)))
	if h.info.has("place"):
		var body := StaticBody3D.new()
		for s: Array in h.info.get("solids", []):
			body.add_child(RegionPlaces.solid_box(s, Transform3D.IDENTITY))
		room.add_child(body)
	var known: Dictionary = _kit.get(h.info.get("piece", ""), {})
	for u: Array in h.info.get("uses", []) + known.get("uses", []):
		_thing(h, Vector3(u[0], u[1], u[2]), u[3], u[4])
	if h.info.has("note"):
		var n: Array = h.info.note
		_handle(room, Vector3(n[0], n[1], n[2]), 0.65, func(_by: Node3D) -> void: _read(h.info.title, n[3])).prompt = "Look closer"
	if h.info.has("bounds"):
		var lamp := _handle(room, h.at.affine_inverse() * (_threshold(h) + Vector3.UP), 0.6, Callable())
		lamp.rank = 3
		lamp.interacted.connect(func(_by: Node3D) -> void:
			if state.dark.has(h.id):
				state.dark.erase(h.id)
			else:
				state.dark[h.id] = true
			_sound("latch", h.middle)
			_changed()
			_show(h)
			lamp.prompt = _lamp_words(h))
		lamp.prompt = _lamp_words(h)
	var i := 0
	for c in chests():
		if c.address == h.id:
			_chest(h, c, i)
			i += 1
	for key: String in KEYS:
		if KEYS[key][0] == h.id and not state.keys.has(key):
			_key(h, key)
	_show(h)


## Just inside the door, to the side of it: where one feels for the lamp.
func _threshold(h: Home) -> Vector3:
	if h.doors.is_empty():
		return h.middle
	var d := h.doors[0]
	return d.at * Vector3(d.size.x * 0.5 + 0.35, 0, -0.75)


func _lamp_words(h: Home) -> String:
	return "Light the lamps" if state.dark.has(h.id) else "Put out the lamps"


func _drop_room(h: Home) -> void:
	if h.room:
		h.room.queue_free()
		h.room = null


static func _piece(mesh: Mesh, look: Material) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = mesh
	it.material_override = look
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it


static func _handle(parent: Node, at: Vector3, reach: float, action: Callable) -> Interactable:
	var it := Interactable.new()
	var holder := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = reach
	holder.shape = ball
	it.add_child(holder)
	it.position = at
	if action.is_valid():
		it.interacted.connect(action)
	parent.add_child(it)
	return it


# --- Things to handle -----------------------------------------------------------------------------------

func _thing(h: Home, at: Vector3, verb: String, what: String) -> void:
	var key := "%s/%s/%d" % [h.id, what, int(at.x * 10.0)]
	if what == "candle":
		var flame := OmniLight3D.new()
		flame.light_color = Color("ffb566")
		flame.omni_range = 5.0
		flame.light_energy = 1.4
		flame.position = at + Vector3(0, 0.5, 0)
		flame.visible = state.candles.has(key)
		h.room.add_child(flame)
		_handle(h.room, at, 0.8, func(_by: Node3D) -> void:
			flame.visible = not flame.visible
			if flame.visible:
				state.candles[key] = true
			else:
				state.candles.erase(key)
			_changed()
			Game.say("You light a candle among the others." if flame.visible else "You pinch the candle out.")).prompt = verb
		return
	_handle(h.room, at, 0.7, func(_by: Node3D) -> void: _handled(h, what, h.room.to_global(at))).prompt = verb


func _handled(h: Home, what: String, at: Vector3) -> void:
	match what:
		"strings":
			_sound(["string_a", "string_b", "string_c"].pick_random(), at)
		"drum":
			_sound("drum", at)
		"clock":
			Game.say("It says %s. The bell would agree." % Game.clock_text().get_slice("  ", 1))
		"loft":
			Game.say("The hatch is bolted from above. The rooms under the roof stay private.")
		"telescope":
			var night := fmod(Game.minutes, 1440.0) > 1230.0 or fmod(Game.minutes, 1440.0) < 300.0
			Game.say("Stars, sharp as pins. One of them wobbles, or you do." if night else "A rooftop, very close. A bird looks back at you.")
		"chess":
			Game.say(["White is winning, but black looks pleased.", "Somebody has gone to fetch a drink in the middle of a good move.", "All the pawns are facing the door."][absi(hash(h.id)) % 3])
		"flowers":
			Game.say("Warm earth and something sweet. The panes tick in the sun.")


## The keepsake of the house, read as a page rather than a passing word.
func _read(title: String, words: String) -> void:
	if region.level.hud.in_dialogue():
		return
	_reading = true
	region.level.player.input_enabled = false
	region.level.hud.start_dialogue(title, PackedStringArray([words]))


func _read_out() -> void:
	if _reading:
		_reading = false
		region.level.player.input_enabled = true


func _chest(h: Home, c: Dictionary, _i: int) -> void:
	var at: Transform3D = h.at.affine_inverse() * (c.at as Transform3D)
	if ResourceLoader.exists(LOOT):  # the chest of the items work, with things in it
		var loot: Node3D = load(LOOT).new(StringName(c.id), StringName(c.table))
		loot.set("owner_name", c.owner)
		loot.transform = at
		h.room.add_child(loot)
		return
	var box := Node3D.new()
	box.name = "Chest"
	box.transform = at
	h.room.add_child(box)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.46, -0.265)
	box.add_child(lid)
	region.places.fetch("chest", func(mesh: Mesh) -> void:
		if is_instance_valid(box):
			box.add_child(_piece(mesh, _look)))
	region.places.fetch("chest_lid", func(mesh: Mesh) -> void:
		if is_instance_valid(lid):
			lid.add_child(_piece(mesh, _look)))
	var up := -1.75
	lid.rotation.x = up if state.chests.has(c.id) else 0.0
	var it := _handle(box, Vector3(0, 0.6, 0.45), 0.7, Callable())
	var words := func() -> void: it.prompt = "Close the chest" if state.chests.has(c.id) else "Open the chest"
	words.call()
	it.interacted.connect(func(_by: Node3D) -> void:
		var open: bool = not state.chests.has(c.id)
		if open:
			state.chests[c.id] = true
		else:
			state.chests.erase(c.id)
		_changed()
		words.call()
		_sound("latch", c.at.origin)
		create_tween().tween_property(lid, "rotation:x", up if open else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		if open:
			# What may be taken belongs to the items work; until it listens, only a look.
			if chest_opened.get_connections().is_empty():
				Game.say("Folded blankets and a smell of cedar. Nothing here is yours to take.")
			chest_opened.emit(c.id, c.table, c.at))


func _key(h: Home, key: String) -> void:
	var desk: Array = []
	var best := 9
	for s: Array in spots(h):
		var rank := ["desk", "work_counter", "customer", "sit_mid", "sit_broad"].find(s[0])
		if rank >= 0 and rank < best:
			best = rank
			desk = s
	if desk.is_empty():
		return
	var it := _handle(h.room, Vector3(desk[1], 1.1, desk[3]) , 0.95, Callable())
	it.prompt = "Take the key to the empty house"
	it.interacted.connect(func(_by: Node3D) -> void:
		state.keys[key] = true
		_changed()
		_sound("latch", it.global_position)
		Game.say("You sign for the key to %s." % KEYS[key][1], 5.0)
		it.queue_free())


# --- Sounds ----------------------------------------------------------------------------------------------

func _sound(what: String, at: Vector3) -> void:
	if at.distance_to(region.level.player.global_position) > _voice.max_distance:
		return
	if not _sounds.has(what):
		match what:
			"knock": _sounds[what] = Synth.taps([0.0, 0.17, 0.34], 150.0, 0.6)
			"latch": _sounds[what] = Synth.taps([0.0, 0.06], 620.0, 0.16)
			"shut": _sounds[what] = Synth.taps([0.0], 95.0, 0.5)
			"rattle": _sounds[what] = Synth.taps([0.0, 0.08, 0.16, 0.22], 320.0, 0.3)
			"drum": _sounds[what] = Synth.taps([0.0], 82.0, 0.9)
			"string_a": _sounds[what] = Synth.bell(293.7, 1.6, 0.3)
			"string_b": _sounds[what] = Synth.bell(370.0, 1.6, 0.3)
			"string_c": _sounds[what] = Synth.bell(440.0, 1.6, 0.3)
	_voice.global_position = at + Vector3.UP
	_voice.stream = _sounds[what]
	_voice.play()
