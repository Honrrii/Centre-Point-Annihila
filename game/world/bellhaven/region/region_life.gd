## Herds, hens, rabbits, ducks, gulls and butterflies.
##
## Like the residents, an animal's place follows from the time: every few
## seconds it picks a new spot near home, ambles there and grazes. Only groups
## near the viewer are moved or drawn. Small ones keep away from the player.
class_name RegionLife
extends Node3D

const KIT := preload("res://assets/bellhaven/region/creatures.glb")
## pace m/s, seconds a spell lasts, how close before it shies (m), seen to (m), then the shader's idea of the body
const KINDS := {
	"sheep": {"pace": 0.5, "spell": 17.0, "shy": 1.6, "seen": 170.0, "leg": 0.40, "stride": 0.16, "neck": Vector2(0.62, 0.22), "dip": 1.1},
	"goat": {"pace": 0.7, "spell": 13.0, "shy": 1.2, "seen": 150.0, "leg": 0.44, "stride": 0.18, "neck": Vector2(0.62, 0.2), "dip": 1.15},
	"cow": {"pace": 0.4, "spell": 26.0, "shy": 0.0, "seen": 220.0, "leg": 0.72, "stride": 0.26, "neck": Vector2(1.02, 0.44), "dip": 1.0},
	"pony": {"pace": 0.0, "spell": 21.0, "shy": 0.0, "seen": 190.0, "leg": 0.8, "stride": 0.3, "neck": Vector2(1.08, 0.38), "dip": 0.95},
	"hen": {"pace": 0.45, "spell": 6.0, "shy": 2.2, "seen": 60.0, "leg": 0.13, "stride": 0.06, "neck": Vector2(0.22, 0.04), "dip": 1.3},
	"duck": {"pace": 0.3, "spell": 15.0, "shy": 3.0, "seen": 90.0, "leg": 0.03, "stride": 0.0, "neck": Vector2(0.14, 0.08), "dip": 0.7, "floats": true},
	"rabbit": {"pace": 1.5, "spell": 8.0, "shy": 7.0, "seen": 70.0, "leg": 0.07, "stride": 0.05, "neck": Vector2(0.12, 0.06), "dip": 0.8, "hop": 0.14},
	"gull": {"pace": 7.0, "spell": 0.0, "shy": 0.0, "seen": 260.0, "beat": 1.5, "high": 13.0},
	"songbird": {"pace": 6.0, "spell": 0.0, "shy": 0.0, "seen": 130.0, "beat": 6.0, "high": 9.0},
	"butterfly": {"pace": 0.8, "spell": 0.0, "shy": 0.0, "seen": 38.0, "beat": 5.0, "high": 0.9},
}
## kind, how many, centre x, z, roaming radius
const GROUPS := [
	["sheep", 14, -384.0, 396.0, 24.0], ["cow", 6, -356.0, 388.0, 17.0], ["goat", 5, -330.0, 306.0, 8.0], ["sheep", 5, -150.0, 309.0, 7.0],
	["hen", 7, -228.0, 308.0, 5.0], ["hen", 6, -123.0, 257.0, 5.0], ["hen", 5, -326.0, 350.0, 4.0], ["hen", 4, -186.0, 292.0, 4.0], ["hen", 4, -128.0, 116.0, 3.5],
	["duck", 7, -346.0, -124.0, 9.0], ["duck", 6, 22.0, 172.0, 7.0], ["duck", 5, 24.0, 70.0, 7.0], ["duck", 4, 12.0, 111.0, 2.5],
	["rabbit", 5, -240.0, -100.0, 14.0], ["rabbit", 4, -300.0, 20.0, 14.0], ["rabbit", 5, -420.0, 60.0, 16.0], ["rabbit", 4, -200.0, -20.0, 14.0], ["rabbit", 4, -140.0, 190.0, 12.0],
	["gull", 9, 16.0, 118.0, 26.0], ["gull", 5, 30.0, 190.0, 20.0], ["gull", 5, -10.0, -330.0, 24.0], ["songbird", 14, -270.0, -140.0, 24.0], ["songbird", 12, -150.0, 60.0, 26.0],
	["songbird", 12, -62.0, -500.0, 30.0], ["songbird", 14, -240.0, 340.0, 34.0],
	["butterfly", 9, -84.0, -476.0, 12.0], ["butterfly", 8, -36.0, -590.0, 10.0], ["butterfly", 10, -270.0, 396.0, 14.0], ["butterfly", 9, -250.0, 50.0, 16.0], ["butterfly", 8, -400.0, 40.0, 16.0],
]
## Ponies stand in front of the caravans.
## x, z, and the way they face, degrees.
const PONIES := [[-131.6, 74.7, 60.0], [-42.3, 67.9, 82.0], [-26.5, -393.0, 40.0], [-46.4, -290.6, 176.0], [-159.9, 287.3, 170.0]]

var region: GreaterBellhaven
var groups: Array[Dictionary] = []
var _time := 0.0
var _clock := 0.0


func setup(of: GreaterBellhaven) -> void:
	region = of
	var kit := KIT.instantiate()
	for row: Array in GROUPS:
		_group(kit, row[0], row[1], Vector3(row[2], 0, row[3]), row[4])
	for p: Array in PONIES:
		_group(kit, "pony", 1, Vector3(p[0], 0, p[1]), 0.0)
		groups[-1].yaw = deg_to_rad(p[2])
	kit.free()


func _group(kit: Node, kind: String, count: int, home: Vector3, roam: float) -> void:
	var k: Dictionary = KINDS[kind]
	var source := kit.get_node(kind) as MeshInstance3D
	var items := MultiMesh.new()
	items.transform_format = MultiMesh.TRANSFORM_3D
	items.use_custom_data = true
	items.mesh = source.mesh
	items.instance_count = count
	var it := MultiMeshInstance3D.new()
	it.name = kind.capitalize()
	it.multimesh = items
	it.material_override = _look(kind)
	it.visibility_range_end = k.seen
	if k.has("beat") or kind in ["hen", "rabbit", "duck"]:
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	home.y = region.height(home.x, home.z)
	it.custom_aabb = AABB(home - Vector3(roam + 6, 12, roam + 6), Vector3(roam * 2 + 12, 40, roam * 2 + 12))
	it.visible = false
	add_child(it, true)
	var shift := PackedVector2Array()
	shift.resize(count)
	groups.append({"kind": kind, "home": home, "roam": roam, "node": it, "shift": shift, "seed": groups.size() * 131})


static var _looks := {}

static func _look(kind: String) -> ShaderMaterial:
	if not _looks.has(kind):
		var m := ShaderMaterial.new()
		m.shader = preload("res://world/bellhaven/region/creature.gdshader")
		for id: String in ["leg", "stride", "neck", "dip", "beat", "hop"]:
			if KINDS[kind].has(id):
				m.set_shader_parameter(id, KINDS[kind][id])
		_looks[kind] = m
	return _looks[kind]


static func _chance(a: int, b: int, c := 0) -> float:
	return fposmod(absi(hash(Vector3i(a, b, c))) * 0.6180339887, 1.0)


func _awake(kind: String, hour: float) -> bool:
	var dry: bool = region.weather.now.y < 0.3
	match kind:
		"gull", "songbird":
			return hour > 5.2 and hour < 19.8 and dry
		"butterfly":
			return hour > 8.0 and hour < 18.0 and dry and region.weather.now.z < 0.4
		"hen":
			return hour > 5.5 and hour < 20.0 and dry
	return true


func _process(delta: float) -> void:
	if region == null or not visible:
		return
	_time += delta
	_clock += delta
	if _clock < 0.033:
		return
	var step := _clock
	_clock = 0.0
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var walker := region.level.player.global_position
	var hour := fmod(Game.minutes / 60.0, 24.0)
	for g in groups:
		var k: Dictionary = KINDS[g.kind]
		var node: MultiMeshInstance3D = g.node
		node.visible = Vector2(eye.x - g.home.x, eye.z - g.home.z).length() < k.seen + g.roam and _awake(g.kind, hour)
		if node.visible:
			if k.has("beat"):
				_fly(g, k)
			else:
				_graze(g, k, walker, step)


func _fly(g: Dictionary, k: Dictionary) -> void:
	var items: MultiMesh = g.node.multimesh
	for i in items.instance_count:
		var a := _chance(g.seed, i)
		var b := _chance(g.seed, i, 7)
		var r: float = g.roam * (0.35 + 0.65 * a)
		var w: float = k.pace / r * (1.0 if b > 0.5 else -1.0)
		var t := _time * w + a * TAU
		var drift: Vector3 = Vector3(sin(_time * 0.13 + a * 9.0), 0, cos(_time * 0.11 + b * 9.0)) * g.roam * 0.3
		var at: Vector3 = g.home + drift + Vector3(cos(t) * r, k.high * (0.6 + 0.8 * b) + sin(_time * (0.5 + a) + i) * k.high * 0.18, sin(t) * r)
		if g.kind == "butterfly":
			at.y = region.height(at.x, at.z) + 0.5 + 0.5 * absf(sin(_time * 1.7 + a * 20.0)) + b * 0.5
		var ahead := Vector3(-sin(t), 0, cos(t)) * signf(w)
		var basis := Basis(Vector3.UP.cross(ahead).normalized(), Vector3.UP, ahead).rotated(ahead, -0.35 * signf(w) if g.kind == "gull" else 0.0)
		items.set_instance_transform(i, Transform3D(basis, at))
		# Gulls beat a few times, then glide.
		var beat := smoothstep(0.1, 0.5, sin(_time * 0.8 + a * 30.0)) if g.kind == "gull" else 1.0
		items.set_instance_custom_data(i, Color(a, 0.12 + 0.88 * beat, 0, 1))


func _graze(g: Dictionary, k: Dictionary, walker: Vector3, step: float) -> void:
	var items: MultiMesh = g.node.multimesh
	var shift: PackedVector2Array = g.shift
	for i in items.instance_count:
		var a := _chance(g.seed, i)
		var spell := _time / float(k.spell) + a * 7.0
		var n := int(spell)
		var from := _spot(g, i, n - 1)
		var to := _spot(g, i, n)
		var way := to - from
		var need := way.length() / maxf(k.pace, 0.01) / float(k.spell)
		var into := spell - n
		var p := from + way * clampf(into / maxf(need, 0.001), 0.0, 1.0)
		var going := into < need and way.length() > 0.2
		var yaw := atan2(way.x, way.y) if way.length() > 0.05 else float(g.get("yaw", a * TAU))
		var fast := 0.0
		if k.shy > 0.0:
			var here := p + shift[i]
			var off := here - Vector2(walker.x, walker.z)
			var d := off.length()
			if d < k.shy and absf(walker.y - g.home.y) < 8.0:
				shift[i] += off.normalized() * step * (2.0 + k.pace * 2.0) * (1.0 - d / k.shy + 0.3)
				fast = 1.0
				yaw = atan2(off.x, off.y)
			else:
				shift[i] = shift[i].move_toward(Vector2.ZERO, step * 0.12)
			p += shift[i]
		var y: float = region.height(p.x, p.y)
		var normal := Vector3.UP
		if k.has("floats"):
			var level_: float = region.bank.plan.water if g.home.y < 3.0 else float(region.bank.plan.pond[1])
			if y > level_ - 0.05:
				p = Vector2(g.home.x, g.home.z) + (p - Vector2(g.home.x, g.home.z)) * 0.4
			y = level_ + 0.03 * sin(_time * 1.4 + a * 20.0) - 0.05
		var turn := Basis(Vector3.UP, yaw)
		if not k.has("floats") and k.leg > 0.3:
			var fore: Vector3 = turn.z * k.leg
			var tilt := atan2(region.height(p.x - fore.x, p.y - fore.z) - region.height(p.x + fore.x, p.y + fore.z), k.leg * 2.0)
			turn = turn * Basis(Vector3.RIGHT, clampf(tilt, -0.45, 0.45))
		items.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * (0.9 + 0.2 * a)), Vector3(p.x, y, p.y)))
		var down := 0.0 if going or fast > 0.0 else smoothstep(0.0, 0.08, into - need) * smoothstep(1.0, 0.94, into) * float(_chance(g.seed, i, n) > 0.25)
		items.set_instance_custom_data(i, Color(a, maxf(fast, 0.6 if going else 0.0), down, _chance(g.seed, i, 3)))


func _spot(g: Dictionary, i: int, n: int) -> Vector2:
	var r: float = g.roam * sqrt(_chance(g.seed + n, i, 11))
	var t := _chance(g.seed + n, i, 13) * TAU
	var free := Vector2(cos(t), sin(t)) * r
	# Small steps: each stays round its own patch of the herd's ground.
	var patch: Vector2 = Vector2(cos(_chance(g.seed, i, 5) * TAU), sin(_chance(g.seed, i, 5) * TAU)) * g.roam * sqrt(_chance(g.seed, i, 6))
	return Vector2(g.home.x, g.home.z) + patch.lerp(free, 0.3)
