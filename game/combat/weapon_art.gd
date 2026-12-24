## The weapons to look at: modelled here in code, painted with the townspeople's
## prop sheet so they sit in the same light. The grip is at the origin, the
## blade runs along +y and its leading edge faces -z, the way the knuckles face.
class_name WeaponArt
extends RefCounted

## Pattern cells on the prop sheet, see pipeline/blender/characters/kit/props.py.
const PATTERNS := ["wood", "metal", "weave", "straw", "wicker", "crust", "paper", "plain"]
const CELLS := 5.0
const STEEL := Color("aeb2b8")
const EDGE := Color("d6d8da")
const DARK := Color("4c4e58")
const BRASS := Color("c9a45a")
const LEATHER := Color("5e3a2a")
const CRIMSON := Color("8e2c34")
const TEAL := Color("2f6a70")
const ASH := Color("9a7648")
const OAK := Color("7a5636")

## Metres along the weapon that a trail follows: from, to.
const TRAIL := {"dagger": Vector2(0.10, 0.36), "longsword": Vector2(0.30, 1.00), "spear": Vector2(1.10, 1.46), "staff": Vector2(0.70, 1.15)}  # also: the ids drawn in this file

## What to draw for a family when nobody says which weapon it is.
const PLAIN := {"shortsword": "watch_shortsword", "sabre": "caravan_scimitar", "rapier": "council_rapier", "greatsword": "ploughshare", "axe": "shore_axe", "greataxe": "timber_greataxe",
	"mace": "gate_mace", "club": "driftwood_club", "warhammer": "long_sledge", "halberd": "watch_halberd", "glaive": "river_glaive", "scythe": "harvest_scythe", "knuckles": "dockers_bands",
	"catalyst": "willow_crook", "wand": "hazel_wand", "bow": "ash_shortbow", "crossbow": "hunting_crossbow", "shield": "board_shield"}

static var _made := {}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _c := PackedColorArray()
var _tint := PackedInt32Array()
## Where a bow's string is tied.
var _tips := PackedVector3Array()


static func mesh(id: String) -> ArrayMesh:
	id = PLAIN.get(id, id)
	if not _made.has(id):
		var art: WeaponArt = WeaponArt.new() if TRAIL.has(id) else WeaponShapes.new()
		if not art.has_method("_" + id):
			push_error("WeaponArt: nothing is drawn for '%s'" % id)
			return null
		art.call("_" + id)
		_made[id] = art._finish()
	return _made[id]


## Metres along a weapon that its trail follows, from its own length.
static func trail_of(id: String) -> Vector2:
	if TRAIL.has(id):
		return TRAIL[id]
	var top := mesh(id).get_aabb().end.y
	return Vector2(top * 0.62 if top > 0.6 else top * 0.35, top)


## Where a hand holds things, in the hand bone's own space. Works on any
## skeleton with the usual bone names: y to the thumb, -z along the fingers.
static func grip(skeleton: Skeleton3D, side: String, to_figure := Basis.IDENTITY) -> Transform3D:
	var at := func(bone: String) -> Vector3: return to_figure * skeleton.get_bone_global_rest(skeleton.find_bone(bone + "_" + side)).origin
	var g := grip_of(at.call("hand"), at.call("middle_01"), at.call("index_01"), at.call("pinky_01"), side)
	var here := Transform3D(to_figure) * skeleton.get_bone_global_rest(skeleton.find_bone("hand_" + side))
	return here.affine_inverse() * g


static func grip_of(hand: Vector3, middle: Vector3, index: Vector3, pinky: Vector3, side: String) -> Transform3D:
	var along := (middle - hand).normalized()
	var thumb := index - pinky
	thumb = (thumb - along * thumb.dot(along)).normalized()
	var across := along.cross(thumb)  # to the figure's right, whichever hand it is
	var palm := across * (-1.0 if side == "r" else 1.0)
	var size := (middle - hand).length()
	return Transform3D(Basis(across, thumb, -along), hand + along * size * 1.02 + palm * size * 0.26)


# --- The weapons ------------------------------------------------------------------------

func _dagger() -> void:
	_grip_wrap(-0.055, 0.055, 0.0125, LEATHER)
	_ball(Vector3(0, -0.068, 0), 0.017, BRASS)
	_guard(0.062, 0.085, 0.011, BRASS)
	_blade([[0.066, 0.019, 0.0050], [0.11, 0.021, 0.0050], [0.21, 0.018, 0.0045], [0.30, 0.011, 0.0032], [0.355, 0.0008, 0.0006]], 0.0)


func _longsword() -> void:
	_grip_wrap(-0.225, 0.060, 0.0145, CRIMSON)
	for y in [-0.225, -0.085, 0.060]:
		_ring(y, 0.0175, 0.010, BRASS)
	# A sunburst pommel, after Liora's brooch.
	_ball(Vector3(0, -0.262, 0), 0.026, BRASS)
	for i in 8:
		var a := TAU * i / 8.0
		_spike(Vector3(0, -0.262, 0), Vector3(0, sin(a), cos(a)), 0.042, 0.007, BRASS)
	_guard(0.072, 0.225, 0.014, BRASS)
	_blade([[0.080, 0.026, 0.0062], [0.16, 0.0255, 0.0062], [0.45, 0.0235, 0.0056], [0.72, 0.0205, 0.0048], [0.90, 0.0165, 0.0040], [0.985, 0.0008, 0.0006]], 0.62)


func _spear() -> void:
	_rod(-0.78, 1.10, 0.0145, 0.0130, "wood", ASH, 0.0)
	_rod(-0.84, -0.76, 0.006, 0.0175, "metal", DARK, 1.0)
	for y in [-0.12, 0.02, 0.34, 0.48]:
		_rod(y, y + 0.055, 0.0165, 0.0165, "weave", TEAL, 0.0)
	_rod(1.02, 1.13, 0.0165, 0.0150, "weave", CRIMSON, 0.0)
	_rod(1.10, 1.20, 0.0185, 0.0110, "metal", DARK, 1.0)
	_guard(1.165, 0.080, 0.007, DARK)
	_blade([[1.18, 0.012, 0.0070], [1.23, 0.030, 0.0065], [1.29, 0.033, 0.0060], [1.38, 0.021, 0.0045], [1.465, 0.0008, 0.0006]], 0.0)


func _staff() -> void:
	_rod(-0.66, 0.40, 0.0150, 0.0160, "wood", OAK, 0.0)
	_rod(0.40, 1.10, 0.0160, 0.0145, "wood", OAK, 0.0)
	for side in [[-0.68, -0.56], [1.02, 1.14]]:
		_rod(side[0], side[1], 0.0195, 0.0195, "metal", BRASS, 1.0)
		_ball(Vector3(0, side[0] if side[0] < 0 else side[1], 0), 0.0195, BRASS)
	for y in [-0.10, 0.36]:
		_rod(y, y + 0.17, 0.0178, 0.0178, "weave", CRIMSON, 0.0)
		_ring(y, 0.0190, 0.008, BRASS)
		_ring(y + 0.17, 0.0190, 0.008, BRASS)


# --- Pieces ------------------------------------------------------------------------------

func _grip_wrap(from: float, to: float, r: float, colour: Color) -> void:
	# Cord over leather: a little thicker and thinner along its length.
	var steps := maxi(4, int((to - from) / 0.012))
	var rows: Array[Vector2] = []
	for i in steps + 1:
		rows.append(Vector2(lerpf(from, to, float(i) / steps), r * (1.0 if i % 2 == 0 else 1.13)))
	_lathe(rows, 8, "weave", colour, 0.0, 0.85)


func _rod(from: float, to: float, r0: float, r1: float, pattern: String, colour: Color, metal: float) -> void:
	var rows: Array[Vector2] = [Vector2(from, 0.0005), Vector2(from, r0), Vector2(to, r1), Vector2(to, 0.0005)]
	_lathe(rows, 9, pattern, colour, metal)


func _ring(y: float, r: float, height: float, colour: Color) -> void:
	_lathe([Vector2(y - height * 0.5, r * 0.8), Vector2(y - height * 0.25, r), Vector2(y + height * 0.25, r), Vector2(y + height * 0.5, r * 0.8)] as Array[Vector2], 10, "metal", colour, 1.0)


func _ball(at: Vector3, r: float, colour: Color) -> void:
	var rows: Array[Vector2] = []
	for i in 7:
		var a := lerpf(-PI / 2, PI / 2, i / 6.0)
		rows.append(Vector2(at.y + sin(a) * r, maxf(cos(a) * r, 0.0005)))
	_lathe(rows, 10, "metal", colour, 1.0)


## A bar across the grip in the plane of the edge, thicker at its ends.
func _guard(y: float, width: float, r: float, colour: Color) -> void:
	var half := width * 0.5
	var rows: Array[Vector2] = [Vector2(-half, 0.0005), Vector2(-half, r * 1.05), Vector2(-half * 0.86, r * 1.15), Vector2(-half * 0.74, r * 0.62), Vector2(0, r),
		Vector2(half * 0.74, r * 0.62), Vector2(half * 0.86, r * 1.15), Vector2(half, r * 1.05), Vector2(half, 0.0005)]
	_lathe(rows, 7, "metal", colour, 1.0, 1.0, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, y, 0)))


func _spike(at: Vector3, way: Vector3, length: float, r: float, colour: Color) -> void:
	var turn := Basis(Quaternion(Vector3.UP, way)) if way.y > -0.999 else Basis(Vector3.RIGHT, PI)
	_lathe([Vector2(0, r), Vector2(length, 0.0005)] as Array[Vector2], 5, "metal", colour, 1.0, 1.0, Transform3D(turn, at))


## Rows of (height, radius) spun round y.
func _lathe(rows: Array[Vector2], sides: int, pattern: String, colour: Color, metal: float, shade := 1.0, xf := Transform3D.IDENTITY) -> void:
	for i in rows.size() - 1:
		var a := rows[i]
		var b := rows[i + 1]
		var slope := Vector2(b.y - a.y, b.x - a.x).normalized()
		for j in sides:
			var quad := []
			for corner in [[a, j], [b, j], [b, j + 1], [a, j + 1]]:
				var t: float = TAU * corner[1] / sides
				var out := Vector3(cos(t), 0, sin(t))
				quad.append([xf * Vector3(out.x * corner[0].y, corner[0].x, out.z * corner[0].y),
					xf.basis * (out * slope.y - Vector3.UP * slope.x).normalized(),
					Vector2(float(corner[1]) / sides, float(i + (1 if corner[0] == b else 0)) / (rows.size() - 1))])
			_quad(quad, pattern, colour, metal, shade if i % 2 == 0 else 1.0)


## Sections of [height, half width, half thickness]: a diamond with bright
## edges, and a hollow down the middle for the given share of its length.
## A fourth number moves the middle of a section, for blades that wander.
func _blade(rows: Array, hollow: float, steel := STEEL, bright := EDGE, xf := Transform3D.IDENTITY) -> void:
	var top: float = rows[-1][0]
	var base: float = rows[0][0]
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for face in [1.0, -1.0]:
			for edge in [1.0, -1.0]:
				# From the ridge out to the bevel, then the bevel to the edge.
				var bands := [[0.0, 0.62, 1.0, 0.72, steel], [0.62, 1.0, 0.72, 0.0, bright]]
				for band: Array in bands:
					var in_hollow: bool = band[0] == 0.0 and (b[0] - base) / (top - base) <= hollow + 0.12
					var deep := 0.45 if in_hollow else 1.0
					var p := func(row: Array, w: float, th: float) -> Vector3: return xf * Vector3(face * row[2] * th, row[0], edge * row[1] * w + (row[3] if row.size() > 3 else 0.0))
					var pts := [p.call(a, band[0], band[2] * deep if band[0] == 0.0 else band[2]), p.call(b, band[0], band[2] * deep if band[0] == 0.0 else band[2]), p.call(b, band[1], band[3]), p.call(a, band[1], band[3])]
					var normal: Vector3 = ((pts[1] - pts[0]) as Vector3).cross(pts[3] - pts[0])
					if normal.length() < 1e-9:
						normal = ((pts[2] - pts[1]) as Vector3).cross(pts[3] - pts[1])
					normal = normal.normalized()
					if normal.dot(xf.basis.x) * face < 0.0:
						normal = -normal
					var quad := []
					# One brushing from guard to point, not one for every section.
					var va: float = (a[0] - base) / (top - base)
					var vb: float = (b[0] - base) / (top - base)
					var uv := [Vector2(band[0], va), Vector2(band[0], vb), Vector2(band[1], vb), Vector2(band[1], va)]
					for k in 4:
						quad.append([pts[k], normal, uv[k]])
					_quad(quad, "metal", (band[4] as Color).darkened(0.35) if in_hollow else band[4], 1.0, 1.0)


## A blade with one edge. Sections of [height, back, edge, half thickness]; back
## and edge are places across it, the edge toward -z.
func _fang(rows: Array, steel := STEEL, bright := EDGE, xf := Transform3D.IDENTITY) -> void:
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var v := [float(i) / (rows.size() - 1), float(i + 1) / (rows.size() - 1)]
		var spine := func(row: Array, x: float) -> Vector3: return xf * Vector3(x * row[3], row[0], row[1])
		var mid := func(row: Array, x: float) -> Vector3: return xf * Vector3(x * row[3] * 0.85, row[0], lerpf(row[1], row[2], 0.60))
		var rim := func(row: Array) -> Vector3: return xf * Vector3(0, row[0], row[2])
		for x in [1.0, -1.0]:
			_face([spine.call(a, x), spine.call(b, x), mid.call(b, x), mid.call(a, x)], xf.basis.x * x, "metal", steel, 1.0, 1.0, v)
			_face([mid.call(a, x), mid.call(b, x), rim.call(b), rim.call(a)], xf.basis.x * x, "metal", bright, 1.0, 1.0, v)
		_face([spine.call(a, 1.0), spine.call(b, 1.0), spine.call(b, -1.0), spine.call(a, -1.0)], xf.basis.z, "metal", steel.darkened(0.25), 1.0, 1.0, v)


## Four corners with the normal they make, turned toward `out`.
func _face(p: Array, out: Vector3, pattern: String, colour: Color, metal: float, shade := 1.0, v := [0.0, 1.0]) -> void:
	var normal: Vector3 = ((p[1] - p[0]) as Vector3).cross(p[3] - p[0]) + ((p[2] - p[1]) as Vector3).cross(p[3] - p[2])
	if normal.length() < 1e-10:
		return
	normal = normal.normalized()
	if normal.dot(out) < 0.0:
		normal = -normal
	_quad([[p[0], normal, Vector2(0, v[0])], [p[1], normal, Vector2(0, v[1])], [p[2], normal, Vector2(1, v[1])], [p[3], normal, Vector2(1, v[0])]], pattern, colour, metal, shade)


## A flat piece cut from sheet: points are (z, y). Those listed in `sharp` thin
## to an edge `bevel` metres wide.
func _plate(points: PackedVector2Array, half: float, sharp: Array, bevel: float, colour := STEEL, bright := EDGE, pattern := "metal", metal := 1.0, xf := Transform3D.IDENTITY) -> void:
	var n := points.size()
	if Geometry2D.is_polygon_clockwise(points):
		var turned := points.duplicate()
		turned.reverse()
		points = turned
		sharp = sharp.map(func(i: int) -> int: return n - 1 - i)
	var middle := Vector2.ZERO
	for p in points:
		middle += p / n
	var inner := PackedVector2Array()
	for i in n:
		var p := points[i]
		if i in sharp:
			var along := (points[(i + 1) % n] - points[i - 1]).normalized()
			var into := along.orthogonal()
			if Geometry2D.is_point_in_polygon(p - into * bevel * 0.3, points):
				into = -into
			p += into * bevel
		inner.append(p)
	var at := func(p: Vector2, x: float) -> Vector3: return xf * Vector3(x, p.y, p.x)
	var tris := Geometry2D.triangulate_polygon(inner)
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	for side in [1.0, -1.0]:
		for i in range(0, tris.size(), 3):
			var q := []
			for k: int in [0, 1, 2, 2]:
				var p := inner[tris[i + k]]
				q.append([at.call(p, half * side), (xf.basis.x * side).normalized(), (p - box.position) / box.size])
			_quad(q, pattern, colour, metal, 1.0)
		for i in n:
			var j := (i + 1) % n
			if i in sharp or j in sharp:
				var oi := 0.0 if i in sharp else half
				var oj := 0.0 if j in sharp else half
				_face([at.call(inner[i], half * side), at.call(inner[j], half * side), at.call(points[j], oj * side), at.call(points[i], oi * side)], xf.basis.x * side, pattern, bright, metal)
	for i in n:
		var j := (i + 1) % n
		var a := 0.0 if i in sharp else half
		var b := 0.0 if j in sharp else half
		if a + b > 0.0:
			var out := (points[i] + points[j]) * 0.5 - middle
			_face([at.call(points[i], -a), at.call(points[j], -b), at.call(points[j], b), at.call(points[i], a)], xf.basis * Vector3(0, out.y, out.x), pattern, colour.darkened(0.2), metal)


## A round bar bent along points, each with its own radius.
func _tube(points: PackedVector3Array, radii: PackedFloat32Array, sides: int, pattern: String, colour: Color, metal: float, flat_ := 1.0) -> void:
	var rings := []
	var side := Vector3.RIGHT
	for i in points.size():
		var way := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		side = (side - way * side.dot(way)).normalized()
		var up := way.cross(side)
		var ring := []
		for j in sides:
			var t := TAU * j / sides
			ring.append([points[i] + (side * cos(t) * flat_ + up * sin(t)) * radii[i], (side * cos(t) + up * sin(t) * flat_).normalized()])
		rings.append(ring)
	for i in points.size() - 1:
		for j in sides:
			var k := (j + 1) % sides
			var q := []
			for c: Array in [[i, j, 0.0], [i + 1, j, 0.0], [i + 1, k, 1.0], [i, k, 1.0]]:
				q.append([rings[c[0]][c[1]][0], rings[c[0]][c[1]][1], Vector2((j + c[2]) / sides, float(c[0]) / (points.size() - 1))])
			_quad(q, pattern, colour, metal, 1.0)
	for end: Array in [[0, -1.0], [points.size() - 1, 1.0]]:
		var way := (points[end[0]] - points[end[0] - int(end[1])]).normalized()
		for j in range(1, sides - 1):
			var ring: Array = rings[end[0]]
			_face([ring[0][0], ring[j][0], ring[j + 1][0], ring[j + 1][0]], way, pattern, colour, metal, 0.9)


## A cut stone or crystal: a six-sided spindle.
func _gem(at: Vector3, r: float, up: float, down: float, colour: Color, way := Vector3.UP) -> void:
	var turn := Basis(Quaternion(Vector3.UP, way)) if way.y > -0.999 else Basis(Vector3.RIGHT, PI)
	var xf := Transform3D(turn, at)
	for j in 6:
		var a := Vector3(cos(TAU * j / 6.0), 0, sin(TAU * j / 6.0))
		var b := Vector3(cos(TAU * (j + 1) / 6.0), 0, sin(TAU * (j + 1) / 6.0))
		var out := xf.basis * (a + b)
		var tone := colour.lightened([0.22, 0.0, 0.10][j % 3])
		_face([xf * (a * r + Vector3.UP * up * 0.35), xf * (b * r + Vector3.UP * up * 0.35), xf * (Vector3.UP * up), xf * (Vector3.UP * up)], out + way, "plain", tone, 0.55)
		_face([xf * (a * r * 0.86 - Vector3.UP * down * 0.5), xf * (b * r * 0.86 - Vector3.UP * down * 0.5), xf * (b * r + Vector3.UP * up * 0.35), xf * (a * r + Vector3.UP * up * 0.35)], out, "plain", tone.darkened(0.12), 0.55)
		_face([xf * (a * r * 0.86 - Vector3.UP * down * 0.5), xf * (b * r * 0.86 - Vector3.UP * down * 0.5), xf * (-Vector3.UP * down), xf * (-Vector3.UP * down)], out - way, "plain", tone.darkened(0.25), 0.55)


## A shield face: rings from the middle out to an outline of (z, y) points,
## bowed by `deep`, strapped to a left hand (its face toward -x). `paint` takes
## (share of the way out, angle 0..1, place) and returns a colour.
func _board(outline: PackedVector2Array, deep: float, pattern: String, metal: float, paint: Callable, rim: Color) -> void:
	var n := outline.size()
	const RINGS := 5
	var spot := func(k: int, i: int, back: float) -> Vector3:
		var u := float(k) / RINGS
		var p := outline[posmod(i, n)] * u
		return Vector3(-0.050 - deep * (1.0 - u * u) + back, p.y, p.x)
	for k in RINGS:
		for i in n:
			for back in [0.0, 0.012]:
				var p := [spot.call(k, i, back), spot.call(k + 1, i, back), spot.call(k + 1, i + 1, back), spot.call(k, i + 1, back)]
				var colour: Color = paint.call((k + 0.5) / RINGS, (i + 0.5) / n, (outline[i] + outline[(i + 1) % n]) * 0.5 * (k + 0.5) / RINGS) if back == 0.0 else Color("5a4030")
				var normal := Vector3((-1.0 if back == 0.0 else 1.0) * 0.12, 0, 0)
				var q := []
				for c: Array in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i + 1]]:
					var place: Vector3 = spot.call(c[0], c[1], back)
					var bulge := Vector3(-0.35, place.y * deep * 2.0, place.z * deep * 2.0) if back == 0.0 else Vector3(1, 0, 0)
					q.append([place, bulge.normalized() if deep > 0.0 else normal.normalized(), Vector2(place.z, place.y) * 1.6 + Vector2(0.5, 0.5)])
				for c: Array in q:
					c[2] = (c[2] as Vector2).clamp(Vector2.ZERO, Vector2.ONE)
				_quad(q, pattern if back == 0.0 else "wood", colour, metal if back == 0.0 else 0.0, 1.0)
	var loop := PackedVector3Array()
	for i in n + 1:
		loop.append(spot.call(RINGS, i, 0.006))
	var thick := PackedFloat32Array()
	thick.resize(n + 1)
	thick.fill(0.011)
	_tube(loop, thick, 6, "metal", rim, 1.0)
	# The bar the hand closes on.
	_tube(PackedVector3Array([Vector3(-0.03, -0.09, 0), Vector3(0, -0.05, 0), Vector3(0, 0.05, 0), Vector3(-0.03, 0.09, 0)]), PackedFloat32Array([0.010, 0.012, 0.012, 0.010]), 7, "weave", LEATHER, 0.0)


func _quad(q: Array, pattern: String, colour: Color, metal: float, shade: float) -> void:
	var cell := PATTERNS.find(pattern) * 3
	var corner := Vector2(cell % int(CELLS), cell / int(CELLS)) / CELLS
	# Godot draws clockwise faces: put the corners in the order their normal wants.
	var way: Vector3 = ((q[1][0] - q[0][0]) as Vector3).cross(q[2][0] - q[0][0]) + ((q[2][0] - q[0][0]) as Vector3).cross(q[3][0] - q[0][0])
	var order := [0, 1, 2, 0, 2, 3] if way.dot(q[0][1] + q[2][1]) < 0.0 else [0, 2, 1, 0, 3, 2]
	for i: int in order:
		_v.append(q[i][0])
		_n.append(q[i][1])
		var u: Vector2 = q[i][2]
		_uv.append(corner + (u * 0.90 + Vector2(0.05, 0.05)) / CELLS)
		_c.append(Color(0.0, metal, shade, _sheet()))
		_tint.append(colour.to_abgr32())


## Where the prop sheet lies among the townspeople's paint. Asked by name: its
## place moves whenever a people is added.
static func _sheet() -> float:
	if _layer < 0:
		_layer = PeopleKit.shared().layers.find("props")
	return (_layer + 0.5) / PeopleKit.LAYERS

static var _layer := -1


func _finish() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_COLOR] = _c
	for c in 3:
		arrays[Mesh.ARRAY_CUSTOM0 + c] = _tint.to_byte_array()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Villager._format())
	out.surface_set_material(0, Villager.material())
	if not _tips.is_empty():
		out.set_meta("tips", _tips)
	return out
