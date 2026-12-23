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
		raise(_beside(1))
	elif event.is_action_pressed("weapon_previous"):
		raise(_beside(-1))
	elif raised() and event.is_action_pressed("attack_light"):
		attack(false)
	elif raised() and event.is_action_pressed("attack_heavy"):
		attack(true)
	elif raised() and event.is_action_pressed("dodge"):
		dodge()
	else:
		used = false
		for i in Moves.WEAPONS.size():
			if event.is_action_pressed("weapon_%d" % (i + 1)):
				raise(Moves.WEAPONS[i])
				used = true
	if used:
		get_viewport().set_input_as_handled()


func _beside(way: int) -> String:
	return Moves.WEAPONS[posmod(Moves.WEAPONS.find(weapon) + way, Moves.WEAPONS.size())]


func raise(id := "") -> void:
	if id == "":
		id = weapon
	if fighter.busy() or not player.is_on_floor():
		return
	if id != "fists" and not player.avatar.can_hold_weapons():
		Game.say("This body has no hands for a weapon yet.")
		id = "fists"
	if raised() and id == weapon:
		return
	weapon = id
	player.avatar.arm(id)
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
		effects.trail(player.avatar.held(), weapon)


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
	target = null
	for t: Node3D in get_tree().get_nodes_in_group(Fighter.GROUP):
		if not Sides.can_hurt(Sides.PLAYER, t.blow_side()) or (t.has_method("blow_open") and not t.blow_open()):
			continue
		var far := t.global_position.distance_to(player.global_position)
		if far > LOOK:
			continue
		var score := far + absf(angle_difference(view, _yaw_to(t.global_position))) * 1.5
		if score < best:
			best = score
			target = t


## With nobody to face, a blow goes where the stick points, or where you look.
func _aim() -> void:
	if target:
		yaw = _yaw_to(target.global_position)
		return
	var wish := player.move_input()
	if wish.length_squared() > 0.05:
		yaw = atan2(-wish.x, -wish.z)
	elif player.camera_rig:
		yaw = player.camera_rig.yaw


# --- What happens ------------------------------------------------------------------------------

func _redress() -> void:
	if not is_node_ready() or not raised():
		return
	if not player.avatar.can_hold_weapons():
		weapon = "fists"
		fighter.weapon = weapon
	player.avatar.arm(weapon)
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
	struck.emit(t, result, move)


func _on_hurt(result: String, _by: Node3D, _amount: float) -> void:
	_unhurt = 0.0
	if result != "hit":
		turned_aside.emit(result)


func blow_material() -> String:
	return weapon
