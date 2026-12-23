## Draws the landscape in view and brings the next one in over it.
## Textures load in the background; only the land shown and the one arriving are
## held in memory.
class_name HorizonBackdrop
extends Node3D

const UNTONE := preload("res://world/first_horizon/untone.png")
const FILES := {"picture": "picture", "sky": "sky_behind", "motion": "motion", "maps": "maps"}
## Landscape properties the shader takes under the same name.
const SAME := ["horizon", "parallax", "cloud_drift", "falls", "sway", "ripple", "glints", "flicker", "mist", "rays",
	"stars", "aurora", "crystal", "surf", "underwater", "sun_at"]

signal ready_to_arrive

var clock := 0.0
var eye := Vector3.ZERO
var still := false
var steps := 12
var detail := 1.0

var _present: MeshInstance3D
var _arriving: MeshInstance3D
var _waiting: HorizonLandscape
var _paths := {}
var _unwanted: Array[String] = []  # asked for, then overtaken by another wish


func _init() -> void:
	name = "Backdrop"
	_present = _dome(preload("res://world/first_horizon/horizon.gdshader"), "Present")
	_arriving = _dome(preload("res://world/first_horizon/horizon_arriving.gdshader"), "Arriving")
	_arriving.visible = false
	_arriving.material_override.render_priority = -100


func _dome(shader: Shader, title: String) -> MeshInstance3D:
	var dome := MeshInstance3D.new()
	dome.name = title
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	dome.mesh = ball
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("untone", UNTONE)
	dome.material_override = m
	add_child(dome)
	return dome


## Shows a land at once.
func place(land: HorizonLandscape) -> void:
	_unwanted.append_array(_paths.values())
	_paths.clear()
	_waiting = null
	var textures := {}
	for which: String in FILES:
		var path := land.file(which)
		textures[which] = load(path) if path else null
	_dress(_present, land, textures)
	_show_layers(_present, land, 1.0)
	_clear(_arriving)


## Starts loading a land. `ready_to_arrive` follows, maybe on the same frame.
func fetch(land: HorizonLandscape) -> void:
	_unwanted.append_array(_paths.values())
	_waiting = land
	_paths.clear()
	for which: String in FILES:
		var path := land.file(which)
		if path:
			_paths[which] = path
			ResourceLoader.load_threaded_request(path, "Texture2D")


func _poll() -> void:
	for path: String in _paths.values():
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	var textures := {}
	for which: String in FILES:
		textures[which] = ResourceLoader.load_threaded_get(_paths[which]) if _paths.has(which) else null
	_dress(_arriving, _waiting, textures)
	_show_layers(_arriving, _waiting, 0.0)
	_waiting = null
	_paths.clear()
	set_arrival(0.0)
	_arriving.visible = true
	ready_to_arrive.emit()


## 0 the present land, 1 the next one. At 1 the next becomes the present.
func set_arrival(amount: float) -> void:
	_arriving.material_override.set_shader_parameter("arrival", amount)
	for layer: MeshInstance3D in _arriving.get_children():
		layer.material_override.set_shader_parameter("shown", smoothstep(0.6, 1.0, amount))
	for layer: MeshInstance3D in _present.get_children():
		layer.material_override.set_shader_parameter("shown", 1.0 - smoothstep(0.0, 0.4, amount))


func settle() -> void:
	var from: ShaderMaterial = _arriving.material_override
	var to: ShaderMaterial = _present.material_override
	for p in from.shader.get_shader_uniform_list():
		if p.name != "arrival":
			to.set_shader_parameter(p.name, from.get_shader_parameter(p.name))
	for layer in _present.get_children():
		layer.free()
	for layer in _arriving.get_children():
		layer.reparent(_present, false)
	_clear(_arriving)
	for layer: MeshInstance3D in _present.get_children():
		layer.material_override.set_shader_parameter("shown", 1.0)


func set_neutral(amount: float) -> void:
	for dome in [_present, _arriving]:
		dome.material_override.set_shader_parameter("neutral", Vector3(amount * 0.85, 0, 0))


## A load nobody collects would be left behind.
func _collect(at_once: bool) -> void:
	for path in _unwanted.duplicate():
		if at_once or ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_unwanted.erase(path)
			if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				ResourceLoader.load_threaded_get(path)


func _process(_delta: float) -> void:
	_collect(false)
	if _waiting:
		_poll()
	for dome: MeshInstance3D in [_present, _arriving]:
		if not dome.visible:
			continue
		for item: MeshInstance3D in [dome] + dome.get_children():
			item.material_override.set_shader_parameter("clock", clock)
			item.material_override.set_shader_parameter("eye", Vector3.ZERO if still else eye)


func _exit_tree() -> void:
	_unwanted.append_array(_paths.values())
	_paths.clear()
	_waiting = null
	_collect(true)


func _dress(dome: MeshInstance3D, land: HorizonLandscape, textures: Dictionary) -> void:
	var m: ShaderMaterial = dome.material_override
	for which: String in FILES:
		m.set_shader_parameter(FILES[which], textures[which])
	for key: String in SAME:
		m.set_shader_parameter(key, land.get(key))
	var picture: Texture2D = textures["picture"]
	m.set_shader_parameter("picture_size", Vector2(1493, 1493.0 * picture.get_height() / picture.get_width()) if picture else Vector2(1493, 640))
	m.set_shader_parameter("arc", deg_to_rad(land.arc_degrees))
	m.set_shader_parameter("facing", deg_to_rad(land.facing_degrees))
	m.set_shader_parameter("lift", tan(deg_to_rad(land.lift_degrees)))
	for key in ["mist_color", "zenith_color", "sun_color"]:
		var c: Color = land.get(key)
		m.set_shader_parameter(key, Vector3(c.r, c.g, c.b))
	# A bare picture has no maps: show it whole, with nothing told to move.
	var bare: bool = textures["maps"] == null
	m.set_shader_parameter("bare", bare)
	m.set_shader_parameter("steps", 0 if bare else steps)
	m.set_shader_parameter("detail", detail)


func _show_layers(dome: MeshInstance3D, land: HorizonLandscape, shown: float) -> void:
	for old in dome.get_children():
		old.free()
	for layer in land.layers:
		if layer == null or layer.texture == null:
			push_warning("Landscape %s has a layer without a picture" % land.id)
			continue
		var item := MeshInstance3D.new()
		item.mesh = dome.mesh
		item.custom_aabb = dome.custom_aabb
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = preload("res://world/first_horizon/horizon_layer.gdshader")
		m.render_priority = -90
		m.set_shader_parameter("layer", layer.texture)
		m.set_shader_parameter("untone", UNTONE)
		m.set_shader_parameter("area", Vector4(layer.area.position.x, layer.area.position.y, layer.area.size.x, layer.area.size.y))
		for key in ["nearness", "drift", "bob", "opacity"]:
			m.set_shader_parameter(key, layer.get(key))
		var under: ShaderMaterial = dome.material_override
		for key in ["arc", "horizon", "lift", "parallax", "facing"]:
			m.set_shader_parameter(key, under.get_shader_parameter(key))
		var size: Vector2 = under.get_shader_parameter("picture_size")
		m.set_shader_parameter("wide", size.x / size.y)
		m.set_shader_parameter("shown", shown)
		item.material_override = m
		dome.add_child(item)


func _clear(dome: MeshInstance3D) -> void:
	dome.visible = false
	for layer in dome.get_children():
		layer.free()
	for which: String in FILES:
		dome.material_override.set_shader_parameter(FILES[which], null)


## Takes up changed `steps` and `detail` (the quality setting).
func refresh() -> void:
	for dome in [_present, _arriving]:
		var m: ShaderMaterial = dome.material_override
		m.set_shader_parameter("steps", 0 if m.get_shader_parameter("bare") else steps)
		m.set_shader_parameter("detail", detail)
