## Seats things on the ground, and says when they can't stand there.
##
## Works for any land that answers height(x, z), water_over(at) and
## wade_line(at). Every kind of thing has a rule for meeting the ground:
##
##   LEVEL  tents, buildings, tables, fires: upright, on the highest ground under
##          them. Where that leaves daylight on the low side they get a foot of
##          earth or stone (seat.foot).
##   LEAN   crates, barrels, bedrolls, logs, boats: lie on the slope up to a limit.
##   GROW   rocks and plants: follow part of the slope and sink a little.
##   POST   fences, banners, signs, lamp posts: upright, set into the ground.
##
##     var seat := Placement.seat(land, mesh, x, z, yaw, Placement.LEVEL)
##     if seat.ok:
##         Placement.put(self, seat, material)
##     else:
##         print(seat.words())
##
## placement_check.gd looks over things that already stand somewhere.
class_name Placement

const LEVEL := &"level"
const LEAN := &"lean"
const GROW := &"grow"
const POST := &"post"
## Everything put down with put() is in this group, for the check and the overlay.
const GROUP := &"placed"
## Collision that is the ground itself, which touches everything.
const GROUND := &"placement_ground"

## tilt: most degrees it may lean. share: how much of the slope it follows.
## sink: share of its height that belongs in the ground, and most metres of that.
## step: most metres of ground from the high to the low side of its base.
const RULES := {
	LEVEL: {tilt = 0.0, share = 0.0, sink = Vector2(0.0, 0.0), step = 1.4},
	LEAN: {tilt = 17.0, share = 1.0, sink = Vector2(0.03, 0.04), step = 1.6},
	GROW: {tilt = 26.0, share = 0.6, sink = Vector2(0.14, 0.4), step = 5.0},
	POST: {tilt = 0.0, share = 0.0, sink = Vector2(0.1, 0.35), step = 1.2},
}
## Daylight smaller than this nobody sees.
const SEEN := 0.03
## Why something can't stand where it was asked to, in words for a person.
const WHY := {
	&"steep": "the ground is too steep",
	&"water": "it would stand in water",
	&"taken": "something else stands there",
	&"cut_off": "nobody could walk up to it",
	&"no_mesh": "it has no shape to seat",
}

## Somebody who has to stand and walk: metres, and the steepest ground in degrees.
const PERSON := {radius = 0.35, height = 1.8, climb = 45.0}


## What came of asking.
class Seat:
	var mesh: Mesh
	var rule: StringName
	var transform: Transform3D
	var ok := true
	var why: Array[StringName] = []
	## Metres of ground from the high to the low side of the base.
	var step := 0.0
	## Most metres of daylight left under it, and most of it in the ground.
	var gap := 0.0
	var buried := 0.0
	## What fills the daylight under something level. Null where none is needed.
	var foot: ArrayMesh
	var foot_hull := PackedVector3Array()

	func words() -> String:
		return ", ".join(why.map(func(w: StringName) -> String: return WHY[w]))

	func _no(reason: StringName) -> void:
		ok = false
		if reason not in why:
			why.append(reason)


# --- Seating -------------------------------------------------------------------------

## Where a thing comes to stand at x, z turned yaw degrees. What `more` may hold:
##   size    scale, 1
##   wet     true: water is where it belongs (a pier, a reed)
##   foot    "earth" (LEVEL's own), "stone" or "" for none
##   step    most metres of ground across its base, instead of the rule's
##   sink    metres into the ground, instead of the rule's
##   taken   Array of Box that other things already fill
##   world   World3D: also ask the collision that stands there now
##   walk    true, or a body like PERSON: somebody must be able to reach it
static func seat(land: Node, mesh: Mesh, x: float, z: float, yaw := 0.0, rule := LEVEL, more := {}) -> Seat:
	var it := Seat.new()
	it.mesh = mesh
	it.rule = rule
	var size: float = more.get("size", 1.0)
	var turned := Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * size)
	it.transform = Transform3D(turned, Vector3(x, land.height(x, z), z))
	var base := base_of(mesh, rule)
	if base.is_empty():
		it._no(&"no_mesh")
		return it
	var how: Dictionary = RULES[rule]
	# The ground under each point of the base.
	var low := INF
	var high := -INF
	for p in base:
		var w := it.transform * p
		var y: float = land.height(w.x, w.z)
		low = minf(low, y)
		high = maxf(high, y)
	it.step = high - low
	if it.step > float(more.get("step", maxf(how.step, size_of(mesh) * size * 0.45 if rule == GROW else 0.0))):
		it._no(&"steep")

	if how.share > 0.0:
		var up := slope_of(land, it.transform, base).lerp(Vector3.UP, 1.0 - how.share).normalized()
		var lean := Vector3.UP.angle_to(up)
		var most := deg_to_rad(how.tilt)
		if lean > most:
			up = Vector3.UP.slerp(up, most / lean)
			lean = most
		if lean > 0.002:
			it.transform.basis = Basis(Vector3.UP.cross(up).normalized(), lean) * it.transform.basis
	var tall := mesh.get_aabb().size.y * size
	var sink := float(more.get("sink", minf(how.sink.x * tall, how.sink.y)))
	if rule == LEVEL:
		# On the highest ground; what is lower gets a foot.
		var floor_y := INF
		for p in base:
			floor_y = minf(floor_y, (it.transform.basis * p).y)
		it.transform.origin.y = high - floor_y - sink
	else:
		it.transform.origin.y -= gap_under(land, it.transform, base) + sink
	it.gap = maxf(gap_under(land, it.transform, base), 0.0)
	it.buried = depth_in(land, it.transform, base)
	if rule == LEVEL and it.gap > SEEN and more.get("foot", "earth") != "":
		_foot(it, land, base, more.get("foot", "earth"))

	if not more.get("wet", false):
		for p in base:
			if land.water_over(it.transform * p) > 0.05:
				it._no(&"water")
				break
	var box := Box.of(mesh, it.transform)
	for other: Box in more.get("taken", []):
		if box.meets(other):
			it._no(&"taken")
			break
	if more.get("world"):
		box.at.y += 0.15  # clear of a floor it stands on
		if hits(more.world, box):
			it._no(&"taken")
	var walk: Variant = more.get("walk", false)
	if walk and not reached(land, it.transform.origin, maxf(box.half.x, box.half.z), walk if walk is Dictionary else PERSON):
		it._no(&"cut_off")
	return it


## The same, trying nearby places when the first won't do: rings of half a metre
## out to `reach`. The last answer (not ok) when nowhere will.
static func seat_near(land: Node, mesh: Mesh, x: float, z: float, yaw := 0.0, rule := LEVEL, more := {}, reach := 3.0) -> Seat:
	var first := seat(land, mesh, x, z, yaw, rule, more)
	var r := 0.5
	while not first.ok and r <= reach:
		for i in 8:
			var off := Vector2.from_angle(i * TAU / 8.0 + r) * r
			var other := seat(land, mesh, x + off.x, z + off.y, yaw, rule, more)
			if other.ok:
				return other
		r += 0.5
	return first


## Makes the thing, its foot and its collision under `parent`, noted for the check.
## `solids` are kit rows [x, y, z, w, h, d, yaw, pitch]. Transforms are the land's.
static func put(parent: Node3D, seat: Seat, material: Material = null, solids := [], ends := 150.0) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = seat.mesh
	it.material_override = material
	it.visibility_range_end = ends
	parent.add_child(it)
	it.global_transform = seat.transform
	note(it, seat.rule)
	var rows := StaticBody3D.new()
	rows.transform = it.transform.orthonormalized()
	for s: Array in solids:
		rows.add_child(RegionPlaces.solid_box(s, Transform3D(Basis().scaled(seat.transform.basis.get_scale()))))
	if seat.foot:
		var foot := MeshInstance3D.new()
		foot.mesh = seat.foot
		foot.material_override = Looks.painted()
		foot.visibility_range_end = ends
		foot.name = "Foot"
		parent.add_child(foot, true)
		foot.global_transform = Transform3D(Basis(), seat.transform.origin)
		it.set_meta(&"placed_foot", true)
		var shape := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = seat.foot_hull
		shape.shape = hull
		shape.transform.basis = rows.transform.basis.inverse() * parent.global_basis.inverse()
		rows.add_child(shape)
	if rows.get_child_count():
		parent.add_child(rows)
		it.set_meta(&"placed_solid", rows)
	else:
		rows.free()
	return it


## Tells the check how something put down by other means should meet the ground.
static func note(node: Node3D, rule: StringName) -> void:
	node.set_meta(&"placed_rule", rule)
	node.add_to_group(GROUP)


# --- The base of a shape ---------------------------------------------------------------

static var _bases := {}

## The points that touch the ground: the lowest of each quarter metre near the
## bottom, or the foot of a post.
static func base_of(mesh: Mesh, rule := LEVEL) -> PackedVector3Array:
	if mesh == null:
		return PackedVector3Array()
	var key := [mesh.resource_path if mesh.resource_path else str(mesh.get_instance_id()), rule]
	if _bases.has(key):
		return _bases[key]
	var points := PackedVector3Array()
	for s in mesh.get_surface_count():
		points.append_array(mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	var low := INF
	var high := -INF
	for p in points:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	# A tenth of its height, but never a tabletop taken for legs.
	var line := low + clampf((high - low) * 0.1, 0.05, 0.35)
	var wide := mesh.get_aabb().size
	var cell := maxf(0.25, maxf(wide.x, wide.z) / 14.0)
	var lowest := {}
	for p in points:
		if p.y > line:
			continue
		var at := Vector2i(floori(p.x / cell), floori(p.z / cell))
		if not lowest.has(at) or lowest[at].y > p.y:
			lowest[at] = p
	var out := PackedVector3Array(lowest.values())
	_bases[key] = out
	return out


## A rough size: the middle one of its three.
static func size_of(mesh: Mesh) -> float:
	var s := mesh.get_aabb().size
	return s.x + s.y + s.z - maxf(s.x, maxf(s.y, s.z)) - minf(s.x, minf(s.y, s.z))


## Most metres of air under any point of the base; below zero when all are in.
static func gap_under(land: Node, at: Transform3D, base: PackedVector3Array) -> float:
	var worst := -INF
	for p in base:
		var w := at * p
		worst = maxf(worst, w.y - float(land.height(w.x, w.z)))
	return worst


## Most metres any point of the base is under the ground.
static func depth_in(land: Node, at: Transform3D, base: PackedVector3Array) -> float:
	var worst := 0.0
	for p in base:
		var w := at * p
		worst = maxf(worst, float(land.height(w.x, w.z)) - w.y)
	return worst


## Which way is up for the ground under a base: the flat sheet that fits it best.
static func slope_of(land: Node, at: Transform3D, base: PackedVector3Array) -> Vector3:
	var n := float(base.size())
	var mid := Vector3.ZERO
	var spots := PackedVector3Array()
	for p in base:
		var w := at * p
		w.y = land.height(w.x, w.z)
		spots.append(w)
		mid += w / n
	var xx := 0.0
	var zz := 0.0
	var xz := 0.0
	var xy := 0.0
	var zy := 0.0
	for w in spots:
		var d := w - mid
		xx += d.x * d.x
		zz += d.z * d.z
		xz += d.x * d.z
		xy += d.x * d.y
		zy += d.z * d.y
	var det := xx * zz - xz * xz
	if n < 3 or det < 0.0004 * n:  # a line or a point: the slope round it
		return Vector3(land.height(mid.x - 0.4, mid.z) - land.height(mid.x + 0.4, mid.z), 0.8, land.height(mid.x, mid.z - 0.4) - land.height(mid.x, mid.z + 0.4)).normalized()
	return Vector3(-(xy * zz - zy * xz) / det, 1.0, -(zy * xx - xy * xz) / det).normalized()


# --- The foot under a level thing ----------------------------------------------------------

## A low bank from the edge of the base down into the ground, its sides sloping out.
static func _foot(it: Seat, land: Node, base: PackedVector3Array, look: String) -> void:
	var flat := PackedVector2Array()
	var top := -INF
	for p in base:
		var w := it.transform.basis * p
		flat.append(Vector2(w.x, w.z))
		top = maxf(top, minf(w.y, land.height(it.transform.origin.x + w.x, it.transform.origin.z + w.z) - it.transform.origin.y + it.gap))
	var hull := Geometry2D.convex_hull(flat)
	if hull.size() < 4:
		return
	hull = Geometry2D.offset_polygon(hull, 0.22, Geometry2D.JOIN_ROUND)[0]
	# Points close enough together to follow the ground and to look worn.
	var edge := PackedVector2Array()
	for i in hull.size():
		var a := hull[i]
		var b := hull[(i + 1) % hull.size()]
		var n := maxi(1, roundi(a.distance_to(b) / 0.45))
		for k in n:
			edge.append(a.lerp(b, float(k) / n))
	if Geometry2D.is_polygon_clockwise(edge):
		edge.reverse()
	var stone := look == "stone"
	var layer := Vector2(16 if stone else 13, 0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var y := it.transform.origin.y
	for q in edge:
		var out := q.normalized()
		var worn := fposmod(sin((it.transform.origin.x + q.x) * 12.99 + (it.transform.origin.z + q.y) * 78.2) * 437.5, 1.0) - 0.5
		var g := float(land.height(it.transform.origin.x + q.x, it.transform.origin.z + q.y)) - y
		var drop := maxf(top - g, 0.0)
		var lip := q + out * worn * (0.04 if stone else 0.16)
		var toe := q + out * (0.06 + drop * (0.12 if stone else 0.8) + worn * 0.1)
		var toe_y := minf(float(land.height(it.transform.origin.x + toe.x, it.transform.origin.z + toe.y)) - y, g) - 0.25
		rows[0].append(Vector3(lip.x, top + (0.0 if stone else worn * 0.05 - 0.02), lip.y))
		var mid := lip.lerp(toe, 0.4)
		rows[1].append(Vector3(mid.x, lerpf(top, toe_y, 0.3 if stone else 0.5) + worn * 0.06, mid.y))
		rows[2].append(Vector3(toe.x, toe_y, toe.y))
	var tint := Color(0.92, 0.9, 0.86) if stone else Color(0.86, 0.82, 0.74)
	var put_point := func(v: Vector3, side: bool, along: float) -> void:
		tool.set_color(tint if side else tint.lightened(0.06))
		tool.set_uv2(layer)
		tool.set_uv(Vector2(along, -v.y) * 0.6 if side else Vector2(v.x, v.z) * 0.6)
		tool.add_vertex(v)
	var n := edge.size()
	var middle := Vector3(0, top, 0)
	for q in rows[0]:
		middle += Vector3(q.x, 0, q.z) / n
	tool.set_smooth_group(0)
	for i in n:
		put_point.call(middle, false, 0.0)
		put_point.call(rows[0][i], false, 0.0)
		put_point.call(rows[0][(i + 1) % n], false, 0.0)
	tool.set_smooth_group(1)
	for r in 2:
		var along := 0.0
		for i in n:
			var j := (i + 1) % n
			var next := along + edge[i].distance_to(edge[j])
			put_point.call(rows[r][i], true, along)
			put_point.call(rows[r + 1][i], true, along)
			put_point.call(rows[r][j], true, next)
			put_point.call(rows[r][j], true, next)
			put_point.call(rows[r + 1][i], true, along)
			put_point.call(rows[r + 1][j], true, next)
			along = next
	tool.generate_normals()
	it.foot = tool.commit()
	it.foot_hull = rows[0].duplicate()
	it.foot_hull.append_array(rows[2])


# --- Who else is there, and who can come -----------------------------------------------------

## A turned box round a shape, drawn in a little so that neighbours may touch.
class Box:
	var at: Vector3
	var axes: Basis
	var half: Vector3

	static func of(mesh: Mesh, place: Transform3D, share := 0.86) -> Box:
		var b := mesh.get_aabb()
		return Box.make(place, b.get_center(), b.size * share)

	## From a kit row [x, y, z, w, h, d, yaw, pitch].
	static func solid(s: Array, place: Transform3D) -> Box:
		var turned := Transform3D(Basis(Vector3.UP, deg_to_rad(s[6])) * Basis(Vector3.RIGHT, deg_to_rad(s[7])), Vector3(s[0], s[1], s[2]))
		return Box.make(place * turned, Vector3.ZERO, Vector3(s[3], s[4], s[5]))

	static func make(place: Transform3D, middle: Vector3, size: Vector3) -> Box:
		var it := Box.new()
		it.at = place * middle
		it.axes = place.basis.orthonormalized()
		it.half = size * place.basis.get_scale() * 0.5
		return it

	func meets(o: Box, spare := 0.04) -> bool:
		return overlap(o) > spare

	## How far the two are in one another; below zero is the space between them.
	func overlap(o: Box) -> float:
		var d := o.at - at
		var least := INF
		var tries: Array[Vector3] = [axes.x, axes.y, axes.z, o.axes.x, o.axes.y, o.axes.z]
		for a: Vector3 in [axes.x, axes.y, axes.z]:
			for b: Vector3 in [o.axes.x, o.axes.y, o.axes.z]:
				var c := a.cross(b)
				if c.length_squared() > 0.001:
					tries.append(c.normalized())
		for t in tries:
			var mine := absf(axes.x.dot(t)) * half.x + absf(axes.y.dot(t)) * half.y + absf(axes.z.dot(t)) * half.z
			var other := absf(o.axes.x.dot(t)) * o.half.x + absf(o.axes.y.dot(t)) * o.half.y + absf(o.axes.z.dot(t)) * o.half.z
			least = minf(least, mine + other - absf(d.dot(t)))
			if least < 0.0:
				return least
		return least


## Does collision other than the ground fill this box? Only while the world runs.
static func hits(world: World3D, box: Box, except: Array[RID] = []) -> Node3D:
	var ask := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.half * 2.0
	ask.shape = shape
	ask.transform = Transform3D(box.axes, box.at)
	ask.collision_mask = 1
	ask.exclude = except
	for hit in world.direct_space_state.intersect_shape(ask, 16):
		var who := hit.collider as Node
		if who is StaticBody3D and not who.is_in_group(GROUND):
			return who
	return null


## Could somebody of this body stand here?
static func stands(land: Node, at: Vector3, body := PERSON) -> bool:
	if at.y < land.wade_line(at):
		return false
	var r := maxf(body.radius, 0.3)
	var along := Vector2(land.height(at.x + r, at.z) - land.height(at.x - r, at.z), land.height(at.x, at.z + r) - land.height(at.x, at.z - r)) / (2.0 * r)
	return along.length() < tan(deg_to_rad(body.climb))


## Is there open ground beside this place from which somebody can walk away?
## Follows ground they can stand on, a metre at a time, until `far` metres off.
static func reached(land: Node, at: Vector3, wide: float, body := PERSON, far := 14.0) -> bool:
	var start: Array[Vector2i] = []
	var r := wide + float(body.radius) + 0.4
	for i in 12:
		var p := Vector2(at.x, at.z) + Vector2.from_angle(i * TAU / 12.0) * r
		start.append(Vector2i(roundi(p.x), roundi(p.y)))
	var seen := {}
	var climb := tan(deg_to_rad(body.climb))
	var middle := Vector2(at.x, at.z)
	while not start.is_empty():
		var c: Vector2i = start.pop_back()
		if seen.has(c):
			continue
		seen[c] = true
		var h: float = land.height(c.x, c.y)
		if not stands(land, Vector3(c.x, h, c.y), body):
			continue
		if middle.distance_to(c) > r + far:
			return true
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := c + step
			if not seen.has(next) and absf(land.height(next.x, next.y) - h) < climb and middle.distance_to(next) > wide:
				start.append(next)
	return false


## A place where somebody of this body can start: on ground they can stand on, dry
## enough, clear of what stands there, with a way out. INF when none is near.
static func spot(land: Node, x: float, z: float, body := PERSON, world: World3D = null, reach := 6.0) -> Vector3:
	var r := 0.0
	while r <= reach:
		for i in maxi(1, roundi(r * 5.0)):
			var p := Vector2(x, z) + Vector2.from_angle(i * 2.4) * r
			var at := Vector3(p.x, land.height(p.x, p.y), p.y)
			if not stands(land, at, body):
				continue
			if world:
				var room := Box.make(Transform3D(Basis(), at), Vector3.UP * (body.height * 0.5 + 0.25), Vector3(body.radius * 2.0, body.height - 0.2, body.radius * 2.0))
				if hits(world, room):
					continue
			if reached(land, at, 0.0, body):
				return at
		r += maxf(0.6, body.radius)
	return Vector3.INF
