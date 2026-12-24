## The body of one of our own creatures, animal or construct: its mesh, bones and
## clips from pipeline/creatures/, and the facts written beside them.
##
## Nothing here runs by itself: whoever owns the model calls advance(), and may
## do so less often for those far away. The model faces -Z like everything else.
class_name CreatureModel
extends Node3D

const ANIMAL := "res://assets/wildlife/%s.glb"
const ANIMAL_FACTS := "res://assets/wildlife/facts/%s.json"
const CONSTRUCT := "res://assets/constructs/%s.glb"
const CONSTRUCT_FACTS := "res://assets/constructs/facts.json"
const LOOPS := ["idle", "walk", "run", "graze", "lie", "fly", "glide", "turn_l", "turn_r", "sleep", "guard"]

static var _kits := {}  # id -> {scene, facts, look, stone}
static var _asked := {}  # ids whose bodies are on their way

var id := ""
var facts := {}
var stone := false
var clip := ""
var meshes: Array[MeshInstance3D] = []
var player: AnimationPlayer
var skeleton: Skeleton3D
## Seconds of animation owed, for those who are drawn less often.
var _owed := 0.0
var _speed := 1.0


static func kit(of: String) -> Dictionary:
	if not _kits.has(of):
		var is_stone := ResourceLoader.exists(CONSTRUCT % of)
		var path := _path(of)
		var k := {stone = is_stone, scene = ResourceLoader.load_threaded_get(path) if _asked.erase(of) else load(path)}
		k.facts = (load(CONSTRUCT_FACTS) as JSON).data[of] if is_stone else (load(ANIMAL_FACTS % of) as JSON).data
		k.look = _stone_look(k.facts) if is_stone else _coat(k.facts)
		_kits[of] = k
	return _kits[of]


## Starts loading a body in the background; ready() says when it has come.
static func warm(of: String) -> void:
	if not _kits.has(of) and not _asked.has(of) and ResourceLoader.load_threaded_request(_path(of)) == OK:
		_asked[of] = true


static func ready(of: String) -> bool:
	warm(of)
	return _kits.has(of) or not _asked.has(of) or ResourceLoader.load_threaded_get_status(_path(of)) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Takes delivery of whatever was asked for and never used.
static func settle() -> void:
	for of: String in _asked:
		ResourceLoader.load_threaded_get(_path(of))
	_asked.clear()


static func _path(of: String) -> String:
	return CONSTRUCT % of if ResourceLoader.exists(CONSTRUCT % of) else ANIMAL % of


static func forget_kits() -> void:
	_kits.clear()


static func _coat(facts_: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://wildlife/wildlife.gdshader")
	m.set_shader_parameter("size", facts_.size)
	m.set_shader_parameter("lantern", _colour(facts_.lantern))
	return m


static func _stone_look(facts_: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://constructs/construct.gdshader")
	m.set_shader_parameter("surface_colour", preload("res://assets/bellhaven/env004/surfaces_colour.webp"))
	m.set_shader_parameter("surface_relief", preload("res://assets/bellhaven/env004/surfaces_relief.webp"))
	m.set_shader_parameter("ember", _colour(facts_.ember))
	# Small bodies are painted finer, or one stone would cover them.
	m.set_shader_parameter("finer", clampf(6.0 / float(facts_.height), 1.0, 5.0))
	return m


static func _colour(rgb: Array) -> Color:
	return Color(rgb[0], rgb[1], rgb[2])


## Night comes for all of them at once.
static func set_dark(much: float) -> void:
	for k: Dictionary in _kits.values():
		if not k.stone:
			k.look.set_shader_parameter("dark", much)


static func make(of: String) -> CreatureModel:
	var m := CreatureModel.new()
	m.id = of
	var k := kit(of)
	m.facts = k.facts
	m.stone = k.stone
	var root: Node3D = (k.scene as PackedScene).instantiate()
	root.rotation.y = PI
	m.add_child(root)
	m.player = root.find_child("AnimationPlayer", true, false)
	m.skeleton = root.find_child("Skeleton3D", true, false)
	for it: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		it.material_override = k.look
		# Poses reach far beyond the resting mesh.
		it.extra_cull_margin = it.get_aabb().size.length() * 0.35
		m.meshes.append(it)
	if m.player:
		m.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		# A clip leaves out the bones it does not move: those go back to rest.
		m.player.deterministic = true
		for name_ in m.player.get_animation_list():
			var a := m.player.get_animation(name_)
			a.loop_mode = Animation.LOOP_LINEAR if name_ in LOOPS or (name_ == "look" and not k.stone) else Animation.LOOP_NONE
	return m


func has(name_: String) -> bool:
	return player.has_animation(name_)


func length(name_: String) -> float:
	return player.get_animation(name_).length


## Starts a clip, or goes on with it. `from` is where in it, in seconds.
func show_clip(name_: String, fade := 0.25, speed := 1.0, from := -1.0) -> void:
	_speed = speed
	if clip == name_ and from < 0.0:
		return
	clip = name_
	player.play(name_, fade)
	if from >= 0.0:
		player.seek(from, false)


func set_speed(speed: float) -> void:
	_speed = speed


func at() -> float:
	return player.current_animation_position if player.is_playing() else (length(clip) if clip else 0.0)


func finished() -> bool:
	return not player.is_playing()


## `every`: seconds between poses; 0 for each frame.
func advance(delta: float, every := 0.0) -> void:
	_owed += delta * _speed
	if _owed >= every * maxf(_speed, 0.01) and _owed > 0.0:
		player.advance(_owed)
		_owed = 0.0


func tell(what: StringName, value: Variant) -> void:
	for it in meshes:
		it.set_instance_shader_parameter(what, value)


func shadows(on: bool) -> void:
	for it in meshes:
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where a bone is now, in the world.
func bone(name_: String) -> Vector3:
	var i := skeleton.find_bone(name_)
	return skeleton.global_transform * skeleton.get_bone_global_pose(i).origin if i >= 0 else global_position


## Leans with the ground: `along` and `across` are how far apart the feet are.
## Returns the turn to give a body that faces `yaw` there.
static func lean(region: GreaterBellhaven, at_: Vector3, yaw: float, along: float, across: float, most := 0.5) -> Basis:
	var turn := Basis(Vector3.UP, yaw)
	var f := turn.z * along * 0.5
	var r := turn.x * across * 0.5
	var pitch := atan2(region.height(at_.x - f.x, at_.z - f.z) - region.height(at_.x + f.x, at_.z + f.z), along)
	var roll := atan2(region.height(at_.x + r.x, at_.z + r.z) - region.height(at_.x - r.x, at_.z - r.z), across)
	return turn * Basis(Vector3.RIGHT, clampf(pitch, -most, most)) * Basis(Vector3.BACK, clampf(roll, -most, most) * 0.8)
