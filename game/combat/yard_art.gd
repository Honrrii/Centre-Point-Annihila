## Training posts, the rope ring and the weapon rack, made in code like the
## weapons and painted from the same sheet.
class_name YardArt
extends WeaponArt

const POSTS_A_QUARTER := 4
const POLE := Color("8f6238")
const POLE_DARK := Color("5c3c26")
const ROPE := Color("94713f")
const STRAW := Color("b98a3c")
const PAD := Color("7a3a34")

static var _pieces := {}


static func piece(id: String) -> ArrayMesh:
	if not _pieces.has(id):
		var art := YardArt.new()
		art.call("_" + id)
		_pieces[id] = art._finish()
	return _pieces[id]


## Where the ring's posts stand, a quarter at a time; between quarters are ways in.
static func ring_posts(radius: float, gap: float) -> Array:
	var out := []
	var half := asin(gap * 0.5 / radius)
	for quarter in 4:
		var row := PackedVector3Array()
		for i in POSTS_A_QUARTER:
			var a := quarter * PI / 2 + lerpf(half, PI / 2 - half, i / float(POSTS_A_QUARTER - 1))
			row.append(Vector3(cos(a), 0, sin(a)) * radius)
		out.append(row)
	return out


static func ring(radius: float, gap: float) -> ArrayMesh:
	var art := YardArt.new()
	for row: PackedVector3Array in ring_posts(radius, gap):
		for i in row.size():
			var at := Transform3D(Basis(Vector3.UP, i * 1.3), row[i])
			art._pole(at, -0.30, 1.06, 0.062, 0.052, POLE)
			art._lathe([Vector2(1.05, 0.056), Vector2(1.09, 0.066), Vector2(1.12, 0.045), Vector2(1.13, 0.0005)] as Array[Vector2], 9, "wood", POLE_DARK, 0.0, 1.0, at)
			for y: float in [0.50, 0.94]:
				art._lathe([Vector2(y - 0.045, 0.058), Vector2(y - 0.02, 0.071), Vector2(y + 0.02, 0.071), Vector2(y + 0.045, 0.058)] as Array[Vector2], 9, "weave", ROPE, 0.0, 1.0, at)
			if i > 0:
				for y: float in [0.50, 0.94]:
					art._rope(row[i - 1] + Vector3.UP * y, row[i] + Vector3.UP * y, 0.10)
	return art._finish()


func _between(a: Vector3, b: Vector3) -> Transform3D:
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(side, way, side.cross(way)), a)


func _rope(a: Vector3, b: Vector3, sag: float) -> void:
	var last := a
	for i in range(1, 9):
		var u := i / 8.0
		var here := a.lerp(b, u) - Vector3.UP * sag * 4.0 * u * (1.0 - u)
		_lathe([Vector2(-0.004, 0.0165), Vector2(last.distance_to(here) + 0.004, 0.0165)] as Array[Vector2], 6, "straw", ROPE, 0.0, 1.0, _between(last, here))
		last = here


## A turned pole along y of `at`, in lengths short enough for the grain to look right.
func _pole(at: Transform3D, from: float, to: float, r0: float, r1: float, colour: Color) -> void:
	var rows: Array[Vector2] = [Vector2(from, 0.0005)]
	var n := maxi(1, roundi((to - from) / 0.30))
	for i in n + 1:
		rows.append(Vector2(lerpf(from, to, i / float(n)), lerpf(r0, r1, i / float(n)) * (1.0 + 0.03 * sin(i * 2.1))))
	rows.append(Vector2(to, 0.0005))
	_lathe(rows, 10, "wood", colour, 0.0, 1.0, at)


## A post in the shape of somebody to hit: padded trunk, arms, a sack head.
func _post() -> void:
	var up := Transform3D.IDENTITY
	_pole(up, -0.35, 1.62, 0.085, 0.070, POLE)
	for y: float in [0.78, 0.90, 1.02, 1.14, 1.26]:
		_lathe([Vector2(y - 0.062, 0.12), Vector2(y - 0.035, 0.165), Vector2(y + 0.035, 0.165), Vector2(y + 0.062, 0.12)] as Array[Vector2], 12, "straw", STRAW.darkened(0.08 * (int(y * 100) / 12 % 2)), 0.0)
	for y: float in [0.84, 1.20]:
		_lathe([Vector2(y - 0.022, 0.160), Vector2(y - 0.012, 0.176), Vector2(y + 0.012, 0.176), Vector2(y + 0.022, 0.160)] as Array[Vector2], 12, "weave", PAD, 0.0)
	# Arms at two heights, so a blow has something to go round.
	for arm: Array in [[1.36, 0.0, 0.44], [1.06, 1.15, 0.36]]:
		var along := Transform3D(Basis(Vector3.UP, arm[1]) * Basis(Vector3.BACK, PI / 2), Vector3(0, arm[0], 0))
		_pole(along, -arm[2], arm[2], 0.032, 0.028, POLE_DARK)
		for end: float in [-1.0, 1.0]:
			var r: float = arm[2] * end
			_lathe([Vector2(r - 0.05, 0.030), Vector2(r - 0.03, 0.044), Vector2(r + 0.03, 0.044), Vector2(r + 0.05, 0.004)] as Array[Vector2], 8, "weave", PAD, 0.0, 1.0, along)
	var head: Array[Vector2] = []
	for i in 9:
		var a := lerpf(-PI / 2, PI / 2, i / 8.0)
		head.append(Vector2(1.62 + sin(a) * 0.155, maxf(cos(a) * 0.125, 0.0005)))
	_lathe(head, 12, "weave", Color("a8824e"), 0.0)
	_lathe([Vector2(1.475, 0.08), Vector2(1.49, 0.096), Vector2(1.51, 0.096), Vector2(1.525, 0.08)] as Array[Vector2], 10, "weave", PAD, 0.0)
	# Wedges that hold it in the ground.
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var foot := Vector3(cos(a), 0, sin(a))
		_pole(_between(foot * 0.36 + Vector3.DOWN * 0.08, foot * 0.05 + Vector3.UP * 0.42), 0.0, 0.58, 0.030, 0.026, POLE_DARK)


## Two uprights and two rails; the weapons themselves are hung by the yard.
func _rack() -> void:
	for x: float in [-0.85, 0.85]:
		_pole(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), -0.25, 1.36, 0.050, 0.044, POLE)
		for z: float in [-1.0, 1.0]:
			_pole(_between(Vector3(x, -0.06, 0.34 * z), Vector3(x, 0.52, 0.02 * z)), 0.0, 0.66, 0.030, 0.028, POLE_DARK)
	for y: float in [0.34, 1.16]:
		_pole(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, y, 0)), -0.98, 0.98, 0.036, 0.036, POLE_DARK)
	for x: float in [-0.60, -0.20, 0.20, 0.60]:
		for side: float in [-0.055, 0.055]:
			_pole(_between(Vector3(x + side, 1.16, 0), Vector3(x + side, 1.18, 0.15)), 0.0, 0.15, 0.013, 0.011, POLE)
