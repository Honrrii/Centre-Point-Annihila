## Buildings, bridges, walls and props of Greater Bellhaven, streamed by distance.
##
## Every kit piece has a light far version that is always there, a near version
## that loads on a background thread as someone comes close, and, for buildings
## whose doors stand open, a furnished inside. Collision, lamplight and chimney
## smoke exist only around the player and are handed on as they walk.
class_name RegionPlaces
extends Node3D

const KIT := "res://assets/bellhaven/region/kit/%s.res"
const NEAR := 88.0
const CELL := 64.0
const SOLID_REACH := 46.0
const LAMPS := 22
const CHIMNEYS := 9
## Small things stop being drawn here; anything else is seen from everywhere.
const ENDS := {"crop_cabbage": 90.0, "crop_pumpkin": 90.0, "bench_broad": 110.0, "signpost": 110.0, "planter": 170.0, "fence_farm": 210.0, "rope_spool": 80.0,
	"trough": 90.0, "beehives": 90.0, "scarecrow": 150.0, "cargo_a": 120.0, "cargo_b": 120.0, "net_rack": 130.0, "fish_rack": 130.0, "cart": 150.0,
	"lamp_harbor": 190.0, "lamp_quarter": 190.0, "lamp_upper": 210.0, "bunting": 170.0, "banner_pole": 260.0, "well": 160.0, "haystack": 220.0, "caravan": 220.0,
	"stall_fish": 230.0, "stall_shell": 230.0, "stall_fruit": 230.0, "stall_cloth": 230.0, "stall_pots": 230.0, "stall_bread": 230.0, "stall_flowers": 230.0, "stall_metal": 230.0}
## Too light to need a wash of colour or shadows.
const SHADOWLESS := ["crop_cabbage", "crop_pumpkin", "bunting", "bench_broad", "rope_spool", "signpost", "fence_farm", "sky_ring", "far_town"]
## Plaster and roof washes, so homes from one mould read as different homes.
const WALLS := ["ffffff", "ffeccf", "f7dcc4", "e6ecdd", "dfe8ee", "ffe1b8", "f4d3cf"]
const ROOFS := ["ffffff", "e8d3c0", "cfdce6", "f0c9ae", "d8e0cc", "ffe0b0"]
const WASHED := ["house_", "farmhouse", "stilt_", "granary", "barn"]

var bank: RegionBank
## One record per building: piece, transform, near, far, inside, reach, district.
var buildings: Array[Dictionary] = []
var batches: Array[Dictionary] = []
var lamps: Array[OmniLight3D] = []
var smoke: Array[GPUParticles3D] = []
## 0 by day, 1 when lamps are lit. region.gd passes it on from hours.gd.
var lit := 0.0
var inside_look: ShaderMaterial
## The home the player stands in, told by RegionInteriors.
var within: RegionInteriors.Home
var inside_of := {}  # the open building the player stands in, or empty
## The pieces that belong to this land alone (bank.own_kit).
var _own := {}
var _meshes := {}  # mesh id -> Mesh
var _asked := {}  # mesh id -> [callables waiting]
var _lights := {}  # Vector2i of 32 m -> Array of [Vector3, energy, reach, colour, indoor]
var _vents: Array[Vector3] = []
var _bodies := {}
var _sails: Array[MeshInstance3D] = []


func setup(from: RegionBank) -> void:
	bank = from
	# The kit's notes are read from its own file, so that rebuilding a building
	# does not mean baking the land again.
	bank.kit = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bellhaven/region/region_kit.json"))
	if bank.own_kit:
		_own = JSON.parse_string(FileAccess.get_file_as_string(bank.own_kit + "/kit.json"))
		bank.kit.merge(_own, true)
	inside_look = Looks.painted().duplicate()
	inside_look.set_shader_parameter("moss", 0.0)
	inside_look.set_shader_parameter("kept", 0.85)
	inside_look.set_shader_parameter("glow", 1.0)
	for row: Array in bank.buildings:
		_building(row[0], row[1], row[2])
	for piece: String in bank.props:
		for cell: Vector2i in bank.props[piece]:
			_batch(piece, cell, bank.props[piece][cell])
	for i in LAMPS:
		var lamp := OmniLight3D.new()
		lamp.name = "Lamp%d" % i
		lamp.visible = false
		lamp.light_color = Color("ffad5c")
		lamp.omni_attenuation = 1.1
		add_child(lamp)
		lamps.append(lamp)


func _exit_tree() -> void:
	# Never leave a request behind: the engine would report it as a leak.
	for id: String in _asked:
		ResourceLoader.load_threaded_get(_file(id))
	_asked.clear()


# --- Meshes ------------------------------------------------------------------------

func _file(id: String) -> String:
	return "%s/%s.res" % [bank.own_kit, id] if _own.has(id.get_slice("__", 0)) else KIT % id


## Hands mesh `id` to `use` now, or as soon as it has loaded.
func fetch(id: String, use: Callable) -> void:
	if _meshes.has(id):
		use.call(_meshes[id])
	elif _asked.has(id):
		_asked[id].append(use)
	elif ResourceLoader.load_threaded_request(_file(id), "ArrayMesh", false) == OK:
		_asked[id] = [use]


func _collect(most: int) -> void:
	for id: String in _asked.keys():
		var state := ResourceLoader.load_threaded_get_status(_file(id))
		if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var mesh: Mesh = ResourceLoader.load_threaded_get(_file(id))
		var waiting: Array = _asked[id]
		_asked.erase(id)
		if mesh == null:
			push_error("region kit has no mesh " + id)
			continue
		_meshes[id] = mesh
		for use: Callable in waiting:
			if use.is_valid():
				use.call(mesh)
		most -= 1
		if most <= 0:
			return


## True when nothing is still on its way (tests and captures wait for this).
func settled() -> bool:
	return _asked.is_empty()


func mesh_now(id: String) -> Mesh:
	if not _meshes.has(id):
		_meshes[id] = load(_file(id))
	return _meshes[id]


# --- Buildings ------------------------------------------------------------------------

func _shape(mesh: Mesh, look: Material, shadows: bool) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = mesh
	it.material_override = look if mesh.get_surface_count() == 1 else null  # leaves bring their own
	if not shadows:
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it


func _building(piece: String, at: Transform3D, district: String) -> void:
	var info: Dictionary = bank.kit[piece]
	var size: Array = info.size
	var broad := maxf(size[0], maxf(size[1], size[2]))
	var reach := NEAR if district != "land" and broad < 24 else maxf(NEAR, broad * 1.9)
	if piece in ["far_town", "sky_ring"]:
		reach = 0.0
	var holder := Node3D.new()
	holder.name = piece.to_pascal_case()
	holder.transform = at
	add_child(holder, true)
	var far := _shape(mesh_now(piece + "__far"), Looks.painted(), piece not in SHADOWLESS)
	far.name = "Far"
	holder.add_child(far)
	var record := {"piece": piece, "at": at, "district": district, "holder": holder, "far": far, "near": null, "inside": null, "reach": reach, "asked": false,
		"middle": at * Vector3(info.centre[0], minf(info.centre[1], 6.0), info.centre[2]), "radius": Vector2(size[0], size[2]).length() * 0.5, "open": info.has("in_solids"), "stream": reach > 0.0}
	for kind in WASHED:
		if piece.begins_with(kind):
			var pick := absi(int(at.origin.x * 3.1) * 7 + int(at.origin.z * 1.7) * 13)
			record.wash = [Color(WALLS[pick % WALLS.size()]), Color(ROOFS[(pick / 7) % ROOFS.size()])]
			_wash(far, record.wash)
	buildings.append(record)
	_note_lights(info.get("lights", []), at, false)
	_note_lights(info.get("in_lights", []), at, true, record)
	for top: Array in info.get("smoke", []):
		_vents.append(at * Vector3(top[0], top[1], top[2]))
	if info.has("sails"):
		var s: Array = info.sails
		var wheel := _shape(mesh_now("mill_sails"), Looks.painted(), true)
		wheel.name = "Sails"
		wheel.position = Vector3(s[0], s[1], s[2])
		holder.add_child(wheel)
		_sails.append(wheel)


static func _wash(it: MeshInstance3D, wash: Array) -> void:
	it.set_instance_shader_parameter("wall_wash", wash[0])
	it.set_instance_shader_parameter("roof_wash", wash[1])


func _bring(b: Dictionary) -> void:
	b.asked = true
	fetch(b.piece, func(mesh: Mesh) -> void:
		if b.near == null and is_instance_valid(b.holder):
			var near := _shape(mesh, Looks.painted(), true)
			near.name = "Near"
			if b.has("wash"):
				_wash(near, b.wash)
			b.holder.add_child(near)
			b.near = near
			_range(b))
	if b.open:
		fetch(b.piece + "__in", func(mesh: Mesh) -> void:
			if b.inside == null and is_instance_valid(b.holder):
				var inner := _shape(mesh, inside_look, false)
				inner.name = "Inside"
				b.holder.add_child(inner)
				b.inside = inner
				_range(b))


## The near shape and its rooms take over together, so no doorway shows a void.
func _range(b: Dictionary) -> void:
	if b.near == null or (b.open and b.inside == null):
		if b.near:
			b.near.visible = false
		return
	b.near.visible = true
	b.near.visibility_range_end = b.reach * Flora.reach
	b.far.visibility_range_begin = b.reach * Flora.reach
	if b.inside:
		b.inside.visibility_range_end = b.reach * Flora.reach


func _drop(b: Dictionary) -> void:
	b.asked = false
	for part in ["near", "inside"]:
		if b[part]:
			b[part].queue_free()
			b[part] = null
	b.far.visibility_range_begin = 0.0


# --- Props ---------------------------------------------------------------------------------

func _batch(piece: String, cell: Vector2i, places: Array) -> void:
	var info: Dictionary = bank.kit[piece]
	var middle := Vector3.ZERO
	for t: Transform3D in places:
		middle += t.origin / places.size()
	var spread := 0.0
	for t: Transform3D in places:
		spread = maxf(spread, t.origin.distance_to(middle))
	var end: float = ENDS.get(piece, info.get("end", 0.0))
	var broad := maxf(info.size[0], maxf(info.size[1], info.size[2]))
	var near := clampf(broad * 9.0, 34.0, 70.0) + spread
	var record := {"piece": piece, "places": places, "middle": middle, "spread": spread, "reach": near, "asked": false, "near": null, "end": end}
	record.far = _many(piece + "__far", places, piece not in SHADOWLESS and end == 0.0)
	record.far.visibility_range_end = (end + spread) if end > 0.0 else 0.0
	batches.append(record)
	for t: Transform3D in places:
		_note_lights(info.get("lights", []), t, false)


func _many(id: String, places: Array, shadows: bool) -> MultiMeshInstance3D:
	var items := MultiMesh.new()
	items.transform_format = MultiMesh.TRANSFORM_3D
	items.mesh = mesh_now(id)
	items.instance_count = places.size()
	for i in places.size():
		items.set_instance_transform(i, places[i])
	var it := MultiMeshInstance3D.new()
	it.name = id.to_pascal_case()
	it.multimesh = items
	it.material_override = Looks.painted() if items.mesh.get_surface_count() == 1 else null
	if not shadows:
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(it, true)
	return it


func _bring_batch(b: Dictionary) -> void:
	b.asked = true
	fetch(b.piece, func(_mesh: Mesh) -> void:
		if b.near == null and is_inside_tree():
			b.near = _many(b.piece, b.places, b.piece not in SHADOWLESS)
			b.near.visibility_range_end = b.reach * Flora.reach
			b.far.visibility_range_begin = b.reach * Flora.reach)


# --- What follows the player ---------------------------------------------------------------------

var _turn := 0

## One slice of upkeep; region.gd calls it every frame with the viewer's place.
func tend(eye: Vector3, walker: Vector3, all := false) -> void:
	_collect(64 if all else 2)
	var n := buildings.size() + batches.size()
	for step in (n if all else 48):
		_turn = (_turn + 1) % n
		if _turn < buildings.size():
			var b := buildings[_turn]
			if not b.stream:
				continue
			var d: float = b.middle.distance_to(eye) - b.radius
			if not b.asked and d < b.reach * Flora.reach + 30.0:
				_bring(b)
			elif b.asked and d > b.reach * Flora.reach + 80.0:
				_drop(b)
			_solids("b%d" % _turn, b.middle.distance_to(walker) - b.radius, [b.at], b.piece, b.get("extra", []))
		else:
			var b := batches[_turn - buildings.size()]
			var d: float = b.middle.distance_to(eye) - b.spread
			if not b.asked and d < b.reach * Flora.reach + 24.0:
				_bring_batch(b)
			elif b.asked and b.near and d > b.reach * Flora.reach + 70.0:
				b.near.queue_free()
				b.near = null
				b.asked = false
				b.far.visibility_range_begin = 0.0
			_solids("p%d" % (_turn - buildings.size()), b.middle.distance_to(walker) - b.spread, b.places, b.piece)
	inside_of = {}
	for b in buildings:
		if b.has("home"):
			var h: RegionInteriors.Home = b.home
			if h.info.has("bounds"):
				if h.distance < 20.0 and h == within:
					inside_of = b
				continue
		if b.open and b.middle.distance_squared_to(walker) < 900.0:
			var p: Vector3 = b.at.affine_inverse() * walker
			var size: Array = bank.kit[b.piece].size
			var c: Array = bank.kit[b.piece].centre
			if absf(p.x - c[0]) < size[0] * 0.5 - 1.0 and absf(p.z - c[2]) < size[2] * 0.5 - 1.0 and _roofed(b, p):
				inside_of = b


## Under the ceiling, not out in the arcade or porch: within the walls' boxes.
func _roofed(b: Dictionary, p: Vector3) -> bool:
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for s: Array in bank.kit[b.piece].get("solids", []):
		if absf(s[4] - 0.52) < 0.03:  # the floor slab every open building has
			lo = Vector2(s[0] - s[3] * 0.5, s[2] - s[5] * 0.5)
			hi = Vector2(s[0] + s[3] * 0.5, s[2] + s[5] * 0.5)
	if lo.x == INF:
		return absf(p.x) < 5.0 and absf(p.z) < 5.0
	return p.x > lo.x and p.x < hi.x and p.z > lo.y and p.z < hi.y


func _solids(key: String, gap: float, places: Array, piece: String, extra := []) -> void:
	if gap < SOLID_REACH:
		if _bodies.has(key):
			return
		var info: Dictionary = bank.kit[piece]
		var boxes: Array = info.get("solids", []) + info.get("in_solids", []) + extra
		if boxes.is_empty():
			return
		var body := StaticBody3D.new()
		body.name = piece.to_pascal_case() + "Solid"
		for at: Transform3D in places:
			for s: Array in boxes:
				body.add_child(solid_box(s, at))
		add_child(body, true)
		_bodies[key] = body
	elif gap > SOLID_REACH + 30.0 and _bodies.has(key):
		_bodies[key].queue_free()
		_bodies.erase(key)


## A kit note [centre, size, yaw, pitch] as a collision box of a piece standing at `at`.
static func solid_box(s: Array, at: Transform3D) -> CollisionShape3D:
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(s[3], s[4], s[5]) * at.basis.get_scale()
	holder.shape = box
	var turned := Basis(Vector3.UP, deg_to_rad(s[6])) * Basis(Vector3.RIGHT, deg_to_rad(s[7]))
	holder.transform = Transform3D(at.basis.orthonormalized() * turned, at * Vector3(s[0], s[1], s[2]))
	return holder


# --- Light and smoke, lent to whatever is nearest --------------------------------------------------

## Lamps of one address's room.
func note_lights(rows: Array, at: Transform3D, of: RegionInteriors.Home) -> void:
	_note_lights(rows, at, true, {"home": of})


## `of` holds the building's record: a room nobody can see into borrows no lamp.
func _note_lights(rows: Array, at: Transform3D, indoor: bool, of := {}) -> void:
	for l: Array in rows:
		var p := at * Vector3(l[0], l[1], l[2])
		var key := Vector2i(floori(p.x / 32.0), floori(p.z / 32.0))
		var hue := {"fire": Color("ff8436"), "glow": Color("6fd8d0")}.get(l[5], Color("ffad5c")) as Color
		_lights.get_or_add(key, []).append([p, l[3], l[4], hue, indoor or l[5] == "glow", of])


func share_light(eye: Vector3) -> void:
	var near := []
	var here := Vector2i(floori(eye.x / 32.0), floori(eye.z / 32.0))
	for z in range(-2, 3):
		for x in range(-2, 3):
			for l: Array in _lights.get(here + Vector2i(x, z), []):
				var strength: float = 1.0 if l[4] else lit
				var h: RegionInteriors.Home = l[5].get("home")
				if h and (not h.shown or h.kept_dark):
					continue
				if strength > 0.02:
					var d: float = l[0].distance_to(eye)
					# Rooms the player isn't in or near keep their lamps to themselves.
					if d < (26.0 if l[4] else 62.0):
						near.append([d - (8.0 if l[4] and not inside_of.is_empty() else 0.0), l, strength])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in lamps.size():
		var lamp := lamps[i]
		lamp.visible = i < near.size()
		if lamp.visible:
			var l: Array = near[i][1]
			var edge := 1.0 - smoothstep(18.0 if l[4] else 46.0, 26.0 if l[4] else 62.0, l[0].distance_to(eye))
			lamp.position = l[0]
			lamp.light_color = l[3]
			lamp.omni_range = l[2]
			lamp.light_energy = l[1] * near[i][2] * edge * (1.7 if l[4] else 3.0)


func share_smoke(eye: Vector3, source: Surroundings) -> void:
	if smoke.is_empty():
		for i in CHIMNEYS:
			source._smoke(Vector3(0, -500, 0))
			var puff: GPUParticles3D = source.smoke[-1]
			puff.set_meta("vent", -1)
			smoke.append(puff)
	var order := range(_vents.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _vents[a].distance_squared_to(eye) < _vents[b].distance_squared_to(eye))
	var wanted := order.slice(0, CHIMNEYS)
	var idle := smoke.filter(func(p: GPUParticles3D) -> bool: return p.get_meta("vent") not in wanted)
	for v: int in wanted:
		if smoke.any(func(p: GPUParticles3D) -> bool: return p.get_meta("vent") == v):
			continue
		var puff: GPUParticles3D = idle.pop_back()
		puff.set_meta("vent", v)
		puff.global_position = _vents[v]
		puff.restart()


func set_outside(sky: Color) -> void:
	inside_look.set_shader_parameter("outside", Vector3(sky.r, sky.g, sky.b))


func _process(delta: float) -> void:
	for wheel in _sails:
		wheel.rotate_object_local(Vector3.BACK, delta * (0.35 + 0.08 * sin(Time.get_ticks_msec() * 0.0002 + wheel.position.y)))
