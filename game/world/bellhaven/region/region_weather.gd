## Weather over Bellhaven: clear, overcast, rain and fog.
##
## The sky for any hour follows from the day's number, so it needs no saving and
## agrees with itself after time is skipped. The first day is always clear. T
## calls up each kind in turn for a look, then hands back to the day.
class_name RegionWeather
extends Node3D

const KINDS := ["clear", "overcast", "rain", "fog"]
## cloud, rain, fog
const FEEL := {"clear": Vector3(0, 0, 0), "overcast": Vector3(0.85, 0, 0.12), "rain": Vector3(1, 1, 0.3), "fog": Vector3(0.95, 0, 1)}
const SPELL := 360.0  # minutes one spell lasts
const TURN := 45.0    # minutes the change takes

var called := ""  # set with T or by a test; empty follows the day
var now := Vector3.ZERO
var wet := 0.0
var sheltered := false
var law := {}  # a land's own sky, in place of the calendar: {daily = [hour, minutes of rain]} or {always = [cloud, rain, fog]}
var hours: Node3D
var rain := GPUParticles3D.new()
var roofs := GPUParticlesCollisionHeightField3D.new()
var _clock := 0.0


func setup(from: Node3D) -> void:
	hours = from
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(17, 1.5, 17)
	fall.direction = Vector3(0.09, -1, 0.05)
	fall.spread = 1.5
	fall.initial_velocity_min = 17.0
	fall.initial_velocity_max = 21.0
	fall.gravity = Vector3.ZERO
	fall.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	var streak := QuadMesh.new()
	streak.size = Vector2(0.011, 0.62)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	look.albedo_color = Color(0.78, 0.86, 0.95, 0.3)
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	streak.material = look
	rain.name = "Rain"
	rain.process_material = fall
	rain.draw_pass_1 = streak
	rain.amount = 2600
	rain.lifetime = 1.35
	rain.preprocess = 1.3
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-24, -32, -24), Vector3(48, 40, 48))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.emitting = false
	add_child(rain)
	roofs.name = "Roofs"
	roofs.size = Vector3(48, 60, 48)
	roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256
	roofs.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	roofs.visible = false
	add_child(roofs)


## The kind of weather the calendar has for a spell. Fog keeps to night and morning.
static func forecast(spell: int) -> String:
	if spell < 4:
		return "clear"
	var roll := fposmod(absi(hash(["bellhaven sky", spell])) * 0.6180339887, 1.0)
	if roll < 0.5:
		return "clear"
	if roll < 0.7:
		return "overcast"
	if roll < 0.87:
		return "rain"
	return "fog" if spell % 4 != 2 else "overcast"


static func at(minutes: float) -> Vector3:
	var spell := int(minutes / SPELL)
	var into := fmod(minutes, SPELL)
	var here: Vector3 = FEEL[forecast(spell)]
	if into < TURN and spell > 0:
		return (FEEL[forecast(spell - 1)] as Vector3).lerp(here, smoothstep(0.0, TURN, into))
	return here


func word() -> String:
	if called != "":
		return called
	if law.is_empty():
		return forecast(int(Game.minutes / SPELL))
	var sky := due(Game.minutes)
	return "rain" if sky.y > 0.5 else "overcast" if sky.x > 0.5 else "clear"


## The sky the land has at a moment, nobody having called for another.
func due(minutes: float) -> Vector3:
	if law.has("daily"):
		var into := fmod(minutes, 1440.0) - float(law.daily[0]) * 60.0
		return FEEL.rain if into >= 0.0 and into < float(law.daily[1]) else Vector3(0.1, 0, 0.1)
	if law.has("always"):
		return Vector3(law.always[0], law.always[1], law.always[2])
	return at(minutes)


func call_up(kind: String, at_once := false) -> void:
	called = kind
	if at_once:
		now = FEEL[kind] if kind != "" else due(Game.minutes)
		wet = now.y
		_apply()


func to_dict() -> Dictionary:
	return {"called": called, "wet": wet}


func from_dict(d: Dictionary) -> void:
	call_up(d.get("called", ""), true)
	wet = d.get("wet", wet)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T and not Game.get_tree().paused:
		var k := KINDS.find(called) + 1
		call_up(KINDS[k] if k < KINDS.size() else "")
		Game.say("Weather: %s" % (called if called != "" else "as the day has it, %s" % word()), 3.0)


func _process(delta: float) -> void:
	if hours == null:
		return
	var want: Vector3 = FEEL[called] if called != "" else due(Game.minutes)
	now = now.move_toward(want, delta * 0.35)
	wet = move_toward(wet, now.y, delta * (0.09 if now.y > wet else 0.012))  # stones dry slowly
	var camera := get_viewport().get_camera_3d()
	var falling := now.y > 0.05 and camera != null and camera.global_position.y > -10.0
	rain.emitting = falling
	rain.visible = falling
	if falling:
		rain.amount_ratio = now.y
		var eye := camera.global_position
		rain.global_position = eye + Vector3(-1.0, 17.0, 0.0)
		var step := (eye / 12.0).round() * 12.0
		if roofs.global_position.distance_to(step) > 1.0 or not roofs.visible:
			roofs.global_position = step
			roofs.visible = true
	elif roofs.visible:
		roofs.visible = false
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.25
		_apply()


func _apply() -> void:
	hours.cloud = now.x
	hours.rain = now.y
	hours.murk = now.z
	RenderingServer.global_shader_parameter_set("wet", wet)
	RenderingServer.global_shader_parameter_set("breeze", Quality.motion * (1.0 + 0.8 * now.y + 0.25 * now.x))
