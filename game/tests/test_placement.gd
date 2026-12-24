## The placement rules: seating, refusing and finding what stands badly, first on
## made-up ground, then on Bellhaven's own.
##   tests/run.gd -- placement [ground|bellhaven|camps]
extends Node

var failures := 0
var checks := 0


## Ground given by a formula. Water stands at y = 0 where x is above 100.
class Made:
	extends Node
	var shape: Callable

	func _init(of: Callable) -> void:
		shape = of

	func height(x: float, z: float) -> float:
		return shape.call(x, z)

	func water_over(at: Vector3) -> float:
		return -at.y if at.x > 100.0 else -INF

	func wade_line(at: Vector3) -> float:
		return water_over(Vector3(at.x, 0, at.z)) - 0.5


func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("ok    ", what)
	else:
		failures += 1
		printerr("FAIL  ", what)


func _ready() -> void:
	var wanted := OS.get_cmdline_user_args()
	var only := wanted[1] if wanted.size() > 1 else ""
	for part: String in ["ground", "bellhaven"]:
		if only == "" or only == part:
			print("-- ", part)
			await call("_" + part)
	print("%d checks, %d failed" % [checks, failures])
	get_tree().leave(1 if failures else 0)


func _box(w: float, h: float, d: float) -> Mesh:
	var it := BoxMesh.new()
	it.size = Vector3(w, h, d)
	it.subdivide_width = int(w * 3)
	it.subdivide_depth = int(d * 3)
	return it


func _kinds(found: Array) -> Array:
	return found.map(func(t: PlacementCheck.Trouble) -> StringName: return t.what)


func _ground() -> void:
	var flat := Made.new(func(_x: float, _z: float) -> float: return 2.0)
	var hill := Made.new(func(x: float, _z: float) -> float: return x * 0.2)
	var steep := Made.new(func(x: float, _z: float) -> float: return x * 0.9)
	var bed := Made.new(func(_x: float, _z: float) -> float: return -0.8)
	var pillar := Made.new(func(x: float, z: float) -> float: return 0.0 if Vector2(x, z).length() > 5.0 else 9.0)
	for land: Made in [flat, hill, steep, bed, pillar]:
		add_child(land)
	var tent := _box(4.0, 2.4, 3.0)
	var crate := _box(1.0, 1.0, 1.0)

	var s := Placement.seat(flat, tent, 5, 5, 30)
	check(s.ok and s.foot == null and absf(s.transform.origin.y - 3.2) < 0.02, "a tent on flat ground stands flush, without a foot")
	s = Placement.seat(hill, tent, 5, 5, 30)
	check(s.ok and s.transform.basis.y.is_equal_approx(Vector3.UP), "on a slope it stands upright")
	check(s.foot != null and s.foot.get_aabb().size.y > 0.5, "and has a foot of earth under the low side (%.2f m)" % s.gap)
	check(s.foot != null and s.foot.get_aabb().size.x < 9.0, "that keeps close to it")
	s = Placement.seat(steep, tent, 5, 5, 0)
	check(not s.ok and &"steep" in s.why, "a cliffside is refused: " + s.words())
	s = Placement.seat(bed, tent, 120, 5, 0)
	check(not s.ok and s.why == Array([&"water"], TYPE_STRING_NAME, "", null), "so is a lake bed: " + s.words())
	check(Placement.seat(bed, tent, 120, 5, 0, Placement.LEVEL, {wet = true}).ok, "unless water is where it belongs")

	s = Placement.seat(hill, crate, 5, 5, 0, Placement.LEAN)
	check(s.ok and absf(rad_to_deg(s.transform.basis.y.angle_to(Vector3.UP)) - 11.3) < 0.5, "a crate lies with the slope")
	check(s.gap < 0.01 and s.buried < 0.12, "and touches it all along (%.2f, %.2f)" % [s.gap, s.buried])
	s = Placement.seat(steep, crate, 5, 5, 0, Placement.LEAN)
	check(rad_to_deg(s.transform.basis.y.angle_to(Vector3.UP)) < 17.5, "but never leans more than it could stand")
	s = Placement.seat(hill, crate, 5, 5, 0, Placement.GROW)
	check(s.gap < 0.001 and s.buried > 0.12, "a stone sinks in (%.2f m)" % s.buried)
	s = Placement.seat(hill, _box(0.12, 2.0, 0.12), 5, 5, 0, Placement.POST)
	check(s.ok and s.gap < 0.001 and s.buried > 0.15 and s.transform.basis.y.is_equal_approx(Vector3.UP), "a post stands upright in the ground")

	var first := Placement.seat(flat, tent, 5, 5, 0)
	var taken := [Placement.Box.of(tent, first.transform)]
	s = Placement.seat(flat, tent, 7, 6, 45, Placement.LEVEL, {taken = taken})
	check(not s.ok and s.why == Array([&"taken"], TYPE_STRING_NAME, "", null), "two tents don't share a place")
	s = Placement.seat_near(flat, crate, 5, 5, 0, Placement.LEAN, {taken = taken}, 5.0)
	check(s.ok, "a crate finds room beside the tent")
	s = Placement.seat(pillar, crate, 0, 0, 0, Placement.LEAN, {walk = true})
	check(not s.ok and s.why == Array([&"cut_off"], TYPE_STRING_NAME, "", null), "nothing goes where nobody can walk: " + s.words())
	check(Placement.seat(flat, crate, 0, 0, 0, Placement.LEAN, {walk = true}).ok, "open ground can be reached")
	check(Placement.spot(bed, 120, 0) == Vector3.INF, "nobody starts in deep water")
	check(Placement.spot(flat, 3, 3).is_equal_approx(Vector3(3, 2, 3)), "somebody starts on open ground")

	var row := [
		PlacementCheck.thing("hangs", tent, Transform3D(Basis(), Vector3(0, 4.0, 0))),
		PlacementCheck.thing("sunk", tent, Transform3D(Basis(), Vector3(20, 2.0, 0))),
		PlacementCheck.thing("fine", tent, Transform3D(Basis(), Vector3(40, 3.2, 0))),
		PlacementCheck.thing("inside", crate, Transform3D(Basis(), Vector3(41, 2.5, 0))),
	]
	var found := PlacementCheck.look(flat, row)
	for t in found:
		print("      ", t.words())
	check(_kinds(found) == [PlacementCheck.FLOATS, PlacementCheck.BURIED, PlacementCheck.MEETS], "the check finds the floating, the buried and the crossed, and nothing else")
	found = PlacementCheck.look(bed, [PlacementCheck.thing("wet", crate, Transform3D(Basis(), Vector3(120, -0.3, 0)))], {})
	check(_kinds(found) == [PlacementCheck.WATER], "and what stands in water")

	# As nodes, turned with their parent.
	var parent := Node3D.new()
	add_child(parent)
	parent.position = Vector3(5, 1, 5)
	parent.rotation.y = 0.8
	var put := Placement.put(parent, Placement.seat(hill, tent, 5, 5, 30), null, [[0, 0, 0, 4, 2.4, 3, 0, 0]])
	check(put.global_position.is_equal_approx(Placement.seat(hill, tent, 5, 5, 30).transform.origin), "put down where the seat is, whatever it hangs under")
	check(PlacementCheck.look(hill, get_tree().get_nodes_in_group(Placement.GROUP)).is_empty(), "and the check is content with it")
	put.position.y += 1.0
	put.remove_meta(&"placed_foot")
	check(_kinds(PlacementCheck.look(hill, [put])) == [PlacementCheck.FLOATS], "until somebody lifts it")


# --- The region as it is --------------------------------------------------------------------

## How a piece of the kit meets the ground, where it isn't level.
const LEANS := ["cargo", "rope_spool", "driftwood", "rowboat", "log_pile", "crop"]
const POSTS := ["fence", "banner", "signpost", "lamp", "stone_wall", "field_wall", "bunting"]

func _bellhaven() -> void:
	var market: Level = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	await get_tree().physics_frame
	await get_tree().physics_frame
	var region: GreaterBellhaven = market.get_node("Region")
	var rows: Array = load("res://foes/people_foes.gd").DENS
	for den: Dictionary in rows:
		if not den.has("props"):
			continue
		var taken := []
		for p: Array in den.props:
			var mesh: Mesh = load(RegionPlaces.KIT % p[0])
			var rule := Placement.LEAN if String(p[0]).begins_with("cargo") else Placement.POST if String(p[0]).begins_with("banner") else Placement.LEVEL
			var s := Placement.seat(region, mesh, den.x + p[1], den.z + p[2], p[3], rule, {size = p[4], taken = taken, walk = true})
			print("      %s %s: %s, ground differs %.2f m under it%s" % [den.id, p[0], "stands" if s.ok else s.words(), s.step, ", on a foot" if s.foot else ""])
			check(s.gap < 0.05 or s.foot != null, "%s of %s leaves no daylight" % [p[0], den.id])
	market.queue_free()
	await get_tree().physics_frame
