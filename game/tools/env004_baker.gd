# godot --headless --path game --script tools/bake_env004.gd [-- land|map|flora]
# Bakes what ENV-004 would otherwise compute at every launch:
#   land.res         village ground mesh        land_shape.res  its collision
#   vista.res        hills, far shore, mountains
#   ground_map.png   where cobbles, soil, litter and pebbles lie
#   flora.res        MultiMesh buffers for grass, plants, stones and far trees
# Same input, same output: everything is seeded. Rerun after changing
# village_land.gd, north_road.gd's rules or the scatter rules below.
extends Node

const OUT := "res://world/bellhaven/env004/baked/"
const MAP := Rect2(-72, -134, 92, 174)
const PX := 4
var road: NorthRoad
var trees: Array[Vector2] = []
var rng := RandomNumberGenerator.new()
var ridge := FastNoiseLite.new()
var rolling := FastNoiseLite.new()
var woods := FastNoiseLite.new()
var edge_cache := {}


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(OUT)
	ridge.seed = 91
	ridge.frequency = 0.0029
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 3
	ridge.fractal_gain = 0.36
	rolling.seed = 92
	rolling.frequency = 0.011
	rolling.fractal_octaves = 3
	woods.seed = 93
	woods.frequency = 0.017
	var countryside := Node3D.new()
	countryside.name = "Countryside"
	add_child(countryside)
	road = load("res://world/bellhaven/outskirts/north_road.tscn").instantiate()
	road.name = "Outskirts"
	add_child(road)
	await get_tree().process_frame
	for t in road.tree_places:
		trees.append(Vector2(t.x, t.z))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/bellhaven/grove.json"))
	for id in ["HoneyOak", "RiverBirch", "EmberMaple"]:
		for row: Array in data[id]:
			trees.append(Vector2(row[0], row[2]))
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "land" in only:
		_land()
		_vista()
	if only.is_empty() or "map" in only:
		_map()
	if only.is_empty() or "flora" in only:
		_flora()
	print("baked in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	road.queue_free()
	countryside.queue_free()
	await get_tree().process_frame
	get_tree().quit()


## Ground height anywhere in the world.
func ground(x: float, z: float) -> float:
	if MAP.has_point(Vector2(x, z)) or (x == MAP.end.x or z == MAP.end.y):
		if z >= VillageLand.Z0:
			return VillageLand.height(x, z) if x <= VillageLand.X1 else -3.2
		return road.height(x, z)
	return vista(x, z)


# --- Meshes -----------------------------------------------------------------

## A grid over sorted coordinate lists; cells for which skip(x, z) holds are left out.
func _grid(xs: PackedFloat32Array, zs: PackedFloat32Array, height: Callable, skip: Callable, faces := PackedVector3Array(), keep := Callable()) -> Array:
	var nx := xs.size()
	var hs := PackedFloat32Array()
	for z in zs:
		for x in xs:
			hs.append(height.call(x, z))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	for j in zs.size():
		for i in nx:
			var l := maxi(i - 1, 0)
			var r := mini(i + 1, nx - 1)
			var u := maxi(j - 1, 0)
			var d := mini(j + 1, zs.size() - 1)
			verts.append(Vector3(xs[i], hs[j * nx + i], zs[j]))
			normals.append(Vector3(-(hs[j * nx + r] - hs[j * nx + l]) / (xs[r] - xs[l]), 1, -(hs[d * nx + i] - hs[u * nx + i]) / (zs[d] - zs[u])).normalized())
	for j in zs.size() - 1:
		for i in nx - 1:
			var cx := (xs[i] + xs[i + 1]) * 0.5
			var cz := (zs[j] + zs[j + 1]) * 0.5
			if skip.call(cx, cz):
				continue
			var a := j * nx + i
			var quad := [a, a + 1, a + nx + 1, a, a + nx + 1, a + nx]
			if absf(hs[a] - hs[a + nx + 1]) > absf(hs[a + 1] - hs[a + nx]):
				quad = [a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]
			for q in quad:
				index.append(q)
			if keep.is_valid() and keep.call(cx, cz):
				for q in quad:
					faces.append(verts[q])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays


## Drops vertices no triangle uses, and hangs a skirt from the listed edge test.
func _compact(arrays: Array, on_edge := Callable()) -> Array:
	var map := {}
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var ii := PackedInt32Array()
	for i in idx:
		if not map.has(i):
			map[i] = vv.size()
			vv.append(v[i])
			nn.append(n[i])
		ii.append(map[i])
	if on_edge.is_valid():
		for t in range(0, idx.size(), 3):
			for e in 3:
				var a := idx[t + e]
				var b := idx[t + (e + 1) % 3]
				if on_edge.call(v[a], v[b]):
					var base := vv.size()
					for q in [v[a], v[b], v[b] + Vector3.DOWN * 3.0, v[a] + Vector3.DOWN * 3.0]:
						vv.append(q)
						nn.append(n[a])
					ii.append_array([base, base + 1, base + 2, base, base + 2, base + 3, base, base + 2, base + 1, base, base + 3, base + 2])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = vv
	out[Mesh.ARRAY_NORMAL] = nn
	out[Mesh.ARRAY_INDEX] = ii
	return out


func _land() -> void:
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	for i in int(VillageLand.X1 - VillageLand.X0) + 1:
		xs.append(VillageLand.X0 + i)
	for i in int(VillageLand.Z1 - VillageLand.Z0) + 1:
		zs.append(VillageLand.Z0 + i)
	var faces := PackedVector3Array()
	var arrays := _grid(xs, zs, VillageLand.height, func(_x, _z): return false, faces,
		func(x, z): return x > -17 and x < 6.0 and z < 14)
	var edge := func(a: Vector3, b: Vector3) -> bool:
		return (a.x == b.x and a.x == VillageLand.X0) or (a.z == b.z and a.z == VillageLand.Z1)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _compact(arrays, edge))
	ResourceSaver.save(mesh, OUT + "land.res", ResourceSaver.FLAG_COMPRESS)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	ResourceSaver.save(shape, OUT + "land_shape.res", ResourceSaver.FLAG_COMPRESS)
	print("land: %d triangles, %d for collision" % [mesh.surface_get_array_index_len(0) / 3, faces.size() / 3])


## Metres inland from the lake (negative over water).
func inland(x: float, z: float) -> float:
	var q := (Vector2(x, z) - Vector2(133, -38)).abs() - Vector2(125 - 62, 152 - 62)
	var d := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - 62.0
	var free := VillageLand.ease_between(0.0, 70.0, VillageLand.rect_distance(MAP, Vector2(x, z)))
	return d + free * (rolling.get_noise_2d(x * 0.8, z * 0.8) * 46.0)


func vista(x: float, z: float) -> float:
	var d := inland(x, z)
	var h: float
	if d < 0.0:
		h = maxf(-0.55 + d * 0.14, -3.4)
	else:
		var r := rolling.get_noise_2d(x, z)
		h = -0.55 + minf(d, 9.0) * 0.16
		h += 11.0 * VillageLand.ease_between(5.0, 70.0, d) * (1.0 + 0.9 * r)
		h += 20.0 * VillageLand.ease_between(70.0, 190.0, d) * (0.9 + r)
		var peak := pow(clampf(ridge.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0), 1.5)
		h += 165.0 * VillageLand.ease_between(120.0, 430.0, d) * peak
	var p := Vector2(x, z)
	var near := VillageLand.rect_distance(MAP, p)
	if near < 60.0:
		var c := p.clamp(MAP.position, MAP.end)
		if not edge_cache.has(c):
			edge_cache[c] = ground(c.x, c.y)
		h = lerpf(edge_cache[c], h, VillageLand.ease_between(0.0, 60.0, near))
	return h


func _axis(lo: float, a: float, b: float, hi: float, inner: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var x := a
	var step := inner
	var left := []
	while x > lo:
		step = minf(step * 1.09, 22.0)
		x -= step
		left.push_front(x)
	out.append_array(PackedFloat32Array(left))
	x = a
	while x < b - 0.01:
		out.append(x)
		x += inner
	x = b
	step = inner
	while x < hi:
		out.append(x)
		step = minf(step * 1.07, 22.0)
		x += step
	return out


func _vista() -> void:
	var xs := _axis(-640, MAP.position.x, MAP.end.x, 820, 4.0)
	var zs := _axis(-700, MAP.position.y, MAP.end.y, 600, 3.0)
	var arrays := _grid(xs, zs, ground, func(x, z): return MAP.has_point(Vector2(x, z)) or inland(x, z) < -34.0)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _compact(arrays))
	ResourceSaver.save(mesh, OUT + "vista.res", ResourceSaver.FLAG_COMPRESS)
	print("vista: %d triangles" % (mesh.surface_get_array_index_len(0) / 3))


# --- Ground map -------------------------------------------------------------

func _map() -> void:
	var w := int(MAP.size.x) * PX
	var h := int(MAP.size.y) * PX
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for j in h:
		for i in w:
			var p := MAP.position + (Vector2(i, j) + Vector2(0.5, 0.5)) / PX
			img.set_pixel(i, j, _cover(p))
	img.save_png(OUT + "ground_map.png")
	print("ground map: %d x %d" % [w, h])


func _soft(distance: float, width: float) -> float:
	return clampf(0.5 - distance / width, 0.0, 1.0)


func _cover(p: Vector2) -> Color:
	var cobble := 0.0
	var soil := 0.0
	var litter := 0.0
	var pebble := 0.0
	if p.y > VillageLand.Z0:
		var c := VillageLand.cobble_distance(p)
		cobble = _soft(c, 0.9)
		soil = maxf(_soft(VillageLand.path_edge(p), 1.1), _soft(c - 0.25, 1.2) * 0.8)
		for r in VillageLand.LEVEL:
			soil = maxf(soil, _soft(VillageLand.rect_distance(r, p) + 0.15, 1.6) * 0.62)
		if p.y > VillageLand.QUAY_Z.y:
			pebble = _soft(absf(p.x - VillageLand.shoreline(p.y) + 0.4) - 0.8, 1.6)
	else:
		var dr := minf(NorthRoad._closest(NorthRoad.ROAD, p)[0], NorthRoad._closest(NorthRoad.SHORE_ROAD, p)[0]) - NorthRoad.ROAD_HALF
		dr = minf(dr, p.distance_to(NorthRoad.LOOKOUT) - NorthRoad.LOOKOUT_R + 0.7)
		soil = maxf(_soft(dr + 0.1, 1.3), _soft(VillageLand.path_edge(p), 1.1))
		pebble = maxf(_soft(NorthRoad._closest(NorthRoad.BROOK, p)[0] - 1.35, 1.2), _soft(NorthRoad.LAKE_X - 2.6 - p.x, 2.2))
		litter = 0.62 * road.forest_mask(p.x, p.y)
	for t in trees:
		var d := p.distance_to(t)
		if d < 4.2:
			litter = maxf(litter, 0.95 * VillageLand.ease_between(4.2, 0.8, d))
	return Color(cobble, soil, litter, pebble)


# --- Plants and stones ------------------------------------------------------

const CELL := 24.0
const FAR_CELL := 220.0
var placed := {}  # kind -> cell -> PackedFloat32Array (MultiMesh buffer: 12 transform + 4 custom)


func _put(kind: String, x: float, z: float, s: float, sink := 0.03, tint := Color(0.5, 0.5, 0.5), cell := CELL, lean := 0.35) -> void:
	var y := ground(x, z) - sink
	var up := Vector3.UP
	if lean > 0.0:
		var e := 0.6
		up = Vector3.UP.lerp(Vector3(ground(x - e, z) - ground(x + e, z), 2.0 * e, ground(x, z - e) - ground(x, z + e)).normalized(), lean).normalized()
	var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, rng.randf() * TAU)
	b = b.scaled(Vector3.ONE * s)
	if cell == CELL and kind not in ["grass_tuft", "grass_tall", "clover", "fern", "oak", "maple", "birch", "pine", "willow"]:
		cell = CELL * 2.0  # sparse kinds share a draw over a wider patch
	var key := Vector2i(floori(x / cell), floori(z / cell))
	var cells: Dictionary = placed.get_or_add(kind, {})
	if not cells.has(key):
		cells[key] = PackedFloat32Array()
	cells[key].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, x, b.x.y, b.y.y, b.z.y, y, b.x.z, b.y.z, b.z.z, z, tint.r, tint.g, tint.b, 1.0]))


func _shuffled(buffer: PackedFloat32Array) -> PackedFloat32Array:
	var order := range(buffer.size() / 16)
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	var out := PackedFloat32Array()
	for i in order:
		out.append_array(buffer.slice(i * 16, i * 16 + 16))
	return out


func _shade(warm: float, spread := 0.09) -> Color:
	return Color(0.5 + warm * 0.12 + rng.randf_range(-spread, spread), 0.5 + rng.randf_range(-spread, spread) * 0.7, 0.5 - warm * 0.12 + rng.randf_range(-spread, spread) * 0.5)


func _open(p: Vector2, margin: float) -> bool:
	## True where a plant may stand: off cobbles, paths, houses, water and roads.
	if p.y > VillageLand.Z0:
		if VillageLand.cobble_distance(p) < margin or VillageLand.path_edge(p) < margin:
			return false
		for r in VillageLand.LEVEL:
			if VillageLand.rect_distance(r, p) < margin - 0.15:
				return false
		for pad in VillageLand.PADS:
			if p.distance_to(Vector2(pad[0], pad[1])) < pad[2] - 0.2 + margin:
				return false
		return p.x < (6.0 - margin if p.y < VillageLand.QUAY_Z.y else VillageLand.shoreline(p.y) - 0.5)
	if minf(NorthRoad._closest(NorthRoad.ROAD, p)[0], NorthRoad._closest(NorthRoad.SHORE_ROAD, p)[0]) < NorthRoad.ROAD_HALF + margin:
		return false
	if NorthRoad._closest(NorthRoad.BROOK, p)[0] < 1.5 + margin or p.distance_to(NorthRoad.LOOKOUT) < NorthRoad.LOOKOUT_R + margin - 0.6:
		return false
	return p.x < NorthRoad.LAKE_X - 2.4 and not Rect2(-46.5, -62.5, 13.5, 9).has_point(p) and not Rect2(-8.2, -63.4, 4.4, 11).has_point(p)


func _flora() -> void:
	rng.seed = 4004
	# Grass: thick where the player walks, thinner on ground only seen from afar.
	var z := MAP.position.y + 4.0
	while z < 34.0:
		var x := -66.0
		while x < 9.0:
			var walkable := (x > -19.0 and z < 15.0) if z > VillageLand.Z0 else (x > -58.0 and z > -115.0)
			var step := (0.43 if z > VillageLand.Z0 else 0.62) if walkable else 1.25
			var p := Vector2(x + rng.randf_range(-0.5, 0.5) * step, z + rng.randf_range(-0.5, 0.5) * 0.62)
			x += step
			if not _open(p, rng.randf_range(0.05, 0.4)):
				continue
			var shade := 0.0
			for t in trees:
				shade = maxf(shade, VillageLand.ease_between(3.4, 0.6, p.distance_to(t)))
			var patch := woods.get_noise_2d(p.x * 4.0, p.y * 4.0)
			if rng.randf() < shade * 0.8 or patch < -0.38 or rng.randf() < 0.1:
				continue
			var warm := clampf(patch * 2.2, -0.6, 1.0)
			var roll := rng.randf()
			if patch > 0.12 and roll < 0.42:
				_put("grass_tall", p.x, p.y, rng.randf_range(0.55, 1.0), 0.03, _shade(warm))
			elif roll < 0.035 + 0.05 * maxf(patch, 0.0):
				_put(["herb_white", "herb_gold", "herb_violet"][clampi(int((woods.get_noise_2d(p.x * 2.0 + 70.0, p.y * 2.0) + 0.5) * 3.0), 0, 2)], p.x, p.y, rng.randf_range(0.7, 1.15), 0.02, _shade(0.0, 0.05))
			elif roll < 0.10:
				_put("clover", p.x, p.y, rng.randf_range(0.7, 1.3), 0.0, _shade(-0.3))
			else:
				_put("grass_tuft", p.x, p.y, rng.randf_range(0.7, 1.35), 0.02, _shade(warm))
		z += 0.62
	# Shrubs, ferns, stones and curiosities in loose clumps.
	for i in 520:
		var p := Vector2(rng.randf_range(-64, 6.5), rng.randf_range(-128, 34))
		if p.distance_to(NorthRoad.LOOKOUT) < NorthRoad.LOOKOUT_R + 5.0:
			continue
		if not _open(p, 1.0) or road._slope(p.x, p.y) > 0.9 and p.y < VillageLand.Z0:
			continue
		var forest: float = road.forest_mask(p.x, p.y) if p.y < VillageLand.Z0 else VillageLand.ease_between(-17.0, -30.0, p.x)
		var near_tree := INF
		for t in trees:
			near_tree = minf(near_tree, p.distance_to(t))
		if near_tree < 1.1:
			continue
		var in_walk := p.x > -15.5 and p.y > VillageLand.Z0 and p.y < 12.5
		var roll := rng.randf()
		if near_tree < 4.5 and roll < 0.6:
			for k in rng.randi_range(2, 5):
				var q := p + Vector2(rng.randf_range(-1.1, 1.1), rng.randf_range(-1.1, 1.1))
				if _open(q, 0.5):
					_put("fern", q.x, q.y, rng.randf_range(0.55, 1.1), 0.02, _shade(rng.randf_range(-0.4, 0.5)))
		elif in_walk and roll > 0.45:
			continue  # keep the village greens open to walk on
		elif forest > 0.5 and roll < 0.72:
			_put(["mushrooms", "stump", "hollow_log", "horn_fern", "shrub_green", "shrub_ember"][rng.randi_range(0, 5)], p.x, p.y, rng.randf_range(0.8, 1.2))
		elif roll < 0.85:
			_put(["shrub_green", "shrub_blossom", "shrub_ember"][rng.randi_range(0, 2)], p.x, p.y, rng.randf_range(0.7, 1.25), 0.04, _shade(0.0))
		else:
			_put("boulder_b", p.x, p.y, rng.randf_range(0.6, 1.4), 0.1)
	# The bank below the village: stones half in the water, reeds, coral lower down.
	var sz := -29.0
	while sz < 38.0:
		var edge := VillageLand.shoreline(sz)
		if absf(sz + 10.8) > 2.2:
			if rng.randf() < 0.55:
				_put(["boulder_b", "boulder_a"][int(rng.randf() < 0.3)], edge + rng.randf_range(-0.5, 0.9), sz, rng.randf_range(0.35, 0.75), 0.2)
			if rng.randf() < 0.75:
				for k in 3:
					_put("reeds", edge + rng.randf_range(-0.2, 0.9), sz + rng.randf_range(-0.7, 0.7), rng.randf_range(0.6, 1.05), 0.1, _shade(0.3))
			if rng.randf() < 0.18:
				_put("coral", edge + rng.randf_range(2.0, 3.6), sz, rng.randf_range(0.6, 1.0), 0.1)
		sz += 1.05
	# Curiosities from the field guide, each in a place of its own.
	for c in [["crystals", -33.0, -88.5, 1.2], ["crystals", -47.0, -103.0, 1.5], ["crystals", -61.0, 18.0, 1.6], ["gold_vein", -37.5, -90.5, 1.0], ["gold_vein", -30.0, -112.0, 1.4],
			["crag", -58.0, -20.0, 1.3], ["crag", -44.0, 22.0, 1.4], ["crag", -62.0, -45.0, 1.7], ["crag", -33.0, 30.0, 1.0], ["crag", -52.0, -110.0, 1.6],
			["bell_lily", -13.9, -9.0, 0.9], ["bell_lily", -14.2, 1.4, 0.8], ["bell_lily", 5.4, -5.6, 0.8], ["bell_lily", -20.0, -70.0, 1.0], ["bell_lily", -36.0, -66.8, 1.1],
			["horn_fern", 5.7, 3.3, 0.8], ["horn_fern", -14.4, -7.9, 0.8], ["horn_fern", -27.0, -71.0, 1.0], ["mushrooms", 5.6, -17.6, 0.8], ["mushrooms", -14.6, -12.0, 0.7],
			["bell_tree", -46.0, -74.0, 1.0], ["bell_tree", -23.0, 14.0, 0.95], ["willow", -40.0, -66.0, 0.95], ["willow", -20.8, -56.6, 0.9], ["willow", 5.3, 17.0, 1.0], ["willow", 4.6, 30.0, 1.1]]:
		_put(c[0], c[1], c[2], c[3], 0.08, _shade(0.0, 0.04), CELL, 0.2)
	# Woods on the village hillside and to the south, beyond the walkable edge.
	var stand: Array[Vector2] = trees.duplicate()
	for i in 900:
		var p := Vector2(rng.randf_range(-71, 4), rng.randf_range(-52, 39))
		if p.x > -17.0 and p.y < 15.0 or not _open(p, 2.2):
			continue
		if woods.get_noise_2d(p.x * 1.6, p.y * 1.6) < -0.05 or (Rect2(-20, 13, 26, 26).has_point(p) and rng.randf() < 0.75):
			continue
		var ok := true
		for t in stand:
			if t.distance_to(p) < 4.6:
				ok = false
				break
		if not ok:
			continue
		stand.append(p)
		var high := VillageLand.ease_between(-30.0, -60.0, p.x)
		var roll := rng.randf()
		_put("pine" if roll < 0.2 + 0.5 * high else ("oak" if roll < 0.72 else ("maple" if roll < 0.9 else "birch")), p.x, p.y, rng.randf_range(0.85, 1.4), 0.08, _shade(rng.randf_range(-0.7, 0.4), 0.07), CELL, 0.0)
	# Forests on the far hills: one detail level, big cells, no shadows.
	var far := 0
	for i in 9000:
		var a := rng.randf() * TAU
		var r := 60.0 + 560.0 * pow(rng.randf(), 0.8)
		var p := Vector2(30, -45) + Vector2(cos(a), sin(a)) * r
		if VillageLand.rect_distance(MAP, p) < 1.5 or p.x < -600 or p.y > 560 or p.y < -660:
			continue
		var d := inland(p.x, p.y)
		if d < 7.0 or woods.get_noise_2d(p.x * 0.55, p.y * 0.55) < 0.02 - 0.12 * VillageLand.ease_between(60.0, 200.0, d):
			continue
		var y := vista(p.x, p.y)
		var slope := Vector2(vista(p.x + 3, p.y) - y, vista(p.x, p.y + 3) - y).length() / 3.0
		if y > 74.0 or slope > 0.85:
			continue
		var pine := rng.randf() < 0.45 + 0.5 * VillageLand.ease_between(20.0, 50.0, y)
		_put("far_pine" if pine else ("far_oak" if rng.randf() < 0.68 else "far_maple"), p.x, p.y, rng.randf_range(1.1, 1.9), 0.3, _shade(rng.randf_range(-1.0, 0.2), 0.06), FAR_CELL, 0.0)
		far += 1
	var total := 0
	var out := {}
	for kind in placed:
		var n := 0
		var list := []
		for key in placed[kind]:
			var buffer: PackedFloat32Array = placed[kind][key]
			n += buffer.size() / 16
			if kind in Flora.THIN:
				buffer = _shuffled(buffer)  # so a lower density thins evenly
			list.append(buffer)
		out[kind] = list
		total += n
		print("  %-14s %5d in %d cells" % [kind, n, list.size()])
	var bank := FloraBank.new()
	bank.cells = out
	bank.houses = _hamlets()
	ResourceSaver.save(bank, OUT + "flora.res", ResourceSaver.FLAG_COMPRESS)
	print("flora: %d plants and stones, %d far trees" % [total - far, far])


## Where hamlets sit on the far shores, as (x, z).
const HAMLETS := [Vector2(262, -30), Vector2(236, 60), Vector2(205, -158), Vector2(70, 128), Vector2(-128, -40), Vector2(-112, 74), Vector2(40, -206), Vector2(256, -96)]

func _hamlets() -> Dictionary:
	var houses := {}
	for centre: Vector2 in HAMLETS:
		var here: Array[Vector2] = []
		for i in 14:
			var p := centre + Vector2(rng.randf_range(-24, 24), rng.randf_range(-24, 24))
			if here.size() >= 7 or inland(p.x, p.y) < 5.0 or here.any(func(q: Vector2) -> bool: return q.distance_to(p) < 9.0):
				continue
			var piece := "far_house_" + "abcd"[3 if here.is_empty() else rng.randi_range(0, 2)]
			here.append(p)
			houses.get_or_add(piece, []).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, vista(p.x, p.y) - 0.3, p.y)))
	return houses
