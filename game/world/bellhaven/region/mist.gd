## What hangs in the air of a land: mist in its hollows and under its cliffs at both
## ends of the day, and shafts of sun in its woods. Follows the hour and weather
## through GoldenHours; the graphics setting for air decides how much is drawn.
class_name RegionMist
extends Node3D

const SHEETS := 150
const BEAMS := 30
const PLOT := 13.0

## Set by quality.gd: 0 none, 1 all of it.
static var share := 1.0

var land: Land
var sheets := MultiMeshInstance3D.new()
var beams := MultiMeshInstance3D.new()
var _look := ShaderMaterial.new()
var _light := ShaderMaterial.new()
var _at := Vector3.INF
var _ray := Vector3.UP
var _clock := 0.0


func setup(of: Land) -> void:
	land = of
	_look.shader = preload("res://world/bellhaven/region/mist.gdshader")
	_light.shader = preload("res://world/bellhaven/region/sunbeams.gdshader")
	for row: Array in [[sheets, "Mist", _look, _lie()], [beams, "Sunbeams", _light, []]]:
		var it: MultiMeshInstance3D = row[0]
		it.name = row[1]
		it.multimesh = MultiMesh.new()
		it.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		it.multimesh.mesh = QuadMesh.new()
		it.multimesh.instance_count = (row[3] as Array).size() if row[1] == "Mist" else BEAMS
		for i in (row[3] as Array).size():
			it.multimesh.set_instance_transform(i, row[3][i])
		it.material_override = row[2]
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.visible = false
		add_child(it)
	sheets.custom_aabb = AABB(Vector3.ONE * -8000.0, Vector3.ONE * 16000.0)
	beams.custom_aabb = AABB(Vector3.ONE * -8000.0, Vector3.ONE * 16000.0)


## Hollows, and water between hills: where the ground lies well under what rings it.
func _lie() -> Array:
	var out := []
	var area := Rect2(land.bank.area).grow(-20.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("mist")
	var found := []
	var step := 36.0
	for j in int(area.size.y / step):
		for i in int(area.size.x / step):
			var p := area.position + (Vector2(i, j) + Vector2(dice.randf(), dice.randf())) * step
			var here := maxf(land.bank.height(p.x, p.y), float(land.bank.plan.get("water", -1e3)))
			var ring := 0.0
			for k in 8:
				var q := p + Vector2.from_angle(k * TAU / 8.0) * 95.0
				ring += minf(maxf(land.bank.height(q.x, q.y), here - 6.0) - here, 45.0) / 8.0
			if ring > 5.0:
				found.append([minf(ring, 14.0) + dice.randf() * 22.0, p, here])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in found.slice(0, SHEETS):
		var wide := dice.randf_range(70.0, 130.0)
		var tall := dice.randf_range(18.0, 34.0)
		out.append(Transform3D(Basis.from_scale(Vector3(wide, tall, 1)), Vector3(row[1].x, row[2] + tall * 0.34, row[1].y)))
	return out


## How the hour and the sky have it: for tests, too.
func settle(hours: Node3D) -> void:
	var sun: DirectionalLight3D = hours.sun
	var env: Environment = hours.env
	var hour: float = hours.TIMES[hours.preview] if hours.preview >= 0 else fmod(Game.minutes / 60.0, 24.0)
	var morning := smoothstep(3.0, 5.5, hour) * (1.0 - smoothstep(8.5, 11.5, hour))
	var evening := smoothstep(17.0, 19.5, hour) * 0.75
	var night := 0.55 * maxf(1.0 - smoothstep(2.0, 6.0, hour), smoothstep(20.0, 23.0, hour))
	var thick := maxf(maxf(morning, evening), maxf(night, 0.2)) * 0.95
	thick = maxf(thick, float(hours.murk) * 0.75) + float(hours.rain) * 0.2
	_look.set_shader_parameter("thick", thick * minf(share * 1.4, 1.0))
	_look.set_shader_parameter("hue", env.fog_light_color.lerp(Color.WHITE, 0.25 * smoothstep(5.0, 8.0, hour) * (1.0 - smoothstep(17.0, 20.0, hour))))
	sheets.visible = share > 0.05 and sun.visible
	sheets.multimesh.visible_instance_count = ceili(sheets.multimesh.instance_count * minf(share, 1.0))
	_ray = sun.global_basis.z
	var bright := smoothstep(5.5, 7.5, hour) * (1.0 - smoothstep(17.8, 19.2, hour)) * (1.0 - float(hours.cloud)) * (1.0 - float(hours.murk))
	var low := 1.0 - smoothstep(0.35, 0.95, _ray.y)  # slanting light shows best
	_light.set_shader_parameter("strength", bright * (0.12 + 0.24 * low))
	_light.set_shader_parameter("hue", sun.light_color)
	beams.visible = share > 0.25 and bright > 0.02 and sun.visible


func _process(delta: float) -> void:
	_clock -= delta
	var camera := get_viewport().get_camera_3d()
	if _clock <= 0.0 and land and camera:
		follow(camera.global_position)


func follow(eye: Vector3) -> void:
	_clock = 0.25
	settle(land.get_node("../GoldenHours"))
	if beams.visible and eye.distance_to(_at) > 6.0:
		_at = eye
		_place(eye)


## The same gaps in the leaves every time one comes by: plots of the ground, each
## with its own chance, where the wood stands close.
func _place(eye: Vector3) -> void:
	var here := Vector2i((Vector2(eye.x, eye.z) / PLOT).floor())
	var n := 0
	for z in range(-4, 5):
		for x in range(-4, 5):
			var key := here + Vector2i(x, z)
			var dice := absi(hash(key))
			if n >= BEAMS or dice % 100 > 46:
				continue
			var p := (Vector2(key) + Vector2(dice % 89 / 89.0, dice % 61 / 61.0)) * PLOT
			if not Rect2(land.bank.area).grow(-4.0).has_point(p) or land.habitat(p.x, p.y).forest < 0.45:
				continue
			var tall := 13.0 + dice % 5
			var turn := Basis(Quaternion(Vector3.UP, _ray)).scaled_local(Vector3(1.3 + dice % 17 * 0.13, tall, 1))
			beams.multimesh.set_instance_transform(n, Transform3D(turn, Vector3(p.x, land.height(p.x, p.y), p.y) + _ray * tall * 0.42))
			n += 1
	beams.multimesh.visible_instance_count = n
