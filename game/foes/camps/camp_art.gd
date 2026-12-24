## What people in the wilds put up for themselves: tents, bedrolls, fires, pots,
## stakes. Made in code and painted from the same sheet as the training yard.
## The front of a thing faces -z.
class_name CampArt
extends YardArt

const CANVAS := Color("a08a62")
const CANVAS_DARK := Color("6f5d41")
const BLANKETS := [Color("6b3a34"), Color("3f5a55"), Color("7a6a3e")]
const STONE := Color("77746c")
const CHAR := Color("2b2624")
const IRON := Color("3f4148")
const SACK := Color("9c8455")

## piece -> collision, rows of [x, y, z, w, h, d, yaw, pitch] like the kit's.
const SOLIDS := {
	"tent": [[-0.62, 0.72, 0, 0.10, 1.75, 2.7, 0, 0, 34], [0.62, 0.72, 0, 0.10, 1.75, 2.7, 0, 0, -34], [0, 0.7, 1.3, 1.6, 1.4, 0.1, 0, 0]],
	"tent_captain": [[-0.95, 1.05, 0, 0.10, 2.5, 3.7, 0, 0, 34], [0.95, 1.05, 0, 0.10, 2.5, 3.7, 0, 0, -34], [0, 1.0, 1.8, 2.4, 2.0, 0.1, 0, 0]],
	"lean_to": [[0, 0.75, 0.55, 2.7, 0.1, 2.0, 0, -42]],
	"fire_ring": [[0, 0.16, 0, 1.0, 0.32, 1.0, 0, 0]],
	"cook_tripod": [[0, 0.5, 0, 0.7, 1.0, 0.7, 0, 0]],
	"log_seat": [[0, 0.21, 0, 1.9, 0.42, 0.42, 0, 0]],
	"crate": [[0, 0.33, 0, 0.72, 0.66, 0.72, 0, 0]],
	"crates": [[-0.38, 0.33, 0, 0.72, 0.66, 0.72, 0, 0], [0.42, 0.33, 0.05, 0.72, 0.66, 0.72, 0, 0], [0, 0.98, 0, 0.66, 0.62, 0.66, 0, 0]],
	"barrel": [[0, 0.45, 0, 0.6, 0.9, 0.6, 0, 0]],
	"sacks": [[0, 0.25, 0, 1.0, 0.5, 0.7, 0, 0]],
	"stakes": [[0, 0.7, 0, 2.9, 1.4, 0.45, 0, 0]],
	"torch": [[0, 0.9, 0, 0.12, 1.8, 0.12, 0, 0]],
	"table": [[0, 0.40, 0, 1.6, 0.80, 0.75, 0, 0]],
	"hide_frame": [[0, 0.8, 0, 1.5, 1.6, 0.16, 0, 0]],
	"rack": [[0, 0.6, 0, 1.9, 1.2, 0.4, 0, 0]],
}

static var _made_pieces := {}


static func camp_piece(id: String) -> ArrayMesh:
	if not _made_pieces.has(id):
		var art := CampArt.new()
		art.call("_" + id)
		var mesh := art._finish()
		mesh.resource_name = id
		_made_pieces[id] = mesh
	return _made_pieces[id]


# --- Cloth ------------------------------------------------------------------------------

## A sheet between four corners in patches small enough for the weave, hanging
## `sag` metres in the middle, with both sides drawn.
func _sheet_between(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, sag := 0.05, pattern := "weave") -> void:
	var across := maxi(2, roundi((a.distance_to(b) + d.distance_to(c)) * 0.5 / 0.42))
	var down := maxi(2, roundi((a.distance_to(d) + b.distance_to(c)) * 0.5 / 0.42))
	var out := (b - a).cross(d - a).normalized()
	var at := func(i: int, j: int) -> Vector3:
		var u := float(i) / across
		var v := float(j) / down
		var ripple := 0.012 * sin(u * 17.0 + v * 5.0)
		return a.lerp(b, u).lerp(d.lerp(c, u), v) + Vector3.DOWN * (sag * 4.0 * u * (1.0 - u) * (0.4 + 0.6 * sin(v * PI))) + out * ripple
	for i in across:
		for j in down:
			var p := [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			var n := ((p[1] - p[0]) as Vector3).cross(p[3] - p[0]).normalized()
			var tone := colour.darkened(0.05 * ((i * 3 + j * 5) % 4))
			for side: float in [1.0, -1.0]:
				var q := []
				for k in 4:
					q.append([p[k] + n * side * 0.004, n * side, Vector2(k in [1, 2], k >= 2)])
				_quad(q, pattern, tone if side > 0.0 else tone.darkened(0.3), 0.0, 1.0)


func _plank(from: Vector3, to: Vector3, wide: float, thick: float, colour: Color, up := Vector3.UP) -> void:
	var way := (to - from).normalized()
	var side := way.cross(up).normalized() * wide * 0.5
	var top := side.cross(way).normalized() * thick * 0.5
	if top.dot(up) < 0.0:
		top = -top
	var n := maxi(1, roundi(from.distance_to(to) / 0.6))
	for i in n:
		var a := from.lerp(to, float(i) / n)
		var b := from.lerp(to, float(i + 1) / n)
		for f: Array in [[top, side], [-top, side], [side, top], [-side, top]]:
			_face([a + f[0] - f[1], b + f[0] - f[1], b + f[0] + f[1], a + f[0] + f[1]], f[0], "wood", colour, 0.0)
	_face([from + top - side, from + top + side, from - top + side, from - top - side], -way, "wood", colour.darkened(0.2), 0.0)
	_face([to + top - side, to + top + side, to - top + side, to - top - side], way, "wood", colour.darkened(0.2), 0.0)


# --- Shelter ----------------------------------------------------------------------------

func _ridge_tent(half: float, high: float, long: float, cloth: Color, trim: Color) -> void:
	var front := -long * 0.5
	var back := long * 0.5
	var ridge := Vector3(0, high, 0)
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(half * side, 0.02, 0)
		_sheet_between(ridge + Vector3(0, 0, front), ridge + Vector3(0, 0, back), foot + Vector3(0, 0, back), foot + Vector3(0, 0, front), cloth)
		# A band of darker cloth along the hem, where the wet has been.
		var up := foot.lerp(ridge, 0.16) + Vector3(0.012 * side, 0.012, 0)
		_sheet_between(up + Vector3(0, 0, front), up + Vector3(0, 0, back), foot + Vector3(0.03 * side, 0, back), foot + Vector3(0.03 * side, 0, front), trim, 0.0)
		# The door, tied back.
		_sheet_between(ridge + Vector3(0.02 * side, -0.05, front), Vector3(half * 0.62 * side, high * 0.38, front - 0.10), Vector3(half * 0.94 * side, 0.03, front - 0.02), Vector3(half * 0.80 * side, 0.03, front + 0.06), cloth.darkened(0.08), 0.02)
		for z: float in [front, back]:
			_pole(_between(Vector3(half * 0.98 * side, -0.12, z), Vector3(-0.10 * side, high + 0.16, z)), 0.0, Vector2(half + 0.05, high + 0.2).length(), 0.034, 0.026, POLE_DARK)
		for z: float in [front * 0.92, 0.0, back * 0.92]:
			var peg := Vector3((half + 0.42) * side, -0.12, z * 1.12)
			_rope(foot.lerp(ridge, 0.32) + Vector3(0, 0, z), peg + Vector3.UP * 0.20, 0.0)
			_pole(_between(peg, peg + Vector3(0.05 * side, 0.30, 0)), 0.0, 0.30, 0.018, 0.022, POLE_DARK)
	# The back wall.
	_sheet_between(ridge + Vector3(-0.01, 0, back), ridge + Vector3(0.01, 0, back), Vector3(half, 0.02, back), Vector3(-half, 0.02, back), cloth.darkened(0.12), 0.0)
	_pole(_between(ridge + Vector3(0, 0.02, front - 0.22), ridge + Vector3(0, 0.02, back + 0.16)), 0.0, long + 0.38, 0.030, 0.030, POLE)


func _tent() -> void:
	_ridge_tent(1.0, 1.55, 2.7, CANVAS, CANVAS_DARK)
	_bed_at(Transform3D(Basis.IDENTITY, Vector3(0.30, 0.0, 0.2)), BLANKETS[1])


func _tent_captain() -> void:
	_ridge_tent(1.55, 2.25, 3.7, Color("6e2f2b"), Color("3b2422"))
	_bed_at(Transform3D(Basis.IDENTITY, Vector3(0.75, 0.0, 0.55)), Color("8a6a3a"))
	_box_at(Transform3D(Basis.IDENTITY, Vector3(-0.75, 0.0, 1.1)), Vector3(0.75, 0.42, 0.45), POLE_DARK)


## One slope of hides on two forked poles: up in an hour, gone in less.
func _lean_to() -> void:
	for x: float in [-1.25, 1.25]:
		_pole(Transform3D(Basis.IDENTITY, Vector3(x, 0, -0.35)), -0.25, 1.50, 0.040, 0.032, POLE)
		_pole(_between(Vector3(x, 1.42, -0.42), Vector3(x, -0.08, 1.32)), 0.0, 2.30, 0.030, 0.026, POLE_DARK)
	_pole(_between(Vector3(-1.45, 1.46, -0.35), Vector3(1.45, 1.46, -0.35)), 0.0, 2.90, 0.032, 0.028, POLE)
	for i in 4:
		var x0 := -1.30 + i * 0.65
		_sheet_between(Vector3(x0, 1.53, -0.48), Vector3(x0 + 0.68, 1.53, -0.48), Vector3(x0 + 0.70, 0.05, 1.26), Vector3(x0 - 0.02, 0.05, 1.26), [Color("7d5f43"), Color("6b5140"), Color("8a6d4c"), Color("745640")][i], 0.03, "crust")
	_bed_at(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.0, 0.0, 0.25)), BLANKETS[0])


func _bed_at(xf: Transform3D, blanket: Color) -> void:
	# Straw under wool, a rolled coat for a pillow.
	for layer: Array in [[0.0, 0.085, 0.36, 0.95, STRAW.darkened(0.2), "straw"], [0.085, 0.13, 0.34, 0.92, blanket, "weave"]]:
		var w: float = layer[2]
		var l: float = layer[3]
		for i in 6:
			var z0 := lerpf(-l, l, i / 6.0)
			var z1 := lerpf(-l, l, (i + 1) / 6.0)
			var h0: float = layer[1] - 0.012 * sin(i * 2.3)
			var h1: float = layer[1] - 0.012 * sin((i + 1) * 2.3)
			for half: float in [-1.0, 1.0]:
				_face([xf * Vector3(0, h0, z0), xf * Vector3(0, h1, z1), xf * Vector3(w * half, h1 - 0.02, z1), xf * Vector3(w * half, h0 - 0.02, z0)], Vector3.UP, layer[5], (layer[4] as Color).darkened(0.05 * (i % 3)), 0.0)
				_face([xf * Vector3(w * half, h0 - 0.02, z0), xf * Vector3(w * half, h1 - 0.02, z1), xf * Vector3((w + 0.03) * half, -0.04, z1), xf * Vector3((w + 0.03) * half, -0.04, z0)], xf.basis.x * half, layer[5], (layer[4] as Color).darkened(0.15), 0.0)
		for end: float in [-1.0, 1.0]:
			_face([xf * Vector3(-w, layer[1] - 0.02, l * end), xf * Vector3(w, layer[1] - 0.02, l * end), xf * Vector3(w, -0.04, (l + 0.02) * end), xf * Vector3(-w, -0.04, (l + 0.02) * end)], xf.basis.z * end, layer[5], (layer[4] as Color).darkened(0.2), 0.0)
	_lathe([Vector2(-0.27, 0.02), Vector2(-0.25, 0.085), Vector2(0.0, 0.10), Vector2(0.25, 0.085), Vector2(0.27, 0.02)] as Array[Vector2], 9, "weave", CANVAS_DARK, 0.0, 1.0, xf * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.19, 0.74)))


func _bedroll() -> void:
	_bed_at(Transform3D.IDENTITY, BLANKETS[0])


func _bedroll_b() -> void:
	_bed_at(Transform3D.IDENTITY, BLANKETS[2])


# --- Fire and food -------------------------------------------------------------------------

func _stone(at: Vector3, r: float, turn: float) -> void:
	var rows: Array[Vector2] = []
	for i in 6:
		var a := lerpf(-PI / 2, PI / 2, i / 5.0)
		rows.append(Vector2(sin(a) * r * 0.72, maxf(cos(a) * r, 0.0005)))
	_lathe(rows, 7, "plain", STONE.darkened(0.12 * fposmod(turn * 1.7, 1.0)), 0.0, 1.0, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(1.0, 1.0, 0.78)), at))


func _fire_ring() -> void:
	for i in 11:
		var a := TAU * i / 11.0
		_stone(Vector3(cos(a) * 0.60, 0.05, sin(a) * 0.60), 0.15 + 0.03 * sin(i * 3.1), i * 1.9)
	_lathe([Vector2(-0.02, 0.52), Vector2(0.035, 0.40), Vector2(0.05, 0.0005)] as Array[Vector2], 12, "crust", CHAR, 0.0)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		_pole(_between(Vector3(cos(a), 0.0, sin(a)) * 0.44 + Vector3.UP * 0.05, Vector3(-cos(a), 0, -sin(a)) * 0.10 + Vector3.UP * 0.34), 0.0, 0.62, 0.048, 0.040, CHAR.lightened(0.10 * (i % 3)))


## Three poles over a fire, a chain and a pot. Stands on the fire ring's spot.
func _cook_tripod() -> void:
	var top := Vector3(0, 1.62, 0)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var foot := Vector3(cos(a) * 0.92, -0.10, sin(a) * 0.92)
		_pole(_between(foot, top + (top - foot) * 0.07), 0.0, foot.distance_to(top) * 1.07, 0.030, 0.024, POLE_DARK)
	_rope(top - Vector3.UP * 0.06, Vector3(0, 0.86, 0), 0.0)
	_lathe([Vector2(0.52, 0.0005), Vector2(0.53, 0.12), Vector2(0.60, 0.20), Vector2(0.72, 0.215), Vector2(0.80, 0.18), Vector2(0.82, 0.205), Vector2(0.84, 0.205), Vector2(0.84, 0.175), Vector2(0.78, 0.17), Vector2(0.77, 0.0005)] as Array[Vector2], 14, "metal", IRON, 0.6)
	_tube(PackedVector3Array([Vector3(-0.20, 0.82, 0), Vector3(-0.13, 0.95, 0), Vector3(0, 0.99, 0), Vector3(0.13, 0.95, 0), Vector3(0.20, 0.82, 0)]), PackedFloat32Array([0.009, 0.009, 0.009, 0.009, 0.009]), 6, "metal", IRON, 0.6)


func _log_seat() -> void:
	var along := Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.215, 0))
	_pole(along, -0.95, 0.95, 0.225, 0.205, Color("6b4f38"))
	for x: float in [-0.62, 0.62]:
		_pole(_between(Vector3(x, 0.03, -0.24), Vector3(x + 0.05, 0.03, 0.26)), 0.0, 0.5, 0.05, 0.045, POLE_DARK)


func _table() -> void:
	for i in 4:
		_plank(Vector3(-0.82, 0.78, -0.27 + i * 0.18), Vector3(0.82 - 0.03 * (i % 2), 0.78, -0.27 + i * 0.18), 0.172, 0.035, POLE.darkened(0.08 * (i % 3)))
	for x: float in [-0.58, 0.58]:
		for z: float in [-1.0, 1.0]:
			_plank(Vector3(x, -0.05, 0.32 * z), Vector3(x, 0.76, -0.12 * z), 0.07, 0.05, POLE_DARK, Vector3.RIGHT)
	_plank(Vector3(-0.58, 0.36, 0), Vector3(0.58, 0.36, 0), 0.07, 0.04, POLE_DARK)
	# Somebody's supper.
	_lathe([Vector2(0.80, 0.0005), Vector2(0.805, 0.06), Vector2(0.86, 0.095), Vector2(0.865, 0.085), Vector2(0.82, 0.0005)] as Array[Vector2], 11, "wood", OAK, 0.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(-0.36, 0, 0.05)))
	_lathe([Vector2(0.80, 0.0005), Vector2(0.80, 0.042), Vector2(0.91, 0.046), Vector2(0.91, 0.038), Vector2(0.82, 0.0005)] as Array[Vector2], 10, "wood", POLE_DARK, 0.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(-0.12, 0, -0.10)))
	_lathe([Vector2(0.80, 0.05), Vector2(0.84, 0.11), Vector2(0.89, 0.09), Vector2(0.91, 0.0005)] as Array[Vector2], 10, "crust", Color("a8743c"), 0.0, 1.0, Transform3D(Basis.IDENTITY.scaled(Vector3(1.4, 1, 1)), Vector3(0.36 / 1.0, 0, 0.02)))


# --- Stores ----------------------------------------------------------------------------------

func _box_at(xf: Transform3D, size: Vector3, colour: Color) -> void:
	var h := size * 0.5
	const BOARDS := 3
	for side in 4:
		var turn := xf * Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3.ZERO)
		var wide := h.x if side % 2 == 0 else h.z
		var deep := h.z if side % 2 == 0 else h.x
		for i in BOARDS:
			var y0 := size.y * i / BOARDS + 0.006
			var y1 := size.y * (i + 1) / BOARDS - 0.006
			_face([turn * Vector3(-wide, y0, deep), turn * Vector3(wide, y0, deep), turn * Vector3(wide, y1, deep), turn * Vector3(-wide, y1, deep)], turn.basis.z, "wood", colour.darkened(0.07 * ((i + side) % 3)), 0.0)
		for x: float in [-1.0, 1.0]:
			_plank(turn * Vector3((wide - 0.04) * x, 0.0, deep + 0.012), turn * Vector3((wide - 0.04) * x, size.y, deep + 0.012), 0.075, 0.024, colour.darkened(0.25), turn.basis.z)
	for i in 4:
		var x := lerpf(-h.x, h.x, (i + 0.5) / 4.0)
		_plank(xf * Vector3(x, size.y, -h.z - 0.01), xf * Vector3(x, size.y, h.z + 0.01), size.x / 4.0 - 0.008, 0.03, colour.darkened(0.06 * (i % 2)))


func _crate() -> void:
	_box_at(Transform3D.IDENTITY, Vector3(0.70, 0.62, 0.70), POLE)


func _crates() -> void:
	_box_at(Transform3D(Basis(Vector3.UP, 0.06), Vector3(-0.38, 0, 0)), Vector3(0.70, 0.62, 0.70), POLE)
	_box_at(Transform3D(Basis(Vector3.UP, -0.10), Vector3(0.42, 0, 0.05)), Vector3(0.70, 0.62, 0.70), POLE.darkened(0.15))
	_box_at(Transform3D(Basis(Vector3.UP, 0.42), Vector3(0.0, 0.64, 0.0)), Vector3(0.64, 0.56, 0.64), POLE.lightened(0.06))


func _barrel() -> void:
	var rows: Array[Vector2] = [Vector2(0.0, 0.0005)]
	for i in 7:
		var u := i / 6.0
		rows.append(Vector2(u * 0.88, 0.245 + 0.065 * sin(u * PI)))
	rows.append(Vector2(0.84, 0.225))
	rows.append(Vector2(0.84, 0.0005))
	_lathe(rows, 14, "wood", POLE.darkened(0.1), 0.0)
	for y: float in [0.10, 0.28, 0.60, 0.78]:
		var r := 0.245 + 0.065 * sin(y / 0.88 * PI)
		_lathe([Vector2(y - 0.022, r), Vector2(y - 0.02, r + 0.009), Vector2(y + 0.02, r + 0.009), Vector2(y + 0.022, r)] as Array[Vector2], 14, "metal", IRON, 0.8)


func _sacks() -> void:
	for s: Array in [[Vector3(-0.27, 0, 0.05), 0.1, 1.0], [Vector3(0.26, 0, -0.04), 0.9, 0.95], [Vector3(0.0, 0.27, 0.0), 1.9, 0.9]]:
		var xf := Transform3D(Basis(Vector3.UP, s[1]).scaled(Vector3(1.15, 1.0, 0.85) * float(s[2])), s[0])
		_lathe([Vector2(-0.02, 0.0005), Vector2(0.0, 0.20), Vector2(0.10, 0.265), Vector2(0.24, 0.25), Vector2(0.36, 0.15), Vector2(0.41, 0.055), Vector2(0.44, 0.075), Vector2(0.47, 0.085), Vector2(0.45, 0.0005)] as Array[Vector2], 11, "weave", SACK.darkened(0.08 * float(s[1])), 0.0, 1.0, xf)


# --- Keeping others out ------------------------------------------------------------------------

func _stakes() -> void:
	for i in 9:
		var x := -1.36 + i * 0.34
		var lean := 0.34 + 0.05 * sin(i * 2.7)
		var high := 1.55 + 0.14 * sin(i * 4.1)
		var foot := Vector3(x, -0.35, 0.22)
		var head := Vector3(x + 0.05 * sin(i * 1.3), high, 0.22 - lean)
		_pole(_between(foot, head), 0.0, foot.distance_to(head) - 0.18, 0.058, 0.050, POLE.darkened(0.06 * (i % 4)))
		var xf := _between(foot, head)
		var top := foot.distance_to(head) - 0.18
		_lathe([Vector2(top - 0.01, 0.050), Vector2(top + 0.20, 0.0005)] as Array[Vector2], 8, "wood", POLE.lightened(0.22), 0.0, 1.0, xf)
	for y: float in [0.42, 0.98]:
		var z := 0.22 - 0.36 * (y + 0.35) / 1.9 + 0.065
		_pole(_between(Vector3(-1.48, y, z), Vector3(1.48, y + 0.04, z)), 0.0, 2.96, 0.036, 0.032, POLE_DARK)


func _torch() -> void:
	_pole(Transform3D.IDENTITY, -0.35, 1.62, 0.040, 0.034, POLE_DARK)
	_lathe([Vector2(1.56, 0.03), Vector2(1.62, 0.085), Vector2(1.78, 0.115), Vector2(1.80, 0.105), Vector2(1.70, 0.0005)] as Array[Vector2], 10, "metal", IRON, 0.7)
	_lathe([Vector2(1.70, 0.09), Vector2(1.80, 0.075), Vector2(1.86, 0.0005)] as Array[Vector2], 8, "crust", CHAR, 0.0)


## A hide laced into a square of poles.
func _hide_frame() -> void:
	for x: float in [-0.72, 0.72]:
		_pole(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), -0.30, 1.72, 0.036, 0.030, POLE)
	for y: float in [0.22, 1.60]:
		_pole(_between(Vector3(-0.86, y, 0), Vector3(0.86, y, 0)), 0.0, 1.72, 0.028, 0.026, POLE_DARK)
	var edge := PackedVector2Array([Vector2(-0.50, 1.44), Vector2(-0.16, 1.32), Vector2(0.18, 1.33), Vector2(0.52, 1.45), Vector2(0.40, 1.02), Vector2(0.46, 0.66), Vector2(0.54, 0.36), Vector2(0.14, 0.50), Vector2(-0.12, 0.50), Vector2(-0.53, 0.38), Vector2(-0.44, 0.70), Vector2(-0.40, 1.04)])
	var tris := Geometry2D.triangulate_polygon(edge)
	for side: float in [1.0, -1.0]:
		for i in range(0, tris.size(), 3):
			var q := []
			for k: int in [0, 1, 2, 2]:
				var p := edge[tris[i + k]]
				q.append([Vector3(p.x, p.y, 0.008 * side), Vector3(0, 0, side), Vector2(p.x + 0.55, p.y - 0.3) / 1.2])
			_quad(q, "crust", Color("8b6a4a") if side > 0.0 else Color("b49a78"), 0.0, 1.0)
	for c: Array in [[edge[0], Vector2(-0.70, 1.58)], [edge[3], Vector2(0.70, 1.58)], [edge[6], Vector2(0.70, 0.24)], [edge[9], Vector2(-0.70, 0.24)], [edge[1], Vector2(-0.18, 1.59)], [edge[2], Vector2(0.2, 1.59)], [edge[7], Vector2(0.15, 0.23)], [edge[8], Vector2(-0.14, 0.23)], [edge[11], Vector2(-0.71, 1.06)], [edge[4], Vector2(0.71, 1.04)]]:
		_rope(Vector3(c[0].x, c[0].y, 0), Vector3(c[1].x, c[1].y, 0), 0.0)
