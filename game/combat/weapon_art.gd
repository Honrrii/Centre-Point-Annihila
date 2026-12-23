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
const TRAIL := {"dagger": Vector2(0.10, 0.36), "longsword": Vector2(0.30, 1.00), "spear": Vector2(1.10, 1.46), "staff": Vector2(0.70, 1.15)}

static var _made := {}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _c := PackedColorArray()
var _tint := PackedInt32Array()


static func mesh(id: String) -> ArrayMesh:
	if not _made.has(id):
		var art := WeaponArt.new()
		art.call("_" + id)
		_made[id] = art._finish()
	return _made[id]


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
func _blade(rows: Array, hollow: float) -> void:
	var top: float = rows[-1][0]
	var base: float = rows[0][0]
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for face in [1.0, -1.0]:
			for edge in [1.0, -1.0]:
				# From the ridge out to the bevel, then the bevel to the edge.
				var bands := [[0.0, 0.62, 1.0, 0.72, STEEL], [0.62, 1.0, 0.72, 0.0, EDGE]]
				for band: Array in bands:
					var in_hollow: bool = band[0] == 0.0 and (b[0] - base) / (top - base) <= hollow + 0.12
					var deep := 0.45 if in_hollow else 1.0
					var p := func(row: Array, w: float, th: float) -> Vector3: return Vector3(face * row[2] * th, row[0], edge * row[1] * w)
					var pts := [p.call(a, band[0], band[2] * deep if band[0] == 0.0 else band[2]), p.call(b, band[0], band[2] * deep if band[0] == 0.0 else band[2]), p.call(b, band[1], band[3]), p.call(a, band[1], band[3])]
					var normal: Vector3 = ((pts[1] - pts[0]) as Vector3).cross(pts[3] - pts[0])
					if normal.length() < 1e-9:
						normal = ((pts[2] - pts[1]) as Vector3).cross(pts[3] - pts[1])
					normal = normal.normalized()
					if normal.x * face < 0.0:
						normal = -normal
					var quad := []
					var uv := [Vector2(band[0], 0), Vector2(band[0], 1), Vector2(band[1], 1), Vector2(band[1], 0)]
					for k in 4:
						quad.append([pts[k], normal, uv[k]])
					_quad(quad, "metal", (band[4] as Color).darkened(0.35) if in_hollow else band[4], 1.0, 1.0)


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
		_c.append(Color(0.0, metal, shade, 43.5 / 64.0))
		_tint.append(colour.to_abgr32())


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
	return out
