## The First Horizon: a real cliff before a painted, living land.
##
## Used by the title and the character creator. Put a character at `stand` (it
## should face +Z), give `view_camera` your Camera3D, and call the few functions
## below. Everything about a land is in its own landscape.tres (horizon_landscape.gd).
## The scene owns its environment, lights, particles and sound; the camera needs none.
class_name FirstHorizon
extends Node3D

const LANDS := "res://world/first_horizon/landscapes"
const FIRST := "greater_bellhaven"
## The view the picture was composed for; parallax is measured from here.
const USUAL_EYE := Vector3(0, 1.55, 4.4)
## Where clamp_view() keeps the camera.
const CAMERA_BOX := AABB(Vector3(-1.6, 0.2, 0.6), Vector3(3.2, 2.7, 6.6))
## Never closer than this to the picture's side edges, degrees.
const EDGE := 3.0
## What each graphics level pays for (names in Quality.NAMES).
const LEVELS := [
	{"steps": 0, "detail": 0.0, "air": 0.35, "plants": 0.45, "atlas": 2048, "msaa": Viewport.MSAA_DISABLED, "ssao": false, "blur": RenderingServer.DOF_BLUR_QUALITY_VERY_LOW, "scale": 0.8},
	{"steps": 8, "detail": 1.0, "air": 0.65, "plants": 0.75, "atlas": 4096, "msaa": Viewport.MSAA_DISABLED, "ssao": true, "blur": RenderingServer.DOF_BLUR_QUALITY_LOW, "scale": 1.0},
	{"steps": 12, "detail": 1.0, "air": 1.0, "plants": 1.0, "atlas": 4096, "msaa": Viewport.MSAA_2X, "ssao": true, "blur": RenderingServer.DOF_BLUR_QUALITY_MEDIUM, "scale": 1.0},
	{"steps": 18, "detail": 1.0, "air": 1.0, "plants": 1.0, "atlas": 8192, "msaa": Viewport.MSAA_4X, "ssao": true, "blur": RenderingServer.DOF_BLUR_QUALITY_HIGH, "scale": 1.0},
]
## Landscape values that glide from one land to the next.
const GLIDE := ["sun_color", "sun_energy", "key_color", "key_energy", "ambient_color", "ambient_energy", "mist_color", "mist",
	"rock_color", "moss_color", "moss", "snow", "wet", "growth", "flowers", "fallen_leaves", "plant_wash", "plant_bleach", "wind", "underwater"]

## The moment a land is asked for, before its picture has been read: for labels.
signal landscape_chosen(id: String)
## It begins to appear.
signal landscape_changed(id: String)
signal transition_finished(id: String)

## The camera the land is seen through. Without one, the viewport's current camera.
var view_camera: Camera3D
var current_id := ""
## Changes the land by itself every `auto_seconds`.
var auto_cycle := false:
	set(value):
		auto_cycle = value
		_until_next = auto_seconds
var auto_seconds := 24.0
## Slows the air and stops everything that slides, sways or pulses.
var reduced_motion := false:
	set(value):
		reduced_motion = value
		_apply_motion()
## 0 the land's own light, 1 plain even light for judging colours.
var neutral_light := 0.0:
	set(value):
		neutral_light = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_apply_look()
var ambience_volume := 1.0:
	set(value):
		ambience_volume = clampf(value, 0.0, 1.0)
		if sound:
			sound.volume = ambience_volume

var backdrop: HorizonBackdrop
var air: HorizonAir
var sound: HorizonSound
var cliff: HorizonCliff

var _lands: Array[HorizonLandscape] = []
var _look := {}     # the light and air on the cliff now
var _from := {}
var _to := {}
var _going_to: HorizonLandscape
var _seconds := 3.5
var _arrival := 1.0
var _until_next := 0.0
var _clock := 0.0
var _region: Node3D
var _level := 2

@onready var stand: Marker3D = $Stand
@onready var _sun: DirectionalLight3D = $Sun
@onready var _key: DirectionalLight3D = $Key
@onready var _env: Environment = $WorldEnvironment.environment
@onready var _lens: CameraAttributesPractical = $WorldEnvironment.camera_attributes


func _ready() -> void:
	_lands = find_lands()
	cliff = HorizonCliff.new()
	add_child(cliff)
	backdrop = HorizonBackdrop.new()
	add_child(backdrop)
	backdrop.ready_to_arrive.connect(_on_arriving)
	air = HorizonAir.new()
	add_child(air)
	sound = HorizonSound.new()
	sound.volume = ambience_volume
	add_child(sound)
	set_quality(_saved_quality())
	_place(_find(current_id) if current_id else _find(FIRST))
	_apply_motion()


func _exit_tree() -> void:
	# Other scenes keep the project's own viewport settings.
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0


# --- Lands ------------------------------------------------------------------

## Every land there is, in order.
func landscapes() -> Array[HorizonLandscape]:
	return _lands


static func find_lands() -> Array[HorizonLandscape]:
	var out: Array[HorizonLandscape] = []
	for folder in ResourceLoader.list_directory(LANDS):
		if not folder.ends_with("/"):
			continue
		var path := LANDS.path_join(folder).path_join("landscape.tres")
		var land := load(path) as HorizonLandscape if ResourceLoader.exists(path) else null
		if land == null:
			push_warning("No landscape.tres in %s" % LANDS.path_join(folder))
			continue
		land.id = folder.trim_suffix("/")
		if land.file("picture") == "" and land.region == "":
			push_warning("Landscape %s has no picture and is left out" % land.id)
			continue
		out.append(land)
	out.sort_custom(func(a: HorizonLandscape, b: HorizonLandscape) -> bool:
		return a.order < b.order if a.order != b.order else a.id < b.id)
	return out


## Brings a land in over `seconds`. While one is arriving, the newest wish waits.
func show_landscape(id: String, seconds := 3.5) -> void:
	var land := _find(id)
	_until_next = auto_seconds
	if land == null or (land == _going_to and _arrival < 1.0) or (land.id == current_id and _arrival >= 1.0 and _going_to == null):
		return
	landscape_chosen.emit(land.id)
	if seconds <= 0.0:
		if _going_to:
			_finish()
		_place(land)
		landscape_changed.emit(current_id)
		transition_finished.emit(current_id)
		return
	if _going_to:
		# Finish the one under way at once; the new one starts from it.
		if _arrival < 1.0 and backdrop._waiting == null:
			_finish()
		else:
			_going_to = null
	_going_to = land
	_seconds = seconds
	_arrival = 0.0
	if land.file("picture"):
		backdrop.fetch(land)
	else:
		_on_arriving()


func next() -> void:
	_step(1)


func previous() -> void:
	_step(-1)


func _step(way: int) -> void:
	if _lands.is_empty():
		return
	var at := _lands.find(_going_to if _going_to else _find(current_id))
	show_landscape(_lands[posmod(at + way, _lands.size())].id)


func _find(id: String) -> HorizonLandscape:
	for land in _lands:
		if land.id == id:
			return land
	if _lands.is_empty():
		push_error("There are no landscapes in " + LANDS)
		return null
	push_warning("Unknown landscape '%s'; showing %s" % [id, _lands[0].id])
	return _lands[0]


func _place(land: HorizonLandscape) -> void:
	if land == null:
		return
	current_id = land.id
	_going_to = null
	_arrival = 1.0
	if land.file("picture"):
		backdrop.place(land)
	_set_region(land)
	air.set_land(land, true)
	air.set_arrival(1.0)
	sound.set_land(land)
	sound.set_arrival(1.0)
	cliff.set_specials(land.specials)
	cliff.set_arrival(1.0)
	_look = _look_of(land)
	_to = _look
	_apply_look()


func _on_arriving() -> void:
	if _going_to == null:
		return
	_from = _look.duplicate()
	_to = _look_of(_going_to)
	_arrival = 0.0
	air.set_land(_going_to, false)
	air.set_arrival(0.0)
	sound.set_land(_going_to)
	cliff.set_specials(_going_to.specials)
	cliff.set_arrival(0.0)
	current_id = _going_to.id
	landscape_changed.emit(current_id)


func _arrive(delta: float) -> void:
	_arrival = minf(1.0, _arrival + delta / _seconds)
	if _arrival >= 1.0:
		_finish()
		return
	var eased := smoothstep(0.0, 1.0, _arrival)
	backdrop.set_arrival(eased)
	air.set_arrival(eased)
	sound.set_arrival(eased)
	cliff.set_arrival(eased)
	for key: String in GLIDE + ["sun_way"]:
		_look[key] = _from[key].slerp(_to[key], eased) if key == "sun_way" else lerp(_from[key], _to[key], eased)
	_apply_look()


func _finish() -> void:
	var land := _going_to
	_going_to = null
	_arrival = 1.0
	if land.file("picture"):
		backdrop.settle()
	_set_region(land)
	air.set_arrival(1.0)
	sound.set_arrival(1.0)
	cliff.set_arrival(1.0)
	_look = _to.duplicate()
	_apply_look()
	transition_finished.emit(land.id)


## The later replacement: a built place stands where the picture was.
func _set_region(land: HorizonLandscape) -> void:
	if _region:
		_region.queue_free()
		_region = null
	backdrop.visible = true
	if land.region and ResourceLoader.exists(land.region):
		_region = (load(land.region) as PackedScene).instantiate()
		add_child(_region)
		backdrop.visible = land.file("picture") != ""


# --- Light and air ----------------------------------------------------------

func _look_of(land: HorizonLandscape) -> Dictionary:
	var look := {}
	for key: String in GLIDE:
		look[key] = land.get(key)
	# Light comes from where the painting's does, but never so low that it only
	# skims the ground.
	var side := (land.sun_at.x - 0.5) * deg_to_rad(land.arc_degrees) - deg_to_rad(land.facing_degrees)
	var rise := maxf(deg_to_rad(27.0), (land.horizon - land.sun_at.y) * deg_to_rad(land.arc_degrees) * 0.43 + deg_to_rad(18.0))
	look["sun_way"] = Vector3(sin(side) * cos(rise), sin(rise), -cos(side) * cos(rise)).normalized()
	return look


func _apply_look() -> void:
	if _look.is_empty():
		return
	var n := neutral_light
	var way: Vector3 = _look.sun_way
	_sun.look_at_from_position(Vector3.ZERO, -way, Vector3.UP)
	_sun.light_color = (_look.sun_color as Color).lerp(Color.WHITE, n)
	_sun.light_energy = lerpf(_look.sun_energy, 0.5, n)
	# The key stands in front, on the side the sun is not, high enough to model a face.
	var from_side := -signf(way.x) if absf(way.x) > 0.05 else -1.0
	var key_way := Vector3(from_side * 0.55, 0.62, 0.8).normalized().lerp(Vector3(-0.35, 0.6, 0.9).normalized(), n).normalized()
	_key.look_at_from_position(Vector3.ZERO, -key_way, Vector3.UP)
	_key.light_color = (_look.key_color as Color).lerp(Color.WHITE, n)
	_key.light_energy = lerpf(_look.key_energy, 1.05, n)
	_env.ambient_light_color = (_look.ambient_color as Color).lerp(Color(0.95, 0.97, 1.0), n)
	_env.ambient_light_energy = lerpf(_look.ambient_energy, 0.6, n)
	backdrop.set_neutral(n)
	air.set_mist((_look.mist_color as Color).lerp(Color(0.45, 0.46, 0.47), n), clampf(0.25 + _look.mist * 0.9, 0.0, 0.8) * (1.0 - n * 0.7))
	cliff.set_look(_look)


# --- Camera -----------------------------------------------------------------

## The furthest the view may turn from straight ahead, in degrees, for a camera with
## this vertical field of view, before a picture edge could show.
func max_yaw(fov: float) -> float:
	var range_ := _yaw_range(fov)
	return maxf(0.0, minf(-range_.x, range_.y))


## How far to the left (negative) and right the view may turn, degrees.
func _yaw_range(fov: float) -> Vector2:
	var left := -55.0
	var right := 55.0
	for land in _lands:
		if land.id == current_id or land == _going_to:
			left = maxf(left, -land.arc_degrees * 0.5 - land.facing_degrees)
			right = minf(right, land.arc_degrees * 0.5 - land.facing_degrees)
	var half := _half_width(fov) + EDGE
	left += half
	right -= half
	return Vector2(left, right) if left <= right else Vector2.ONE * (left + right) * 0.5


func _half_width(fov: float) -> float:
	var size := get_viewport().get_visible_rect().size
	var shape := size.x / maxf(size.y, 1.0)
	return rad_to_deg(atan(tan(deg_to_rad(fov) * 0.5) * shape))


## The nearest view to the one asked for that stands on the cliff and never shows an
## edge of the picture.
func clamp_view(at: Vector3, target: Vector3, fov: float) -> Transform3D:
	var base := global_transform
	var eye := (base.affine_inverse() * at).clamp(CAMERA_BOX.position, CAMERA_BOX.end)
	eye.y = maxf(eye.y, ground_height(eye.x, eye.z) + 0.2)
	var to := base.affine_inverse() * target - eye
	if to.length_squared() < 1e-6:
		to = Vector3.FORWARD
	var range_ := _yaw_range(fov)
	var yaw := clampf(atan2(-to.x, -to.z), deg_to_rad(-range_.y), deg_to_rad(-range_.x))
	# Up to where the sky's own colour takes over; down to the feet from close by.
	var pitch := clampf(atan2(to.y, Vector2(to.x, to.z).length()), deg_to_rad(-62.0), deg_to_rad(maxf(4.0, 34.0 - fov * 0.5)))
	return base * Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)), eye)


## Sharp at `distance` metres; `blur` 0 to 1 softens the land behind. 0 turns it off.
func set_focus(distance: float, blur: float) -> void:
	blur = clampf(blur, 0.0, 1.0)
	_lens.dof_blur_far_enabled = blur > 0.01
	_lens.dof_blur_far_distance = maxf(0.3, distance + 0.45)
	_lens.dof_blur_far_transition = maxf(1.5, distance * 2.0)
	_lens.dof_blur_amount = blur * 0.12


# --- Ground -----------------------------------------------------------------

## Height of the ground, for feet. Level within a metre of the stand.
func ground_height(x: float, z: float) -> float:
	return cliff.ground_height(x, z)


# --- Settings ---------------------------------------------------------------

func set_quality(level: int) -> void:
	_level = clampi(level, 0, LEVELS.size() - 1)
	var q: Dictionary = LEVELS[_level]
	backdrop.steps = q.steps
	backdrop.detail = q.detail
	backdrop.refresh()
	air.thin(q.air * (0.4 if reduced_motion else 1.0))
	cliff.thin(q.plants)
	_env.ssao_enabled = q.ssao
	RenderingServer.directional_shadow_atlas_set_size(q.atlas, true)
	RenderingServer.camera_attributes_set_dof_blur_quality(q.blur, false)
	var view := get_viewport()
	view.msaa_3d = q.msaa
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q.scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = q.scale


func _saved_quality() -> int:
	var level := 2
	var file := ConfigFile.new()
	if file.load(Quality.SAVE) == OK:
		level = int(file.get_value("graphics", "quality", level))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--quality="):
			level = maxi(0, Quality.NAMES.find(arg.get_slice("=", 1).capitalize()))
	return level


func _apply_motion() -> void:
	if not is_node_ready():
		return
	backdrop.still = reduced_motion
	cliff.calm = reduced_motion
	air.thin(LEVELS[_level].air * (0.4 if reduced_motion else 1.0))


func _process(delta: float) -> void:
	_clock += delta * (0.25 if reduced_motion else 1.0)
	backdrop.clock = _clock
	air.clock = _clock
	cliff.clock = _clock
	var camera := view_camera if is_instance_valid(view_camera) else get_viewport().get_camera_3d()
	if camera:
		backdrop.eye = global_transform.affine_inverse() * camera.global_position - USUAL_EYE
	if _going_to and _arrival < 1.0 and backdrop._waiting == null:
		_arrive(delta)
	if auto_cycle and _going_to == null:
		_until_next -= delta
		if _until_next <= 0.0:
			next()
