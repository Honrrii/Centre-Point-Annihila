## The body of a hostile creature that is not a person: beasts, crawlers and
## small constructs. The row names a `model` from pipeline/creatures/ and what it
## does in quiet hours (`doing`: clips to pass the time with).
class_name BeastBody
extends FoeBody

const EVERY := [0.0, 0.05, 0.15]  # seconds between poses, near, middling and far
const SAME := {"flinch_l": "flinch", "flinch_r": "flinch", "flinch_b": "flinch", "fall_f": "die", "fall_b": "die", "yield": "lie", "block": "flinch", "rise": "idle"}

var model: CreatureModel
var detail := 0
var _voice := AudioStreamPlayer3D.new()
var _rng := RandomNumberGenerator.new()
var _doing := "idle"
var _doing_left := 0.0
var _health := -1.0
var _struck := 0.0
var _lean_in := 0.0
var _lean := Basis.IDENTITY
var _fallen := false


func _ready() -> void:
	_rng.seed = dice
	model = CreatureModel.make(kind.model)
	var big: float = _rng.randf_range(0.93, 1.07) * float(kind.get("scale", 1.0))
	model.scale = Vector3.ONE * big
	add_child(model)
	model.show_clip("idle", 0.0, 1.0, _rng.randf() * 3.0)
	if not model.stone:
		model.tell(&"own", Color.WHITE.lerp(Color(_rng.randf_range(0.8, 1.1), _rng.randf_range(0.85, 1.05), _rng.randf_range(0.85, 1.1)), 0.8))
	_voice.max_distance = 70.0
	_voice.unit_size = 6.0
	add_child(_voice)


func foe() -> Foe:
	return get_parent() as Foe


func say(id: String, pitch := 1.0) -> void:
	_voice.stream = CreatureSounds.of(id)
	_voice.pitch_scale = pitch * _rng.randf_range(0.94, 1.06) * float(kind.get("voice", 1.0))
	_voice.play()


func set_detail(level: int) -> void:
	if level != detail:
		detail = level
		model.shadows(level < 2)


func warn_point(_move: Dictionary) -> Vector3:
	return model.bone(kind.get("glint", "head"))


func play(clip: String, fade: float) -> void:
	if clip.begins_with("dodge"):
		clip = "run"
	clip = SAME.get(clip, clip)
	if clip == "threaten":
		say(kind.get("threat_sound", "growl"))
		if not model.has("threaten"):
			clip = "guard" if model.has("guard") else "look"
	if not model.has(clip):
		clip = "idle"
	var speed := 1.0
	match clip:
		"flinch": speed = maxf(1.0, model.length(clip) / Moves.FLINCH)
		"stagger": speed = clampf(model.length(clip) / Moves.STAGGER, 1.0, 1.7)
		"die": _fallen = true
	model.show_clip(clip, fade, speed, 0.0)
	_doing_left = 0.0


func show_motion(delta: float, way: Vector3, mood: String, _guarding: bool, busy: bool, tempo: float) -> void:
	_feel(delta)
	var speed := Vector2(way.x, way.z).length()
	if not busy:
		_carry(delta, speed, mood)
	elif not _fallen and model.clip != "run":
		model.set_speed(tempo * (maxf(1.0, model.length("flinch") / Moves.FLINCH) if model.clip == "flinch" else 1.0))
	_stand(delta, speed)
	model.advance(delta, EVERY[detail])


## What it does when no blow is in the way of it.
func _carry(delta: float, speed: float, mood: String) -> void:
	if speed > 0.15:
		var walk := _pace("walk")
		if speed < walk * 1.7 or not model.has("run"):
			model.show_clip("walk", 0.25, speed / walk)
			model.set_speed(speed / walk)
		else:
			model.show_clip("run", 0.2)
			model.set_speed(clampf(speed / _pace("run"), 0.6, 1.4))
		_doing_left = 0.0
		return
	if mood != "calm":
		var want := "look" if mood == "wary" and not model.stone else ("guard" if model.has("guard") else "idle")
		if mood == "wary" and model.clip == "threaten" and not model.finished():
			return
		model.show_clip(want, 0.3)
		model.set_speed(1.0)
		return
	_doing_left -= delta
	if _doing_left <= 0.0:
		_doing_left = _rng.randf_range(6.0, 16.0)
		var doings: Array = kind.get("doing", ["idle"])
		_doing = doings[_rng.randi() % doings.size()]
	model.show_clip(_doing, 0.8)
	model.set_speed(1.0)


func _pace(which: String) -> float:
	var f: Variant = model.facts.get(which, 1.0)
	return maxf(0.05, (float(f.speed) if f is Dictionary else float(f)) * model.scale.x)


## On a slope the body goes with the ground.
func _stand(delta: float, speed: float) -> void:
	_lean_in -= delta
	var f := foe()
	if _lean_in <= 0.0 and f and f.region and (speed > 0.05 or _lean_in < -1.0):
		_lean_in = [0.0, 0.1, 0.4][detail]
		var yaw := rotation.y
		_lean = Basis(Vector3.UP, -yaw) * CreatureModel.lean(f.region, f.global_position, yaw, maxf(0.4, float(kind.radius) * 2.4), maxf(0.4, float(kind.radius) * 1.4))
	model.basis = Basis(model.basis.get_rotation_quaternion().slerp(_lean.get_rotation_quaternion(), minf(1.0, delta * 8.0))).scaled(model.scale)


## Every wound shows, also on those too heavy to flinch.
func _feel(delta: float) -> void:
	var f := foe()
	if f == null:
		return
	var now := f.fighter.health
	if _health >= 0.0 and now < _health - 0.01:
		_struck = 1.0
	_health = now
	if _struck > 0.0:
		_struck = maxf(0.0, _struck - delta * 5.0)
		model.tell(&"struck", _struck)


## Beasts lie where they fell and then sink away into the grass.
func go(gone: Callable) -> void:
	var t := create_tween()
	t.tween_property(self, "position:y", position.y - float(kind.height) * 0.8, 4.0).set_ease(Tween.EASE_IN)
	t.tween_callback(gone)
