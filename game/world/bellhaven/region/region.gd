## Greater Bellhaven: the land around the village, joined to it without a door
## or a loading screen. This node opens the two gates, keeps the streamed parts
## up with the player, and hands the hour of day to everything out here.
##
## The village itself is untouched: with `-- --no-region` the scene plays exactly
## as it did before this node existed (tests and comparisons use that).
class_name GreaterBellhaven
extends Node3D

const BANK := "res://world/bellhaven/region/baked/region.res"
## Where the village's south wall and North Road's north wall open: x from, x to.
const SOUTH_GATE := Vector2(-0.6, 2.4)
const HILL_GATE := Vector2(-10.2, -6.8)  # along z
const HALL_GATE := Vector2(-48.0, -36.0)
const QUAY_GATE := Vector2(-49.1, -47.7)  # along z
const NORTH_GATE := Vector2(-17.0, -9.0)
const NORTH_PATH: Array[Vector2] = [Vector2(-15.5, -95), Vector2(-15.8, -106), Vector2(-13.5, -117), Vector2(-12, -126), Vector2(-12, -135)]
const HAZE := 0.0006
## Deepest water anyone wades into before turning back: in the lake, and in a river.
const WADE := 0.6
const FORD := 0.8

var bank: RegionBank
var land: RegionLand
var places: RegionPlaces
var growth: RegionGrowth
var people: RegionPeople
var interiors: RegionInteriors
var weather: RegionWeather
var memory: RegionMemory
var life: RegionLife
var wildlife: Wildlife
var colossus: RegionColossus
var sound: RegionSound
var build_ms := 0.0
var _clock := 0.0
var _dry := Vector3.INF
@onready var level: Level = get_parent()
@onready var surroundings: Surroundings = $"../Surroundings"
@onready var hours: Node3D = $"../GoldenHours"


static func wanted() -> bool:
	return "--no-region" not in OS.get_cmdline_user_args()


func _ready() -> void:
	if not wanted():
		queue_free()
		return
	var t0 := Time.get_ticks_usec()
	bank = load(BANK)
	land = RegionLand.new()
	land.name = "Land"
	add_child(land)
	land.setup(bank)
	places = RegionPlaces.new()
	places.name = "Places"
	add_child(places)
	places.setup(bank)
	growth = RegionGrowth.new()
	growth.name = "Growth"
	add_child(growth)
	growth.setup(bank, land)
	_boats()
	_join_village()
	weather = RegionWeather.new()
	weather.name = "Weather"
	add_child(weather)
	weather.setup(hours)
	memory = RegionMemory.new()
	memory.name = "Memory"
	add_child(memory)
	memory.sky = weather.word
	memory.setup(self)
	people = RegionPeople.new()
	people.name = "People"
	add_child(people)
	people.setup(level, memory)
	interiors = RegionInteriors.new()
	interiors.name = "Interiors"
	add_child(interiors)
	interiors.setup(self)
	_clear_rooms()
	people.interiors = interiors
	VillagerRoutine.water = float(bank.plan.water)
	life = RegionLife.new()
	life.name = "Life"
	add_child(life)
	life.setup(self)
	wildlife = Wildlife.new()
	wildlife.name = "Wildlife"
	add_child(wildlife)
	wildlife.setup(self)
	var view := PlacementView.new(self)  # Ctrl+F6: what stands badly
	view.name = "PlacementView"
	add_child(view)
	colossus = RegionColossus.new()
	colossus.name = "Colossus"
	add_child(colossus)
	colossus.setup(self)
	sound = RegionSound.new()
	sound.name = "Sound"
	add_child(sound)
	sound.setup(self)
	hours.haze = HAZE
	settle(level.player.global_position)
	build_ms = (Time.get_ticks_usec() - t0) / 1000.0
	Perf.record_load("Greater Bellhaven built", build_ms)


## Ready everything around a point at once: after a jump, for tests and captures.
func settle(at: Vector3, eye := Vector3.INF) -> void:
	if eye == Vector3.INF:
		eye = at
	land.look_from(eye, true)
	land.firm(at, 9)
	interiors.tend(at, true)
	places.tend(eye, at, true)
	interiors.tend(at, true)
	growth.tend(eye, true)
	growth.firm(at)
	people.gather(eye, true)
	hours.roofed = 0.0 if places.inside_of.is_empty() else 1.0
	_light(eye)


func height(x: float, z: float) -> float:
	return land.height(x, z)


## Ground lower than this is too deep to walk on here; far below everything where
## there is no water.
func wade_line(at: Vector3) -> float:
	return water_over(Vector3(at.x, 0.0, at.z)) - 0.5


## What a place offers the things that live there. Distances are metres: `fresh`
## to the edge of a stream, river or pool and `shore` to the lake's (negative in
## the water), `road` and `building` to the nearest one (99 is far). `slope` is
## metres risen per metre, `forest` 0 to 1, `depth` how deep the water stands.
func habitat(x: float, z: float) -> Dictionary:
	var y := height(x, z)
	var fresh := _living("fresh", x, z)
	var shore := _living("shore", x, z)
	var over := water_over(Vector3(x, y, z))
	return {
		height = y,
		slope = Vector2(height(x + 1.0, z) - height(x - 1.0, z), height(x, z + 1.0) - height(x, z - 1.0)).length() * 0.5,
		fresh = fresh, shore = shore, forest = _living("forest", x, z),
		road = _living("road", x, z), building = _living("building", x, z),
		water = over > 0.0, depth = maxf(over, 0.0),
	}


## Metres of water over a point, 0 or less when it is dry.
func water_over(at: Vector3) -> float:
	var over := -INF
	if at.z < float(bank.plan.lake_end) and _living("shore", at.x, at.z) < 4.0:
		over = float(bank.plan.water) - at.y
	if _living("fresh", at.x, at.z) < 1.0:
		over = maxf(over, _living("level", at.x, at.z, false) - at.y)
	return over


## The nearest dry, gentle ground to a place, for whatever drinks or comes ashore there.
func bank_near(x: float, z: float, reach := 40.0) -> Vector2:
	var r := 0.0
	while r <= reach:
		var n := maxi(1, int(r * 3.0))
		for i in n:
			var at := Vector2(x, z) + Vector2.from_angle(i * TAU / n) * r
			var here := habitat(at.x, at.y)
			if not here.water and here.slope < 0.7:
				return at
		r += 1.0
	return Vector2.INF


func _living(key: String, x: float, z: float, smooth := true) -> float:
	var map: Image = bank.habitat[key]
	var u := clampf((x - bank.area.position.x) / 4.0, 0.0, map.get_width() - 1.001)
	var v := clampf((z - bank.area.position.y) / 4.0, 0.0, map.get_height() - 1.001)
	if not smooth:
		return map.get_pixel(roundi(u), roundi(v)).r
	var i := int(u)
	var j := int(v)
	return lerpf(lerpf(map.get_pixel(i, j).r, map.get_pixel(i + 1, j).r, u - i), lerpf(map.get_pixel(i, j + 1).r, map.get_pixel(i + 1, j + 1).r, u - i), v - j)


## True when everything in view has loaded.
func settled() -> bool:
	return places.settled()


func _enter_tree() -> void:
	if wanted():
		Looks.ground().set_shader_parameter("ground_map", preload("res://world/bellhaven/region/baked/ground_map_joined.png"))


func _exit_tree() -> void:
	# The ground material is shared; hand it back as the village had it.
	Looks.ground().set_shader_parameter("ground_map", preload("res://world/bellhaven/env004/baked/ground_map.png"))
	RenderingServer.global_shader_parameter_set("wet", 0.0)
	RenderingServer.global_shader_parameter_set("cloud_dark", 0.0)


# --- Joining the older land -------------------------------------------------------------

func _join_village() -> void:
	# The graybox lake sheet and the old painted backdrop give way to real land.
	(level.get_node("Graybox/Lake") as Node3D).hide()
	(surroundings.get_node("Vista") as Node3D).hide()
	for item in surroundings.get_children():
		if item is MultiMeshInstance3D and item.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and item.multimesh and item.multimesh.instance_count > 0:
			var first: Vector3 = item.multimesh.get_instance_transform(0).origin
			if not Rect2(bank.core).grow(2.0).has_point(Vector2(first.x, first.z)):
				item.hide()
	for part: Node in [surroundings, level.get_node("Outskirts")]:
		for it: MultiMeshInstance3D in part.find_children("*", "MultiMeshInstance3D", true, false):
			_clear_path(it)
	_settle_village()
	var collision := level.get_node("Collision")
	_open_wall(collision, collision.get_node("BoundSouthCol"), SOUTH_GATE)
	var bounds := level.get_node("Outskirts/Bounds")
	_open_wall(bounds, bounds.get_node("North"), NORTH_GATE)
	# Up the hill behind the village, through the gap in the stone wall, and on to
	# the hall. The graybox terraces under the painted slope would be in the way.
	_open_wall(collision, collision.get_node("BoundWestCol"), HILL_GATE, true)
	for part: CollisionShape3D in [collision.get_node("BoundWestColWest"), collision.get_node("BoundWestColEast")]:
		(part.shape as BoxShape3D).size.x = 0.4  # as thin as the stones, for the front doors behind them
		part.position.x = -15.9
	_open_wall(bounds, bounds.get_node("Seam"), HALL_GATE)
	for i in 4:
		(collision.get_node("Terrace%dCol" % i) as CollisionShape3D).disabled = true
	# From the quay onto the warehouse landing.
	_open_wall(collision, collision.get_node("BoundShorePlazaBCol"), QUAY_GATE, true)


## The older village set its trees and stones by one point each; on a slope that
## left one side in the air. Everything goes down until its whole base is in.
func _settle_village() -> void:
	var older := get_tree().get_nodes_in_group(Flora.GROUP).filter(func(it: Node) -> bool: return not is_ancestor_of(it))
	Footing.settle(older, _core_height)
	for it: MeshInstance3D in level.get_node("Outskirts").find_children("*", "MeshInstance3D", true, false):
		var kind := String(it.name).to_snake_case().rstrip("0123456789_")
		if Footing.RULES.has(kind):
			it.position.y -= maxf(Footing.gap(kind, it.global_transform, _core_height), 0.0)


func _core_height(x: float, z: float) -> float:
	return land.height(x, z) if Rect2(bank.core).has_point(Vector2(x, z)) else INF


## Small plants give way where North Road now runs on to the gate.
func _clear_path(it: MultiMeshInstance3D) -> void:
	var items := it.multimesh
	if items == null or items.transform_format != MultiMesh.TRANSFORM_3D:
		return
	var place := it.global_transform
	if not it.get_aabb().grow(4.0).intersects(place.affine_inverse() * AABB(Vector3(-20, -20, -136), Vector3(12, 60, 43))):
		return
	for i in items.instance_count:
		var t := items.get_instance_transform(i)
		var at := place * t.origin
		if at.z > -93.0 or at.z < -136.0 or at.x < -20.0 or at.x > -8.0:
			continue
		for j in range(1, NORTH_PATH.size()):
			var near := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), NORTH_PATH[j - 1], NORTH_PATH[j])
			if near.distance_to(Vector2(at.x, at.z)) < 1.9:
				items.set_instance_transform(i, Transform3D(t.basis.scaled(Vector3.ONE * 0.001), t.origin - Vector3(0, 3, 0)))
				break


## Grass and flowers grew through the old village's houses while nobody could look
## inside. None on a floor now, nor on a doorstep.
func _clear_rooms() -> void:
	var houses := interiors.homes.filter(func(h: RegionInteriors.Home) -> bool: return h.info.has("place"))
	for older: Node in get_tree().get_nodes_in_group(Flora.GROUP):
		if older is MultiMeshInstance3D and not is_ancestor_of(older):
			var it := older as MultiMeshInstance3D
			var items := it.multimesh
			if items == null or items.transform_format != MultiMesh.TRANSFORM_3D:
				continue
			var place := it.global_transform
			var reach := (place * it.get_aabb()).grow(0.5)
			var here := houses.filter(func(h: RegionInteriors.Home) -> bool: return reach.has_point(h.middle) or reach.intersects(AABB(h.middle - Vector3.ONE * 6.0, Vector3.ONE * 12.0)))
			if here.is_empty():
				continue
			for i in items.instance_count:
				var t := items.get_instance_transform(i)
				var at := place * t.origin
				for h: RegionInteriors.Home in here:
					if h.middle.distance_squared_to(at) > 64.0:
						continue
					var q := h.at.affine_inverse() * at
					var b: Array = h.info.bounds
					var s := h.doors[0].at.affine_inverse() * at
					if absf(q.x - b[0]) < b[3] + 0.4 and absf(q.z - b[2]) < b[4] + 0.4 or absf(s.x) < 0.9 and s.z > -1.5 and s.z < 1.6:
						items.set_instance_transform(i, Transform3D(t.basis.scaled(Vector3.ONE * 0.001), t.origin - Vector3(0, 3, 0)))
						break


## Splits a wall box along x, or along z, leaving a gap.
func _open_wall(body: Node, wall: CollisionShape3D, gap: Vector2, along_z := false) -> void:
	var box: BoxShape3D = wall.shape
	var axis := Vector3.AXIS_Z if along_z else Vector3.AXIS_X
	var from := wall.position[axis] - box.size[axis] * 0.5
	var to := wall.position[axis] + box.size[axis] * 0.5
	for side: Vector2 in [Vector2(from, gap.x), Vector2(gap.y, to)]:
		var part := CollisionShape3D.new()
		part.name = String(wall.name) + ("West" if side.x == from else "East")
		var shape := BoxShape3D.new()
		var size := box.size
		size[axis] = side.y - side.x
		shape.size = size
		part.shape = shape
		part.position = wall.position
		part.position[axis] = (side.x + side.y) * 0.5
		body.add_child(part)
	wall.disabled = true


func _boats() -> void:
	var kit := preload("res://assets/bellhaven/env004/harbor_kit.glb").instantiate()
	var afloat := Afloat.new()
	afloat.name = "Boats"
	add_child(afloat)
	for b: Array in bank.plan.boats:
		var piece: String = {"fisher": "fishing_boat", "red_boat": "fishing_boat"}.get(b[0], b[0])
		var source := kit.get_node_or_null(piece) as MeshInstance3D
		if source == null:
			push_error("harbor_kit.glb has no piece " + piece)
			continue
		var it := MeshInstance3D.new()
		it.mesh = source.mesh
		it.material_override = Looks.painted()
		it.visibility_range_end = 320.0
		it.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(b[3])), Vector3(b[1], bank.plan.water, b[2]))
		afloat.ride(it)
	kit.free()


# --- Every frame ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var walker := level.player.global_position
	if eye.y < -10.0:  # inside Orren's cottage, which sits below the village
		return
	land.look_from(eye)
	places.tend(eye, walker)
	growth.tend(eye)
	hours.roofed = move_toward(hours.roofed, 0.0 if places.inside_of.is_empty() else 1.0, delta * 1.6)
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.25
		_light(eye)
		places.share_smoke(eye, surroundings)
		for it in get_tree().get_nodes_in_group(&"region_running_water"):
			for name_: String in ["daylight", "sky_rim", "detail"]:
				it.material_override.set_shader_parameter(name_, Looks.brook().get_shader_parameter(name_))


func _light(eye: Vector3) -> void:
	places.lit = smoothstep(0.02, 0.6, _warmth())
	places.share_light(eye)
	places.set_outside(hours.outside)


static func _warmth() -> float:
	var hour := fmod(Game.minutes / 60.0, 24.0)
	return 1.0 - smoothstep(-0.1, 0.32, sin((hour - 6.0) * PI / 12.0))


func _physics_process(_delta: float) -> void:
	var player := level.player
	var at := player.global_position
	if at.y < -12.0:
		return
	land.firm(at)
	growth.firm(at)
	# Water has no wall: wade too deep and you are back where you stood dry.
	var over := water_over(at)
	if over < 0.25:
		if player.is_on_floor():
			_dry = at
	elif over > (WADE if _living("fresh", at.x, at.z) > 1.0 else FORD) and _dry != Vector3.INF and not Rect2(bank.core).has_point(Vector2(at.x, at.z)):
		player.global_position = _dry
		player.velocity = Vector3.ZERO
		Game.say("The water is too deep here. You step back to the bank.", 3.0)
