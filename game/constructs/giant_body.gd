## The body of a hostile giant. It may sleep as part of the land until somebody
## comes too close; then it gets up, which takes its time and is the warning.
## Each leg can be walked into and hit, and every step is felt.
##
## In the row, besides what BeastBody reads: dormant, leg (radius of a leg),
## weight (1: a giant's foot).
class_name GiantBody
extends BeastBody

enum { ASLEEP, WAKING, AWAKE, SETTLING }

const LEGS_NEAR := 40.0

var legs: Array[GiantLeg] = []
var state := AWAKE
var _calm := 0.0
var _slept_at := 0.0  # the way it lies, in the world
var banked := 0.0    # the light that stays in it asleep
var _power := 1.0
var _shown_power := -1.0
var _broken := -1.0
var _was_at := 0.0
var _hurry := 1.0


func _ready() -> void:
	super()
	model.position = Vector3.ZERO
	if kind.get("dormant", false):
		state = ASLEEP
		_power = 0.0
		model.show_clip("sleep", 0.0, 1.0, 0.0)
	model.advance(0.01)
	(func() -> void: _slept_at = rotation.y).call_deferred()
	legs = GiantLeg.all_of(model, float(kind.get("leg", 0.7)), foe())
	for leg in legs:
		add_child(leg)


func asleep() -> bool:
	return state == ASLEEP


func warn_point(_move: Dictionary) -> Vector3:
	# At its height nobody would see a glint: it shows between its face and you.
	var at := super(_move)
	var camera := get_viewport().get_camera_3d()
	return at.lerp(camera.global_position, 0.35) if camera else at


func rouse(hurry := 1.0) -> void:
	if state == ASLEEP or state == SETTLING:
		state = WAKING
		_hurry = hurry
		model.show_clip("wake", 0.3, hurry, 0.0)
		say(kind.get("wake_sound", "waking"), 1.0)


func play(clip: String, fade: float) -> void:
	if clip in ["threaten", "stagger"] and state != AWAKE:
		rouse(1.0 if clip == "threaten" else 2.0)
		return
	if state != AWAKE and not clip.begins_with("fall"):
		if clip.begins_with("flinch"):
			return
		state = AWAKE  # there is no time left to get up slowly
	if clip.begins_with("fall"):
		state = AWAKE
	_was_at = 0.0
	super(clip, fade)


func show_motion(delta: float, way: Vector3, mood: String, guarding: bool, busy: bool, tempo: float) -> void:
	var f := foe()
	match state:
		ASLEEP:
			if mood == "fight" or (mood == "wary" and f and f.mind.mode == FoeMind.WARN):
				rouse(1.6 if mood == "fight" else 1.0)
		WAKING:
			if model.finished() or model.at() >= model.length("wake") - 0.1:
				state = AWAKE
		AWAKE:
			_calm = _calm + delta if mood == "calm" and Vector2(way.x, way.z).length() < 0.1 and not busy else 0.0
			if kind.get("dormant", false) and _calm > 3.0 and not _fallen:
				state = SETTLING
				_slept_at = rotation.y
				model.show_clip("settle", 0.5, 1.0, 0.0)
				say(kind.get("wake_sound", "grind"), 0.8)
		SETTLING:
			if mood != "calm":
				rouse()
			elif model.finished():
				state = ASLEEP
				model.show_clip("sleep", 0.2)
	if state == AWAKE:
		super(delta, way, mood, guarding, busy, tempo)
		if model.clip == "die":
			model.set_speed(1.0)
	else:
		_feel(delta)
		_lean = Basis(Vector3.UP, _slept_at - rotation.y) * _level(_slept_at)
		model.basis = _lean.scaled(model.scale)
		model.advance(delta, EVERY[detail])
	_glow(delta, busy)
	_weigh()


func _level(yaw: float) -> Basis:
	var f := foe()
	if f == null or f.region == null:
		return Basis.IDENTITY
	return Basis(Vector3.UP, -yaw) * CreatureModel.lean(f.region, f.global_position, yaw, 5.0, 4.0, 0.3)


## Light comes into it as it wakes, gathers before a blow, and leaks from it
## where it has been broken.
func _glow(delta: float, busy: bool) -> void:
	var want := {ASLEEP: banked, WAKING: 0.7, AWAKE: 1.0, SETTLING: 0.2}[state] as float
	var f := foe()
	if busy and f and f.fighter.state == Fighter.STRIKE and f.fighter.since < float(f.fighter.move.from):
		want = 1.8
	if _fallen:
		want = 0.0
	_power = move_toward(_power, want, delta * (0.35 if want < _power or state == WAKING else 2.0))
	if absf(_power - _shown_power) > 0.01:
		_shown_power = _power
		model.tell(&"power", _power)
	if f:
		var worn := snappedf(clampf(1.0 - f.fighter.health / f.fighter.health_most, 0.0, 1.0), 0.05)
		if worn != _broken:
			_broken = worn
			model.tell(&"broken", worn)


## Feet and fists arriving.
func _weigh() -> void:
	var now := model.at()
	var weight: float = kind.get("weight", 1.0)
	if detail < 2:
		if model.clip in ["walk", "turn_l", "turn_r"]:
			for i in legs.size():
				if passed(_was_at, now, float(model.facts.falls[i]) * model.length(model.clip)):
					Tremor.land(self, legs[i].global_position + Vector3.UP * 0.5, weight)
		elif model.facts.strikes.has(model.clip) and model.clip not in kind.get("airy", []):
			if _was_at < float(model.facts.strikes[model.clip].start) and now >= float(model.facts.strikes[model.clip].start):
				var f := foe()
				var at: Vector3 = f.fighter.move.get("at", Vector3(0, 0, -3.0)) if f else Vector3.ZERO
				Tremor.land(self, global_position + global_basis * at, weight * 1.6)
		elif model.clip == "die" and _was_at < 1.6 and now >= 1.6:
			Tremor.land(self, global_position, weight * 2.2)
	_was_at = now


## Did a looping clip go past this moment?
static func passed(before: float, now: float, mark: float) -> bool:
	return (before < mark and now >= mark) if now >= before else (before < mark or now >= mark)


func _physics_process(_delta: float) -> void:
	if detail < 2:
		for leg in legs:
			leg.follow()
	if _fallen:
		for leg in legs:
			leg.collision_layer = 0


## Stone does not go anywhere: it lies as a ruin for as long as anybody is near.
func go(gone: Callable) -> void:
	var t := create_tween()
	t.tween_property(self, "position:y", position.y - 3.0, 14.0).set_ease(Tween.EASE_IN)
	t.tween_callback(gone)
