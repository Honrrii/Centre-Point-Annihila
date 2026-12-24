## Draws and carries Greater Bellhaven's land: 64 m tiles that share four flat
## grids and take their shape from one height map, coarser with distance, with
## collision only around the player. Also the lake and the far mountains; what
## runs and falls is region_water.gd.
class_name RegionLand
extends Node3D

const TILE := 64
const BLOCK := 4  # tiles per side of the coarse far blocks
## Metres per quad, and the distance (from a tile's edge) where the next takes over.
const STEPS := [1, 2, 4]
const REACH := [70.0, 160.0, 330.0]
const FAR_STEP := 8
const SOLID_REACH := 26.0

## The graphics settings for land (quality.gd): how far its finest shape reaches,
## and how far any but the coarsest does.
static var detail := 1.0
static var distance := 1.0

var bank: RegionBank
var heights_map: ImageTexture
var normals_map: ImageTexture
var cover_a: ImageTexture
var cover_b: ImageTexture
var cover_c: ImageTexture
var shore: ImageTexture
var ground: ShaderMaterial
var solids := {}  # Vector2i -> StaticBody3D
var drawn := 0
var _grids := {}
var _tiles := {}  # Vector2i -> MeshInstance3D
var _blocks := {}
var _eye := Vector3.INF
var _reach := Vector3.ZERO
var _beyond: ShaderMaterial
var _core := PackedFloat32Array()


func setup(from: RegionBank) -> void:
	bank = from
	var size := bank.area.size + Vector2i.ONE
	heights_map = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, bank.heights.to_byte_array()))
	normals_map = ImageTexture.create_from_image(bank.normals)
	cover_a = ImageTexture.create_from_image(bank.cover_a)
	cover_b = ImageTexture.create_from_image(bank.cover_b)
	if bank.cover_c:  # a land baked before there was one goes without
		cover_c = ImageTexture.create_from_image(bank.cover_c)
	shore = ImageTexture.create_from_image(bank.shore)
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
	m.set_shader_parameter("shore", shore)
	m.set_shader_parameter("heights", heights_map)
	m.set_shader_parameter("normals", normals_map)
	m.set_shader_parameter("map_area", area4())
	m.set_shader_parameter("far_land", far)
	m.set_shader_parameter("cover_c", cover_c)
	m.set_shader_parameter("melt", Vector3(REACH[0], REACH[1], REACH[2]))
	m.set_shader_parameter("packed_normals", packed())
	m.set_shader_parameter("far_mapped", bank.far_normals != null)
	if far and bank.far_normals:
		var g := bank.far_grid
		var half := g.z / float(bank.far_normals.get_width() / int(g.w)) * 0.5
		m.set_shader_parameter("far_normals", ImageTexture.create_from_image(bank.far_normals))
		m.set_shader_parameter("far_area", Vector4(g.x - half, g.y - half, g.z * g.w + half * 2.0, g.z * g.w + half * 2.0))
	for key: String in bank.look.get("ground", {}):
		m.set_shader_parameter(key, bank.look.ground[key])
	return m


## The ground's own paint on rock pieces, which stand in it.
func look_of_rock() -> ShaderMaterial:
	var m := _ground(false)
	m.shader = preload("res://world/bellhaven/region/rock.gdshader")
	return m


## Whether the bank's normals are the older kind, packed in bytes.
func packed() -> bool:
	return bank.normals.get_format() != Image.FORMAT_RGBAH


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
			uvs.append(Vector2(0, step))
	for z in n:
		for x in n:
			var a := z * (n + 1) + x
			ids.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	for edge in 4:
		var first := points.size()
		for i in n + 1:
			var at: Vector3 = [Vector3(i, 0, 0), Vector3(n - i, 0, n), Vector3(0, 0, n - i), Vector3(n, 0, i)][edge] * step
			points.append(at)
			uvs.append(Vector2(0, step))
			points.append(at)
			uvs.append(Vector2(skirt, step))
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


static func reaches() -> Vector3:
	return Vector3(REACH[0] * detail, REACH[1] * maxf(detail, distance), REACH[2] * maxf(distance, detail))


## Picks each tile's detail for a viewer here. Cheap: runs when the eye has moved.
func look_from(eye: Vector3, force := false) -> void:
	var reach := reaches()
	if reach != _reach:
		_reach = reach
		for m: ShaderMaterial in [ground, _beyond]:
			if m:
				m.set_shader_parameter("melt", reach)
	elif not force and eye.distance_squared_to(_eye) < 36.0:
		return
	_eye = eye
	drawn = 0
	var coarse := {}
	for key: Vector2i in _blocks:
		var block: MeshInstance3D = _blocks[key]
		block.visible = _gap(eye, block.position, TILE * BLOCK) > reach.z
		coarse[key] = block.visible
		drawn += int(block.visible)
	for key: Vector2i in _tiles:
		var tile: MeshInstance3D = _tiles[key]
		tile.visible = not coarse.get(key / BLOCK, false)
		if not tile.visible:
			continue
		drawn += 1
		var gap := _gap(eye, tile.position, TILE)
		var step: int = STEPS[0] if gap < reach.x else (STEPS[1] if gap < reach.y else STEPS[2])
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
	body.add_to_group(Placement.GROUND)
	add_child(body)
	return body


# --- Beyond and below --------------------------------------------------------------

## The country beyond, out to the horizon: every step of its grid near by, every
## other one further off, in sixteen parts so that those behind the eye cost nothing.
const FAR_FINE := 1000.0
const FAR_PARTS := 4

func _far() -> void:
	var g := bank.far_grid
	var n := int(g.w)
	var step := g.z
	var h := bank.far_heights.duplicate()
	var area := Rect2(bank.area)
	var fine := func(cx: int, cz: int) -> bool:  # one coarse square: two steps a side
		var x := g.x + (cx * 2 + 1) * step
		var z := g.y + (cz * 2 + 1) * step
		return Vector2(maxf(maxf(area.position.x - x, x - area.end.x), 0.0), maxf(maxf(area.position.y - z, z - area.end.y), 0.0)).length() < FAR_FINE
	# Where a fine square meets a coarse one, its middle corner lies on the coarse edge.
	for cz in n / 2:
		for cx in n / 2:
			if fine.call(cx, cz):
				continue
			var a := cz * 2 * (n + 1) + cx * 2
			var r := (n + 1) * 2
			h[a + 1] = (h[a] + h[a + 2]) * 0.5
			h[a + r + 1] = (h[a + r] + h[a + r + 2]) * 0.5
			h[a + n + 1] = (h[a] + h[a + r]) * 0.5
			h[a + n + 3] = (h[a + 2] + h[a + r + 2]) * 0.5
	var look := _ground(true)
	_beyond = look
	var part := n / 2 / FAR_PARTS
	for pz in FAR_PARTS:
		for px in FAR_PARTS:
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			var ids := PackedInt32Array()
			var made := {}
			var corner := func(x: int, z: int) -> int:
				var i := z * (n + 1) + x
				if not made.has(i):
					made[i] = points.size()
					points.append(Vector3(g.x + x * step, h[i], g.y + z * step))
					var e := h[i + int(x < n)] - h[i - int(x > 0)]
					var f := h[i + (n + 1 if z < n else 0)] - h[i - (n + 1 if z > 0 else 0)]
					normals.append(Vector3(-e, step * 2.0, -f).normalized())
				return made[i]
			for cz in range(pz * part, (pz + 1) * part):
				for cx in range(px * part, (px + 1) * part):
					var by := 1 if fine.call(cx, cz) else 2
					for z in range(cz * 2, cz * 2 + 2, by):
						for x in range(cx * 2, cx * 2 + 2, by):
							var i := z * (n + 1) + x
							if maxf(maxf(h[i], h[i + by]), maxf(h[i + by * (n + 1)], h[i + by * (n + 1) + by])) < -30.0:
								continue
							var a: int = corner.call(x, z)
							var b: int = corner.call(x + by, z)
							var c: int = corner.call(x, z + by)
							var d: int = corner.call(x + by, z + by)
							ids.append_array([a, b, c, b, d, c])
			if ids.is_empty():
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = points
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_INDEX] = ids
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(0, look)
			var it := MeshInstance3D.new()
			it.name = "FarLand_%d_%d" % [px, pz]
			it.mesh = mesh
			it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(it)


func _water() -> void:
	if not bank.plan.has("lake_end"):  # another land: its sea is LandSea's
		if not bank.plan.get("rivers", {}).is_empty():
			var running := RegionWater.new()
			running.name = "RunningWater"
			add_child(running)
			running.setup(bank)
		return
	var sheet := PlaneMesh.new()
	# As far south as the river that drains it.
	var south := float(bank.plan.lake_end)
	sheet.size = Vector2(770, 690 + south)
	sheet.subdivide_width = 110
	sheet.subdivide_depth = 137
	var lake := MeshInstance3D.new()
	lake.name = "Lake"
	lake.mesh = sheet
	lake.position = Vector3(-10, bank.plan.water, (south - 690) * 0.5)
	lake.material_override = Looks.lake()
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
	var pond: Array = bank.plan.pond
	_still("Pond", Vector3(pond[0], pond[1] - 0.12, pond[2]), pond[3] + 7.0)
	for t: Array in bank.plan.tarns:
		_still("Tarn", Vector3(t[0], t[1] - 0.04, t[2]), t[3] + 3.0)
	var moving := RegionWater.new()
	moving.name = "RunningWater"
	add_child(moving)
	moving.setup(bank)


## A round sheet of still water. The land's own rim cuts its shoreline.
func _still(id: String, at: Vector3, wide: float) -> void:
	var disc := CylinderMesh.new()  # its round top alone
	disc.top_radius = wide
	disc.bottom_radius = wide
	disc.height = 0.2
	disc.radial_segments = 40
	disc.cap_bottom = false
	var it := MeshInstance3D.new()
	it.name = id
	it.mesh = disc
	it.position = at + Vector3.DOWN * 0.1
	it.material_override = Looks.lake()
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(it, true)
