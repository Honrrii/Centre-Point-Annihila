## The player's side of a fight: turns input into moves, picks who is being
## faced, slows time, and shows it all on the avatar. PlayerController asks it
## where to go while a move owns the body, and otherwise walks as always.
##
## The body worn makes no difference to any of this (DR-04.03).
class_name PlayerCombat
extends Node3D

## A partner fell to the player, or the player to a partner.
signal struck(target: Node3D, result: String, move: Dictionary)
signal turned_aside(result: String)
signal dodged
signal yielded
signal changed

const LOOK := 7.0  # metres within which somebody is faced
const LOOK_FAR := 34.0  # the same with something that shoots, and only ahead
const LOOK_FAR_ANGLE := 0.42
const STEP := 2.5  # metres a second in stance
const STEP_GUARDING := 1.5
const SLOW := 0.2
const HEALTH := 100.0
const STAMINA := 100.0
const POISE := 40.0
## Out of a bout, breath and health come back after this long unhurt.
const MEND_AFTER := 4.0
const MEND_RATE := 25.0

var fighter := Fighter.new()
var effects := BlowEffects.new()
var player: PlayerController
var yaw := 0.0
var target: Node3D
## Set while a bout is on: whom the player is fighting.
var opponent: Node3D
var weapon := "fists"
## The very thing in hand, a uid of Belongings; empty for bare hands or a plain
## weapon that belongs to nobody (tests, scripted moments).
var holding := ""
## A practice weapon from a yard's rack, and a board with it: nobody's, never
## wears, needs no arrows, and goes back on the way out.
var lent := &""
var lent_board := &""
## Those whose blows a shield has stopped since the last quiet moment.
var _held_off := {}
var _unhurt := 0.0
var _trail_on := false


func _ready() -> void:
	name = "Combat"
	player = get_parent()
	player.combat = self
	add_to_group(Fighter.GROUP)
	fighter.body = player
	fighter.facing = player.facing
	add_child(fighter)
	add_child(effects)
	fighter.moved.connect(_on_moved)
	fighter.struck.connect(_on_struck)
	fighter.hurt.connect(_on_hurt)
	fighter.beaten.connect(func(_by: Node3D) -> void: yielded.emit())
	player.body_changed.connect(func(_h: float) -> void: _redress())
	Progress.changed.connect(strengthen)
	Belongings.changed.connect(_on_belongings)
	fighter.loosed.connect(_on_loosed)
	Game.reset_requested.connect(calm)
	strengthen()
	fighter.fill()
	FightSounds.ready_all()


func _exit_tree() -> void:
	set_slow(false)


## Puts the skill points to use.
func strengthen() -> void:
	fighter.health_most = HEALTH + Progress.HEALTH_PER_POINT * Progress.points_in(&"vitality")
	fighter.stamina_most = STAMINA + Progress.STAMINA_PER_POINT * Progress.points_in(&"stamina")
	fighter.poise_most = POISE + Progress.POISE_PER_POINT * Progress.points_in(&"fortitude")
	fighter.damage_factor = Progress.damage_factor(weapon)
	fighter.effort_factor = Progress.effort_factor(weapon)
	_heft()
	changed.emit()


# --- What others see of it ---------------------------------------------------------------

func blow_side() -> int:
	return 0


func blow_radius() -> float:
	return Fighter.RADIUS


func take_blow(blow: Dictionary) -> String:
	return fighter.suffer(blow)


func busy() -> bool:
	return fighter.busy()


func raised() -> bool:
	return fighter.raised


# --- Input ---------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not player.input_enabled or event.is_echo() or Perf.benchmark_running():
		return
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var used := true
	if event.is_action_pressed("fight_ready"):
		if raised():
			lower()
		else:
			raise()
	elif event.is_action_pressed("slow_time"):
		set_slow(not slowed())
	elif event.is_action_pressed("weapon_next"):
		reach_for(_beside(1))
	elif event.is_action_pressed("weapon_previous"):
		reach_for(_beside(-1))
	elif raised() and event.is_action_pressed("attack_light"):
		attack(false)
	elif raised() and event.is_action_pressed("attack_heavy"):
		attack(true)
	elif raised() and event.is_action_pressed("dodge"):
		dodge()
	else:
		used = false
		for i in Belongings.BELT + 1:
			if event.is_action_pressed("weapon_%d" % (i + 1)):
				reach_for(i)
				used = true
	if used:
		get_viewport().set_input_as_handled()


## The next place on the belt with something in it. Place 0 is bare hands.
func _beside(way: int) -> int:
	var at := Belongings.belt.find(holding) + 1 if holding else 0
	for i in Belongings.BELT + 1:
		at = posmod(at + way, Belongings.BELT + 1)
		if at == 0 or Belongings.belt[at - 1] != "":
			break
	return at


## Takes what hangs in one place of the belt.
func reach_for(place: int) -> void:
	if place == 0:
		wield("")
	elif Belongings.belt[place - 1] == "":
		Game.say("Nothing hangs there. Open the pack (I) to fill the belt.")
	else:
		wield(Belongings.belt[place - 1])


## Raises one weapon out of the pack; "" is bare hands. Says why if it can't be.
func wield(uid: String) -> bool:
	if fighter.busy() or not player.is_on_floor():
		return false
	var was_lent := lent != &""
	lent = &""
	lent_board = &""
	var id := Belongings.id_of(uid)
	if id == &"":
		uid = ""
	elif Belongings.is_broken(uid):
		Game.say("%s is broken. Somebody could mend it." % Arsenal.title(id))
		return false
	elif Arsenal.refusal(id) != "":
		Game.say(Arsenal.refusal(id), 5.0)
		return false
	var anew := uid != holding or was_lent
	holding = uid
	raise(Arsenal.item(id).family if uid else "fists", anew)
	return true


## The shield on the arm, if the weapon leaves a hand for it.
func shield() -> StringName:
	if lent:
		return lent_board if weapon in Moves.ONE_HANDED else &""
	var id := Belongings.id_of(Belongings.shield)
	if id == &"" or not weapon in Moves.ONE_HANDED or holding == "" or Belongings.is_broken(Belongings.shield) or Arsenal.refusal(id) != "":
		return &""
	return id


## What is in the hand, whosever it is.
func item() -> StringName:
	return lent if lent else Belongings.id_of(holding)


## Takes a practice weapon off a rack. A shield comes with a short sword.
func borrow(id: StringName) -> bool:
	if fighter.busy() or not player.is_on_floor() or opponent:
		return false
	if id != &"" and not player.avatar.can_hold_weapons():
		Game.say("This body has no hands for a weapon yet.")
		return false
	var board := id if Arsenal.is_shield(id) else &""
	lent = &"watch_shortsword" if board else id
	lent_board = board
	holding = ""
	raise(Arsenal.item(lent).family, true)
	return true


func give_back() -> bool:
	if lent == &"" or fighter.busy() or not player.is_on_floor():
		return false
	var up := raised()
	wield("")
	if not up:
		lower()
	return true


## Has a shield on the arm stopped a blow of this one's?
func held_off(who: Node3D) -> bool:
	return _held_off.has(who.get_instance_id())


## What the thing in hand does to the moves: worked out afresh before each blow,
## because the hour matters to some of them.
func _heft() -> void:
	var id := item()
	if id == &"" or Arsenal.item(id).family != weapon:
		fighter.arm = {}
		return
	fighter.arm = Arsenal.arm_of(id, Belongings.wear_of(holding), shield(), 0.0 if lent else Belongings.wear_of(Belongings.shield), Progress.mastery_level(&"shield"))
	var hour := fmod(Game.minutes / 60.0, 24.0)
	var day := hour >= 6.0 and hour < 19.0
	if (fighter.arm.gift == "day" and day) or (fighter.arm.gift == "night" and not day):
		fighter.arm.damage *= Arsenal.HOUR_GIFT


func _on_belongings() -> void:
	if not is_node_ready():
		return
	if holding and not Belongings.gear.has(holding):  # sold or given away
		holding = ""
		if raised():
			_let_go = true
	_heft()
	var board := shield()
	if raised() and not _let_go and board != _shown_shield:
		_dress()
	changed.emit()


var _shown_shield := &""
var _let_go := false

func _dress() -> void:
	_shown_shield = shield()
	player.avatar.arm(weapon, item(), _shown_shield)


## Raises a family of weapons: the one in hand, or the first of that kind on the
## belt, or failing that a plain one that is nobody's.
func raise(id := "", anew := false) -> void:
	if id == "":
		id = weapon
	if fighter.busy() or not player.is_on_floor():
		return
	if id != "fists" and not player.avatar.can_hold_weapons():
		Game.say("This body has no hands for a weapon yet.")
		id = "fists"
	if lent and Arsenal.item(lent).family != id:
		lent = &""
		lent_board = &""
	if id == "fists" or lent:
		holding = ""
	elif Arsenal.item(Belongings.id_of(holding)).get("family", "") != id:
		holding = ""
		for uid in Belongings.belt:
			if holding == "" and Arsenal.item(Belongings.id_of(uid)).get("family", "") == id and not Belongings.is_broken(uid) and Arsenal.refusal(Belongings.id_of(uid)) == "":
				holding = uid
	elif Belongings.is_broken(holding):
		Game.say("%s is broken. Somebody could mend it." % Arsenal.title(Belongings.id_of(holding)))
		holding = ""
		id = "fists"
	if raised() and id == weapon and not anew:
		return
	weapon = id
	_dress()
	strengthen()
	fighter.take_up(id)
	changed.emit()


## Lowers the weapon. Not in the middle of a bout: that ends by leaving the ring.
func lower() -> void:
	if fighter.busy() or not raised() or opponent != null:
		return
	fighter.put_away()
	player.avatar.arm("")
	player.avatar.rest()
	target = null
	changed.emit()


## Ends everything at once, for resets and jumps.
func calm() -> void:
	opponent = null
	lent = &""
	lent_board = &""
	_held_off.clear()
	set_slow(false)
	fighter.state = Fighter.READY
	fighter.drive = Vector3.ZERO
	fighter.put_away()
	fighter.fill()
	player.avatar.arm("")
	player.avatar.rest()
	target = null
	changed.emit()


func attack(heavy: bool) -> bool:
	if not player.is_on_floor():
		return false
	var needs: StringName = Arsenal.AMMO.get(weapon, &"")
	if needs and holding and Belongings.count(needs) < 1:
		Game.say("No %s left." % ("arrows" if needs == &"arrow" else "bolts"))
		return false
	_heft()
	_aim()
	return fighter.attack(heavy)


func dodge() -> bool:
	return player.is_on_floor() and fighter.dodge(player.move_input())


func slowed() -> bool:
	return Engine.time_scale < 1.0


## Tactical Focus: the whole world slows, thinking does not. The physics clock
## ticks finer meanwhile, so slowed motion stays smooth.
func set_slow(on: bool) -> void:
	if on == slowed():
		return
	Engine.time_scale = SLOW if on else 1.0
	Engine.physics_ticks_per_second = roundi(60.0 / SLOW) if on else 60
	changed.emit()


# --- Each tick, from PlayerController -----------------------------------------------------

## Returns the velocity wanted this tick.
func steer(delta: float, wish: Vector3, wanted: Vector3, sprinting: bool) -> Vector3:
	if not player.input_enabled and slowed():
		set_slow(false)
	fighter.guard(raised() and player.input_enabled and _guard_held() and not sprinting)
	_look_for_target()
	if faces() and target and fighter.state != Fighter.DODGE:
		yaw = _yaw_to(target.global_position)
	fighter.tick(delta)
	_unhurt += delta
	# A bout ends on a knee; anything else that brings you down means it.
	fighter.mortal = opponent == null if not fighter.is_down() else fighter.mortal
	if opponent == null and _unhurt > MEND_AFTER and not fighter.is_down() and not Foes.hunted():
		fighter.health = minf(fighter.health_most, fighter.health + MEND_RATE * delta)
	if not raised() or _running(sprinting):
		return wanted
	return wish * (STEP_GUARDING if fighter.guarding else STEP)


## For tests and scripted moments: holds the guard up with no key pressed.
var hold_guard := false

func _guard_held() -> bool:
	return hold_guard or Input.is_action_pressed("guard")


var _sprinting := false

func _running(sprinting: bool) -> bool:
	_sprinting = sprinting and fighter.state == Fighter.READY
	return _sprinting


## True while something other than walking decides which way the body turns.
func faces() -> bool:
	return raised() and (fighter.busy() or (target != null and not _sprinting))


func show_body(delta: float, velocity: Vector3) -> void:
	if raised() or _was_raised:
		var ahead := player.facing()
		var way := Vector2(velocity.dot(ahead.cross(Vector3.UP)), velocity.dot(ahead))
		var tempo := fighter.tempo()
		if fighter.state == Fighter.DOWN and fighter.since > (Moves.FALL if fighter.mortal else Moves.YIELD) - 0.2:
			tempo = 0.0
		player.avatar.hold_stance(delta, Vector2.ZERO if busy() else way, fighter.guarding, _sprinting, tempo)
		_was_raised = raised() or _settling > 0.0
		_settling = 0.5 if raised() else _settling - delta

var _was_raised := false
var _settling := 0.0


func _process(_delta: float) -> void:
	var swinging := fighter.state == Fighter.STRIKE and fighter.since > float(fighter.move.from) - 0.08 and fighter.since < float(fighter.move.to) + 0.06
	if swinging:
		effects.trail(player.avatar.held(), weapon, item())
	if weapon == "bow" and raised():
		player.avatar.arms().bend(fighter)
	if _let_go and not fighter.busy():
		_let_go = false
		wield("")


# --- Whom to face ----------------------------------------------------------------------------

func _yaw_to(at: Vector3) -> float:
	var to := at - player.global_position
	return atan2(-to.x, -to.z)


func _look_for_target() -> void:
	if not raised():
		target = null
		return
	if opponent:
		target = opponent
		return
	if fighter.state == Fighter.STRIKE and is_instance_valid(target):
		return  # never swap in the middle of a blow
	var view := player.camera_rig.yaw if player.camera_rig else yaw
	var best := INF
	var far_look := Moves.is_ranged(weapon)
	target = null
	for t: Node3D in get_tree().get_nodes_in_group(Fighter.GROUP):
		if not Sides.can_hurt(Sides.PLAYER, t.blow_side()) or (t.has_method("blow_open") and not t.blow_open()):
			continue
		var far := t.global_position.distance_to(player.global_position)
		var off := absf(angle_difference(view, _yaw_to(t.global_position)))
		if far > (LOOK_FAR if far_look else LOOK) or (far_look and far > LOOK and off > LOOK_FAR_ANGLE):
			continue
		var score := far + off * (12.0 if far_look else 1.5) + (9.0 if t.blow_side() in [Sides.PREY, Sides.NEUTRAL] else 0.0)  # nobody turns to a hare in a fight
		if score < best:
			best = score
			target = t


## With nobody to face, a blow goes where the stick points, or where you look.
func _aim() -> void:
	if target:
		yaw = _yaw_to(target.global_position)
		return
	var wish := player.move_input()
	if Moves.is_ranged(weapon) and player.camera_rig:
		yaw = player.camera_rig.yaw
	elif wish.length_squared() > 0.05:
		yaw = atan2(-wish.x, -wish.z)
	elif player.camera_rig:
		yaw = player.camera_rig.yaw


# --- What happens ------------------------------------------------------------------------------

func _redress() -> void:
	if not is_node_ready() or not raised():
		return
	if not player.avatar.can_hold_weapons():
		weapon = "fists"
		holding = ""
		fighter.weapon = weapon
	_dress()
	strengthen()


func _on_moved(clip: String, fade: float) -> void:
	player.avatar.blow(clip, fade)
	var at := player.global_position + Vector3.UP * 1.2
	if fighter.state == Fighter.STRIKE:
		effects.sound("swing_heavy" if clip == "heavy" else "swing", at)
	elif fighter.state == Fighter.DODGE:
		effects.sound("swing", at, 0.7)
		if not target:
			yaw = player.avatar.rotation.y
		dodged.emit()


func _on_struck(t: Node3D, result: String, at: Vector3, move: Dictionary) -> void:
	effects.landed(result, at, move.clip == "heavy", weapon, t.blow_material())
	if holding and not move.has("shot"):
		Belongings.wear_down(holding, 2.0 if move.clip == "heavy" else 1.0)
	if result == "hit":
		if fighter.arm.get("gift", "") == "breath":
			fighter.stamina = minf(fighter.stamina_most, fighter.stamina + Arsenal.BREATH_GIFT)
		elif fighter.arm.get("gift", "") == "mend":
			fighter.health = minf(fighter.health_most, fighter.health + Arsenal.MEND_GIFT)
	struck.emit(t, result, move)


func _on_hurt(result: String, by: Node3D, _amount: float) -> void:
	if _unhurt > 60.0:
		_held_off.clear()
	_unhurt = 0.0
	if result != "hit" and shield() and by:
		_held_off[by.get_instance_id()] = _held_off.get(by.get_instance_id(), 0) + 1
	if result != "hit" and not lent:
		Belongings.wear_down(Belongings.shield if shield() else holding, 0.0 if result == "parried" else 1.0)
		turned_aside.emit(result)


## Something leaves the hand. A bow is worn by shooting, not by hitting.
func _on_loosed(move: Dictionary) -> void:
	var needs: StringName = Arsenal.AMMO.get(weapon, &"")
	if holding:
		if needs:
			Belongings.take(needs)
		Belongings.wear_down(holding, 1.0)
	Shot.loose(fighter, move, player.avatar.held(), _aim_point())


## Where a shot should go: at whom one faces, or at what one looks at.
func _aim_point() -> Vector3:
	if is_instance_valid(target):
		return target.global_position + Vector3.UP * (float(target.blow_height()) if target.has_method("blow_height") else 1.15)
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return player.global_position + player.facing() * 30.0 + Vector3.UP * 1.2
	var from := eye.global_position
	var ray := PhysicsRayQueryParameters3D.create(from, from - eye.global_basis.z * 60.0, 1, [player.get_rid()])
	var met := player.get_world_3d().direct_space_state.intersect_ray(ray)
	return met.position if met else ray.to


func blow_material() -> String:
	return weapon
