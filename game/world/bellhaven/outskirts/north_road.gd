## North Road: the first slice of the country around Bellhaven.
##
## Leaves the village over the stone crossing, follows a brook up into the
## west hills, climbs a knoll to a lookout with a view back over the town and
## the lake, and forks east to a working beach. Built when the scene loads,
## from the rules below, so the same seed always gives the same land.
##
## How it fits Petra's v0.7 village:
##   * Land is a faceted height field with one colour per triangle, drawn with
##     Petra's leaves.gdshader (vertex colour, no sway), like grove.glb and the kit.
##   * Plants are the grove.glb meshes and material settings, placed in 32 m
##     cells so the camera can skip cells it can't see.
##   * Props come from pipeline/blender/outskirts/north_road_kit.py (original,
##     built in code in Petra's style).
##   * The seam with the village matches the terrace boxes at z = -53, flats
##     stay at 0 under the village trees, the hall gets a plateau at 6.4, and the beach
##     meets the lake at x = 7.93, where water.gdshader draws its foam line.
## Nothing in the village is moved; market.tscn only ends its ground and
## terraces at the seam and opens the north wall at the crossing.
class_name NorthRoad
extends Node3D

const SEAM_Z := -53.0
const X0 := -72.0
const X1 := 20.0
const Z1 := -134.0
const STEP := 1.0
const LAKE_X := 7.93  # water.gdshader's shoreline foam
const WATER_Y := -0.55
const BRIDGE_TOP := 0.85
const ROAD_HALF := 1.6
const ROAD_BLEND := 2.6
const CELL := 32.0
## Inside these the player can walk; outside is scenery.
const WALK_MIN := Vector2(-63.0, -117.0)
const WALK_MAX := Vector2(8.0, SEAM_Z)

## Paths as (x, z). The brook flows from the first point to the last.
const BROOK := [Vector2(-60, -86), Vector2(-50, -78), Vector2(-41, -71), Vector2(-32, -67.5),
	Vector2(-24, -63.2), Vector2(-17, -59.6), Vector2(-8, -59.3), Vector2(0.2, -59.3)]
const ROAD := [Vector2(-6, -63.3), Vector2(-6, -70), Vector2(-8.5, -77), Vector2(-13.5, -83),
	Vector2(-14.8, -90), Vector2(-15.5, -97), Vector2(-18.5, -103.5), Vector2(-24.5, -104.5),
	Vector2(-28.5, -100.5), Vector2(-27.5, -98)]
const SHORE_ROAD := [Vector2(-6, -70), Vector2(-2.5, -74.5), Vector2(1.5, -78.5), Vector2(5.2, -80.5),
	Vector2(6.9, -81)]
const KNOLL := Vector2(-27.0, -97.5)
const LOOKOUT := Vector2(-27.5, -98.0)
const LOOKOUT_R := 4.5
## Where the lookout faces: the plaza.
const VIEW_TARGET := Vector2(-3.0, -38.0)

## Colours, sRGB. The village ground is grass.tres (6f8f4a) and hill.tres (7c9a55).
const GRASS := ["6f8f4a", "7c9a55", "76944e", "6a8a45", "82a056"]
const MEADOW := ["8f9c4a", "9aa24e", "a3a554", "86974a"]
const FOREST_FLOOR := ["5f7a3a", "6b7a3c", "7d7a3a", "8a6f36"]
const ROCK := ["9a8f7f", "8d8a80", "a39d8e", "857f73"]
const DIRT := ["a08a68", "b09a74", "9a8262", "a8916c"]
const SHOULDER := ["8f8f58", "96895e", "7f8c50"]
const PEBBLE := ["c7b08a", "b5ac98", "d4c29a", "bfae8e"]
const BED := ["8a7a5e", "7a6c55", "958466"]

@export var build_seed := 1113
@export var vegetation := true

var tree_count := 0
var plant_count := 0
var terrain_triangles := 0
var build_ms := 0.0
## Every vegetation MultiMeshInstance3D this region made (for benchmark passes).
var plant_batches: Array[GeometryInstance3D] = []

var _noise := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _patch := FastNoiseLite.new()
var _road_profile := PackedFloat32Array()
var _shore_profile := PackedFloat32Array()
var _brook_profile := PackedFloat32Array()
var _lookout_y := 0.0
var _rng := RandomNumberGenerator.new()
var _leaf_shader := preload("res://world/bellhaven/leaves.gdshader")
var _plain: ShaderMaterial


func _ready() -> void:
	var t0 := Time.get_ticks_usec()
	_rng.seed = build_seed
	_noise.seed = build_seed
	_noise.frequency = 0.035
	_fine.seed = build_seed + 1
	_fine.frequency = 0.21
	_patch.seed = build_seed + 2
	_patch.frequency = 0.06
	_plain = ShaderMaterial.new()
	_plain.shader = _leaf_shader
	_road_profile = _profile(ROAD, BRIDGE_TOP - 0.03, -1.0)
	_shore_profile = _profile(SHORE_ROAD, -INF, -1.0)
	_shore_profile[0] = _sample_profile(ROAD, _road_profile, _closest(ROAD, SHORE_ROAD[0])[1])
	_brook_profile = _brook_surface()
	_lookout_y = _road_profile[_road_profile.size() - 1]
	_clear_crossing()
	_build_terrain()
	_build_brook()
	_build_collision_extras()
	_build_bounds()
	_place_props()
	if vegetation:
		_build_vegetation()
	build_ms = (Time.get_ticks_usec() - t0) / 1000.0
	Perf.record_load("North Road built", build_ms)


## One of Petra's backdrop birches (plant.py scatters 12 trees north of the
## village at random) stands in the middle of the stone crossing. Until plant.py
## keeps it off the crossing, move that one tree beside the crossing at load.
const CROSSING := Rect2(-8.0, -63.0, 4.0, 10.0)
const BIRCH_MOVED_TO := Vector3(-10.0, 0.0, -56.6)
var moved_trees := 0

func _clear_crossing() -> void:
	# Index rows from grove.json, as grove.gd does (instance i = row i), rather
	# than reading the MultiMesh back, which the headless test renderer can't.
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/bellhaven/grove.json"))
	for kind in ["HoneyOak", "RiverBirch", "EmberMaple"]:
		var batch := get_node_or_null("../Countryside/" + kind) as MultiMeshInstance3D
		if batch == null:
			continue
		var rows: Array = data.get(kind, [])
		for i in mini(rows.size(), batch.multimesh.instance_count):
			var row: Array = rows[i]
			if CROSSING.has_point(Vector2(row[0], row[2])):
				batch.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, row[4]).scaled(Vector3.ONE * row[3]), BIRCH_MOVED_TO))
				moved_trees += 1


# --- Height ----------------------------------------------------------------

static func _s(a: float, b: float, x: float) -> float:
	## smoothstep that also works with a > b (falls instead of rising).
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## The village's terrace boxes where they end at the seam.
static func seam_profile(x: float) -> float:
	if x > -16.0:
		return 0.0
	if x > -22.0:
		return 1.6
	if x > -28.0:
		return 3.2
	if x > -34.0:
		return 4.8
	return 6.4


## Land before the brook and roads cut into it.
func natural(x: float, z: float) -> float:
	var d := SEAM_Z - z
	var west := 6.4 * _s(-15.0, -36.0, x) + maxf(0.0, -36.0 - x) * 0.3
	var rise := 2.0 * _s(-64.0, -108.0, z) + 13.0 * _s(-108.0, -134.0, z) * _s(10.0, -6.0, x)
	var r := Vector2(x, z).distance_to(KNOLL)
	var knoll := 11.0 * (1.0 - _s(3.0, 18.0, r))
	var h := _smax(west + rise, knoll + rise * 0.5, 2.0)
	var hills := clampf(1.4 * _s(-14.0, -30.0, x) + 1.2 * _s(-92.0, -115.0, z), 0.0, 1.6)
	h += _noise.get_noise_2d(x, z) * hills * 2.0 * (1.0 - _s(LOOKOUT_R + 4.0, LOOKOUT_R, r))
	h += _fine.get_noise_2d(x, z) * 0.22
	# The flat by the crossing, where Petra's trees stand at 0.
	h = lerpf(h, 0.0, _s(-21.0, -16.0, x) * _s(-70.0, -64.0, z))
	# The hall's plateau, level with the top terrace.
	h = lerpf(h, 6.4, _s(-51.0, -47.0, x) * _s(-27.0, -31.0, x) * _s(-67.0, -63.0, z))
	# Meet the terrace boxes at the seam.
	return lerpf(seam_profile(x), h, _s(0.0, 9.0, d))


func height(x: float, z: float) -> float:
	var h := natural(x, z)
	# Brook: a channel whose bed follows the water down to the lake.
	var b := _closest(BROOK, Vector2(x, z))
	if b[0] < 2.4:
		var surface := _sample_profile(BROOK, _brook_profile, b[1])
		var bed := surface - 0.42
		h = minf(h, lerpf(bed, maxf(h, surface + 0.25), _s(0.8, 2.1, b[0])))
	# Roads: cut and fill toward the road's own smoothed profile.
	for path in [[ROAD, _road_profile], [SHORE_ROAD, _shore_profile]]:
		var c := _closest(path[0], Vector2(x, z))
		var w := 1.0 - _s(ROAD_HALF, ROAD_HALF + ROAD_BLEND, c[0])
		if w > 0.0:
			h = lerpf(h, _sample_profile(path[0], path[1], c[1]), w)
	var r := Vector2(x, z).distance_to(LOOKOUT)
	h = lerpf(h, _lookout_y, 1.0 - _s(LOOKOUT_R, LOOKOUT_R + 2.5, r))
	# The beach, faded in north of the seam so the village edge stays level.
	return lerpf(h, minf(h, shore(x)), _s(0.0, 4.0, SEAM_Z - z))


## The beach: never above this line, so the land meets the lake at LAKE_X.
## A gentle strand for the last 6 m, then it leaves the land alone.
static func shore(x: float) -> float:
	if x < LAKE_X - 6.0:
		return WATER_Y + 6.0 * 0.13 + (LAKE_X - 6.0 - x) * 0.9
	if x < LAKE_X:
		return WATER_Y + (LAKE_X - x) * 0.13
	return maxf(WATER_Y - (x - LAKE_X) * 0.22, -3.5)


static func _smax(a: float, b: float, k: float) -> float:
	var hh := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(a, b, hh) + k * hh * (1.0 - hh)


# --- Paths -----------------------------------------------------------------

## [distance, distance along the path] to the nearest point of a polyline.
static func _closest(path: Array, p: Vector2) -> Array:
	var best := INF
	var best_s := 0.0
	var run := 0.0
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var dist := p.distance_to(a + ab * t)
		if dist < best:
			best = dist
			best_s = run + ab.length() * t
		run += ab.length()
	return [best, best_s]


static func _length(path: Array) -> float:
	var total := 0.0
	for i in path.size() - 1:
		total += (path[i + 1] as Vector2).distance_to(path[i])
	return total


static func _point_at(path: Array, s: float) -> Vector2:
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var seg := a.distance_to(b)
		if s <= seg or i == path.size() - 2:
			return a.lerp(b, clampf(s / seg, 0.0, 1.0))
		s -= seg
	return path[-1]


## Heights every metre along a path, smoothed so the road climbs evenly.
func _profile(path: Array, start_y: float, end_y: float) -> PackedFloat32Array:
	var n := int(ceil(_length(path))) + 1
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var p := _point_at(path, float(i))
		out[i] = natural(p.x, p.y)
	for pass_i in 6:
		var copy := out.duplicate()
		for i in n:
			var total := 0.0
			var count := 0
			for j in range(maxi(0, i - 4), mini(n, i + 5)):
				total += copy[j]
				count += 1
			out[i] = total / count
		if start_y > -INF:
			for i in mini(3, n):
				out[i] = lerpf(start_y, out[i], i / 3.0)
	if end_y > -1.0:
		out[n - 1] = end_y
	return out


static func _sample_profile(path: Array, profile: PackedFloat32Array, s: float) -> float:
	var f := clampf(s, 0.0, profile.size() - 1.0)
	var i := int(floor(f))
	return lerpf(profile[i], profile[mini(i + 1, profile.size() - 1)], f - i)


## The brook's water line: below its banks, never flowing uphill, and down
## to the lake's level where it reaches the beach.
func _brook_surface() -> PackedFloat32Array:
	var out := _profile(BROOK, -INF, -1.0)
	var low := INF
	for i in out.size():
		var p := _point_at(BROOK, float(i))
		var v := out[i] - 0.22
		v = minf(v, lerpf(-0.22, WATER_Y + 0.07, _s(-14.0, 0.0, p.x)))
		low = minf(low, v)
		out[i] = low
	return out


# --- Terrain mesh and collision -------------------------------------------

func _build_terrain() -> void:
	var nx := int((X1 - X0) / STEP)
	var nz := int((SEAM_Z - Z1) / STEP)
	var hs := PackedFloat32Array()
	hs.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			hs[j * (nx + 1) + i] = height(X0 + i * STEP, SEAM_Z - j * STEP)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var faces := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = build_seed + 7
	for j in nz:
		for i in nx:
			var p00 := Vector3(X0 + i * STEP, hs[j * (nx + 1) + i], SEAM_Z - j * STEP)
			var p10 := Vector3(p00.x + STEP, hs[j * (nx + 1) + i + 1], p00.z)
			var p01 := Vector3(p00.x, hs[(j + 1) * (nx + 1) + i], p00.z - STEP)
			var p11 := Vector3(p00.x + STEP, hs[(j + 1) * (nx + 1) + i + 1], p00.z - STEP)
			# Split each square along its flatter diagonal, varied a little for the hand-cut look.
			var tris: Array
			if absf(p00.y - p11.y) + rng.randf() * 0.05 < absf(p10.y - p01.y) + rng.randf() * 0.05:
				tris = [[p00, p10, p11], [p00, p11, p01]]
			else:
				tris = [[p00, p10, p01], [p10, p11, p01]]
			for t in tris:
				_add_triangle(t[0], t[1], t[2], verts, normals, colors, faces, rng)
	# Skirt along the seam, so no gap shows beside the terrace boxes.
	for i in nx:
		var a := Vector3(X0 + i * STEP, hs[i], SEAM_Z)
		var b := Vector3(a.x + STEP, hs[i + 1], SEAM_Z)
		var a2 := Vector3(a.x, -1.5, SEAM_Z)
		var b2 := Vector3(b.x, -1.5, SEAM_Z)
		var col := _srgb(GRASS[0])
		for t in [[a, b, b2], [a, b2, a2]]:
			for p in t:
				verts.append(p)
				normals.append(Vector3.BACK)
				colors.append(col)
	terrain_triangles = verts.size() / 3
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var land := MeshInstance3D.new()
	land.name = "Land"
	land.mesh = mesh
	land.material_override = _plain
	add_child(land)
	var body := StaticBody3D.new()
	body.name = "LandCollision"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


func _add_triangle(a: Vector3, b: Vector3, c: Vector3, verts: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, faces: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var n := (b - a).cross(c - a)
	if n.y > 0.0:  # Godot's front faces wind clockwise seen from the front
		var swap := b
		b = c
		c = swap
		n = -n
	var up := -n.normalized()
	var col := _srgb(_ground_colour((a + b + c) / 3.0, up, rng))
	for p in [a, b, c]:
		verts.append(p)
		normals.append(up)
		colors.append(col)
	faces.append(a)
	faces.append(b)
	faces.append(c)


func _ground_colour(p: Vector3, up: Vector3, rng: RandomNumberGenerator) -> String:
	var xz := Vector2(p.x, p.z)
	var dr := minf(_closest(ROAD, xz)[0], _closest(SHORE_ROAD, xz)[0])
	var db: float = _closest(BROOK, xz)[0]
	var steep := 1.0 - up.y
	if p.y < WATER_Y + 0.12 and p.x > 2.0:
		return _pick(BED, rng)
	if db < 1.15 and p.y < _sample_profile(BROOK, _brook_profile, _closest(BROOK, xz)[1]) + 0.1:
		return _pick(BED, rng)
	if p.x > LAKE_X - 3.2 and p.y < 0.2:
		return _pick(PEBBLE, rng)
	if dr < ROAD_HALF - 0.15 or xz.distance_to(LOOKOUT) < LOOKOUT_R - 0.8:
		return _pick(DIRT, rng) if rng.randf() > 0.08 else _pick(PEBBLE, rng)
	if dr < ROAD_HALF + 0.6:
		return _pick(SHOULDER, rng)
	if steep > 0.42:
		return _pick(ROCK, rng)
	if forest_mask(p.x, p.z) > 0.55 and steep < 0.3:
		return _pick(FOREST_FLOOR, rng)
	if _patch.get_noise_2d(p.x, p.z) > 0.28:
		return _pick(MEADOW, rng)
	return _pick(GRASS, rng)


## Where woods grow: up the west hills and along the north ridge, with copses.
func forest_mask(x: float, z: float) -> float:
	var m := maxf(_s(-17.0, -27.0, x), _s(-99.0, -110.0, z))
	m = maxf(m, _s(0.3, 0.55, _patch.get_noise_2d(x * 0.7 + 40.0, z * 0.7)) * _s(-62.0, -70.0, z))
	return m


static func _srgb(hex: String) -> Color:
	return Color(hex).srgb_to_linear()


func _pick(list: Array, rng: RandomNumberGenerator) -> String:
	return list[rng.randi() % list.size()]


# --- Brook water -----------------------------------------------------------

func _build_brook() -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var length := _length(BROOK)
	var s := 0.0
	var prev: Array = []
	while s <= length:
		var p := _point_at(BROOK, s)
		var ahead := _point_at(BROOK, minf(s + 0.5, length)) - _point_at(BROOK, maxf(s - 0.5, 0.0))
		var side := Vector2(-ahead.y, ahead.x).normalized()
		var y := _sample_profile(BROOK, _brook_profile, s)
		var half := 1.05 + 0.25 * sin(s * 0.7)
		var l := Vector3(p.x + side.x * half, y, p.y + side.y * half)
		var r := Vector3(p.x - side.x * half, y, p.y - side.y * half)
		if not prev.is_empty():
			var quad := [prev[0], prev[1], r, l]
			var quv := [Vector2(-1, prev[2]), Vector2(1, prev[2]), Vector2(1, s), Vector2(-1, s)]
			for idx in [0, 2, 1, 0, 3, 2]:  # clockwise seen from above
				verts.append(quad[idx])
				uvs.append(quv[idx])
				normals.append(Vector3.UP)
		prev = [l, r, s]
		s += 0.75
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var water := MeshInstance3D.new()
	water.name = "Brook"
	water.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/bellhaven/outskirts/brook.gdshader")
	water.material_override = mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


# --- Walls, the crossing and the steps --------------------------------------

func _box(body: StaticBody3D, centre: Vector3, size: Vector3, basis := Basis.IDENTITY, label := "") -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(basis, centre)
	if label != "":
		cs.name = label
	body.add_child(cs)


func _build_collision_extras() -> void:
	var body := StaticBody3D.new()
	body.name = "Crossing"
	add_child(body)
	# Petra's stone crossing (Graybox/StoneCrossing) had no collision: give it its deck.
	_box(body, Vector3(-6, 0.6, -58), Vector3(4, 0.5, 10), Basis.IDENTITY, "Deck")
	# Steps up from the lane between the north houses: a smooth ramp under the steps.
	var run := 3.0
	var angle := atan2(BRIDGE_TOP, run)
	var basis := Basis(Vector3.RIGHT, angle)
	var top := Vector3(-5.375, BRIDGE_TOP * 0.5, -51.5)
	_box(body, top - basis.y * 0.15, Vector3(2.75, 0.3, sqrt(run * run + BRIDGE_TOP * BRIDGE_TOP) + 0.05), basis, "StepsRamp")


func _build_bounds() -> void:
	var body := StaticBody3D.new()
	body.name = "Bounds"
	add_child(body)
	# Along the seam west of the village wall, so the terrace tops stay out of reach.
	_box(body, Vector3((X0 - 16.5) * 0.5, 8.0, SEAM_Z - 0.5), Vector3(-16.5 - X0, 22.0, 1.0), Basis.IDENTITY, "Seam")
	_box(body, Vector3(WALK_MIN.x - 0.5, 12.0, (SEAM_Z + WALK_MIN.y) * 0.5), Vector3(1.0, 40.0, SEAM_Z - WALK_MIN.y + 2.0), Basis.IDENTITY, "West")
	_box(body, Vector3((WALK_MIN.x + WALK_MAX.x) * 0.5, 14.0, WALK_MIN.y - 0.5), Vector3(WALK_MAX.x - WALK_MIN.x + 2.0, 44.0, 1.0), Basis.IDENTITY, "North")
	# The lake: the village stops walkers at x 7.4; so does this.
	_box(body, Vector3(WALK_MAX.x + 0.2, 2.0, (SEAM_Z + WALK_MIN.y) * 0.5), Vector3(1.0, 8.0, SEAM_Z - WALK_MIN.y + 2.0), Basis.IDENTITY, "Lake")


# --- Props -----------------------------------------------------------------

func _place_props() -> void:
	var kit := preload("res://assets/bellhaven/outskirts/north_road_kit.glb").instantiate()
	var root := Node3D.new()
	root.name = "Props"
	add_child(root)
	var body := StaticBody3D.new()
	body.name = "PropCollision"
	root.add_child(body)

	var place := func(piece: String, x: float, z: float, yaw_deg: float, s := Vector3.ONE, y := NAN) -> MeshInstance3D:
		var source := kit.get_node_or_null(piece) as MeshInstance3D
		if source == null:
			push_error("north_road_kit.glb has no piece " + piece)
			return null
		var mi := MeshInstance3D.new()
		mi.name = piece.to_pascal_case()
		mi.mesh = source.mesh
		mi.material_override = _plain
		var py := height(x, z) if is_nan(y) else y
		mi.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(s), Vector3(x, py, z))
		root.add_child(mi)
		return mi

	# The way out: steps up to the crossing, and two waystones where the road leaves it.
	place.call("bridge_steps", -5.375, -51.0, 0.0, Vector3(0.72, 1, 1), 0.0)
	for x in [-8.7, -3.3]:
		place.call("waystone", x, -64.6, 180.0 + (12.0 if x < -6 else -12.0))
		_cyl(body, Vector3(x, height(x, -64.6) + 1.15, -64.6), 0.48, 2.3)
	place.call("signpost", -8.6, -71.2, -35.0)
	_cyl(body, Vector3(-8.6, height(-8.6, -71.2) + 1.3, -71.2), 0.14, 2.6)
	place.call("stepping_stones", 2.2, -59.3, 90.0, Vector3.ONE, _sample_profile(BROOK, _brook_profile, _closest(BROOK, Vector2(2.2, -59.3))[1]) - 0.05)
	# Fence along the outside of the climb, where the slope falls away from the knoll.
	for s_f in [29.0, 32.3, 35.6, 41.5, 44.8]:
		var p := _point_at(ROAD, s_f)
		var tangent := (_point_at(ROAD, s_f + 0.5) - _point_at(ROAD, s_f - 0.5)).normalized()
		var out := Vector2(-tangent.y, tangent.x)
		if out.dot(p - KNOLL) < 0.0:
			out = -out
		var at := p + out * (ROAD_HALF + 0.7)
		var yaw := atan2(-tangent.y, tangent.x)
		place.call("rail_fence", at.x, at.y, rad_to_deg(yaw), Vector3.ONE, height(at.x, at.y) - 0.05)
		_box(body, Vector3(at.x, height(at.x, at.y) + 0.6, at.y), Vector3(3.2, 1.2, 0.18), Basis(Vector3.UP, yaw))
	# The lookout: bench facing the town, travellers' cairn beside it.
	var view := (VIEW_TARGET - LOOKOUT).normalized()
	var bench := LOOKOUT + view * 2.4
	var face := rad_to_deg(atan2(view.x, view.y))
	place.call("lookout_bench", bench.x, bench.y, face + 180.0, Vector3.ONE, _lookout_y)
	_box(body, Vector3(bench.x, _lookout_y + 0.25, bench.y), Vector3(2.1, 0.5, 0.45), Basis(Vector3.UP, deg_to_rad(face + 180.0)))
	var cairn := LOOKOUT + Vector2(view.y, -view.x) * 2.9
	place.call("cairn", cairn.x, cairn.y, 20.0, Vector3.ONE, _lookout_y - 0.05)
	_cyl(body, Vector3(cairn.x, _lookout_y + 0.55, cairn.y), 0.5, 1.1)
	# The beach: a net drying, Petra's skiff hauled up, stones at the waterline.
	place.call("drying_rack", 5.0, -84.2, 8.0)
	_box(body, Vector3(5.0, height(5.0, -84.2) + 0.9, -84.2), Vector3(2.9, 1.8, 1.2), Basis(Vector3.UP, deg_to_rad(8.0)))
	var grove := preload("res://assets/bellhaven/grove.glb").instantiate()
	var skiff_src := grove.get_node_or_null("Skiff") as MeshInstance3D
	if skiff_src:
		var skiff := MeshInstance3D.new()
		skiff.name = "BeachedSkiff"
		skiff.mesh = skiff_src.mesh
		var mat := ShaderMaterial.new()
		mat.shader = _leaf_shader
		skiff.material_override = mat
		var sp := Vector3(6.2, height(6.2, -76.6) + 0.12, -76.6)
		skiff.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-62.0)) * Basis(Vector3.FORWARD, deg_to_rad(6.0)), sp)
		root.add_child(skiff)
		var aabb := skiff_src.mesh.get_aabb()
		_box(body, sp + Vector3(0, aabb.size.y * 0.4, 0), Vector3(aabb.size.x * 0.9, aabb.size.y * 0.8, aabb.size.z * 0.9), Basis(Vector3.UP, deg_to_rad(-62.0)))
	grove.free()
	place.call("fallen_log", -20.5, -80.5, 28.0)
	var log_basis := Basis(Vector3.UP, deg_to_rad(28.0)) * Basis(Vector3.BACK, PI / 2)
	_capsule(body, Vector3(-20.5, height(-20.5, -80.5) + 0.32, -80.5), 0.3, 4.2, log_basis)
	# Boulders: by the waystones, on the hill, at the waterline and around the lookout.
	var stones := [["boulder_c", -36.0, -84.0, 30.0], ["boulder_a", -11.5, -66.5, 110.0], ["boulder_b", 6.8, -88.5, 10.0],
		["boulder_a", 6.2, -70.5, 200.0], ["boulder_b", -31.5, -94.5, 75.0], ["boulder_c", -22.0, -108.5, 160.0],
		["boulder_a", -45.0, -96.0, 250.0], ["boulder_b", -2.0, -88.0, 300.0], ["boulder_c", -52.0, -64.5, 15.0],
		["boulder_a", -24.0, -73.0, 95.0], ["boulder_b", -10.5, -95.0, 40.0], ["boulder_a", 1.0, -103.0, 140.0]]
	var radius := {"boulder_a": 0.9, "boulder_b": 0.58, "boulder_c": 1.45}
	for b in stones:
		var bx: float = b[1]
		var bz: float = b[2]
		place.call(b[0], bx, bz, b[3], Vector3.ONE, height(bx, bz) - 0.12)
		_cyl(body, Vector3(bx, height(bx, bz) + 0.3, bz), radius[b[0]], 1.2)
	kit.free()


func _cyl(body: StaticBody3D, centre: Vector3, r: float, h: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = centre
	body.add_child(cs)


func _capsule(body: StaticBody3D, centre: Vector3, r: float, h: float, basis: Basis) -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = r
	shape.height = h
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(basis, centre)
	body.add_child(cs)


# --- Vegetation ------------------------------------------------------------

func _build_vegetation() -> void:
	var library := preload("res://assets/bellhaven/grove.glb").instantiate()
	var placed := {}  # plant type -> Array[Transform3D]
	var trunks := []  # [position, radius]
	var rng := RandomNumberGenerator.new()
	rng.seed = build_seed + 31
	var existing := _existing_trees()
	var add := func(kind: String, x: float, z: float, s: float, sink := 0.04) -> void:
		var y := height(x, z) - sink
		if not placed.has(kind):
			placed[kind] = []
		placed[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, y, z)))

	# Trees: a jittered grid thinned by the forest mask. Kept off paths, the
	# brook, the lookout and its view, the hall, and Petra's own trees.
	var view_dir := (VIEW_TARGET - LOOKOUT).normalized()
	for pass_i in 2:
		var inside := pass_i == 0
		var spacing := 5.2 if inside else 6.5
		var z := SEAM_Z - 6.0
		while z > Z1 + 2.0:
			var x := X0 + 2.0
			while x < 6.0:
				var px := x + rng.randf_range(-1.8, 1.8)
				var pz := z + rng.randf_range(-1.8, 1.8)
				x += spacing
				var walkable := px > WALK_MIN.x and pz > WALK_MIN.y
				if walkable != inside:
					continue
				if rng.randf() > forest_mask(px, pz) * (0.78 if inside else 0.7):
					continue
				if not _tree_ok(px, pz, existing, view_dir):
					continue
				var roll := rng.randf()
				var kind := "HoneyOak" if roll < 0.45 else ("EmberMaple" if roll < 0.85 else "RiverBirch")
				var s := rng.randf_range(0.85, 1.45)
				add.call(kind, px, pz, s, 0.05)
				existing.append(Vector2(px, pz))
				if inside:
					trunks.append([Vector3(px, height(px, pz), pz), (0.19 if kind == "RiverBirch" else 0.33) * s])
			z -= spacing
	# Birches along the brook's banks.
	var length := _length(BROOK)
	var s_b := 4.0
	while s_b < length - 18.0:
		var p := _point_at(BROOK, s_b)
		var ahead := _point_at(BROOK, s_b + 1.0) - p
		var side := Vector2(-ahead.y, ahead.x).normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
		var q := p + side * rng.randf_range(2.9, 4.0)
		if rng.randf() < 0.7 and _tree_ok(q.x, q.y, existing, view_dir, true):
			var sc := rng.randf_range(0.85, 1.3)
			add.call("RiverBirch", q.x, q.y, sc, 0.05)
			existing.append(q)
			trunks.append([Vector3(q.x, height(q.x, q.y), q.y), 0.19 * sc])
		s_b += rng.randf_range(6.0, 10.0)
	tree_count = 0
	for kind in ["HoneyOak", "EmberMaple", "RiverBirch"]:
		tree_count += placed.get(kind, []).size()

	# Ground cover, scattered by rules: off the road and the water, thicker at
	# edges, flowers in the meadows, leaf litter under the woods.
	for i in 2600:
		var x := rng.randf_range(WALK_MIN.x - 6.0, WALK_MAX.x)
		var z := rng.randf_range(WALK_MIN.y - 8.0, SEAM_Z - 1.0)
		var xz := Vector2(x, z)
		var dr := minf(_closest(ROAD, xz)[0], _closest(SHORE_ROAD, xz)[0])
		var db: float = _closest(BROOK, xz)[0]
		var h := height(x, z)
		if dr < ROAD_HALF + 0.25 or xz.distance_to(LOOKOUT) < LOOKOUT_R - 0.5 or h < WATER_Y + 0.15:
			continue
		if _slope(x, z) > 0.75:
			continue
		var forest := forest_mask(x, z)
		var edge := 1.0 - _s(ROAD_HALF + 0.3, ROAD_HALF + 4.0, dr)
		if db < 1.35:
			continue
		if db < 2.2 and rng.randf() < 0.55:
			add.call("Rush" if rng.randf() < 0.6 else "Bank", x, z, rng.randf_range(0.7, 1.1), 0.1)
			continue
		if forest > 0.55 and rng.randf() < 0.45:
			add.call("Litter", x, z, rng.randf_range(0.6, 1.1), -0.05)
			continue
		var meadow := _patch.get_noise_2d(x, z) > 0.2
		if meadow and forest < 0.5 and rng.randf() < 0.16:
			add.call("Chimecup", x, z, rng.randf_range(0.5, 1.1), 0.0)
			continue
		if rng.randf() < 0.42 + 0.45 * edge:
			add.call("Sedge", x, z, rng.randf_range(0.35, 1.2), 0.02)
	# The beach: rushes and banks at the waterline.
	for i in 90:
		var z := rng.randf_range(-62.0, WALK_MIN.y + 2.0)
		var x := rng.randf_range(LAKE_X - 1.6, LAKE_X - 0.1)
		if _closest(SHORE_ROAD, Vector2(x, z))[0] < ROAD_HALF + 1.0:
			continue
		if rng.randf() < 0.65:
			add.call("Rush", x, z, rng.randf_range(0.75, 1.1), 0.12)
		else:
			add.call("Bank", x - 0.6, z, rng.randf_range(0.5, 1.4), 0.12)

	plant_count = 0
	for kind in placed:
		plant_count += placed[kind].size()
	_make_cells(library, placed)
	_make_trunks(trunks + _existing_trunks())
	library.free()


func _tree_ok(x: float, z: float, existing: Array, view_dir: Vector2, by_brook := false) -> bool:
	var p := Vector2(x, z)
	if SEAM_Z - z < 4.0:
		return false
	if minf(_closest(ROAD, p)[0], _closest(SHORE_ROAD, p)[0]) < ROAD_HALF + 2.0:
		return false
	if _closest(BROOK, p)[0] < (2.7 if by_brook else 3.0):
		return false
	if p.distance_to(LOOKOUT) < LOOKOUT_R + 5.0 or x > LAKE_X - 3.5:
		return false
	if x > -52.0 and x < -26.0 and z > -67.5:  # the hall and its plateau
		return false
	var to := p - LOOKOUT
	if to.length() < 46.0 and to.normalized().dot(view_dir) > cos(deg_to_rad(34.0)):
		return false  # keep the lookout's view of the town open
	for e: Vector2 in existing:
		if e.distance_to(p) < 4.0:
			return false
	return _slope(x, z) < 0.9


func _slope(x: float, z: float) -> float:
	var dx := height(x + 0.5, z) - height(x - 0.5, z)
	var dz := height(x, z + 0.5) - height(x, z - 0.5)
	return Vector2(dx, dz).length()


## Petra's trees that stand in this region (grove.json, north of the seam).
func _existing_trees() -> Array:
	var out := []
	for t in _grove_trees():
		out.append(Vector2(t[0].x, t[0].z))
	return out


func _grove_trees() -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/bellhaven/grove.json"))
	var out := []
	for id in ["HoneyOak", "RiverBirch", "EmberMaple"]:
		for row: Array in data.get(id, []):
			var pos := Vector3(row[0], row[1], row[2])
			if CROSSING.has_point(Vector2(pos.x, pos.z)):
				pos = BIRCH_MOVED_TO
			if pos.z < SEAM_Z + 1.0 and pos.x > WALK_MIN.x and pos.x < WALK_MAX.x and pos.z > WALK_MIN.y:
				out.append([pos, (0.19 if id == "RiverBirch" else 0.33) * float(row[3])])
	return out


## grove.gd gives trunks only to trees inside the old village edge; these
## stand in the new walkable land, so they need theirs (same size as grove.gd's).
func _existing_trunks() -> Array:
	return _grove_trees()


func _make_trunks(trunks: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Trunks"
	add_child(body)
	for t in trunks:
		var pos: Vector3 = t[0]
		_cyl(body, pos + Vector3.UP * 1.8, t[1], 3.6)


## One MultiMesh per plant type per 32 m cell, with Petra's material settings.
func _make_cells(library: Node, placed: Dictionary) -> void:
	var holder := Node3D.new()
	holder.name = "Plants"
	add_child(holder)
	for kind: String in placed:
		var source := library.get_node_or_null(kind) as MeshInstance3D
		if source == null:
			continue
		var tree := kind in ["HoneyOak", "RiverBirch", "EmberMaple"]
		var mat := ShaderMaterial.new()
		mat.shader = _leaf_shader
		if tree or kind in ["Sedge", "Chimecup", "Rush"]:
			mat.set_shader_parameter("amount", 0.075 if tree else 0.042)
			mat.set_shader_parameter("height", 6.0 if tree else 0.47)
		var cells := {}
		for xf: Transform3D in placed[kind]:
			var key := Vector2i(int(floor(xf.origin.x / CELL)), int(floor(xf.origin.z / CELL)))
			if not cells.has(key):
				cells[key] = []
			cells[key].append(xf)
		for key: Vector2i in cells:
			var list: Array = cells[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = source.mesh
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i])
			var batch := MultiMeshInstance3D.new()
			batch.name = "%s_%d_%d" % [kind, key.x, key.y]
			batch.multimesh = mm
			batch.material_override = mat
			if kind in ["Sedge", "Litter"]:
				batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(batch)
			plant_batches.append(batch)
