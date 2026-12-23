## Draws and carries Greater Bellhaven's land: 64 m tiles that share four flat
## grids and take their shape from one height map, coarser with distance, with
## collision only around the player. Also the lake, the far mountains, the
## stream and its falls.
class_name RegionLand
extends Node3D

const TILE := 64
const BLOCK := 4  # tiles per side of the coarse far blocks
## Metres per quad, and the distance (from a tile's edge) where the next takes over.
const STEPS := [1, 2, 4]
const REACH := [70.0, 160.0, 330.0]
const FAR_STEP := 8
const SOLID_REACH := 26.0

var bank: RegionBank
var heights_map: ImageTexture
var normals_map: ImageTexture
var cover_a: ImageTexture
var cover_b: ImageTexture
var ground: ShaderMaterial
var solids := {}  # Vector2i -> StaticBody3D
var drawn := 0
var _grids := {}
var _tiles := {}  # Vector2i -> MeshInstance3D
var _blocks := {}
var _eye := Vector3.INF
var _core := PackedFloat32Array()


func setup(from: RegionBank) -> void:
	bank = from
	var size := bank.area.size + Vector2i.ONE
	heights_map = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, bank.heights.to_byte_array()))
	normals_map = ImageTexture.create_from_image(bank.normals)
	cover_a = ImageTexture.create_from_image(bank.cover_a)
	cover_b = ImageTexture.create_from_image(bank.cover_b)
	ground = _ground(false)
	for s: int in STEPS:
		_grids[s] = _grid(TILE, s, 0.4 + s * 0.6)
	_grids[FAR_STEP] = _grid(TILE * BLOCK, FAR_STEP, 6.0)
	var across := bank.area.size / TILE
	for bz in ceili(across.y / float(BLOCK)):
		for bx in ceili(across.x / float(BLOCK)):
			var tiles := Rect2i(bx * BLOCK, bz * BLOCK, BLOCK, BLOCK).intersection(Rect2i(Vector2i.ZERO, across))
			if tiles.size == Vector2i(BLOCK, BLOCK):
				_blocks[Vector2i(bx, bz)] = _tile(Vector2i(bx, bz) * BLOCK, BLOCK, FAR_STEP)
			for z in range(tiles.position.y, tiles.end.y):
				for x in range(tiles.position.x, tiles.end.x):
					_tiles[Vector2i(x, z)] = _tile(Vector2i(x, z), 1, STEPS[-1])
	_far()
	_water()


func _ground(far: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/bellhaven/region/region_ground.gdshader")
	m.set_shader_parameter("surface_colour", Looks.COLOUR)
	m.set_shader_parameter("surface_relief", Looks.RELIEF)
	m.set_shader_parameter("ground_map", cover_a)
	m.set_shader_parameter("cover_b", cover_b)
	m.set_shader_parameter("heights", heights_map)
	m.set_shader_parameter("normals", normals_map)
	m.set_shader_parameter("map_area", area4())
	m.set_shader_parameter("far_land", far)
	return m


## Treads the grass off along lines of [from, to, half width], for places added
## without a new bake. The meadow keeps off trodden ground by itself.
func tread(paths: Array) -> void:
	var map: Image = cover_a.get_image()
	for path: Array in paths:
		var from: Vector2 = path[0]
		var to: Vector2 = path[1]
		var half: float = path[2]
		var box := Rect2(from, Vector2.ZERO).expand(to).grow(half + 2.0)
		for z in range(floori(box.position.y), ceili(box.end.y)):
			for x in range(floori(box.position.x), ceili(box.end.x)):
				var at := Vector2i(x, z) - bank.area.position
				if not Rect2i(Vector2i.ZERO, map.get_size()).has_point(at):
					continue
				var here := Vector2(x, z)
				var gone := here.distance_to(Geometry2D.get_closest_point_to_segment(here, from, to))
				var c := map.get_pixelv(at)
				c.g = maxf(c.g, 1.0 - smoothstep(half - 0.9, half + 0.9, gone))
				map.set_pixelv(at, c)
	cover_a.update(map)


func area4() -> Vector4:
	return Vector4(bank.area.position.x, bank.area.position.y, bank.area.size.x, bank.area.size.y)


## Ground height anywhere in the region, the older core land included.
func height(x: float, z: float) -> float:
	var c := bank.core
	if x > c.position.x and z > c.position.y and x < c.end.x and z < c.end.y:
		if z >= VillageLand.Z0:
			return VillageLand.height(x, z)
		return bank.height(x, z) + 4.0
	return bank.height(x, z)


# --- Tiles ----------------------------------------------------------------------

## A flat grid of side metres with a skirt round it; the shader raises it.
func _grid(side: int, step: int, skirt: float) -> ArrayMesh:
	var n := side / step
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ids := PackedInt32Array()
	for z in n + 1:
		for x in n + 1:
			points.append(Vector3(x * step, 0, z * step))
			uvs.append(Vector2.ZERO)
	for z in n:
		for x in n:
			var a := z * (n + 1) + x
			ids.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	for edge in 4:
		var first := points.size()
		for i in n + 1:
			var at: Vector3 = [Vector3(i, 0, 0), Vector3(n - i, 0, n), Vector3(0, 0, n - i), Vector3(n, 0, i)][edge] * step
			points.append(at)
			uvs.append(Vector2.ZERO)
			points.append(at)
			uvs.append(Vector2(skirt, 0))
		for i in n:
			var a := first + i * 2
			ids.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = ids
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, ground)
	return mesh


func _tile(at: Vector2i, across: int, step: int) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.name = "Land_%d_%d_%d" % [at.x, at.y, across]
	it.mesh = _grids[step]
	var corner := bank.area.position + at * TILE
	var low := INF
	var high := -INF
	var w := bank.area.size.x + 1
	for z in range(0, TILE * across + 1, 4):
		for x in range(0, TILE * across + 1, 4):
			var y := bank.heights[(at.y * TILE + z) * w + at.x * TILE + x]
			low = minf(low, y)
			high = maxf(high, y)
	it.custom_aabb = AABB(Vector3(0, low - 7.0, 0), Vector3(TILE * across, high - low + 9.0, TILE * across))
	it.position = Vector3(corner.x, 0, corner.y)
	it.set_meta("step", step)
	it.visible = false
	add_child(it)
	return it


static func _gap(eye: Vector3, corner: Vector3, side: float) -> float:
	var dx := maxf(maxf(corner.x - eye.x, eye.x - corner.x - side), 0.0)
	var dz := maxf(maxf(corner.z - eye.z, eye.z - corner.z - side), 0.0)
	return sqrt(dx * dx + dz * dz)


## Picks each tile's detail for a viewer here. Cheap: runs when the eye has moved.
func look_from(eye: Vector3, force := false) -> void:
	if not force and eye.distance_squared_to(_eye) < 36.0:
		return
	_eye = eye
	drawn = 0
	var coarse := {}
	for key: Vector2i in _blocks:
		var block: MeshInstance3D = _blocks[key]
		block.visible = _gap(eye, block.position, TILE * BLOCK) > REACH[2]
		coarse[key] = block.visible
		drawn += int(block.visible)
	for key: Vector2i in _tiles:
		var tile: MeshInstance3D = _tiles[key]
		tile.visible = not coarse.get(key / BLOCK, false)
		if not tile.visible:
			continue
		drawn += 1
		var gap := _gap(eye, tile.position, TILE)
		var step: int = STEPS[0] if gap < REACH[0] else (STEPS[1] if gap < REACH[1] else STEPS[2])
		if tile.get_meta("step") != step:
			tile.set_meta("step", step)
			tile.mesh = _grids[step]
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if gap < 95.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Solid ground around whoever walks here. Returns how many tiles it made.
func firm(at: Vector3, most := 1) -> int:
	var made := 0
	var lo := Vector2i(((Vector2(at.x, at.z) - Vector2.ONE * SOLID_REACH - Vector2(bank.area.position)) / TILE).floor())
	var hi := Vector2i(((Vector2(at.x, at.z) + Vector2.ONE * SOLID_REACH - Vector2(bank.area.position)) / TILE).floor())
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var key := Vector2i(x, z)
			if _tiles.has(key) and not solids.has(key) and made < most:
				solids[key] = _solid(key)
				made += 1
	for key: Vector2i in solids.keys():
		if _gap(at, (_tiles[key] as MeshInstance3D).position, TILE) > SOLID_REACH + 40.0:
			(solids[key] as Node).queue_free()
			solids.erase(key)
	return made


func _solid(key: Vector2i) -> StaticBody3D:
	var w := bank.area.size.x + 1
	var data := PackedFloat32Array()
	var corner := bank.area.position + key * TILE
	for z in TILE + 1:
		var row := (key.y * TILE + z) * w + key.x * TILE
		data.append_array(bank.heights.slice(row, row + TILE + 1))
	var c := bank.core
	if Rect2i(corner, Vector2i(TILE, TILE)).intersects(c):
		# Core land is drawn by older meshes; outside the village walls its shape
		# is still ours to carry. Inside them market.tscn's own floors do that.
		for z in TILE + 1:
			for x in TILE + 1:
				var p := corner + Vector2i(x, z)
				var walled := p.x > -17 and p.x < 6 and p.y > -54 and p.y < 14
				if p.x > c.position.x and p.y > c.position.y and p.x < c.end.x and p.y < c.end.y and not walled:
					data[z * (TILE + 1) + x] += 4.0
	var shape := HeightMapShape3D.new()
	shape.map_width = TILE + 1
	shape.map_depth = TILE + 1
	shape.map_data = data
	var holder := CollisionShape3D.new()
	holder.shape = shape
	var body := StaticBody3D.new()
	body.name = "Solid_%d_%d" % [key.x, key.y]
	body.position = Vector3(corner.x + TILE * 0.5, 0, corner.y + TILE * 0.5)
	body.add_child(holder)
	add_child(body)
	return body


# --- Beyond and below --------------------------------------------------------------

func _far() -> void:
	var g := bank.far_grid
	var n := int(g.w)
	var step := g.z
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var ids := PackedInt32Array()
	var h := bank.far_heights
	for z in n + 1:
		for x in n + 1:
			var i := z * (n + 1) + x
			points.append(Vector3(g.x + x * step, h[i], g.y + z * step))
			var dx := h[i + (1 if x < n else 0)] - h[i - (1 if x > 0 else 0)]
			var dz := h[i + (n + 1 if z < n else 0)] - h[i - (n + 1 if z > 0 else 0)]
			normals.append(Vector3(-dx, step * 2.0, -dz).normalized())
			if x < n and z < n and maxf(maxf(h[i], h[i + 1]), maxf(h[i + n + 1], h[i + n + 2])) > -30.0:
				ids.append_array([i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _ground(true))
	var it := MeshInstance3D.new()
	it.name = "FarLand"
	it.mesh = mesh
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(it)


func _water() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(770, 960)
	sheet.subdivide_width = 110
	sheet.subdivide_depth = 137
	var lake := MeshInstance3D.new()
	lake.name = "Lake"
	lake.mesh = sheet
	lake.position = Vector3(-10, bank.plan.water, -210)
	lake.material_override = Looks.lake()
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
	var pond: Array = bank.plan.pond
	var still := MeshInstance3D.new()
	still.name = "Pond"
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * (float(pond[3]) * 2.0 + 14.0)
	disc.subdivide_width = 8
	disc.subdivide_depth = 8
	still.mesh = disc
	still.position = Vector3(pond[0], pond[1] - 0.12, pond[2])
	still.material_override = Looks.lake()
	still.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(still)
	# The stream, white where it drops, and its last fall into the old brook.
	var run: Array[Vector3] = []
	for p: Array in bank.plan.stream:
		run.append(Vector3(p[0], p[1] - 0.06, p[2]))
	var at := 0
	while at < run.size() - 1:
		var part := run.slice(at, mini(at + 26, run.size()))
		var steep := 0.0
		for i in part.size() - 1:
			steep = maxf(steep, (part[i].y - part[i + 1].y) / maxf(part[i].distance_to(part[i + 1]), 0.01))
		_ribbon("Stream", part, 1.75, clampf(steep * 1.4, 0.05, 1.0), 150.0)
		at += 25
	var top: Vector3 = run[-1]
	var foot := Vector3(-60.0, -0.45, -86.0)
	var out := (foot - top) * Vector3(1, 0, 1)
	_ribbon("LongFall", [top, top + out * 0.12 + Vector3.DOWN * 0.5, top + out * 0.3 + Vector3.DOWN * 5.0, top + out * 0.45 + Vector3.DOWN * 11.0, Vector3(top.x, foot.y, top.z) + out * 0.62, foot], 1.7, 1.0, 420.0)
	for f: Array in bank.plan.falls:
		var a := deg_to_rad(f[3])
		var d := Vector3(sin(a), 0, cos(a))
		var lip := Vector3(f[0], f[1], f[2])
		_ribbon("CityFall", [lip - d * 1.6, lip, lip + d * 0.5 + Vector3.DOWN * 1.4, Vector3(lip.x, f[5], lip.z) + d * 1.4], f[4] * 0.55, 1.0, 400.0)
	# The gorge river starts as a fall off the western cliff.
	_ribbon("GorgeFall", [Vector3(-392, 34, -353), Vector3(-383, 33, -353), Vector3(-379, 28, -353), Vector3(-375.5, 14, -352), Vector3(-372, -0.5, -352)], 6.5, 1.0, 700.0)


func _ribbon(id: String, points: Array, half: float, white: float, reach: float) -> void:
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
			tool.set_normal((side.normalized().cross(ahead) * signf(side.normalized().cross(ahead).y + 0.0001)).normalized())
			tool.set_tangent(Plane(side.normalized(), 1.0))
			tool.add_vertex(p + side * s)
	var it := MeshInstance3D.new()
	it.name = id
	it.mesh = tool.commit()
	var look: ShaderMaterial = Looks.brook().duplicate()
	look.set_shader_parameter("white", white)
	look.set_shader_parameter("speed", 1.2 + white * 1.6)
	it.material_override = look
	it.visibility_range_end = reach
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.add_to_group(&"region_running_water")
	add_child(it, true)
