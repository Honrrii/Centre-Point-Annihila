## One place where hostile creatures live, and those of them now about. Keeps the
## company fair: only so many strike at once, the rest spread round and wait.
class_name FoeDen
extends Node3D

## How many of a company may be striking at one target at the same time.
const AT_ONCE := 2

var row: Dictionary
var region: GreaterBellhaven
var foes: Array[Foe] = []
var awake := false
var _striking := {}  # Foe -> seconds until another may


func _init(of: Dictionary, in_region: GreaterBellhaven) -> void:
	row = of
	region = in_region
	name = String(row.id).to_pascal_case()


func _ready() -> void:
	position = Vector3(row.x, region.height(row.x, row.z) if region else 0.0, row.z)
	set_physics_process(false)


func slot(i: int) -> String:
	return "%s/%d" % [row.id, i]


## Are they about at this hour?
func about(minutes: float) -> bool:
	if not row.has("hours"):
		return true
	var h := fmod(minutes / 60.0, 24.0)
	var from: float = row.hours[0]
	var to: float = row.hours[1]
	return (h >= from and h < to) if from < to else (h >= from or h < to)


func wake() -> void:
	if awake:
		return
	awake = true
	set_physics_process(true)
	_furnish()
	for i in (row.who as Array).size():
		if not Foes.may_return(slot(i), 0.0 if Bestiary.kind(row.who[i]).get("leads", false) else float(row.back)):
			continue
		add(row.who[i], i, _place_for(i))


func add(id: StringName, i: int, at: Vector3) -> Foe:
	var foe := Foe.make(id, slot(i) if row.id else "", hash([row.id, i]))
	foe.den = self
	foe.region = region
	foe.position = to_local(at) if is_inside_tree() else at
	add_child(foe)
	foe.figure.rotation.y = fposmod(hash([row.id, i, "yaw"]) * 0.001, TAU)
	foe.yaw = foe.figure.rotation.y
	foes.append(foe)
	return foe


## What they have made of the place: [piece of the region's kit, x and z from the
## middle, way it faces in degrees, size]. Stays once put there.
func _furnish() -> void:
	if _furnished or region == null:
		return
	_furnished = true
	for p: Array in row.get("props", []):
		var it := MeshInstance3D.new()
		it.mesh = load(RegionPlaces.KIT % p[0])
		it.material_override = Looks.painted()
		it.visibility_range_end = 150.0
		var at := Vector3(row.x + p[1], 0, row.z + p[2])
		at.y = region.height(at.x, at.z)
		it.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])).scaled(Vector3.ONE * float(p[4])), to_local(at))
		add_child(it)
		var solid := StaticBody3D.new()
		solid.transform = Transform3D(it.basis.orthonormalized(), it.position)
		for b: Array in region.bank.kit[p[0]].get("solids", []):
			var shape := CollisionShape3D.new()
			var form := BoxShape3D.new()
			form.size = Vector3(b[3], b[4], b[5]) * float(p[4])
			shape.shape = form
			shape.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(b[6])) * Basis(Vector3.RIGHT, deg_to_rad(b[7])), Vector3(b[0], b[1], b[2]) * float(p[4]))
			solid.add_child(shape)
		add_child(solid)
		if p[0] == "ranger_camp":  # its hearth stones are part of it; this lights them
			var fire := CampFire.new()
			fire.transform = Transform3D(solid.basis, it.transform * Vector3(0, 0, 1.8))
			add_child(fire)

var _furnished := false


## Spread over the place, on free ground.
func _place_for(i: int) -> Vector3:
	var n: int = maxi(1, (row.who as Array).size())
	for k in 12:
		var a := TAU * (i + 0.37 * k) / n + hash(row.id) * 0.01
		var r: float = minf(row.roam, 1.6 + 1.1 * n) * (0.55 + 0.45 * fposmod(i * 0.618 + k * 0.31, 1.0))
		var at := Vector3(row.x + cos(a) * r, 0, row.z + sin(a) * r)
		at.y = region.height(at.x, at.z) if region else global_position.y
		if region and at.y < region.wade_line(at):
			continue
		var ball := PhysicsShapeQueryParameters3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 0.55
		ball.shape = shape
		ball.collision_mask = 1
		ball.transform.origin = at + Vector3.UP * 1.3
		if get_world_3d().direct_space_state.intersect_shape(ball, 1).is_empty():
			return at
	return global_position


## Everyone still up goes back to not being there. Not while they are in a fight.
func sleep() -> bool:
	for f in alive():
		if f.mind.fighting():
			return false
	for f in foes:
		if is_instance_valid(f):
			f.queue_free()
	foes.clear()
	_striking.clear()
	awake = false
	set_physics_process(false)
	return true


func alive() -> Array[Foe]:
	foes = foes.filter(func(f: Variant) -> bool: return is_instance_valid(f))
	return foes.filter(func(f: Foe) -> bool: return not f.down)


# --- Company -----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for f: Variant in _striking.keys():
		_striking[f] -= delta
		if not is_instance_valid(f) or _striking[f] <= 0.0:
			_striking.erase(f)


## One has seen somebody: those in earshot come too.
func call_out(by: Foe, target: Node3D) -> void:
	for f in alive():
		if f != by and f.global_position.distance_to(by.global_position) < float(by.kind.temper.get("calls", 16.0)):
			f.mind.told(target)


func may_strike(f: Foe) -> bool:
	return _striking.has(f) or _striking.size() < AT_ONCE


func struck_at(f: Foe, seconds: float) -> void:
	_striking[f] = seconds


func done(f: Foe) -> void:
	_striking.erase(f)


## Which way round this one goes, -1 to 1, so that they surround: each keeps
## away from whoever is nearest beside it.
func spread(f: Foe, target: Node3D) -> float:
	var mine := f.global_position - target.global_position
	var push := 0.0
	for o in alive():
		if o == f or o.mind.target != target:
			continue
		var a := Vector3(mine.x, 0, mine.z).signed_angle_to(Vector3(o.global_position.x - target.global_position.x, 0, o.global_position.z - target.global_position.z), Vector3.UP)
		if absf(a) < 1.5:
			push += signf(a) * (1.5 - absf(a)) if a != 0.0 else 0.5
	return clampf(push, -1.0, 1.0) if absf(push) > 0.12 else f.mind._circle * 0.5


## One of them is down. Those who fight for each other may lose heart.
func lost(f: Foe) -> void:
	_striking.erase(f)
	for o in alive():
		if f.kind.get("leads", false) and o.kind.temper.get("yields", 0.0) > 0.0:
			o.fighter.health = minf(o.fighter.health, o.fighter.health_most * float(o.kind.temper.flee) * 0.99)
