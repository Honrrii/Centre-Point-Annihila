## A drill at the posts: six calls, each at a post chosen anew, with whatever is
## in hand. Calls ask for the right blow at the right post at the right moment,
## so a held button or a repeated macro gets nowhere. Pays weapon practice for
## the calls met (see Progress.train and progress/mastery.json).
class_name TrainingDrill
extends Node

signal over(met: int, paid: int)

## Seconds to answer each call, on top of the walk to the post.
const PATIENCE := 7.0
const WINDOW := 1.3  # how long a glowing ring waits
const RANGED_FROM := 6.0  # metres: closer than this a shot is no practice
const CALLS := {
	"light": "Light blow at the marked post",
	"heavy": "Heavy blow at the marked post (Q)",
	"combo": "Three light blows in a row at the marked post",
	"dodge": "Dodge, then strike the marked post at once (Ctrl)",
	"wait": "Wait for the ring to turn gold, then strike",
}
const SHOTS := {
	"light": "Hit the marked post from a distance",
	"heavy": "A heavy shot at the marked post (Q)",
	"wait": "Wait for the ring to turn gold, then hit it from a distance",
}
const CALM := Color("6fb7d8")
const NOW := Color("ffcf5a")

var yard: TrainingYard
var on := false
var call_ := ""
var post: TrainingPost
var met := 0
var done := 0
var discipline := &""
var rng := RandomNumberGenerator.new()
var _left := 0.0
var _turns_in := 0.0
var _since_dodge := 99.0
var _row := 0
var _row_age := 0.0
var _pause := 0.0


func _init(of: TrainingYard) -> void:
	yard = of
	name = "Drill"


func _ready() -> void:
	yard.combat.struck.connect(_on_struck)
	yard.combat.dodged.connect(func() -> void: _since_dodge = 0.0)
	set_physics_process(false)


func calls() -> Dictionary:
	return SHOTS if Moves.is_ranged(yard.combat.weapon) else CALLS


func start() -> void:
	if on or yard.bout or Foes.hunted():
		return
	if not yard.combat.raised():
		yard.combat.raise()
	on = true
	met = 0
	done = 0
	discipline = Progress.discipline_of(yard.combat.weapon)
	set_physics_process(true)
	Game.say("%s, %d calls. The ring marks the post." % [Progress.title_of(discipline), int(Progress.rules().training.calls)], 4.0)
	_rest(1.2)


## What to do now, for the display.
func words() -> String:
	if not on:
		return ""
	var count := "Drill %d / %d" % [mini(done + 1, int(Progress.rules().training.calls)), int(Progress.rules().training.calls)]
	return "%s  ·  %s" % [count, calls().get(call_, "")] if call_ else count


func _rest(seconds: float) -> void:
	call_ = ""
	_pause = seconds
	if post:
		post.mark(Color.TRANSPARENT)


func _next() -> void:
	var before := post
	while post == before:
		post = yard.posts[rng.randi() % yard.posts.size()]
	var known := calls().keys()
	call_ = known[rng.randi() % known.size()]
	_row = 0
	_since_dodge = 99.0
	_turns_in = rng.randf_range(1.2, 3.2) if call_ == "wait" else -1.0
	_left = PATIENCE + yard.level.player.global_position.distance_to(post.global_position) / 3.0
	post.mark(CALM if call_ == "wait" else NOW)


func _physics_process(delta: float) -> void:
	if Progress.discipline_of(yard.combat.weapon) != discipline or not yard.combat.raised():
		stop("The drill ends with the weapon down.")
		return
	if not yard.near() or yard.bout or Foes.hunted() or yard.combat.fighter.is_down():
		stop("The drill is over.")
		return
	if call_ == "":
		_pause -= delta
		if _pause <= 0.0:
			_next()
		return
	_since_dodge += delta
	_row_age += delta
	_left -= delta
	if call_ == "wait" and _turns_in > 0.0:
		# The ring only thinks of turning once somebody stands ready for it.
		var off := yard.level.player.global_position.distance_to(post.global_position)
		if off < 3.2 or Moves.is_ranged(yard.combat.weapon):
			_turns_in -= delta
		if _turns_in <= 0.0:
			post.mark(NOW)
			_left = WINDOW
	if _left <= 0.0:
		_answer(false)


func _on_struck(target: Node3D, _result: String, move: Dictionary) -> void:
	if not on or call_ == "" or not target is TrainingPost:
		return
	var heavy: bool = Fighter.is_big(move)
	if target != post:
		_answer(false)
		return
	if Moves.is_ranged(yard.combat.weapon) and yard.level.player.global_position.distance_to(post.global_position) < RANGED_FROM:
		Game.say("From farther off.")
		_answer(false)
		return
	match call_:
		"light":
			_answer(not heavy)
		"heavy":
			_answer(heavy)
		"dodge":
			_answer(_since_dodge < 1.6)
		"wait":
			_answer(_turns_in <= 0.0)
		"combo":
			_row = _row + 1 if _row > 0 and _row_age < 1.6 else 1
			_row_age = 0.0
			if heavy:
				_answer(false)
			elif _row >= 3:
				_answer(true)


func _answer(well: bool) -> void:
	done += 1
	if well:
		met += 1
	yard.combat.effects.sound("parry" if well else "wood", post.global_position + Vector3.UP, 1.5 if well else 0.7)
	if done >= int(Progress.rules().training.calls):
		_finish()
	else:
		_rest(0.7)


func _finish() -> void:
	var rule: Dictionary = Progress.rules().training
	var paid := 0
	if met >= int(rule.least):
		paid = Progress.train(discipline, float(rule.drill) * met / float(rule.calls))
	var count := "%d of %d." % [met, int(rule.calls)]
	if met < int(rule.least):
		Game.say(count + " Practice counts from %d." % int(rule.least), 4.0)
	elif paid == 0:
		Game.say(count + " Your arms have learned what they can today.", 4.0)
	else:
		Game.say(count + (" Not one missed." if met == int(rule.calls) else ""), 4.0)
	_clear()
	over.emit(met, paid)


## Ends it with nothing paid.
func stop(why := "") -> void:
	if not on:
		return
	if why:
		Game.say(why)
	_clear()


func _clear() -> void:
	on = false
	set_physics_process(false)
	if post:
		post.mark(Color.TRANSPARENT)
	post = null
	call_ = ""
