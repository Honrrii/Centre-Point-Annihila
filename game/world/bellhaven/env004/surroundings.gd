## ENV-004: dresses the Bellhaven graybox as a finished settlement.
##
## market.tscn keeps its collision, NPCs, quests and scripts. This node hides the
## graybox meshes it replaces and puts painted land, buildings, props, plants,
## smoke and moving parts in their place. No graybox node is deleted or moved.
##
## Layout lives in the tables below. Positions are (x, y, z) in village metres;
## y NAN means "stand on the ground". Building fronts face +Z before turning.
class_name Surroundings
extends Node3D

## [piece, x, y, z, yaw degrees]
const BUILDINGS := [
	["cottage_netmaker", -10.5, 0.0, 6.0, 90.0],
	["cottage_teal", -11.0, 0.0, -4.0, 90.0],
	["smithy", -10.0, 0.0, -14.0, 90.0],
	["tavern", -9.0, 0.05, -49.0, 0.0],
	["cottage_ochre", -1.0, 0.05, -49.5, 0.0],
	["boathouse", 3.0, 0.05, -45.0, 0.0],
	["cottage_hill", -20.0, NAN, -6.0, 90.0],
	["cottage_thatch", -26.0, NAN, -22.0, 75.0],
	["cottage_ochre", -20.5, NAN, -34.0, 98.0],
	["watermill", -38.0, NAN, 8.0, 0.0],
	["windmill", -50.0, NAN, -27.0, 62.0],
	["farmhouse", -9.0, NAN, 27.0, 160.0],
	["monastery", -40.0, 6.4, -58.0, 0.0],
	["bridge", -6.0, 0.0, -58.0, 0.0],
	["warehouse", 14.2, 0.0, -50.6, 0.0],
	["watchtower", 46.0, -0.4, -84.0, 200.0],
	["market_stall", 2.6, 0.06, -31.4, 180.0],
]
## Chimney tops: piece -> local positions smoke rises from.
const CHIMNEYS := {
	"cottage_netmaker": [Vector3(0.88, 6.15, -1.4)], "cottage_teal": [Vector3(0.88, 6.25, -1.4)],
	"cottage_ochre": [Vector3(0.88, 6.05, -1.4)], "cottage_hill": [Vector3(-0.8, 5.7, -1.23)],
	"cottage_thatch": [Vector3(-0.8, 5.7, 1.12)], "tavern": [Vector3(-0.9, 9.1, -1.6)],
	"smithy": [Vector3(-0.75, 6.5, 2.4)], "farmhouse": [Vector3(-3.2, 6.7, -0.4)],
}
## Warm lights that come on with the lamps: [position, energy, range].
const HEARTHS := [
	[Vector3(-6.3, 1.3, -13.3), 1.5, 5.5],  # the forge
	[Vector3(-9.0, 2.3, -45.2), 0.8, 6.0],  # tavern door
	[Vector3(-7.4, 2.0, 6.5), 0.55, 4.5], [Vector3(-7.6, 2.0, -3.5), 0.55, 4.5],
	[Vector3(-1.4, 2.0, -46.2), 0.5, 4.5], [Vector3(2.6, 2.1, -32.0), 0.7, 5.0],
	[Vector3(-6.0, 2.6, -53.2), 0.7, 6.0], [Vector3(-6.0, 2.6, -62.8), 0.7, 6.0],
	[Vector3(14.2, 2.6, -43.4), 0.9, 8.0], [Vector3(-39.5, 9.2, -53.4), 0.9, 8.0],
]
## The lane lamps hours.gd lights.
const LAMPS := [Vector3(-3.65, 0, -11), Vector3(2.55, 0, -21), Vector3(-5.85, 0, -29), Vector3(5.45, 0, -33.4), Vector3(-5.32, 0, -37.7), Vector3(5.38, 0, -39.2)]
## [piece, x, y, z, yaw, collides]
const PROPS := [
	# South homes: nets, washing, kitchen gardens.
	["laundry", -13.9, NAN, 1.6, 10.0, false], ["garden_bed", -10.8, NAN, 1.6, 0.0, true], ["garden_bed", -10.2, NAN, 10.6, 4.0, true],
	["woodpile", -11.2, NAN, -7.5, 0.0, true], ["garden_bed", -7.2, NAN, -1.0, 90.0, true], ["supper_spread", -2.2, 0.0, 4.5, 0.0, false],
	["fence_run", -7.7, NAN, 11.2, 0.0, true], ["fence_run", -4.7, NAN, 11.5, 6.0, true],
	# The well and the washing steps, where the lane opens to the lake.
	["well", 4.35, NAN, -6.4, 20.0, true], ["bench_wood", 5.2, NAN, -2.6, 96.0, true], ["landing_steps", 7.35, -0.8, -11.0, -90.0, false],
	["bench_wood", 5.4, NAN, 7.0, 84.0, true],
	# The smith's yard.
	["handcart", -4.4, NAN, -17.9, 35.0, true], ["woodpile", -13.6, NAN, -10.6, 0.0, true],
	# Market plaza.
	["tavern_table", -7.6, 0.06, -44.0, 8.0, true], ["tavern_table", -10.9, 0.06, -44.3, -12.0, true],
	["fishing_corner", 5.1, 0.06, -42.6, -90.0, true], ["fish_rack", -7.0, 0.05, -32.0, 0.0, false],
	["produce_corner", -0.4, 0.05, -45.7, 0.0, true], ["pigeons", -5.7, 0.06, -34.9, 30.0, false], ["pigeons", 1.7, 0.06, -37.6, 200.0, false],
	["banner", -11.6, 3.0, -44.6, 0.0, false], ["bench_wood", 5.6, 0.06, -46.6, 90.0, true],
	# On the hillside.
	["laundry", -17.6, NAN, -10.6, 80.0, false], ["woodpile", -23.5, NAN, -26.0, 60.0, false], ["garden_bed", -17.0, NAN, -37.2, 90.0, false],
	["handcart", -34.0, NAN, 14.2, 120.0, false], ["fence_run", -27.6, NAN, -17.6, 20.0, false], ["fence_run", -24.7, NAN, -18.4, 8.0, false],
	["well", -14.6, NAN, 22.0, 0.0, false], ["garden_bed", -3.6, NAN, 27.5, 90.0, false], ["garden_bed", -1.8, NAN, 27.7, 90.0, false], ["garden_bed", 0.0, NAN, 27.9, 90.0, false],
]
## Dry-stone walls and fences that mark where the village ends: [piece, from, to].
const EDGES := [
	["stone_wall", Vector2(-15.9, 12.6), Vector2(-15.9, -7.0)], ["stone_wall", Vector2(-15.9, -10.0), Vector2(-15.9, -29.0)],
	["fence_run", Vector2(-15.4, 12.75), Vector2(-0.6, 12.75)], ["fence_run", Vector2(2.4, 12.75), Vector2(7.0, 12.75)],
	["stone_wall", Vector2(-13.0, -51.6), Vector2(-16.0, -51.6)], ["fence_run", Vector2(-47.0, -8.0), Vector2(-47.0, 16.0)],
]
## Graybox meshes this node replaces. Their collision shapes stay as they are.
const REPLACED := ["Ground", "QuayNorth", "QuayPlaza", "Shallows", "Lane", "Plaza", "Cottage0", "Cottage1", "Cottage2", "NorthHouse", "NetStore",
	"RackPost", "RackNet", "Terrace", "HillCottage", "Mill", "Falls", "Hilltop", "StoneCrossing", "Fields", "FarHill"]

## Set by hours.gd: 0 by day, 1 at night.
var night := 0.0
var smoke: Array[GPUParticles3D] = []
var fireflies: GPUParticles3D
var leaves: GPUParticles3D
var motes: GPUParticles3D
var build_ms := 0.0
var _kit := {}
var _wheel: Node3D
var _sails: Node3D
var _solid: StaticBody3D


func _ready() -> void:
	var t0 := Time.get_ticks_usec()
	var source := preload("res://assets/bellhaven/env004/village_kit.glb").instantiate()
	for piece in source.find_children("*", "MeshInstance3D", true, false):
		_kit[String(piece.name)] = piece.mesh
		piece.mesh.surface_set_material(0, Looks.painted())
	source.free()
	_solid = StaticBody3D.new()
	_solid.name = "Solids"
	add_child(_solid)
	_hide_graybox()
	_build_land()
	_build_houses()
	_build_props()
	_build_far()
	_build_stream()
	_build_air()
	_dress_pier()
	build_ms = (Time.get_ticks_usec() - t0) / 1000.0
	Perf.record_load("Bellhaven surroundings built", build_ms)


## What hours.gd lights: lamp posts, and rows as in HEARTHS.
func lamp_posts() -> Array:
	return LAMPS


func hearths() -> Array:
	return HEARTHS


## Ground height under the village or North Road.
func ground(x: float, z: float) -> float:
	if z >= VillageLand.Z0:
		return VillageLand.height(x, z)
	return ($"../Outskirts" as NorthRoad).height(x, z)


func _hide_graybox() -> void:
	var gray := $"../Graybox"
	for item in gray.get_children():
		if not item is MeshInstance3D:
			continue
		if item.name.begins_with("@") and item.position.is_equal_approx(Vector3(-5.5, 1, -32)):
			item.hide()  # the second net-rack post
		for start: String in REPLACED:
			if item.name.begins_with(start):
				item.hide()
	gray.get_node("Lake").material_override = Looks.lake()
	for id in ["SupperTable", "Bench", "TableLeg", "@MeshInstance3D@5", "@MeshInstance3D@7", "Crate0", "Crate1", "Crate2"]:
		var item := gray.get_node_or_null(NodePath(id)) as MeshInstance3D
		if item:
			item.material_override = Looks.tinted(4, Color("8a5a38"), 0.8)
	(gray.get_node("Tablecloth") as MeshInstance3D).material_override = Looks.tinted(9, Color("b8443a"), 1.2)


# --- Land -------------------------------------------------------------------

func _build_land() -> void:
	for id in ["land", "vista"]:
		var land := MeshInstance3D.new()
		land.name = id.capitalize()
		land.mesh = load("res://world/bellhaven/env004/baked/%s.res" % id)
		land.material_override = Looks.ground()
		if id == "vista":
			land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(land)
	var shape := CollisionShape3D.new()
	shape.name = "Greens"
	shape.shape = preload("res://world/bellhaven/env004/baked/land_shape.res")
	_solid.add_child(shape)
	# The stone quay along the plaza, from big weathered blocks.
	var quay := MeshInstance3D.new()
	quay.name = "Quay"
	var block := BoxMesh.new()
	block.size = Vector3(0.85, 2.0, 20.3)
	quay.mesh = block
	quay.position = Vector3(6.15, -0.92, -40)
	quay.material_override = Looks.tinted(0, Color("b3a692"), 0.45)
	add_child(quay)


## Weed, rope, floats and bracing on the boardwalk's piles.
func _dress_pier() -> void:
	var kit := preload("res://assets/bellhaven/env004/harbor_kit.glb").instantiate()
	var piles := MeshInstance3D.new()
	piles.name = "PierPiles"
	piles.mesh = kit.get_node("pier_piles").mesh
	piles.material_override = Looks.painted()
	piles.position = Vector3(8, -0.55, -36)
	add_child(piles)
	kit.free()


# --- Buildings and props ------------------------------------------------------

func place(piece: String, x: float, y: float, z: float, yaw: float, scale_by := 1.0) -> MeshInstance3D:
	if not _kit.has(piece):
		push_error("village_kit.glb has no piece " + piece)
		return null
	var it := MeshInstance3D.new()
	it.name = piece.to_pascal_case()
	it.mesh = _kit[piece]
	it.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * scale_by), Vector3(x, ground(x, z) if is_nan(y) else y, z))
	add_child(it, true)
	return it


## A box around a piece, a little inside its outline, so it can't be walked through.
func _block(it: MeshInstance3D, shrink := 0.12) -> void:
	var bounds := it.mesh.get_aabb()
	_box(it.transform * bounds.get_center(), Vector3(maxf(bounds.size.x - shrink * 2, 0.15), bounds.size.y, maxf(bounds.size.z - shrink * 2, 0.15)), it.transform.basis)


func _box(centre: Vector3, size: Vector3, turned := Basis.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = Transform3D(turned.orthonormalized(), centre)
	_solid.add_child(shape)


func _build_houses() -> void:
	for row in BUILDINGS:
		var it := place(row[0], row[1], row[2], row[3], row[4])
		for top: Vector3 in CHIMNEYS.get(row[0], []):
			_smoke(it.transform * top, 1.5 if row[0] == "smithy" else 1.0)
		match row[0]:
			"watermill":
				_wheel = place("mill_rotor", it.position.x + 4.1, it.position.y + 2.75, it.position.z, 0.0)
			"windmill":
				_sails = place("windmill_sails", 0, 0, 0, row[4])
				_sails.position = it.transform * Vector3(0, 7.15, 3.25)
			"market_stall":
				_box(it.position + Vector3(0, 0.5, 0.0), Vector3(3.6, 1.1, 1.3))
			"smithy":
				# Forge, anvil and posts under the lean-to; the floor between stays open.
				_box(it.transform * Vector3(-0.75, 1.0, 3.05), Vector3(1.7, 2.0, 1.05), it.transform.basis)
				_box(it.transform * Vector3(1.0, 0.45, 3.85), Vector3(0.6, 0.9, 0.6), it.transform.basis)
				for x in [-2.1, 0.55, 2.1]:
					_box(it.transform * Vector3(x, 1.2, 4.95), Vector3(0.3, 2.4, 0.3), it.transform.basis)
			"bridge":
				for side in [-1.95, 1.95]:
					_box(it.position + Vector3(side, 1.3, 0), Vector3(0.16, 1.0, 9.6))
	if not GreaterBellhaven.wanted():
		_shut_doors()
	for at: Vector3 in LAMPS:
		var lamp := place("post_lamp", at.x, ground(at.x, at.z), at.z, 0.0 if at.x < 0 else 180.0)
		lamp.visibility_range_end = 90.0
		_box(lamp.position + Vector3.UP, Vector3(0.18, 2.0, 0.18))


## Without the region nobody hangs doors or furnishes rooms: every doorway the
## kit leaves open gets a plain shut one.
func _shut_doors() -> void:
	var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RegionInteriors.FILE))
	for id: String in rows:
		if not rows[id].has("place"):
			continue
		var p: Array = rows[id].place
		var house := Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])), Vector3(p[0], ground(p[0], p[2]) if p[1] == null else p[1], p[2]))
		for d: Array in rows[id].doors:
			var leaf := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(d[4], d[5], 0.08)
			leaf.mesh = box
			leaf.material_override = Looks.tinted(4, Color("8a5a38"), 0.8)
			leaf.transform = house * Transform3D(Basis(Vector3.UP, deg_to_rad(d[3])), Vector3(d[0], d[1], d[2])) * Transform3D(Basis.IDENTITY, Vector3(0, d[5] * 0.5, -0.06))
			add_child(leaf)


func _build_props() -> void:
	for row in PROPS:
		var it := place(row[0], row[1], row[2], row[3], row[4])
		# Small dressing stops costing anything once it is too small to read.
		it.visibility_range_end = 55.0 if it.mesh.get_aabb().size.y < 1.4 else 80.0
		if row[0] not in ["well", "laundry", "tavern_table", "handcart", "fishing_corner", "fish_rack"]:
			it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if row[5]:
			_block(it)
	for edge in EDGES:
		var a: Vector2 = edge[1]
		var b: Vector2 = edge[2]
		var n := maxi(1, roundi(a.distance_to(b) / 3.0))
		var places: Array[Transform3D] = []
		var along := (b - a).normalized()
		var yaw := atan2(-along.y, along.x)
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			var e := along * 1.5
			var rise := ground(p.x + e.x, p.y + e.y) - ground(p.x - e.x, p.y - e.y)
			var turned := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, atan2(rise, 3.0))
			places.append(Transform3D(turned.scaled_local(Vector3(a.distance_to(b) / n / 3.0, 1, 1)), Vector3(p.x, ground(p.x, p.y) - 0.06, p.y)))
		_many(edge[0], places, 90.0)


func _many(piece: String, places: Array[Transform3D], reach: float) -> MultiMeshInstance3D:
	var items := MultiMesh.new()
	items.transform_format = MultiMesh.TRANSFORM_3D
	items.mesh = _kit[piece]
	items.instance_count = places.size()
	for i in places.size():
		items.set_instance_transform(i, places[i])
	var batch := MultiMeshInstance3D.new()
	batch.name = piece.to_pascal_case() + "Row"
	batch.multimesh = items
	batch.visibility_range_end = reach
	add_child(batch, true)
	return batch


func _build_far() -> void:
	var bank: FloraBank = preload("res://world/bellhaven/env004/baked/flora.res")
	for piece: String in bank.houses:
		var places: Array[Transform3D] = []
		places.assign(bank.houses[piece])
		_many(piece, places, 0.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for kind in ["far_oak", "far_pine", "far_maple"]:
		Flora.plant_buffers(self, kind, bank.cells[kind])


## The mill stream: down the flume, off the wheel and away under the hill road.
func _build_stream() -> void:
	var mill := BUILDINGS.filter(func(r): return r[0] == "watermill")[0] as Array
	var base := ground(mill[1], mill[3])
	var top := Vector3(mill[1] + 4.1, base + 5.5, mill[3])
	var points := [top + Vector3(0, 0.02, -5.9), top + Vector3(0, 0, -1.0), top + Vector3(0, -0.1, 0.9), top + Vector3(0.1, -1.6, 2.6), top + Vector3(0.2, -5.6, 3.0)]
	_ribbon("MillRace", points, 0.45, 1.0)


func _ribbon(id: String, points: Array, half: float, white: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var run := 0.0
	for i in points.size():
		var p: Vector3 = points[i]
		if i > 0:
			run += p.distance_to(points[i - 1])
		var ahead: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := Vector3(-ahead.z, 0, ahead.x).normalized() * half
		for s in [-1.0, 1.0]:
			tool.set_uv(Vector2(s, run))
			tool.set_normal(side.normalized().cross(ahead).abs())
			tool.set_tangent(Plane(side.normalized(), 1.0))
			tool.add_vertex(p + side * s)
	var it := MeshInstance3D.new()
	it.name = id
	it.mesh = tool.commit()
	it.material_override = Looks.brook().duplicate()
	it.material_override.set_shader_parameter("white", white)
	it.material_override.set_shader_parameter("speed", 2.6)
	it.material_override.set_shader_parameter("half_width", half)
	it.add_to_group(&"region_running_water")
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(it)


# --- Air: smoke, leaves, motes, fireflies --------------------------------------

func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.42))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	return t


func _billboard(size: float, colour: Color, glow := 0.0) -> QuadMesh:
	if _dot == null:
		_dot = _soft_dot()
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _dot
	m.albedo_color = colour
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow > 0.0 else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.disable_receive_shadows = true
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = glow
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = m
	return q


var _dot: GradientTexture2D
var _smoke_look: QuadMesh
var _smoke_rule: ParticleProcessMaterial


func _smoke(at: Vector3, weight := 1.0) -> void:
	if _smoke_look == null:
		_smoke_look = _billboard(1.0, Color(0.80, 0.80, 0.82, 0.34))
		_smoke_rule = ParticleProcessMaterial.new()
		_smoke_rule.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		_smoke_rule.emission_sphere_radius = 0.1
		_smoke_rule.direction = Vector3.UP
		_smoke_rule.spread = 7.0
		_smoke_rule.initial_velocity_min = 0.5
		_smoke_rule.initial_velocity_max = 0.8
		_smoke_rule.gravity = Vector3(0.10, 0.02, 0.045)  # the lake breeze, same way the leaves lean
		_smoke_rule.damping_min = 0.02
		_smoke_rule.damping_max = 0.05
		_smoke_rule.angle_min = 0.0
		_smoke_rule.angle_max = 360.0
		_smoke_rule.turbulence_enabled = true
		_smoke_rule.turbulence_noise_strength = 0.35
		_smoke_rule.turbulence_noise_scale = 2.4
		var grow := Curve.new()
		grow.max_value = 3.0
		grow.add_point(Vector2(0, 0.32))
		grow.add_point(Vector2(1, 2.6))
		var grow_map := CurveTexture.new()
		grow_map.curve = grow
		_smoke_rule.scale_curve = grow_map
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0))
		fade.set_color(1, Color(1, 1, 1, 0))
		fade.add_point(0.1, Color(1, 1, 1, 1))
		fade.add_point(0.45, Color(1, 1, 1, 0.55))
		var fade_map := GradientTexture1D.new()
		fade_map.gradient = fade
		_smoke_rule.color_ramp = fade_map
	var puff := GPUParticles3D.new()
	puff.name = "Smoke"
	puff.position = at
	puff.amount = int(14 * weight)
	puff.lifetime = 9.0
	puff.preprocess = 9.0
	puff.randomness = 0.4
	puff.fixed_fps = 20
	puff.process_material = _smoke_rule
	puff.draw_pass_1 = _smoke_look
	puff.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(10, 12, 9))
	puff.visibility_range_end = 150.0
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puff, true)
	smoke.append(puff)


## A cloud of particles that keeps around the camera.
func _drift(id: String, amount: int, life: float, extent: Vector3, look: Mesh) -> GPUParticles3D:
	var rule := ParticleProcessMaterial.new()
	rule.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rule.emission_box_extents = extent
	rule.direction = Vector3(0.9, -0.15, 0.4)
	rule.spread = 25.0
	rule.gravity = Vector3.ZERO
	rule.turbulence_enabled = true
	rule.turbulence_noise_strength = 0.8
	rule.turbulence_noise_scale = 3.0
	var out := GPUParticles3D.new()
	out.name = id
	out.amount = amount
	out.lifetime = life
	out.preprocess = life
	out.local_coords = false
	out.fixed_fps = 30
	out.process_material = rule
	out.draw_pass_1 = look
	out.visibility_aabb = AABB(-extent * 1.6, extent * 3.2)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
	return out


func _build_air() -> void:
	var leaf := StandardMaterial3D.new()
	leaf.albedo_texture = preload("res://assets/bellhaven/env004/foliage.png")
	leaf.uv1_scale = Vector3(0.25, 0.5, 1)
	leaf.uv1_offset = Vector3(0.25, 0, 0)
	leaf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf.alpha_scissor_threshold = 0.42
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.vertex_color_use_as_albedo = true
	leaf.roughness = 0.9
	var quad := QuadMesh.new()
	quad.size = Vector2(0.17, 0.17)
	quad.material = leaf
	leaves = _drift("DriftingLeaves", 70, 11.0, Vector3(17, 4.5, 17), quad)
	var fall: ParticleProcessMaterial = leaves.process_material
	fall.gravity = Vector3(0.05, -0.13, 0.03)
	fall.initial_velocity_min = 0.3
	fall.initial_velocity_max = 0.9
	fall.particle_flag_rotate_y = true
	fall.angle_min = -180
	fall.angle_max = 180
	fall.angular_velocity_min = -140
	fall.angular_velocity_max = 140
	fall.scale_min = 0.6
	fall.scale_max = 1.3
	var hues := Gradient.new()
	hues.set_color(0, Color(0.95, 0.42, 0.12))
	hues.set_color(1, Color(0.98, 0.80, 0.26))
	var hue_map := GradientTexture1D.new()
	hue_map.gradient = hues
	fall.color_initial_ramp = hue_map

	motes = _drift("SunMotes", 90, 7.0, Vector3(9, 2.5, 9), _billboard(0.035, Color(1, 0.93, 0.72, 0.55), 0.7))
	motes.process_material.initial_velocity_max = 0.12
	fireflies = _drift("Fireflies", 60, 6.0, Vector3(15, 1.1, 15), _billboard(0.075, Color(0.85, 1.0, 0.42, 0.95), 5.0))
	var blink := Curve.new()
	for p in [[0, 0], [0.15, 1], [0.32, 0.1], [0.5, 1], [0.66, 0.05], [0.84, 0.9], [1, 0]]:
		blink.add_point(Vector2(p[0], p[1]))
	var blink_map := CurveTexture.new()
	blink_map.curve = blink
	fireflies.process_material.scale_curve = blink_map
	fireflies.process_material.initial_velocity_max = 0.25


var _follow := 0.0

func _process(delta: float) -> void:
	if _wheel:
		_wheel.rotate_x(delta * 0.55)
	if _sails:
		_sails.rotate_object_local(Vector3.BACK, delta * (0.42 + 0.1 * sin(Time.get_ticks_msec() * 0.0002)))
	_follow -= delta
	if _follow > 0.0:
		return
	_follow = 0.3
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var p := eye.global_position
	var outside := p.y > -10.0
	leaves.global_position = p + Vector3(0, 2.0, 0)
	motes.global_position = p
	fireflies.global_position = Vector3(p.x, ground(p.x, p.z) + 1.0, p.z) if outside else p
	leaves.emitting = outside and p.x < 14.0
	motes.emitting = outside and night < 0.4
	fireflies.emitting = outside and night > 0.55 and p.x < 12.0
