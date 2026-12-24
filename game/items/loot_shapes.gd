## Chests, satchels, a cairn with something under it and the bundle a fallen foe
## leaves. Same parts and paint as the weapons, standing on y = 0, facing +z.
class_name LootShapes
extends WeaponArt

const IRON := Color("6a6a6c")
const PLANK := Color("a87a4c")
const PLANK_DARK := Color("805838")
const HIDE := Color("8c5c3c")
const CANVAS := Color("cdbb8e")
const STONES := [Color("8a877f"), Color("77756f"), Color("98948a")]


static func make(part: String) -> ArrayMesh:
	var art := LootShapes.new()
	art.call("_" + part)
	return art._finish()


## A box from its middle and size, as a plate cut across.
func _box(at: Vector3, size: Vector3, pattern: String, colour: Color, metal := 0.0) -> void:
	var z := size.z * 0.5
	var y := size.y * 0.5
	_plate(PackedVector2Array([Vector2(-z, -y), Vector2(z, -y), Vector2(z, y), Vector2(-z, y)]), size.x * 0.5, [], 0.0, colour, colour, pattern, metal, Transform3D(Basis.IDENTITY, at))


func _chest_base() -> void:
	for i in 3:
		_box(Vector3(0, 0.075 + 0.115 * i, 0), Vector3(0.74, 0.110, 0.42), "wood", PLANK if i != 1 else PLANK.darkened(0.08))
	_box(Vector3(0, 0.345, 0), Vector3(0.76, 0.03, 0.44), "wood", PLANK_DARK)
	_box(Vector3(0, 0.36, 0), Vector3(0.66, 0.004, 0.35), "plain", Color("1c1512"))
	for x: float in [-0.25, 0.25]:
		_box(Vector3(x, 0.18, 0), Vector3(0.05, 0.36, 0.45), "metal", IRON, 1.0)
	for x: float in [-0.37, 0.37]:
		_box(Vector3(x, 0.02, 0), Vector3(0.05, 0.04, 0.46), "wood", PLANK_DARK)
		_ball(Vector3(x * 1.03, 0.22, 0), 0.028, BRASS)
	_box(Vector3(0, 0.28, 0.225), Vector3(0.11, 0.12, 0.02), "metal", BRASS, 1.0)


func _lid(half: float, r: float, pattern: String, colour: Color, metal: float, x := 0.0) -> void:
	var arc := PackedVector2Array()
	for i in 9:
		var t := PI * i / 8.0
		arc.append(Vector2(0.22 + cos(t) * r, sin(t) * r * 0.72))
	_plate(arc, half, [], 0.0, colour, colour, pattern, metal, Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))


func _chest_lid() -> void:
	_lid(0.38, 0.215, "wood", PLANK, 0.0)
	for x: float in [-0.25, 0.25]:
		_lid(0.026, 0.226, "metal", IRON, 1.0, x)
	_box(Vector3(0, 0.01, 0.445), Vector3(0.06, 0.09, 0.02), "metal", BRASS, 1.0)


func _satchel_base() -> void:
	var side := PackedVector2Array([Vector2(-0.10, 0.0), Vector2(0.10, 0.0), Vector2(0.115, 0.08), Vector2(0.075, 0.26), Vector2(-0.085, 0.27), Vector2(-0.11, 0.08)])
	_plate(side, 0.19, [], 0.0, HIDE, LEATHER, "weave", 0.0)
	_plate(side, 0.012, [], 0.0, HIDE.darkened(0.3), HIDE, "weave", 0.0, Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1.02, 1.06)), Vector3(0.10, 0, 0)))
	_plate(side, 0.012, [], 0.0, HIDE.darkened(0.3), HIDE, "weave", 0.0, Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1.02, 1.06)), Vector3(-0.10, 0, 0)))
	# The strap, dropped to one side.
	_tube(PackedVector3Array([Vector3(0.19, 0.22, 0), Vector3(0.30, 0.12, 0.05), Vector3(0.36, 0.015, 0.14), Vector3(0.22, 0.012, 0.26), Vector3(0.02, 0.012, 0.24)]), PackedFloat32Array([0.012, 0.012, 0.012, 0.012, 0.012]), 5, "weave", HIDE.darkened(0.2), 0.0)


func _satchel_lid() -> void:
	var flap := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.18, -0.012), Vector2(0.225, -0.14), Vector2(0.212, -0.143), Vector2(0.17, -0.028), Vector2(0.0, -0.016)])
	_plate(flap, 0.193, [], 0.0, HIDE.lightened(0.07), HIDE, "weave", 0.0)
	_ball(Vector3(0, -0.12, 0.222), 0.016, BRASS)


## A few stones laid on purpose.
func _stone_base() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in 9:
		var a := TAU * i / 9.0
		_boulder(Vector3(cos(a) * 0.34, 0.05, sin(a) * 0.30), Vector3(0.13, 0.10, 0.12) * dice.randf_range(0.8, 1.25), a * 2.3, STONES[i % 3])
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		_boulder(Vector3(cos(a) * 0.23, 0.15, sin(a) * 0.20), Vector3(0.11, 0.08, 0.10) * dice.randf_range(0.8, 1.2), a * 1.7, STONES[(i + 1) % 3])


func _stone_lid() -> void:
	_boulder(Vector3.ZERO, Vector3(0.30, 0.055, 0.25), 0.3, STONES[2])


func _boulder(at: Vector3, size: Vector3, turn: float, colour: Color) -> void:
	var rows: Array[Vector2] = [Vector2(-0.8, 0.0005), Vector2(-0.8, 0.62), Vector2(-0.1, 1.0), Vector2(0.55, 0.80), Vector2(0.9, 0.38), Vector2(0.95, 0.0005)]
	_lathe(rows, 7, "plain", colour, 0.0, 0.9, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(size), at))


## What a fallen foe leaves: a knotted cloth with things in it.
func _bundle() -> void:
	var rows: Array[Vector2] = [Vector2(0.0, 0.0005), Vector2(0.0, 0.13), Vector2(0.05, 0.19), Vector2(0.12, 0.17), Vector2(0.18, 0.09), Vector2(0.205, 0.035), Vector2(0.24, 0.06), Vector2(0.27, 0.075), Vector2(0.265, 0.0005)]
	_lathe(rows, 9, "weave", CANVAS, 0.0, 0.88)
	_ring(0.205, 0.045, 0.022, CRIMSON)
	for c: Array in [[Vector3(0.22, 0.006, 0.07)], [Vector3(0.18, 0.006, 0.15)], [Vector3(0.25, 0.010, 0.13)]]:
		_lathe([Vector2(-0.004, 0.0005), Vector2(-0.004, 0.018), Vector2(0.004, 0.018), Vector2(0.004, 0.0005)] as Array[Vector2], 9, "metal", BRASS.lightened(0.15), 1.0, 1.0, Transform3D(Basis.IDENTITY, c[0]))
