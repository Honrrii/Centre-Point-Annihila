## A bare stand with sky and light, used where the First Horizon is missing. It
## answers to the same names, so the opening and the creator work without it.
class_name PlainStage
extends Node3D

signal landscape_chosen(id: String)
signal landscape_changed(id: String)
signal transition_finished(id: String)

var stand := Marker3D.new()
var current_id := ""
var auto_cycle := false
var reduced_motion := false
var ambience_volume := 0.0
var neutral_light := 0.0:
	set(v):
		neutral_light = v
		if _sun:
			_sun.light_energy = lerpf(1.5, 0.8, v)
			_air.environment.ambient_light_energy = lerpf(0.5, 0.95, v)
var _sun: DirectionalLight3D
var _air: WorldEnvironment


func _init() -> void:
	add_child(stand)
	_air = WorldEnvironment.new()
	var e := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("40597f")
	sky.sky_horizon_color = Color("d8b996")
	sky.ground_horizon_color = Color("b99f86")
	sky.ground_bottom_color = Color("2a2b35")
	e.sky = Sky.new()
	e.sky.sky_material = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cdd3e4")
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_air.environment = e
	add_child(_air)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-34, 38, 0)
	_sun.light_color = Color("ffe6c4")
	_sun.light_energy = 1.5
	_sun.shadow_enabled = true
	add_child(_sun)
	var floor_ := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.4
	disc.bottom_radius = 2.0
	disc.height = 0.5
	floor_.mesh = disc
	floor_.position.y = -0.25
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("6d675f")
	floor_.material_override = stone
	add_child(floor_)


func ground_height(_x: float, _z: float) -> float:
	return 0.0


func landscapes() -> Array:
	return []


func show_landscape(_id: String, _seconds := 0.0) -> void:
	pass


func next() -> void:
	pass


func previous() -> void:
	pass
