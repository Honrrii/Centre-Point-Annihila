## The will of a foe: what it notices, what it makes of it, and what it does.
## One mind serves bandit, beast, dead thing and guardian; the row's `temper` and
## `senses` make them behave as unlike one another as they are.
##
##   REST     wandering or busy near home
##   LOOK     something was noticed: stop, turn, look
##   SEEK     go and see where it was
##   WARN     it is on our ground: make that plain, and wait a little
##   FIGHT    attack, guard, step back, circle; never more than a few at once
##   RUN      hurt too badly: away, and back only if it is safe
##   HOME     lost it, or followed too far: back, and mend
##   GIVEN_UP on its knees, then gone
##
## Temper `neutral`: looks at whoever passes and goes on with its day; only a
## blow, or a friend's call, makes it fight, and once it is home again it has
## let it go. A row with `phases` changes as it is worn down: see _next_phase().
##
## Every blow is announced by a glint and a note before it starts.
class_name FoeMind
extends RefCounted

enum { REST, LOOK, SEEK, WARN, FIGHT, RUN, HOME, GIVEN_UP }

const EYES := 0.2  # seconds between looks round
const FORGET := 6.0  # seconds without sight before giving up the chase

var foe: Foe
var rng := RandomNumberGenerator.new()
var mode := REST
var target: Node3D
var way := Vector3.ZERO  # metres a second wanted this tick
## 0 nothing, 1 sure. Rises with what is seen and heard.
var alarm := 0.0
var last_seen := Vector3.ZERO
var temper: Dictionary
var senses: Dictionary
var _since := 0.0  # in this mode
var _unseen := 0.0
var _look_in := 0.0
var _goal := Vector3.INF
var _linger := 0.0
var _wait := 1.0
var _warned := -1.0
var _picked := {}
var _follow := 0
var _guard_left := 0.0
var _sharp := false
var _answered := -1.0
var _taken := 0
var _yielded := 0.0
var _taken_left := 0.0
var _cover := false
var _circle := 1.0
var _circle_left := 2.0
var _broke := false
var _cools := {}
var _bias := 1.0
var _heading := Vector3.ZERO
var _steer_in := 0.0
var _clock := 0.0
var _was := Vector3.INF
var _stuck := 0.0
## How many of the row's `phases` it has gone through.
var phase := 0
var attacks: Array = []
var _provoked := false
var _hard_left := 0.0
var _nosy := 2.0  # seconds until it next cares who goes by


func _init(of: Foe, dice: int) -> void:
	foe = of
	rng.seed = hash([dice, "mind"])
	temper = foe.kind.temper
	senses = foe.kind.senses
	attacks = foe.kind.get("attacks", [])
	_gap = temper.gap
	_look_in = rng.randf() * EYES
	_linger = rng.randf_range(0.5, 5.0)
	_bias = 1.0 if rng.randf() < 0.5 else -1.0


## True for one that is neutral and has not been given a reason.
func minding() -> bool:
	return temper.get("neutral", false) and not _provoked


func fighting() -> bool:
	return mode == FIGHT


func wary() -> bool:
	return mode in [LOOK, SEEK, WARN]


func _turn_to(next: int) -> void:
	if mode == next:
		return
	var was := mode
	mode = next
	_since = 0.0
	_goal = Vector3.INF
	_warned = -1.0
	if was == FIGHT:
		_let_go()
		foe.fighter.guard(false)
		Foes.hunters.erase(foe)
		Foes.calmed.emit(foe)
	if next == FIGHT:
		_wait = rng.randf_range(0.3, 0.9)
		_unseen = 0.0
		if target is PlayerCombat:
			Foes.hunters.append(foe)
			var over := foe.global_position + Vector3.UP * (float(foe.kind.height) + 0.35)
			foe.effects.burst(over, Color(1.0, 0.36, 0.20), 0.42, 0.55)
			foe.effects.sound("cue_heavy", over, float(foe.kind.get("voice", 0.92)) * 1.25)
		Foes.roused.emit(foe, target)


## The fight is over for good.
func over() -> void:
	if mode != GIVEN_UP:
		_turn_to(HOME)
	else:
		_let_go()
		Foes.hunters.erase(foe)
	way = Vector3.ZERO
	target = null


func _let_go() -> void:
	if foe.den:
		foe.den.done(foe)


# --- Each tick --------------------------------------------------------------------------------------

func think(delta: float) -> void:
	_since += delta
	_clock += delta
	_look_in -= delta
	way = Vector3.ZERO
	if mode == GIVEN_UP:
		_leave(delta)
		return
	if _hard_left > 0.0:
		_hard_left -= delta
		if _hard_left <= 0.0:
			_settle_phase()
	if _look_in <= 0.0:
		_look_in = EYES
		_look_round(EYES)
	if mode in [FIGHT, WARN] and not _standing(target):
		target = null
		_turn_to(HOME)
	match mode:
		REST: _rest(delta)
		LOOK: _look()
		SEEK: _seek(delta)
		WARN: _warn()
		FIGHT: _fight(delta)
		RUN: _run(delta)
		HOME: _home(delta)


static func _standing(t: Variant) -> bool:
	if not is_instance_valid(t) or not (t as Node).is_inside_tree():
		return false
	if t.has_method("blow_open") and not t.blow_open():
		return false
	var f: Variant = t.get("fighter")
	return f == null or not (f as Fighter).is_down()


# --- Noticing ----------------------------------------------------------------------------------------

func _look_round(step: float) -> void:
	var best: Node3D = null
	var clearest := 0.0
	for t: Node3D in foe.get_tree().get_nodes_in_group(Fighter.GROUP):
		if t == foe or not Sides.hunts(foe.kind.side, t.blow_side()) or (t is Animal and not temper.get("hunts", true)) or not _standing(t):
			continue
		var how := sees(t)
		if t == target:
			how *= 1.6  # what it is after already is easier to keep hold of
		if how > clearest:
			clearest = how
			best = t
	if best is Animal:
		best = _agreed(best)
		if target is Animal and mode == FIGHT:
			target = best
	if best and minding():
		# It has noticed. That is all.
		last_seen = best.global_position
		if mode == REST and _since > _nosy and _far(best) < float(temper.get("curious", 14.0)):
			_nosy = rng.randf_range(16.0, 40.0)
			_turn_to(LOOK)
		return
	if best:
		alarm = minf(1.0, alarm + step * (0.35 + 2.6 * clearest))
		last_seen = best.global_position
		if mode != FIGHT or best == target:
			_unseen = 0.0
		if mode in [FIGHT, WARN]:
			if target == null or (best != target and clearest > sees(target) * 1.8):
				target = best
			return
		if mode == RUN:
			return
		if mode == HOME and _since < 2.5:
			return
		if alarm >= 1.0:
			target = best
			_turn_to(WARN if temper.get("threat", 0.0) > 0.0 else FIGHT)
			if foe.den:
				foe.den.call_out(foe, target)
		elif alarm > 0.3 and mode == REST:
			_turn_to(LOOK)
	else:
		_unseen += step
		if mode in [REST, LOOK, HOME]:
			alarm = maxf(0.0, alarm - step * 0.14)


## How plainly this is seen, 0 to 1: distance, the way it faces, the light, and
## whether anything stands between.
func sees(t: Node3D) -> float:
	var to := t.global_position - foe.global_position
	var far := to.length()
	if far < senses.near:
		return 1.0
	var sight: float = senses.sight * lerpf(senses.get("night", 0.5), 1.0, daylight())
	if t is PlayerCombat:
		var fast := Vector2(t.player.velocity.x, t.player.velocity.z).length()
		sight *= 0.75 if fast < 0.3 else (1.0 if fast < 4.6 else 1.2)
	if far > sight:
		return 0.0
	to.y = 0.0
	var cone: float = 180.0 if mode in [FIGHT, SEEK] else senses.cone
	if rad_to_deg((foe.fighter.facing.call() as Vector3).angle_to(to)) > cone:
		return 0.0
	var eye := foe.global_position + Vector3.UP * float(foe.kind.height) * 0.9
	var ray := PhysicsRayQueryParameters3D.create(eye, t.global_position + Vector3.UP * 1.2, 1)
	if not foe.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return 0.0
	return clampf(1.05 - far / sight, 0.05, 1.0)


static func daylight() -> float:
	var hour := fmod(Game.minutes / 60.0, 24.0)
	return smoothstep(-0.15, 0.35, sin((hour - 6.0) * PI / 12.0))


## A noise, or a shout from one of its own.
func hear(at: Vector3, carries: float) -> void:
	if minding() or mode not in [REST, LOOK, HOME] or foe.down or (mode == HOME and _since < 2.5):
		return
	if foe.global_position.distance_to(at) > carries * float(senses.get("hearing", 1.0)):
		return
	alarm = maxf(alarm, 0.55)
	last_seen = at
	_turn_to(SEEK)


func told(of: Node3D) -> void:
	if mode in [FIGHT, RUN, GIVEN_UP] or foe.down:
		return
	_provoked = true
	target = of
	alarm = 1.0
	last_seen = of.global_position
	_turn_to(FIGHT)


# --- Quiet hours -----------------------------------------------------------------------------------------

func _rest(delta: float) -> void:
	_mend(delta)
	var roam: float = foe.den.row.roam if foe.den else 5.0
	if _goal == Vector3.INF:
		_linger -= delta
		if _post and foe.global_position.distance_to(_post.at) < 1.0:
			foe.yaw = _post.yaw
			foe.figure.keep_to(_post)
		if _linger <= 0.0:
			foe.figure.keep_to({})
			var next: Variant = foe.den.post_for(foe, rng) if foe.den else null
			if next:
				_post = next
				_goal = _post.at
				_was = Vector3.INF
				return
			var a := rng.randf() * TAU
			var r := roam * sqrt(rng.randf())
			_goal = foe.home + Vector3(cos(a) * r, 0, sin(a) * r)
			_was = Vector3.INF
		return
	if _go(_goal, foe.kind.walk, delta) or _since > 60.0:
		_since = 0.0
		_goal = Vector3.INF
		_linger = rng.randf_range(4.0, 14.0) * (3.0 if _post else 1.0)


## Where they belong now, in a camp: see Camp.posts.
var _post := {}

func settle_at(post: Dictionary) -> void:
	_post = post
	_goal = Vector3.INF
	_linger = rng.randf_range(12.0, 40.0)


func _look() -> void:
	foe.yaw = _yaw_to(last_seen)
	if minding():
		if _since > float(temper.get("looks", 4.0)):
			_turn_to(REST)
		return
	if _since > 2.2:
		_turn_to(SEEK if alarm > 0.5 else REST)


## Goes to where it was, looks about, and lets it be.
func _seek(delta: float) -> void:
	if _too_far():
		_turn_to(HOME)
		return
	if _goal == Vector3.INF:
		_goal = last_seen
		_linger = 3.5
	if _go(_goal, lerpf(foe.kind.walk, foe.kind.run, 0.35), delta) or _since > 14.0:
		_linger -= delta
		foe.yaw += sin(_since * 1.7) * delta * 1.3
		if _linger <= 0.0:
			alarm = 0.2
			_turn_to(HOME)


## Its ground, and somebody on it. Leaving ends it; coming on does not.
func _warn() -> void:
	foe.yaw = _yaw_to(target.global_position)
	var far := _far(target)
	if _since < 0.1:
		foe.figure.play("threaten", 0.15)
		foe.effects.sound("cue_heavy", foe.global_position, foe.kind.get("voice", 0.92))
	var ground: float = temper.get("ground", 14.0)
	if target.global_position.distance_to(foe.home) > ground + 8.0 and far > 9.0:
		_turn_to(HOME)
	elif far < temper.get("close", 5.0) or _since > float(temper.threat):
		_turn_to(FIGHT)


## Away from the last thing that hurt it. It may come back, once.
func _run(delta: float) -> void:
	var from := target.global_position if is_instance_valid(target) else last_seen
	var off := foe.global_position - from
	off.y = 0.0
	if _since > 9.0 or off.length() > 34.0:
		_turn_to(HOME)
		return
	_go(foe.global_position + off.normalized() * 6.0, foe.kind.run, delta)


func _home(delta: float) -> void:
	_mend(delta)
	if _go(foe.home, lerpf(foe.kind.walk, foe.kind.run, 0.4), delta) or _since > 40.0:
		target = null
		alarm = 0.0
		_broke = false
		_provoked = false
		_first_phase()
		_linger = rng.randf_range(2.0, 6.0)
		_turn_to(REST)


func _mend(delta: float) -> void:
	foe.fighter.health = minf(foe.fighter.health_most, foe.fighter.health + foe.fighter.health_most * 0.10 * delta)


func _leave(delta: float) -> void:
	var player := foe.get_tree().get_first_node_in_group("player") as Node3D
	if _since < 3.2 or player == null:
		return
	foe.fighter.get_up()
	if foe.fighter.busy():
		return
	var off := foe.global_position - player.global_position
	off.y = 0.0
	_go(foe.global_position + off.normalized() * 6.0, foe.kind.run * 0.9, delta)
	if off.length() > 45.0 or _since > 25.0:
		foe.queue_free()


func _too_far() -> bool:
	return foe.global_position.distance_to(foe.home) > float(temper.leash) * (FOLLOWS if _chases() else 1.0)

## A hunt may run this much farther from home than a fight.
const FOLLOWS := 1.8


## A pack hunts one animal: the one that whoever of them is nearest its prey is after.
func _agreed(prey: Node3D) -> Node3D:
	if temper.get("plan", "") != "pack":
		return prey
	var out := prey
	var least := foe.global_position.distance_to(prey.global_position)
	for f: Node in foe.get_tree().get_nodes_in_group(Fighter.GROUP):
		if f is Foe and f != foe and f.kind == foe.kind and f.mind.fighting() and _standing(f.mind.target) and f.mind.target is Animal and foe.global_position.distance_to(f.global_position) < float(temper.get("calls", 16.0)):
			var far: float = f.global_position.distance_to(f.mind.target.global_position)
			if far < least:
				least = far
				out = f.mind.target
	return out


# --- Fighting ---------------------------------------------------------------------------------------------

func _far(t: Node3D) -> float:
	var to := t.global_position - foe.global_position
	to.y = 0.0
	return to.length()


func _shoots() -> bool:
	return temper.has("shoots")


## To the target's skin, for a move of its own or the weapon in hand.
func _reach(m := {}) -> float:
	return float(m.get("reach", foe.fighter.reach() if m.is_empty() or foe.kind.has("weapon") else 1.0))


func _fight(delta: float) -> void:
	var f := foe.fighter
	if _too_far() or target.global_position.distance_to(foe.home) > float(temper.leash) * 1.25 * (FOLLOWS if _chases() else 1.0) or _unseen > FORGET:
		_turn_to(HOME)
		return
	var left := f.health / f.health_most
	if not _broke and left < float(temper.get("flee", 0.0)) and not f.busy():
		_broke = true
		if rng.randf() < float(temper.get("yields", 0.0)) and target is PlayerCombat:
			foe.give_up(target.player)
			return
		_turn_to(RUN)
		return
	var to := target.global_position - foe.global_position
	to.y = 0.0
	var far := to.length()
	var ahead := to / maxf(far, 0.01)
	var skin: float = far - target.blow_radius()
	var chases := _chases()
	foe.yaw = _yaw_to(target.global_position)
	foe.figure.look_toward(target.global_position + Vector3.UP * 1.4)
	_wait -= delta
	_guard_left -= delta
	_taken_left -= delta
	for id: String in _cools:
		_cools[id] -= delta
	_circle_left -= delta
	if _circle_left <= 0.0:
		_circle = -_circle
		_circle_left = rng.randf_range(1.6, 4.0)
	if _cover and f.ready_to_act():
		_cover = false
		_guard_left = 0.9 if temper.get("guard", 0.0) > 0.0 else 0.0
		_sharp = false
		if temper.get("dodge", 0.0) > 0.0:
			f.dodge(-ahead)
		_wait = minf(_wait, 0.9)
	_answer(skin)
	f.guard(_guard_left > 0.0 and _warned < 0.0, _sharp)
	if f.state == Fighter.STRIKE:
		if _chases() and f.since < float(f.move.from) * 0.45:
			way = _steer(ahead) * foe.kind.run  # until the step of the blow itself takes over
		if _follow > 0 and f.since > float(f.move.to) + 0.02 and skin < _reach() + 0.5:
			_follow -= 1
			f.attack(false)
		return
	if f.busy():
		_warned = -1.0
		return
	if _next_phase(left):
		return
	if _warned >= 0.0:
		_warned -= delta
		if skin > _suits(_picked) * 0.9:
			way = _steer(ahead) * (foe.kind.run if chases else minf(foe.kind.run, 1.6))
		if _warned < 0.0:
			_strike()
		return
	if _guard_left > 0.0:
		return
	if _wait <= 0.0 and f.stamina > 20.0 and (foe.den == null or foe.den.may_strike(foe)):
		_picked = _choose(skin)
		if not _picked.is_empty():
			_warned = _picked.warn
			foe.effects.warn(foe.figure.warn_point(_picked.move), Fighter.is_big(_picked.move))
		else:
			way = _steer(ahead) * (foe.kind.run if skin > 5.0 or chases else lerpf(foe.kind.walk, foe.kind.run, 0.55))
		return
	if chases and skin > float(temper.keep):
		way = _steer(ahead) * foe.kind.run
		return
	_place(ahead, skin, delta)


## Prey that runs is run down, not sized up.
func _chases() -> bool:
	return target is Animal and (target as Animal).state == Animal.FLEE


## Between attacks: just outside its reach, circling. A band and a pack spread
## round the target; a mindless thing just keeps coming.
func _place(ahead: Vector3, skin: float, delta: float) -> void:
	if _shoots():
		# Far enough to draw, near enough to hit. Gives ground when crowded, but only
		# for so long: nobody wants to chase an archer across the hills.
		var room: Vector2 = temper.shoots
		var drift := ahead.cross(Vector3.UP) * _circle * 0.35
		var closing := clampf((skin - room.y * 0.75) * 0.5, 0.0, 1.0)
		if skin < room.x and _yielded < 2.5:
			_yielded += delta
			closing = -1.0
		else:
			_yielded = maxf(0.0, _yielded - delta * 0.25)
		if _unseen > 0.3:
			closing = 1.0
		way = _steer((drift + ahead * closing).limit_length(1.0)) * lerpf(foe.kind.walk, foe.kind.run, 0.6 if absf(closing) > 0.3 else 0.0)
		return
	var want: float = _reach() + float(temper.get("keep", 0.75))
	var plan: String = temper.plan
	if plan == "mindless":
		way = _steer(ahead) * (foe.kind.walk if skin > _reach() * 0.8 else 0.0)
		return
	if skin > want + 5.0:
		way = _steer(ahead) * foe.kind.run
		return
	var across := ahead.cross(Vector3.UP) * _circle
	if foe.den and plan in ["band", "pack"]:
		across = ahead.cross(Vector3.UP) * foe.den.spread(foe, target)
	var pace: float = lerpf(foe.kind.walk, foe.kind.run, 0.45 if plan in ["pack", "stalker"] else 0.12)
	way = _steer((across * 0.9 + ahead * clampf((skin - want) * 1.6, -1.2, 1.4)).limit_length(1.0)) * pace


func _suits(picked: Dictionary) -> float:
	if _shoots():
		return temper.shoots.y
	var m: Dictionary = picked.move
	return m.get("far", _reach(m) + float(m.get("step", 0.0)) * 0.6 + 0.12)


## Which blow from here: {move, heavy, warn}, or nothing if none would arrive.
func _choose(skin: float) -> Dictionary:
	if _shoots() and _unseen > 0.3:
		return {}
	if foe.kind.has("weapon"):
		var heavy := rng.randf() < float(temper.get("heavy", 0.0))
		var m := foe.fighter.next_move(heavy)
		var out := {move = m, heavy = heavy, warn = float(temper.warn) * (1.35 if heavy else 1.0)}
		return out if skin < _suits(out) else {}
	var total := 0.0
	var fits: Array[Dictionary] = []
	for m: Dictionary in attacks:
		if skin >= float(m.get("near", 0.0)) and skin <= _suits({move = m}) and _cools.get(m.clip, 0.0) <= 0.0:
			fits.append(m)
			total += float(m.get("weight", 1.0))
	var roll := rng.randf() * total
	for m in fits:
		roll -= float(m.get("weight", 1.0))
		if roll <= 0.0:
			return {move = m, heavy = false, warn = m.get("warn", temper.warn)}
	return {}


## Worn down far enough, a great one fights another way. Each entry of `phases`:
##   below    share of health at which it begins
##   move     what it does then, like any attack; nothing gets through meanwhile
##   attacks, resist, pace, gap   used from here on; what is left out stays
func _next_phase(left: float) -> bool:
	var pages: Array = foe.kind.get("phases", [])
	if phase >= pages.size() or left > float(pages[phase].below):
		return false
	var page: Dictionary = pages[phase]
	phase += 1
	_warned = -1.0
	_cools.clear()
	var f := foe.fighter
	f.poise = f.poise_most
	f.resist = {cut = HARD, blunt = HARD, pierce = HARD, spark = HARD, fire = HARD, frost = HARD}
	_hard_left = float(page.move.time) * 0.8
	f.pace = 1.0
	f.use(page.move)
	attacks = page.get("attacks", attacks)
	_wait = float(page.move.time) + 0.6
	Foes.turned.emit(foe, phase)
	return true

const HARD := 0.08


func _settle_phase() -> void:
	var pages: Array = foe.kind.get("phases", [])
	foe.fighter.resist = foe.kind.get("resist", {})
	foe.fighter.pace = foe.kind.get("pace", 1.0)
	_gap = temper.gap
	for i in phase:
		foe.fighter.resist = pages[i].get("resist", foe.fighter.resist)
		foe.fighter.pace = pages[i].get("pace", foe.fighter.pace)
		_gap = pages[i].get("gap", _gap)

var _gap := Vector2.ONE


## Left alone and whole again, it begins from the beginning.
func _first_phase() -> void:
	if phase > 0:
		phase = 0
		attacks = foe.kind.get("attacks", [])
		_settle_phase()


func _strike() -> void:
	var gap := _gap
	var ok: bool
	if foe.kind.has("weapon"):
		_follow = 0 if _picked.heavy or _shoots() else (int(rng.randf() < temper.get("follow", 0.0)) + int(rng.randf() < temper.get("follow", 0.0) * 0.6))
		foe.fighter.chain = 0
		ok = foe.fighter.attack(_picked.heavy)
	else:
		_follow = 0
		_cools[_picked.move.clip] = _picked.move.get("cool", 0.0)
		var move: Dictionary = _picked.move
		if _chases():
			# Taken at a run, or what flees is never there when it lands.
			move = move.duplicate()
			move.step = maxf(float(move.get("step", 0.0)), float(foe.kind.run) * (float(move.to) - float(move.from) * 0.45))
		ok = foe.fighter.use(move)
	if ok:
		_wait = rng.randf_range(gap.x, gap.y) + float(_picked.move.time)
	if foe.den:
		foe.den.struck_at(foe, _wait * 0.6)


## One decision for each blow that comes, made as it starts.
func _answer(skin: float) -> void:
	var them: Variant = target.get("fighter")
	if them == null or (them as Fighter).state != Fighter.STRIKE:
		_answered = -1.0
		return
	var fresh: bool = _answered < 0.0 or them.since < _answered
	_answered = them.since
	if not fresh or foe.fighter.busy() or _warned >= 0.0 or skin > them.reach() + 1.0:
		return
	var heavy := Fighter.is_big(them.move)
	if heavy and rng.randf() < temper.get("dodge", 0.0):
		foe.fighter.dodge((foe.global_position - target.global_position).normalized().rotated(Vector3.UP, _circle * 0.9))
	elif rng.randf() < temper.get("guard", 0.0):
		_sharp = rng.randf() < temper.get("sharp", 0.0)
		_guard_left = float(them.move.to) + 0.35


## Nobody stands and takes it, except those who can.
func on_hurt(result: String, by: Node3D, _amount: float) -> void:
	if foe.down:
		return
	if mode not in [FIGHT, RUN]:
		var who: Node3D = by.combat if by is PlayerController else by
		if is_instance_valid(who) and who.is_in_group(Fighter.GROUP):
			told(who)
			if foe.den:
				foe.den.call_out(foe, who)
	_unseen = 0.0
	if result != "hit":
		return
	_taken = _taken + 1 if _taken_left > 0.0 else 1
	_taken_left = 1.6
	if _taken >= int(temper.get("enough", 99)) and foe.fighter.state != Fighter.STAGGER:
		_taken = 0
		_cover = true


# --- Getting about ------------------------------------------------------------------------------------------

func _yaw_to(at: Vector3) -> float:
	var to := at - foe.global_position
	return atan2(-to.x, -to.z)


## Heads for a place. True once there.
func _go(to: Vector3, speed: float, delta: float) -> bool:
	var off := to - foe.global_position
	off.y = 0.0
	if off.length() < 0.6:
		return true
	way = _steer(off.normalized()) * minf(speed, off.length() * 3.0)
	if way.length_squared() > 0.01:
		foe.yaw = atan2(-way.x, -way.z)
	_stuck += delta
	if _stuck > 1.5:
		if _was != Vector3.INF and _was.distance_to(foe.global_position) < 0.35:
			_bias = -_bias
			if mode == REST:
				return true
		_was = foe.global_position
		_stuck = 0.0
	return false


const FEELERS := [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0, 115.0, -115.0]

## Turns a wish into a way that is free: round walls and trunks, and never into
## deep water or over an edge. Looked up ten times a second.
func _steer(wish: Vector3) -> Vector3:
	var much := wish.length()
	if much < 0.05:
		return Vector3.ZERO
	var ahead := wish / much
	if _clock < _steer_in and _heading.dot(ahead) > 0.2:
		return _heading * much
	_steer_in = _clock + 0.1
	_heading = Vector3.ZERO
	for angle: float in FEELERS:
		var v := ahead.rotated(Vector3.UP, deg_to_rad(angle * _bias))
		if _free(v):
			if angle != 0.0 and signf(angle) < 0.0:
				_bias = -_bias  # keep going round the same side
			_heading = v
			break
	return _heading * much


func _free(v: Vector3) -> bool:
	var here := foe.global_position
	var out := 1.4 + float(foe.kind.radius)
	if foe.region:
		var there := here + v * out
		var y := foe.region.height(there.x, there.z)
		var now := foe.region.height(here.x, here.z)
		if absf(y - now) > out * 1.1 or (y < foe.region.wade_line(there) and y < now):
			return false
	var from := here + Vector3.UP * 0.7
	var ray := PhysicsRayQueryParameters3D.create(from, from + v * out, 1)
	return foe.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
