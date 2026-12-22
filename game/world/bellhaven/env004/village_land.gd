## The shape of the ground under and around Bellhaven (ENV-004).
##
## Pure functions of (x, z), so the bake tool, plants, props and tests all agree.
## The village floor stays at y = 0 wherever people walk or stand: lanes, plaza,
## doorsteps, NPC routes. Greens between them roll by up to MOUND metres, the
## terrace boxes become one hillside, and the shore slopes under the lake.
## North of z = -53 the land belongs to outskirts/north_road.gd.
class_name VillageLand

const X0 := -72.0
const X1 := 14.0
const Z0 := -53.0  # NorthRoad.SEAM_Z
const Z1 := 40.0
const MOUND := 0.42
const PLAZA := Rect2(-12, -46, 18.3, 16)
const PLAZA_Y := 0.06
const QUAY_Z := Vector2(-50.0, -30.0)  # stone quay instead of a natural shore
const LANE_HALF := 2.1
## Centre lines as (x, z). The cobbled lane follows market.tscn's Lane0-3.
const LANE := [Vector2(1, 10.8), Vector2(1.5, 0), Vector2(0.5, -10), Vector2(-1, -20), Vector2(-2.5, -29), Vector2(-3, -31)]
## Trodden paths: [half width, points].
const PATHS := [
	[1.0, [Vector2(1, 10), Vector2(0.2, 17), Vector2(-3.5, 21.5), Vector2(-8, 23)]],
	[1.1, [Vector2(-5.3, -45.5), Vector2(-5.4, -53)]],
	[0.55, [Vector2(-7.9, 6), Vector2(-4.2, 7.6), Vector2(0, 7.8)]],
	[0.6, [Vector2(-8.4, -4), Vector2(-0.5, -4.4)]],
	[0.8, [Vector2(-6.2, -13.2), Vector2(-4.4, -13.2), Vector2(-1.5, -13.8)]],
	[0.7, [Vector2(-8.3, -22.8), Vector2(-2.5, -23.2)]],
	[0.5, [Vector2(3, -9), Vector2(5.6, -10.5), Vector2(6.9, -11)]],
	[0.7, [Vector2(-15, -8.5), Vector2(-17.4, -6.2)]],
	[0.6, [Vector2(-22.8, -21), Vector2(-19.5, -24), Vector2(-17, -30), Vector2(-17.8, -33.8)]],
	[0.8, [Vector2(-33, 9.5), Vector2(-27, 6), Vector2(-22, -1), Vector2(-17.5, -5.5)]],
	[0.7, [Vector2(-46.5, -25), Vector2(-38, -20), Vector2(-29, -14), Vector2(-22, -1)]],
]
## Level ground: [x, z, radius]. Each takes the height the hill has at its centre.
const PADS := [[-20.0, -6.0, 3.3], [-26.0, -22.0, 3.3], [-20.5, -34.0, 3.2], [-38.0, 8.0, 5.0],
	[-50.0, -27.0, 4.2], [-9.0, 27.0, 6.5]]
## Rectangles kept level (houses, gardens, the supper table, NPC routes).
const LEVEL := [Rect2(-13.3, 3.4, 5.6, 5.2), Rect2(-13.8, -6.6, 5.6, 5.2), Rect2(-13.6, -17.6, 6.8, 7.6),
	Rect2(-15, -31, 12.5, 13.2), Rect2(-13, -53, 18, 8), Rect2(-3.9, 1.6, 3.4, 5.8)]

static var _roll: FastNoiseLite
static var _lump: FastNoiseLite


static func _noise(seed_value: int, frequency: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = frequency
	return n


## smoothstep that also falls when a > b.
static func ease_between(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## The west hillside where the four terraces used to stand: a slope, then a
## broad shelf at 6.4 m for the mill and the hall, then the hills.
static func hill(x: float) -> float:
	return 6.4 * ease_between(-15.0, -33.5, x) + maxf(0.0, -47.0 - x) * 0.36


static func rect_distance(r: Rect2, p: Vector2) -> float:
	var c := r.get_center()
	var q := (p - c).abs() - r.size * 0.5
	return Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0)


static func path_distance(points: Array, p: Vector2) -> float:
	var best := INF
	for i in points.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i], points[i + 1])))
	return best


## Signed distance to the edge of the cobbles: negative on them.
static func cobble_distance(p: Vector2) -> float:
	return minf(path_distance(LANE, p) - LANE_HALF, rect_distance(PLAZA, p))


## Signed distance to the edge of the nearest trodden path.
static func path_edge(p: Vector2) -> float:
	var best := INF
	for path in PATHS:
		best = minf(best, path_distance(path[1], p) - path[0])
	return best


## Where the water's edge runs, for z south of the quay.
static func shoreline(z: float) -> float:
	_ready_noise()
	return 8.75 + 0.8 * _roll.get_noise_2d(300.0, z * 2.6) + 0.5 * sin(z * 0.23)


static func _ready_noise() -> void:
	if _roll == null:
		_roll = _noise(41, 0.028)
		_lump = _noise(42, 0.11)


## The hillside and southern rise before pads, shore and levelling.
static func _slopes(x: float, z: float) -> float:
	var h := hill(x)
	h += _roll.get_noise_2d(x, z) * 3.2 * ease_between(-17.0, -32.0, x)
	h += _lump.get_noise_2d(x * 1.5, z * 1.5) * 0.35 * ease_between(-15.8, -21.0, x)
	h += ease_between(13.0, 42.0, z) * (2.6 + 1.6 * _roll.get_noise_2d(x + 90.0, z)) * ease_between(9.0, -2.0, x)
	return h


static func height(x: float, z: float) -> float:
	_ready_noise()
	var p := Vector2(x, z)
	var h := _slopes(x, z)
	for pad in PADS:
		var d := p.distance_to(Vector2(pad[0], pad[1]))
		if d < pad[2] + 5.0:
			h = lerpf(_slopes(pad[0], pad[1]), h, ease_between(pad[2], pad[2] + 5.0, d))
	# Greens inside the walkable village roll a little; everything trodden is level.
	if x > -16.0 and x < 7.4 and z < 13.0 and z > -30.5:
		var keep := minf(minf(cobble_distance(p), path_edge(p)), 6.6 - x)
		keep = minf(keep, minf(12.4 - z, x + 15.6))
		for r in LEVEL:
			keep = minf(keep, rect_distance(r, p))
		var lift := clampf(0.55 + 0.9 * _lump.get_noise_2d(x, z), 0.0, 1.0)
		h += MOUND * lift * ease_between(0.5, 2.6, keep)
	h += PLAZA_Y * ease_between(0.4, -0.6, rect_distance(PLAZA, p))
	# The shore: a stone quay at the plaza, a sloping bank to its south.
	if x > 5.9:
		var bank := h
		if z > QUAY_Z.x and z < QUAY_Z.y:
			bank = h if x < 6.3 else -1.7
		elif z >= QUAY_Z.y:
			var edge := shoreline(z)
			bank = -0.55 + (edge - x) * 0.42 if x < edge else maxf(-0.55 - (x - edge) * 0.3, -3.2)
			bank = minf(h, bank)
		h = lerpf(h, bank, ease_between(6.0, 6.3, x))
	# Meet North Road's land exactly at the seam.
	return lerpf(NorthRoad.seam_height(x), h, ease_between(0.0, 5.0, z - Z0))
