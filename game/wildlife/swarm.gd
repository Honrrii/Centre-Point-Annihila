## Fish, insects and skyveils: many small bodies in one draw, moved from place to
## place by the clock and bent by swarm.gdshader. Fish keep away from waders.
class_name Swarm
extends MultiMeshInstance3D

var row: Dictionary
var kind: Dictionary
var region: GreaterBellhaven
var _spots: PackedVector3Array = []  # where each of them may be, found once
var _shift := PackedVector2Array()
var _dice: int
## Where each of them is, for whoever asks.
var places := PackedVector3Array()
var _known := false
var _clock := 0.0
var _yaws := PackedFloat32Array()
var _ways: Array[PackedInt32Array] = []
var _from := PackedInt32Array()
var _to := PackedInt32Array()
var _into := PackedFloat32Array()
var _low := PackedFloat32Array()   # heights over the ground, at either end
var _high := PackedFloat32Array()
var _hops := 0

static var _looks := {}


func setup(of: Dictionary, in_region: GreaterBellhaven, number: int) -> void:
	row = of
	region = in_region
	kind = Species.SWARMS[row.kind]
	name = String(row.kind).to_pascal_case()
	_dice = hash([row.kind, number])
	var facts: Dictionary = (load(CreatureModel.ANIMAL_FACTS % row.kind) as JSON).data
	if not _looks.has(row.kind):
		var root: Node = (load(CreatureModel.ANIMAL % row.kind) as PackedScene).instantiate()
		var m := ShaderMaterial.new()
		m.shader = preload("res://wildlife/swarm.gdshader")
		m.set_shader_parameter("size", facts.size)
		m.set_shader_parameter("lantern", CreatureModel._colour(facts.lantern))
		m.set_shader_parameter("swims", kind.get("swims", false))
		m.set_shader_parameter("beat", kind.beat)
		m.set_shader_parameter("reach", kind.reach)
		_looks[row.kind] = [(root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh, m]
		root.free()
	var items := MultiMesh.new()
	items.transform_format = MultiMesh.TRANSFORM_3D
	items.use_custom_data = true
	items.mesh = _looks[row.kind][0]
	items.instance_count = int(row.count)
	multimesh = items
	material_override = _looks[row.kind][1]
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shift.resize(items.instance_count)
	_yaws.resize(items.instance_count)
	places.resize(items.instance_count)
	_low.resize(items.instance_count)
	_high.resize(items.instance_count)
	_low.fill(kind.get("low", 0.0))
	_high.fill(kind.get("low", 0.0))
	var y := region.height(row.x, row.z)
	var r := float(row.roam) + 4.0
	custom_aabb = AABB(Vector3(row.x - r, y - 14.0, row.z - r), Vector3(r * 2, 34.0 if not kind.has("string") else 220.0, r * 2))
	visible = false


static func set_dark(much: float) -> void:
	for it: Array in _looks.values():
		it[1].set_shader_parameter("dark", much)


func chance(a: int, b := 0) -> float:
	return fposmod(absi(hash(Vector3i(_dice, a, b))) * 0.6180339887, 1.0)


func tend(delta: float, eye: Vector3, hour: float, dry: bool) -> void:
	var far := Vector2(eye.x - float(row.x), eye.z - float(row.z)).length() - float(row.roam)
	visible = far < float(kind.seen) and (not kind.has("hours") or Herd.within(kind.hours, hour)) and (dry or not kind.has("dry"))
	if not visible:
		return
	_clock += delta
	if kind.has("string"):
		_string(eye)
		return
	if not _known:
		_learn()
	if _spots.is_empty():
		visible = false
		return
	if kind.get("swims", false):
		_swim(delta)
	else:
		_hover(delta)


func _learn() -> void:
	_known = true
	var home := Vector2(row.x, row.z)
	var swims: bool = kind.get("swims", false)
	for i in 700:
		var p := home + Vector2.from_angle(chance(i, 1) * TAU) * float(row.roam) * sqrt(chance(i, 2))
		var h := region.habitat(p.x, p.y)
		if swims:
			if h.water and h.depth > float(kind.deep) + 0.12:
				_spots.append(Vector3(p.x, h.height, p.y))
		elif h.building > 2.0 and (row.kind != "dragonfly" or minf(h.fresh, h.shore) < 4.0):
			_spots.append(Vector3(p.x, maxf(h.height, h.height + h.depth), p.y))
		if _spots.size() >= 60:
			break
	_join_up()


## The ways from each spot: near, and for fish in deep water all the way.
func _join_up() -> void:
	var swims: bool = kind.get("swims", false)
	for a in _spots.size():
		var ways := PackedInt32Array()
		for b in _spots.size():
			var d := _spots[a].distance_to(_spots[b])
			if a == b or d > 7.0 or d < 0.3:
				continue
			var open := true
			if swims:
				var top := INF
				for part: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
					var p := _spots[a].lerp(_spots[b], part)
					p.y = region.height(p.x, p.z)
					var over := region.water_over(p)
					# Not over a fall, where the water steps down.
					open = open and over > float(kind.deep) and (top == INF or absf(p.y + over - top) < 0.12)
					top = p.y + over
			if open:
				ways.append(b)
		_ways.append(ways)
	for i in multimesh.instance_count:
		_from.append(int(chance(i, 5) * _spots.size()))
		_to.append(_from[i])
		_into.append(chance(i, 3))


## Moves number `i` along; gives how far it is through this spell.
func _pass(i: int, delta: float) -> float:
	_into[i] += delta / float(kind.spell)
	if _into[i] >= 1.0:
		_into[i] = 0.0
		_hops += 1
		_from[i] = _to[i]
		var ways: PackedInt32Array = _ways[_to[i]]
		if not ways.is_empty():
			_to[i] = ways[int(chance(i, _hops) * ways.size())]
		_low[i] = _high[i]
		_high[i] = lerpf(kind.get("low", 0.0), kind.get("high", 0.0), chance(i, _hops + 7))
	return _into[i]


func _swim(delta: float) -> void:
	var walker := region.level.player.global_position
	for i in multimesh.instance_count:
		var a := chance(i, 3)
		var spell := _pass(i, delta)
		var from := _spots[_from[i]]
		var to := _spots[_to[i]]
		var way := to - from
		way.y = 0.0
		var into := smoothstep(0.0, clampf(way.length() / float(kind.pace) / float(kind.spell), 0.15, 1.0), spell)
		var at := from.lerp(to, into)
		var flat := Vector2(at.x, at.z) + _shift[i]
		var off := flat - Vector2(walker.x, walker.z)
		var hurry := 0.0
		if off.length() < float(kind.shy) and absf(walker.y - at.y) < 3.0:
			var dash := flat + off.normalized() * delta * 2.6
			if region.water_over(Vector3(dash.x, region.height(dash.x, dash.y), dash.y)) > 0.25:  # not up the bank
				_shift[i] += off.normalized() * delta * 2.6
			hurry = 1.0
		else:
			_shift[i] = _shift[i].move_toward(Vector2.ZERO, delta * 0.25)
		flat = Vector2(at.x, at.z) + _shift[i]
		var deep := region.water_over(Vector3(flat.x, region.height(flat.x, flat.y), flat.y))
		if deep < 0.2:
			_shift[i] = _shift[i].move_toward(Vector2.ZERO, delta * 3.0)
			deep = maxf(0.18, deep)
		var bed := region.height(flat.x, flat.y)
		var y := bed + maxf(0.07, deep - lerpf(0.16, float(kind.deep), a) - 0.05 * sin(_clock * 0.6 + a * 20.0))
		var facing := atan2(way.x, way.z) if hurry == 0.0 else atan2(off.x, off.y)
		facing += sin(_clock * 0.7 + a * 40.0) * 0.25
		var size := lerpf(kind.size.x, kind.size.y, chance(i, 4))
		var turn := _turned(i, facing, delta * (7.0 if hurry > 0.0 else 1.6))
		_put(i, Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(flat.x, y, flat.y))
		multimesh.set_instance_custom_data(i, Color(a, clampf(0.15 + 0.4 * float(into < 1.0) + hurry, 0.0, 1.0), chance(i, 6), 0))


func _turned(i: int, to: float, much: float) -> float:
	_yaws[i] = lerp_angle(_yaws[i], to, clampf(much, 0.0, 1.0))
	return _yaws[i]


func _hover(delta: float) -> void:
	var jerky: bool = row.kind == "dragonfly"
	for i in multimesh.instance_count:
		var a := chance(i, 3)
		var spell := _pass(i, delta)
		var from := _spots[_from[i]]
		var to := _spots[_to[i]]
		from.y += _low[i]
		to.y += _high[i]
		var into := spell
		into = smoothstep(0.0, 0.45, into) if jerky else into
		var at := from.lerp(to, into)
		at += Vector3(sin(_clock * 1.3 + a * 30.0), sin(_clock * 1.9 + a * 50.0) * 0.6, cos(_clock * 1.1 + a * 40.0)) * (0.08 if jerky else 0.32)
		at.y = maxf(at.y, region.height(at.x, at.z) + 0.2)
		var way := to - from
		var turn := _turned(i, atan2(way.x, way.z) + (sin(_clock + a * 20.0) * 0.8 if not jerky else 0.0), 0.12)
		var size := lerpf(kind.size.x, kind.size.y, chance(i, 4))
		var lit := 1.0
		if kind.has("blinks"):
			lit = pow(maxf(0.0, sin(_clock * (0.9 + a * 0.6) + a * 60.0)), 3.0)
		_put(i, Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
		multimesh.set_instance_custom_data(i, Color(a, 0.8, chance(i, 6), lit))


## A loose line, following its leader round a wide loop over the high ground.
func _string(_eye: Vector3) -> void:
	var r := float(row.roam) * 0.8
	var round_ := TAU * r / float(kind.pace)
	var t0 := Game.minutes * Game.seconds_per_minute / round_ * TAU
	for i in multimesh.instance_count:
		var a := chance(i, 3)
		var t := t0 - i * 7.0 / r - a * 0.03
		var wide := r * (0.8 + 0.2 * sin(t * 2.0 + float(_dice % 9)))
		var at := Vector3(float(row.x) + cos(t) * wide, 0, float(row.z) + sin(t) * wide * 0.8)
		at.y = region.height(row.x, row.z) + float(row.over) + sin(t * 3.0) * 11.0 + sin(_clock * 0.3 + i) * 1.6 + (a - 0.5) * 5.0
		at.y = maxf(at.y, region.height(at.x, at.z) + 22.0)
		var ahead := Vector3(-sin(t) * wide, 0, cos(t) * wide * 0.8).normalized()
		var bank := Basis(ahead, -0.22 - 0.08 * sin(_clock * 0.4 + i * 1.7))
		var size := lerpf(kind.size.x, kind.size.y, a)
		_put(i, (bank * Basis(Vector3.UP, atan2(ahead.x, ahead.z))).scaled(Vector3.ONE * size), at)
		multimesh.set_instance_custom_data(i, Color(a, 0.4 + 0.6 * float(sin(_clock * 0.25 + i * 0.8) > 0.2), a, 1.0))


func _put(i: int, turned: Basis, at: Vector3) -> void:
	places[i] = at
	multimesh.set_instance_transform(i, Transform3D(turned, at))
