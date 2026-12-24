## Blows that come out of the ground, or down on it. Each spot is marked first,
## the mark fills, and when it is full whoever stands there is hit. A foe's move
## asks for it with `ground`:
##
##   how     ring (circles round the foe, `out` metres from it, widening),
##           line (a row toward the target), rain (round and on the target)
##   count   spots; for a ring, spots in each circle
##   out     metres: circles' radii for a ring, [first, last] for a line, the
##           widest scatter for a rain
##   wide    radius of a spot; delay: seconds from mark to blow; every: seconds
##           between one spot (or circle) and the next
##   style   fire, stone (rocks come down) or thorn
##   damage, poise, kind
##
## Everything of one blow is drawn in two or three calls, and gone afterwards.
class_name GroundBlast
extends Node3D

const LASTS := 1.0  # seconds of afterwards
const HIGH := 2.6   # metres up and down it reaches
const FALLS := 0.55 # seconds a stone is seen falling

static var _looks := {}

var spots: Array[Dictionary] = []  # at, due (seconds left), late (seconds since), done, seed
var row: Dictionary
var fighter: Fighter
var effects: BlowEffects
var _marks := MultiMeshInstance3D.new()
var _what := MultiMeshInstance3D.new()


static func make(foe: Foe, move: Dictionary, target: Node3D) -> GroundBlast:
	var g := GroundBlast.new()
	g.row = move.ground
	g.fighter = foe.fighter
	g.effects = foe.effects
	g._plan(foe, target)
	foe.get_parent().add_child(g)
	return g


func _init() -> void:
	name = "GroundBlast"
	top_level = true


func _plan(foe: Foe, target: Node3D) -> void:
	var from := foe.global_position
	var to := target.global_position if is_instance_valid(target) else from - foe.figure.global_basis.z * 6.0
	var rng := foe.mind.rng
	var every: float = row.get("every", 0.12)
	match String(row.how):
		"ring":
			var turned := rng.randf() * TAU
			for c in (row.out as Array).size():
				var r: float = row.out[c]
				var n := maxi(4, roundi(int(row.count) * r / float(row.out[0])))
				for i in n:
					var a := turned + TAU * (i + 0.5 * (c % 2)) / n
					_spot(foe, from + Vector3(cos(a), 0, sin(a)) * r, every * c, rng)
		"line":
			var way := to - from
			way.y = 0.0
			way = way.normalized()
			for i in int(row.count):
				var u := float(i) / maxf(1.0, int(row.count) - 1)
				var side := way.cross(Vector3.UP) * sin(i * 1.9) * 0.35
				_spot(foe, from + way * lerpf(row.out[0], row.out[1], u) + side, every * i, rng)
		"rain":
			# The first comes down where the target is; the rest leave gaps to stand in.
			_spot(foe, to, 0.0, rng)
			for i in range(1, int(row.count)):
				for tries in 12:
					var a := rng.randf() * TAU
					var at := to + Vector3(cos(a), 0, sin(a)) * rng.randf_range(float(row.wide) * 1.6, row.out)
					if tries == 11 or spots.all(func(s: Dictionary) -> bool: return Vector2(s.at.x - at.x, s.at.z - at.z).length() > float(row.wide) * 2.3):
						_spot(foe, at, every * i, rng)
						break


func _spot(foe: Foe, at: Vector3, after: float, rng: RandomNumberGenerator) -> void:
	if foe.region:
		at.y = foe.region.height(at.x, at.z)
	else:
		at.y = foe.global_position.y
	spots.append({at = at, due = float(row.delay) + after, whole = float(row.delay), late = 0.0, done = false, seed = rng.randf()})


func _ready() -> void:
	var style := String(row.get("style", "fire"))
	_marks.multimesh = _many(_disc(), spots.size())
	_marks.material_override = _look("mark_" + style)
	_what.multimesh = _many({"stone": _rock, "thorn": _spikes}.get(style, _flame).call(), spots.size())
	_what.material_override = _look(style)
	for it: MultiMeshInstance3D in [_marks, _what]:
		if it == _marks or style == "fire":
			it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(it)
	for i in spots.size():
		var s := spots[i]
		_marks.multimesh.set_instance_transform(i, Transform3D(_flat_on(s.at).scaled(Vector3.ONE * float(row.wide)), s.at + Vector3.UP * 0.06))
	_draw()


## Lies along the ground there.
func _flat_on(at: Vector3) -> Basis:
	var foe := fighter.body as Foe
	if foe == null or foe.region == null:
		return Basis.IDENTITY
	var r := float(row.wide) * 0.7
	var land := foe.region
	var n := Vector3(land.height(at.x - r, at.z) - land.height(at.x + r, at.z), 2.0 * r, land.height(at.x, at.z - r) - land.height(at.x, at.z + r)).normalized()
	return Basis(Quaternion(Vector3.UP, n))


func _physics_process(delta: float) -> void:
	# What was started comes, whatever becomes of the one who started it; but once
	# that one has fallen, nothing new is marked and nobody is hurt.
	var over := not is_instance_valid(fighter)
	var left := false
	var landed := 0
	for s in spots:
		if s.done:
			s.late += delta
			left = left or s.late < LASTS
			continue
		left = true
		s.due -= delta
		if s.due <= 0.0:
			s.done = true
			landed += 1
			if not over and not fighter.is_down():
				_land(s)
	if landed > 0:
		var style := String(row.get("style", "fire"))
		var at: Vector3 = spots.filter(func(s: Dictionary) -> bool: return s.done)[-1].at
		Tremor.land(self, at, 0.35 if style == "fire" else 0.6)
	_draw()
	if not left:
		queue_free()


func _land(s: Dictionary) -> void:
	var foe := fighter.body as Foe
	for t: Node3D in get_tree().get_nodes_in_group(Fighter.GROUP):
		if t == foe or t.has_method("blow_owner") or not Sides.can_hurt(fighter.side, t.blow_side()):
			continue
		var off: Vector3 = t.global_position - s.at
		if absf(off.y) > HIGH or Vector2(off.x, off.z).length() > float(row.wide) + float(t.blow_radius()) * 0.5:
			continue
		var blow := fighter.blow_of({clip = "ground", big = true, damage = row.damage, poise = row.poise, kind = row.get("kind", "fire")})
		blow.ground = true
		var result: String = t.take_blow(blow)
		if result and is_instance_valid(effects):
			effects.landed(result, t.global_position + Vector3.UP, true, "stone", t.blow_material())


func _draw() -> void:
	var style := String(row.get("style", "fire"))
	for i in spots.size():
		var s := spots[i]
		var near := clampf(1.0 - s.due / s.whole, 0.0, 1.0)
		_marks.multimesh.set_instance_custom_data(i, Color(near, s.late, s.seed, 0))
		_what.multimesh.set_instance_custom_data(i, Color(near, s.late, s.seed, 0))
		var turned := Basis(Vector3.UP, s.seed * TAU)
		var size := float(row.wide)
		var at: Vector3 = s.at
		match style:
			"stone":  # out of the sky, then half in the ground, then crumbled
				var u: float = clampf(s.due / FALLS, 0.0, 1.0)
				if s.due > FALLS or s.late > LASTS:
					size = 0.0
				elif not s.done:
					at.y += u * 15.0 + size * 0.3
					turned = turned * Basis(Vector3.RIGHT, u * 5.0)
				else:
					at.y += size * (0.3 - 0.5 * s.late * s.late)
				size *= 0.62
			"thorn":
				size *= 0.0 if not s.done else smoothstep(0.0, 0.07, s.late) * (1.0 - smoothstep(0.55, 1.0, s.late))
			_:
				if not s.done or s.late > LASTS:
					size = 0.0
		_what.multimesh.set_instance_transform(i, Transform3D(turned.scaled(Vector3.ONE * maxf(size, 0.001)), at if size > 0.0 else s.at - Vector3.UP * 3.0))


# --- What it is drawn with, made once ----------------------------------------------------------

static func _many(mesh: Mesh, n: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = mesh
	m.instance_count = n
	return m


static func _look(id: String) -> Material:
	if not _looks.has(id):
		var m: Material
		if id == "stone" or id == "thorn":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.11, 0.09, 0.09) if id == "stone" else Color(0.17, 0.11, 0.07)
			s.roughness = 0.95
			if id == "stone":
				s.emission_enabled = true
				s.emission = Color(1.0, 0.26, 0.04)
				s.emission_energy_multiplier = 0.25
			m = s
		else:
			var s := ShaderMaterial.new()
			s.shader = preload("res://foes/ground_fire.gdshader") if id.begins_with("mark") else preload("res://foes/ground_flame.gdshader")
			s.set_shader_parameter("colour", Color(0.55, 0.95, 0.35) if id.ends_with("thorn") else Color(1.0, 0.36, 0.08))
			m = s
		_looks[id] = m
	return _looks[id]


static func forget() -> void:
	_looks.clear()


static func _disc() -> Mesh:
	var p := PlaneMesh.new()
	p.size = Vector2(2, 2)
	return p


static func _flame() -> Mesh:
	return _cone(12, 4, func(u: float) -> float: return lerpf(0.75, 0.16, pow(u, 0.7)), 2.6)


static func _spikes() -> Mesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := i * 2.399
		var r := 0.85 * sqrt(i / 7.0)
		var foot := Vector3(cos(a) * r, -0.1, sin(a) * r)
		var tip := foot * 1.25 + Vector3.UP * (1.9 - r)
		for k in 4:
			var x := Vector3(cos(TAU * k / 4.0), 0, sin(TAU * k / 4.0)) * 0.13
			var y := Vector3(cos(TAU * (k + 1) / 4.0), 0, sin(TAU * (k + 1) / 4.0)) * 0.13
			for v: Vector3 in [foot + x, tip, foot + y]:
				t.add_vertex(v)
	t.generate_normals()
	return t.commit()


## A broken boulder: a ball with its corners knocked in.
static func _rock() -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 9
	ball.rings = 5
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := ball.get_mesh_arrays()
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i: int in a[Mesh.ARRAY_INDEX]:
		var v := at[i]
		t.set_smooth_group(-1)
		t.add_vertex(v * (0.78 + 0.34 * absf(sin(v.x * 3.1 + v.y * 5.3 + v.z * 4.7))))
	t.generate_normals()
	return t.commit()


static func _cone(sides: int, rings: int, wide: Callable, tall: float) -> Mesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings:
		for i in sides:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var u := float(j + c.y) / rings
				var a := TAU * (i + c.x) / sides
				t.set_uv(Vector2(float(i + c.x) / sides, 1.0 - u))
				t.add_vertex(Vector3(cos(a) * wide.call(u), u * tall, sin(a) * wide.call(u)))
	t.generate_normals()
	return t.commit()
