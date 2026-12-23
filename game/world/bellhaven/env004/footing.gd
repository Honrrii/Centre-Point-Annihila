## Where plants and stones touch the ground, so nothing shows daylight under it.
##
## The same rule as pipeline/region/footing.py, for what is planted while the game
## loads: the village grove, the North Road and its stones.
class_name Footing

## kind -> [share of its height that belongs in the ground, most metres of that]
const RULES := {
	"crag": [0.16, 0.6], "boulder_a": [0.2, 0.3], "boulder_b": [0.22, 0.2], "boulder_c": [0.18, 0.5], "gold_vein": [0.18, 0.4], "stump": [0.12, 0.15], "hollow_log": [0.12, 0.15],
	"oak": [0.02, 0.12], "maple": [0.02, 0.12], "pine": [0.02, 0.12], "birch": [0.02, 0.12], "willow": [0.02, 0.12], "bell_tree": [0.02, 0.12],
	"shrub_green": [0.1, 0.12], "shrub_ember": [0.1, 0.12], "shrub_blossom": [0.1, 0.12],
}
const TRUNKS := ["oak", "maple", "pine", "birch", "willow", "bell_tree"]
static var _bases := {}


## The lowest part of a model: one point per quarter metre.
static func base(kind: String) -> PackedVector3Array:
	if _bases.has(kind):
		return _bases[kind]
	var points := PackedVector3Array()
	var mesh := Flora.mesh(Flora.KINDS[kind][0][0])
	for s in mesh.get_surface_count():
		points.append_array(mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	var low := INF
	var high := -INF
	var lowest := {}
	for p in points:
		if kind in TRUNKS and (p.y > 0.5 or Vector2(p.x, p.z).length() > 1.2):
			continue  # the flare of the roots, not a drooping branch
		low = minf(low, p.y)
		high = maxf(high, p.y)
		var cell := Vector2i(floori(p.x * 4.0), floori(p.z * 4.0))
		if not lowest.has(cell) or lowest[cell].y > p.y:
			lowest[cell] = p
	var out := PackedVector3Array()
	var line := low + minf((high - low) * RULES[kind][0], RULES[kind][1]) + 0.001
	for p: Vector3 in lowest.values():
		if p.y <= line:
			out.append(p)
	_bases[kind] = out
	return out


## How far the worst point of a plant's base stands above the ground.
static func gap(kind: String, at: Transform3D, height: Callable) -> float:
	var worst := -INF
	for p in base(kind):
		var w := at * p
		worst = maxf(worst, w.y - float(height.call(w.x, w.z)))
	return worst


## Lowers everything in these batches that shows daylight. Returns how many moved.
static func settle(batches: Array, height: Callable) -> int:
	var moved := 0
	var known := {}
	for batch: MultiMeshInstance3D in batches:
		var kind := kind_of(batch)
		if not RULES.has(kind):
			continue
		var buffer := batch.multimesh.buffer
		var changed := false
		for i in range(0, buffer.size(), 16):
			var key := [kind, buffer[i + 3], buffer[i + 11]]
			if not known.has(key):  # each detail level holds the same plants
				known[key] = maxf(gap(kind, place(buffer, i), height) + 0.02, 0.0)
			if known[key] > 0.02:
				buffer[i + 7] -= known[key]
				changed = true
		if changed:
			batch.multimesh.buffer = buffer
			moved += 1
	return moved


static func kind_of(batch: MultiMeshInstance3D) -> String:
	return String(batch.name).split("_LOD")[0].rstrip("0123456789_")


static func place(b: PackedFloat32Array, i: int) -> Transform3D:
	return Transform3D(Basis(Vector3(b[i], b[i + 4], b[i + 8]), Vector3(b[i + 1], b[i + 5], b[i + 9]), Vector3(b[i + 2], b[i + 6], b[i + 10])), Vector3(b[i + 3], b[i + 7], b[i + 11]))
