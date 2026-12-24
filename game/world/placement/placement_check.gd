## Looks over things that already stand somewhere and names what is wrong with
## them: floating, buried, under water, in something else, or out of reach.
##
##     for t in PlacementCheck.look(land, get_tree().get_nodes_in_group(Placement.GROUP)):
##         print(t.words())
class_name PlacementCheck

const FLOATS := &"floats"
const BURIED := &"buried"
const WATER := &"under_water"
const MEETS := &"meets"
const CUT_OFF := &"cut_off"
const WORDS := {FLOATS: "floats %.2f m above the ground", BURIED: "is %.2f m under the ground", WATER: "stands in %.2f m of water", MEETS: "is %.2f m inside", CUT_OFF: "can't be reached on foot"}
## Metres in the ground that still look right, on top of the rule's own sinking:
## a level thing on a slope is dug in on the uphill side.
const DEEP := {Placement.LEVEL: 0.6, Placement.LEAN: 0.35, Placement.GROW: 1.2, Placement.POST: 0.9}


class Thing:
	var name: String
	var mesh: Mesh
	var at: Transform3D
	var rule: StringName = Placement.LEVEL
	var footed := false  ## it stands on a foot or prepared ground of its own
	var wet := false  ## water is where it belongs
	var solids: Array = []  ## kit rows, when its box is mostly air
	var group := 0  ## things of the same group may touch


class Trouble:
	var what: StringName
	var name: String
	var at: Vector3
	var much := 0.0
	var other := ""

	func words() -> String:
		var line: String = WORDS[what]
		return "%s at %.1f, %.1f %s%s" % [name, at.x, at.z, line % much if "%" in line else line, " " + other if other else ""]


static func thing(name: String, mesh: Mesh, at: Transform3D, rule := Placement.LEVEL, more := {}) -> Thing:
	var it := Thing.new()
	it.name = name
	it.mesh = mesh
	it.at = at
	it.rule = rule
	for key: String in more:
		it.set(key, more[key])
	return it


## A finished node as a thing. Its rule is what Placement noted, or level.
static func of_node(node: Node3D) -> Thing:
	var it := Thing.new()
	it.name = String(node.name)
	it.mesh = (node as MeshInstance3D).mesh if node is MeshInstance3D else null
	it.at = node.global_transform
	it.rule = node.get_meta(&"placed_rule", Placement.LEVEL)
	it.footed = node.get_meta(&"placed_foot", false)
	it.wet = node.get_meta(&"placed_wet", false)
	it.group = node.get_meta(&"placed_group", 0)
	if it.mesh and it.mesh.resource_path:
		it.name = it.mesh.resource_path.get_file().get_basename()
	return it


## `things` may mix nodes and Things. `walk` is the body that has to reach them
## (a species' own size, say), or {} to leave that out.
static func look(land: Node, things: Array, walk := Placement.PERSON, float_limit := 0.06) -> Array[Trouble]:
	var out: Array[Trouble] = []
	var all: Array[Thing] = []
	for t: Variant in things:
		var one: Thing = of_node(t) if t is Node3D else t
		if one.mesh:
			all.append(one)
	for t in all:
		var base := Placement.base_of(t.mesh, t.rule)
		if base.is_empty():
			continue
		var gap := Placement.gap_under(land, t.at, base)
		var gone := Placement.depth_in(land, t.at, base)
		var tall := t.mesh.get_aabb().size.y * t.at.basis.get_scale().y
		if gap > float_limit and not t.footed:
			out.append(_trouble(FLOATS, t, gap))
		if gone > minf(DEEP[t.rule] + Placement.RULES[t.rule].sink.y, tall * 0.6):
			out.append(_trouble(BURIED, t, gone))
		if not t.wet:
			var over := -INF
			for p in base:
				over = maxf(over, land.water_over(t.at * p))
			if over > 0.05:
				out.append(_trouble(WATER, t, over))
		if not walk.is_empty():
			var b := t.mesh.get_aabb().size * t.at.basis.get_scale()
			if not Placement.reached(land, t.at.origin, maxf(b.x, b.z) * 0.5, walk):
				out.append(_trouble(CUT_OFF, t, 0.0))
	_meetings(all, out)
	return out


## Somebody who should be able to start and walk here: "" or what is wrong.
static func spawn(land: Node, at: Vector3, body := Placement.PERSON) -> String:
	if at.y < land.wade_line(at):
		return "in deep water"
	if absf(at.y - land.height(at.x, at.z)) > 0.4:
		return "off the ground"
	if not Placement.stands(land, at, body):
		return "too steep to stand"
	if not Placement.reached(land, at, 0.0, body):
		return "no way out"
	return ""


static func _trouble(what: StringName, t: Thing, much: float) -> Trouble:
	var it := Trouble.new()
	it.what = what
	it.name = t.name
	it.at = t.at.origin
	it.much = much
	return it


static func _boxes(t: Thing) -> Array:
	if t.solids:
		return t.solids.map(func(s: Array) -> Placement.Box: return Placement.Box.solid(s, t.at))
	return [Placement.Box.of(t.mesh, t.at)]


## Only neighbours are compared: things are sorted into cells of eight metres.
static func _meetings(all: Array[Thing], out: Array[Trouble]) -> void:
	const CELL := 8.0
	var cells := {}
	var boxes: Array = []
	for i in all.size():
		boxes.append(_boxes(all[i]))
		var reach := all[i].mesh.get_aabb().size.length() * all[i].at.basis.get_scale().x * 0.5
		var mid := all[i].at * all[i].mesh.get_aabb().get_center()
		for cz in range(floori((mid.z - reach) / CELL), floori((mid.z + reach) / CELL) + 1):
			for cx in range(floori((mid.x - reach) / CELL), floori((mid.x + reach) / CELL) + 1):
				cells.get_or_add(Vector2i(cx, cz), []).append(i)
	var done := {}
	for list: Array in cells.values():
		for k in list.size():
			for m in range(k + 1, list.size()):
				var pair := Vector2i(list[k], list[m])
				if done.has(pair):
					continue
				done[pair] = true
				var a := all[pair.x]
				var b := all[pair.y]
				if a.group != 0 and a.group == b.group or a.rule == Placement.GROW and b.rule == Placement.GROW:
					continue
				var worst := -INF
				for p: Placement.Box in boxes[pair.x]:
					for q: Placement.Box in boxes[pair.y]:
						worst = maxf(worst, p.overlap(q))
				if worst > 0.12:
					var t := _trouble(MEETS, a, worst)
					t.other = "%s at %.1f, %.1f" % [b.name, b.at.origin.x, b.at.origin.z]
					out.append(t)
