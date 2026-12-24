## Somebody who can fight: health, breath, balance, and the move they are in the
## middle of. The player and sparring partners run the same code with the same
## numbers. It decides what happens; whoever owns it does the walking (from
## `drive`) and shows the body (from the signals).
##
## Weapons take their moves from Moves. Anything else (claws, a giant's foot)
## brings its own in `moveset`, or hands `use()` one move at a time; the rules for
## reach, guard, balance and harm stay the same for all.
##
## Runs on the time it is given, so it stops with the game and slows with it.
class_name Fighter
extends Node

## A move begins: the clip's name without its weapon, and seconds to blend in.
signal moved(clip: String, fade: float)
signal weapon_changed
## This fighter's blow met something. result: hit, blocked, parried, broken.
signal struck(target: Node3D, result: String, at: Vector3, move: Dictionary)
signal hurt(result: String, by: Node3D, amount: float)
signal beaten(by: Node3D)
## A move with a `shot` reached the moment it leaves the hand.
signal loosed(move: Dictionary)

enum { READY, STRIKE, DODGE, BLOCK, PARRY, FLINCH, STAGGER, DOWN, RISE, DRAW }

const GROUP := &"can_be_hit"
const RADIUS := 0.34  # the same for every body
const BREATH_PER_SECOND := 30.0
const BREATH_WAIT := 0.55
const POISE_PER_SECOND := 14.0
## After being staggered nobody can be staggered again at once.
const STEADY := 1.6

## Whose body this is: its place and the way it faces.
var body: Node3D
## Returns the unit direction the body faces.
var facing := Callable()
## One of Sides. Friends' blows pass through.
var side := Sides.PLAYER
var weapon := "fists"
## What the very thing in hand does to its family's moves, as multipliers:
## damage, speed, reach, stamina, poise, guard. Anything left out is 1. It may
## also bring its own `kind` of harm (see Arsenal.arm_of).
var arm := {}
## What the traveler's weapons have done to this one: family -> harm, and the
## family of the last. Weapon mastery is worked out from it when it falls.
var taken := {}
var last_family := ""
## The traveler, once one of their blows has told.
var traveler: PlayerController
## Moves of a body that does not fight with a weapon from Moves, in the same
## shape: {reach, guard, guard_cost, kind, light = [...], heavy = {...}}.
var moveset := {}
## Kind of harm -> share of it that gets through (0.5 half, 1.5 half again).
var resist := {}
## True for those who fall and stay down; false for a bout, which ends on a knee.
var mortal := false
## True for bodies that light blows don't shake: only losing their balance shows.
var sturdy := false
## How near a step carries this body to its target, between their middles.
var close := 0.85
var raised := false
var guarding := false
var state := READY
var since := 0.0
var move := {}
var health := 100.0
var health_most := 100.0
var stamina := 100.0
var stamina_most := 100.0
var poise := 40.0
var poise_most := 40.0
## Slower than 1 for gentle partners: stretches their blows, not their numbers.
var pace := 1.0
var damage_factor := 1.0
var effort_factor := 1.0
## Metres a second the move itself carries the body.
var drive := Vector3.ZERO
## How many light blows have followed one another.
var chain := 0
var _chain_left := 0.0
var _landed: Array[Node3D] = []
var _loosed := false
var _way := Vector3.ZERO
var _push := Vector3.ZERO
var _breath_in := 0.0
var _steady := 0.0
var _guard_since := 99.0
var _hold := 0.0
var _next := ""
var _next_left := 0.0


func ready_to_act() -> bool:
	return state == READY or (state == STRIKE and since >= float(move.next)) or (state == DODGE and since >= Moves.DODGE.next) \
		or state == BLOCK or state == PARRY


## True while the body belongs to the move and not to the walker.
func busy() -> bool:
	return state != READY and state != DRAW


func is_down() -> bool:
	return state == DOWN or state == RISE


func untouchable() -> bool:
	return is_down() or (state == DODGE and since >= Moves.DODGE.safe_from and since <= Moves.DODGE.safe_to)


## Reach, guard and kind of harm of what is in hand.
func handling() -> Dictionary:
	return moveset if moveset else Moves.HANDLING[weapon]


func reach() -> float:
	return float(handling().reach) * arm.get("reach", 1.0)


func kind_of_harm() -> String:
	return arm.get("kind", handling().get("kind", "blunt"))


func next_move(heavy := false) -> Dictionary:
	if moveset:
		return moveset.heavy if heavy else moveset.light[chain % (moveset.light as Array).size()]
	return Moves.HEAVY[weapon] if heavy else Moves.light(weapon, chain)


## How fast the clip of the present move should run.
func tempo() -> float:
	if _hold > 0.0:
		return 0.0
	return pace * float(arm.get("speed", 1.0)) if state == STRIKE else 1.0


func harm_done() -> Dictionary:
	return {"last": last_family, "shares": taken.duplicate()} if last_family else {}


## Whether the traveler did at least `share` of the harm this body can take.
func mostly_travelers(share: float) -> bool:
	var sum := 0.0
	for family: String in taken:
		sum += taken[family]
	return is_instance_valid(traveler) and sum >= health_most * share


## The family is the blow's own, so an arrow still counts as the bow's after the
## archer has drawn a knife.
func _note(blow: Dictionary, amount: float) -> void:
	if amount > 0.0 and blow.get("by") is PlayerController:
		last_family = blow.weapon
		traveler = blow.by
		taken[last_family] = taken.get(last_family, 0.0) + minf(amount, health)


func fill() -> void:
	taken.clear()
	last_family = ""
	traveler = null
	health = health_most
	stamina = stamina_most
	poise = poise_most


func take_up(id: String) -> void:
	if busy() or not Moves.WEAPONS.has(id):
		return
	weapon = id
	raised = true
	chain = 0
	weapon_changed.emit()
	_begin(DRAW, "draw", 0.10)


func put_away() -> void:
	if busy():
		return
	raised = false
	guarding = false
	state = READY
	weapon_changed.emit()


## `sharp`: raised just in time, it turns a blow aside instead of taking it.
func guard(on: bool, sharp := true) -> void:
	if on and not guarding:
		_guard_since = 0.0 if sharp else 99.0
	guarding = on and raised


## Asks for a blow. Asked a little early, it follows the one before.
func attack(heavy := false) -> bool:
	if not raised or is_down():
		return false
	if not ready_to_act():
		_next = "heavy" if heavy else "light"
		_next_left = 0.30
		return false
	var m := next_move(heavy)
	if not use(m):
		return false
	chain = 0 if heavy else chain + 1
	return true


## Makes one move given as data. Besides what Moves lists, a move may say:
## reach; high (metres up and down it can land, 1.5 if left out); at and wide
## (it lands within `wide` metres of a point given in the body's own frame:
## +x right, +y up, -z ahead); kind (of harm); big (shakes like a heavy blow);
## shot (it leaves the hand instead of landing: see `loosed`).
func use(m: Dictionary) -> bool:
	if not raised or is_down() or not ready_to_act():
		return false
	var cost: float = m.get("stamina", 0.0) * effort_factor * arm.get("stamina", 1.0)
	if stamina < minf(cost, 8.0):
		return false
	_spend(cost)
	move = m
	_landed.clear()
	_loosed = false
	guarding = false
	_begin(STRIKE, m.clip, 0.07)
	return true


func dodge(way: Vector3) -> bool:
	if not raised or not ready_to_act() or stamina < 8.0:
		return false
	_spend(Moves.DODGE.stamina)
	_way = way.normalized() if way.length() > 0.1 else -_ahead()
	var ahead := _ahead()
	var f := _way.dot(ahead)
	var r := _way.dot(ahead.cross(Vector3.UP))
	chain = 0
	_begin(DODGE, "dodge_" + (("f" if f > 0.0 else "b") if absf(f) >= absf(r) else ("r" if r > 0.0 else "l")), 0.05)
	return true


func get_up() -> void:
	if state == DOWN:
		_begin(RISE, "rise", 0.1)


func _ahead() -> Vector3:
	return facing.call() if facing.is_valid() else -body.global_basis.z


func _spend(cost: float) -> void:
	stamina = maxf(0.0, stamina - cost)
	_breath_in = BREATH_WAIT


func _begin(to: int, clip: String, fade: float) -> void:
	state = to
	since = 0.0
	drive = Vector3.ZERO
	_next = ""
	moved.emit(clip, fade)


func tick(delta: float) -> void:
	_guard_since += delta
	_breath_in -= delta
	_steady -= delta
	if _breath_in <= 0.0:
		stamina = minf(stamina_most, stamina + BREATH_PER_SECOND * (0.4 if guarding else 1.0) * delta)
	if state != STAGGER:
		poise = minf(poise_most, poise + POISE_PER_SECOND * delta)
	_push = _push.move_toward(Vector3.ZERO, 16.0 * delta)
	if _hold > 0.0:  # the instant of a blow landing, held for both
		_hold -= delta
		drive = Vector3.ZERO
		return
	since += delta * tempo()
	_chain_left -= delta
	_next_left -= delta
	drive = _push
	match state:
		READY:
			if _chain_left <= 0.0:
				chain = 0
		STRIKE:
			_swing()
			if since >= move.time:
				_rest()
		DODGE:
			var u := clampf(since / 0.34, 0.0, 1.0)
			drive += _way * Moves.DODGE.travel / 0.34 * 2.0 * (1.0 - u)
			if since >= Moves.DODGE.time:
				_rest()
		BLOCK:
			if since >= Moves.BLOCK:
				_rest()
		PARRY:
			if since >= Moves.PARRY:
				_rest()
		FLINCH:
			if since >= Moves.FLINCH:
				_rest()
		STAGGER:
			if since >= Moves.STAGGER:
				_rest()
		RISE:
			if since >= Moves.RISE:
				_rest()
		DRAW:
			if since >= Moves.DRAW:
				_rest()
	if _next != "" and ready_to_act() and _next_left > 0.0:
		attack(_next == "heavy")


func _rest() -> void:
	if state == STRIKE:
		_chain_left = 0.45
	state = READY
	since = 0.0


func holding() -> bool:
	return _hold > 0.0


# --- Blows ------------------------------------------------------------------------------

func _swing() -> void:
	var from: float = move.from
	var ahead := _ahead()
	# The step is taken on the way into the blow and stops short of the target.
	if since >= from * 0.45 and since < move.to:
		var span: float = (move.to - from * 0.45) / pace
		var near := INF
		for t in _targets():
			var to := _flat(t.global_position - body.global_position)
			if to.length() < 4.0 + close and to.normalized().dot(ahead) > 0.7:
				near = minf(near, to.length() - close - maxf(0.0, t.blow_radius() - RADIUS))
		var speed: float = move.get("step", 0.0) / span
		drive += ahead * (speed if near > 0.0 else 0.0)
	if since < from or since > move.to + 0.02:
		return
	if move.has("shot"):
		if not _loosed:
			_loosed = true
			loosed.emit(move)
		return
	for t in _targets():
		# A giant's two legs are two things to hit, but one swing hits the giant once.
		var whole: Node3D = t.blow_owner() if t.has_method("blow_owner") else t
		if whole in _landed or not _meets(t, ahead):
			continue
		if _walled(t):
			continue
		_landed.append(whole)
		var result: String = t.take_blow(blow_of(move))
		if result == "":
			continue
		_hold = 0.07 if is_big(move) else 0.045
		var middle := body.global_position.lerp(t.global_position, 0.72) + Vector3.UP * (float(t.blow_height()) if t.has_method("blow_height") else 1.18)
		struck.emit(t, result, middle, move)
		if result == "parried":
			_stagger(-ahead * 2.0)
			return


static func is_big(m: Dictionary) -> bool:
	return m.clip == "heavy" or m.get("big", false)


## What this fighter's move does to whoever it meets. Shots use it too.
func blow_of(m: Dictionary) -> Dictionary:
	return {from = self, by = body, damage = m.damage * damage_factor * arm.get("damage", 1.0), poise = m.poise * arm.get("poise", 1.0),
		weapon = weapon, kind = m.get("kind", kind_of_harm()), heavy = is_big(m)}


func _meets(t: Node3D, ahead: Vector3) -> bool:
	var high: float = move.get("high", 1.5)
	if move.has("at"):
		var right := ahead.cross(Vector3.UP)
		var at: Vector3 = body.global_position + right * move.at.x + Vector3.UP * move.at.y - ahead * move.at.z
		var off := t.global_position - at
		return absf(off.y) <= high and _flat(off).length() <= float(move.wide) + float(t.blow_radius())
	return reaches(body.global_position, ahead, move.get("reach", reach()), move.arc, t.global_position, t.blow_radius(), high)


## One rule for everybody: distance to the skin, and the angle off the front.
static func reaches(from: Vector3, ahead: Vector3, reach: float, arc: float, to: Vector3, radius: float, high := 1.5) -> bool:
	var way := to - from
	if absf(way.y) > high:
		return false
	way = _flat(way)
	var far := way.length()
	if far - radius > reach:
		return false
	# Wide targets are easier to catch at the edge of a swing.
	var spare := rad_to_deg(atan2(radius, maxf(far, 0.05)))
	return far < radius + 0.15 or rad_to_deg(ahead.angle_to(way)) <= arc + spare


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func _targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for t: Node3D in body.get_tree().get_nodes_in_group(GROUP):
		if t != body and Sides.can_hurt(side, t.blow_side()):
			out.append(t)
	return out


func _walled(t: Node3D) -> bool:
	var up := Vector3.UP * 1.2
	var ray := PhysicsRayQueryParameters3D.create(body.global_position + up, t.global_position + up, 1)
	var skip: Array[RID] = []
	for it: Node3D in [body, t, t.blow_owner() if t.has_method("blow_owner") else null]:
		if it is CollisionObject3D:
			skip.append(it.get_rid())
	ray.exclude = skip
	return not body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## The other end of it. Returns what became of the blow.
func suffer(blow: Dictionary) -> String:
	if untouchable():
		return ""
	var way := _flat(body.global_position - (blow.by as Node3D).global_position).normalized()
	var amount: float = blow.damage * resist.get(blow.get("kind", ""), 1.0)
	var front := rad_to_deg(_ahead().angle_to(-way)) <= Moves.GUARD_ARC
	if guarding and front and (state == READY or state == BLOCK):
		if _guard_since <= Moves.PARRY_WINDOW:
			_guard_since = 99.0
			stamina = minf(stamina_most, stamina + 12.0)
			_begin(PARRY, "parry", 0.03)
			hurt.emit("parried", blow.by, 0.0)
			return "parried"
		var rule := handling()
		var held: float = clampf(rule.guard * arm.get("guard", 1.0), 0.0, 0.97)
		_spend(amount * rule.guard_cost * 1.6)
		amount *= 1.0 - held
		_push = way * (2.6 if blow.heavy else 1.5)
		_note(blow, amount)
		if stamina <= 0.0:
			_lose(amount, blow.by, way)
			if state != DOWN:
				_stagger(way * 2.4)
			stamina = stamina_most * 0.4  # a second wind, or one break leads to the next
			hurt.emit("broken", blow.by, amount)
			return "broken"
		_lose(amount, blow.by, way)
		if state != DOWN:
			_begin(BLOCK, "block", 0.03)
		hurt.emit("blocked", blow.by, amount)
		return "blocked"
	_note(blow, amount)
	_lose(amount, blow.by, way)
	_hold = 0.045
	if state != DOWN:
		poise -= blow.poise
		if poise <= 0.0 and _steady <= 0.0:
			_stagger(way * 2.8)
		elif sturdy or state == STAGGER or (state == STRIKE and since > move.from * 0.6 and not blow.heavy):
			pass  # too far into something else for a light knock to show
		else:
			_push = way * 1.6
			_begin(FLINCH, "flinch" + _from_side(-way), 0.03)
	hurt.emit("hit", blow.by, amount)
	return "hit"


## Which side a blow came from, as the end of a clip's name; nothing for the front.
func _from_side(from: Vector3) -> String:
	var f := from.dot(_ahead())
	var r := from.dot(_ahead().cross(Vector3.UP))
	if absf(f) >= absf(r) * 0.9:
		return "" if f >= 0.0 else "_b"
	return "_r" if r > 0.0 else "_l"


func _stagger(push: Vector3) -> void:
	poise = poise_most
	_steady = STEADY + Moves.STAGGER
	_push = push
	chain = 0
	guarding = false
	_begin(STAGGER, "stagger", 0.05)


func _lose(amount: float, by: Node3D, way := Vector3.ZERO) -> void:
	health = maxf(0.0, health - amount)
	if health <= 0.0 and state != DOWN:
		guarding = false
		_push = way * 1.8 if mortal else Vector3.ZERO
		_begin(DOWN, ("fall_f" if _from_side(-way) == "_b" else "fall_b") if mortal else "yield", 0.08)
		beaten.emit(by)
