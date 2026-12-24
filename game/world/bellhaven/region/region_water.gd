## Everything in Greater Bellhaven that runs or falls: the stream, its fall into
## the old brook, the falls of the gorge and the city, and the fountains, with
## foam and drifting spray where water lands.
class_name RegionWater
extends Node3D

const ACROSS := 6  # quads across a ribbon, enough for its waves

## [middle, drop] of every fall of a river, for the sound of it.
var falls: Array = []

var _spray_rule := {}
var _spray_look: QuadMesh


func setup(bank: RegionBank) -> void:
	if not bank.plan.has("stream"):  # a land with rivers only
		for id: String in bank.plan.rivers:
			_river(id.to_pascal_case(), bank.plan.rivers[id].points, bank.plan.rivers[id].half)
		return
	# The stream, white where it drops, and its last fall into the old brook.
	var run: Array[Vector3] = []
	for p: Array in bank.plan.stream:
		run.append(Vector3(p[0], p[1] - 0.06, p[2]))
	for at in range(0, run.size() - 1, 25):
		_ribbon("Stream", run.slice(at, mini(at + 26, run.size())), 1.75, 0.0, 170.0)
	var top: Vector3 = run[-1]
	var foot := Vector3(-60.0, -0.45, -86.0)
	var out := (foot - top) * Vector3(1, 0, 1)
	var land := Vector3(top.x, foot.y, top.z) + out * 0.62
	_ribbon("LongFall", [top, top + out * 0.12 + Vector3.DOWN * 0.5, top + out * 0.3 + Vector3.DOWN * 5.0, top + out * 0.45 + Vector3.DOWN * 11.0, land, foot], 1.7, 1.0, 420.0)
	_landing(land, 1.9)
	for f: Array in bank.plan.falls:
		var a := deg_to_rad(f[3])
		var d := Vector3(sin(a), 0, cos(a))
		var lip := Vector3(f[0], f[1], f[2])
		var end := Vector3(lip.x, f[5], lip.z) + d * 1.4
		_ribbon("CityFall", [lip - d * 1.6, lip, lip + d * 0.5 + Vector3.DOWN * 1.4, end], f[4] * 0.55, 1.0, 400.0)
		_landing(end, 1.2)
	for id: String in bank.plan.rivers:
		_river(id.to_pascal_case(), bank.plan.rivers[id].points, bank.plan.rivers[id].half)
	var beyond: Array = bank.plan.beyond.map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))
	_ribbon("Beyond", beyond, bank.plan.rivers.outflow.half, 0.0, 0.0, 22.0)
	# The snow river leaves its valley over the head of the gorge.
	_ribbon("GorgeFall", [Vector3(-386, 34, -353), Vector3(-383, 33.7, -353), Vector3(-379.5, 31.5, -353), Vector3(-376.5, 24, -353), Vector3(-374, 12, -352.6), Vector3(-372.4, -0.5, -352)], 3.6, 1.0, 700.0, 6.0)
	for side in [-4.0, 0.0, 4.0]:
		_landing(Vector3(-371.4, -0.45, -352.0 + side), 3.2)
	for piece: String in bank.kit:
		if bank.kit[piece].has("falls"):
			_fountains(bank, piece)


## A river from its source down: calm reaches and rapids, and between them falls.
func _river(id: String, points: Array, half: float) -> void:
	var from := 0
	var churn := 0.0  # metres of white water still to come from the last fall
	for i in range(1, points.size() + 1):
		var last := i == points.size()
		if not last and points[i][3] == points[from][3] and (i - from < 40 or points[from][3] == 1.0):
			continue
		var falling: bool = points[from][3] == 1.0
		var part: Array = points.slice(maxi(from - 1, 0), i).map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))
		if falling:
			var foot: Array = points[i - 1]
			var size := minf(half * 0.75 + (part[0].y - foot[1]) * 0.05, 4.5)
			_ribbon(id + "Fall", part, half * 0.94, 1.0, 750.0, half * 1.15)
			_landing(Vector3(foot[0], foot[1], foot[2]), size)
			churn = 6.0 + (part[0].y - foot[1]) * 0.7
			falls.append([part[0].lerp(Vector3(foot[0], foot[1], foot[2]), 0.7), part[0].y - foot[1]])
		elif part.size() > 1:
			# Wider than its bed, so the land draws the shoreline; it fades in from the lake.
			_ribbon(id, part, half * 1.3 + 0.5, 0.0, 420.0, 0.0, 30.0 if id == "Outflow" and from == 0 else 0.0, churn)
			churn = 0.0
		from = i


## Water along points, `half` metres to each side; white 1 is a free fall. It
## widens to `half_end` when that is given, and fades in over `dawn` metres;
## `churn` is how far below a fall it still runs white.
func _ribbon(id: String, points: Array, half: float, white: float, reach: float, half_end := 0.0, dawn := 0.0, churn := 0.0) -> void:
	points = _smooth(points)
	var rows: Array = []
	var run := 0.0
	for i in points.size():
		var p: Vector3 = points[i]
		if i > 0:
			run += p.distance_to(points[i - 1])
		var ahead: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := Vector3(-ahead.z, 0, ahead.x).normalized()
		var up := side.cross(ahead).normalized()
		if up.y < 0.0:
			up = -up
		var rapid := smoothstep(0.06, 0.5, -ahead.y)
		if churn > 0.0:
			rapid = maxf(rapid, 0.9 * (1.0 - smoothstep(0.0, churn, run)))
		var here := half if half_end == 0.0 else lerpf(half, half_end, i / float(points.size() - 1))
		var row: Array = []
		for k in ACROSS + 1:
			var s := k * 2.0 / ACROSS - 1.0
			# A fall bulges in the middle and closes in as it drops.
			row.append([p + side * s * here + up * (1.0 - s * s) * 0.12 * white, up, side, Vector2(s, run), rapid, 0.0 if dawn == 0.0 else 1.0 - smoothstep(0.0, dawn, run)])
		rows.append(row)
	_sheet(id, rows, white, half, 1.0, reach)


## Points a metre or two apart on a smooth line, so falls curve instead of folding.
func _smooth(points: Array) -> Array:
	var out: Array = []
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var n := clampi(ceili(a.distance_to(b) / 1.2), 1, 14)
		for k in n:
			out.append(a.cubic_interpolate(b, points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], k / float(n)))
	out.append(points[-1])
	return out


func _sheet(id: String, rows: Array, white: float, half: float, edges: float, reach: float, at := Transform3D.IDENTITY) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide: int = rows[0].size()
	for row: Array in rows:
		for v: Array in row:
			tool.set_uv(v[3])
			tool.set_uv2(Vector2(v[4], v[5] if v.size() > 5 else 0.0))
			tool.set_normal(v[1])
			tool.set_tangent(Plane(v[2], 1.0))
			tool.add_vertex(v[0])
	for i in rows.size() - 1:
		for k in wide - 1:
			var c := i * wide + k
			for q in [c, c + 1, c + wide, c + 1, c + wide + 1, c + wide]:
				tool.add_index(q)
	var it := MeshInstance3D.new()
	it.name = id
	it.mesh = tool.commit()
	it.transform = at
	var look: ShaderMaterial = Looks.brook().duplicate()
	look.set_shader_parameter("white", white)
	look.set_shader_parameter("speed", 1.2 + white * 1.6)
	look.set_shader_parameter("half_width", half)
	look.set_shader_parameter("edges", edges)
	it.material_override = look
	it.visibility_range_end = reach
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.add_to_group(&"region_running_water")
	add_child(it, true)


## A pool surface of `wide` metres round, with rings from where water lands at `ring`.
func _pool(at: Transform3D, wide: float, ring: float, foam: float, reach: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		for k: int in [-1, i, i + 1]:
			var v := Vector3.ZERO if k < 0 else Vector3(cos(k * TAU / 24), 0, sin(k * TAU / 24)) * wide
			tool.set_color(Color(ring / 10.0, foam, 0))
			tool.set_uv(Vector2(v.x, v.z))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(v)
	var it := MeshInstance3D.new()
	it.name = "Pool"
	it.mesh = tool.commit()
	it.transform = at
	it.material_override = Looks.basin()
	it.visibility_range_end = reach
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(it, true)


## White water and spray at the foot of a fall.
func _landing(at: Vector3, size: float) -> void:
	_pool(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05), size * 3.0, 0.0, 1.0, 220.0)
	_spray(at + Vector3.UP * 0.2, size, 22)


func _spray(at: Vector3, size: float, amount: int) -> void:
	if _spray_look == null:
		var soft := GradientTexture2D.new()
		soft.gradient = Gradient.new()
		soft.gradient.set_color(0, Color(1, 1, 1, 1))
		soft.gradient.set_color(1, Color(1, 1, 1, 0))
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		soft.width = 64
		soft.height = 64
		var look := StandardMaterial3D.new()
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		look.albedo_texture = soft
		look.albedo_color = Color(0.86, 0.93, 0.95, 0.3)
		look.vertex_color_use_as_albedo = true
		look.proximity_fade_enabled = true
		look.proximity_fade_distance = 0.5
		_spray_look = QuadMesh.new()
		_spray_look.material = look
	if not _spray_rule.has(size):
		var rule := ParticleProcessMaterial.new()
		rule.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		rule.emission_sphere_radius = size * 0.6
		rule.direction = Vector3.UP
		rule.spread = 55.0
		rule.initial_velocity_min = 0.5 + size * 0.35
		rule.initial_velocity_max = 0.9 + size * 0.8
		rule.gravity = Vector3(0.2, -0.9, 0.1)
		rule.scale_min = size * 0.35
		rule.scale_max = size * 0.95
		var fade := GradientTexture1D.new()
		fade.gradient = Gradient.new()
		fade.gradient.set_color(0, Color(1, 1, 1, 0))
		fade.gradient.set_color(1, Color(1, 1, 1, 0))
		fade.gradient.add_point(0.15, Color.WHITE)
		rule.color_ramp = fade
		_spray_rule[size] = rule
	var cloud := GPUParticles3D.new()
	cloud.name = "Spray"
	cloud.position = at
	cloud.amount = amount
	cloud.lifetime = 2.6
	cloud.preprocess = 2.6
	cloud.fixed_fps = 30
	cloud.process_material = _spray_rule[size]
	cloud.draw_pass_1 = _spray_look
	cloud.visibility_aabb = AABB(Vector3.ONE * -size * 3.0, Vector3.ONE * size * 6.0)
	cloud.visibility_range_end = 60.0 + size * 40.0
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud, true)


## Each tier spills over its rim: a round sheet of water and the pool it lands in.
func _fountains(bank: RegionBank, piece: String) -> void:
	for cell: Vector2i in bank.props.get(piece, {}):
		for at: Transform3D in bank.props[piece][cell]:
			_spill(at, bank.kit[piece].falls)
	for b: Array in bank.buildings:
		if b[0] == piece:
			_spill(b[1], bank.kit[piece].falls)


func _spill(at: Transform3D, falls: Array) -> void:
	for f: Array in falls:
		var middle := Vector3(f[0], 0, f[2])
		var rows: Array = []
		var drop: float = f[1] - f[4]
		var reach := 0.0
		for i in 7:
			var t := i / 6.0
			reach = f[3] * 0.96 + 0.16 * sqrt(drop) * t
			var y: float = f[1] + 0.02 - drop * t * t
			var row: Array = []
			for k in 25:
				var a := k * TAU / 24
				var o := Vector3(cos(a), 0, sin(a))
				row.append([middle + o * reach + Vector3.UP * y, o, Vector3(-o.z, 0, o.x), Vector2(k / 12.0 - 1.0, drop * t), 0.0])
			rows.append(row)
		_sheet("Spill", rows, 0.86, PI * f[3], 0.0, 90.0, at)
		_pool(at * Transform3D(Basis.IDENTITY, middle + Vector3.UP * (float(f[4]) + 0.02)), f[5], reach, 0.0, 110.0)
