## Somebody at the training yard who will fight you, fairly and to a yield.
## The same Fighter and the same numbers as the player; how good they are is
## how fast they decide, how often they guard and how hard they swing.
## Nobody is ever killed here.
class_name SparringPartner
extends CharacterBody3D

signal asked(partner: SparringPartner)

enum { WAITING, COMING, READY, SPARRING, YIELDED, LEAVING }

## One row a grade: seconds between attacks, chance to guard, to guard sharply,
## to dodge a heavy, to follow a blow, of a heavy, seconds of warning, pace,
## harm, health, and how many blows in a row they take before covering up.
const GRADES := {
	1: {gap = Vector2(1.7, 2.6), guard = 0.15, sharp = 0.0, dodge = 0.0, follow = 0.25, heavy = 0.0, warn = 0.42, pace = 0.78, harm = 0.7, health = 110.0, enough = 4},
	2: {gap = Vector2(1.2, 2.0), guard = 0.35, sharp = 0.05, dodge = 0.15, follow = 0.55, heavy = 0.20, warn = 0.34, pace = 0.88, harm = 0.9, health = 140.0, enough = 3},
	3: {gap = Vector2(0.8, 1.5), guard = 0.50, sharp = 0.15, dodge = 0.40, follow = 0.70, heavy = 0.30, warn = 0.27, pace = 0.96, harm = 1.0, health = 170.0, enough = 2},
}
const WALK := 1.9

var recipe: VillagerRecipe
var weapon := "fists"
var grade := 1
var label := "Sparring partner"
var source := &""
var home := Vector3.ZERO
var centre := Vector3.ZERO
var mode := WAITING
var fighter := Fighter.new()
var effects := BlowEffects.new()
var villager := Villager.new()
var talk := Interactable.new()
var foe: PlayerCombat
var yaw := 0.0
var rng := RandomNumberGenerator.new()
var _model := Node3D.new()
var _held := MeshInstance3D.new()
var _clip := ""
var _wait := 1.0
var _warned := -1.0  # seconds of warning left, or below 0
var _heavy := false
var _follow := 0
var _side := 1.0
var _side_left := 2.0
var _guard_left := 0.0
var _seen := -1.0  # how far into the foe's blow we last looked
var _practice := 2.0
var _practice_step := 0
var _saved := 0.0
var _way := Vector3.ZERO


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	add_to_group(Fighter.GROUP)
	rng.seed = hash([recipe.seed, "partner"])
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	add_child(shape)
	add_child(_model)
	villager.recipe = recipe
	_model.add_child(villager)
	villager.animation.add_animation_library("fight", load(PeopleKit.PATH + "combat/%s.res" % villager._build.family))
	_held.mesh = null if weapon == "fists" else WeaponArt.mesh(weapon)
	_held.transform = WeaponArt.grip(villager.skeleton, "r")
	_held.visibility_range_end = 60.0
	villager.socket("hand_r").add_child(_held)
	var g: Dictionary = GRADES[grade]
	fighter.body = self
	fighter.side = Sides.YARD
	fighter.facing = func() -> Vector3: return -_model.global_basis.z
	fighter.weapon = weapon
	fighter.raised = true
	fighter.pace = g.pace
	fighter.damage_factor = g.harm
	fighter.health_most = g.health
	fighter.fill()
	add_child(fighter)
	add_child(effects)
	fighter.moved.connect(_on_moved)
	fighter.hurt.connect(_on_hurt)
	fighter.struck.connect(func(t: Node3D, result: String, at: Vector3, move: Dictionary) -> void:
		effects.landed(result, at, move.clip == "heavy", weapon, t.blow_material()))
	var reach := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.6
	reach.shape = ball
	reach.position.y = 1.0
	talk.add_child(reach)
	talk.rank = -1
	add_child(talk)
	talk.interacted.connect(func(_by: Node3D) -> void: asked.emit(self))
	home = global_position
	yaw = _yaw_to(centre)
	_model.rotation.y = yaw
	_play("fight/" + Moves.clip_name(weapon, "stance"), 0.0)


# --- For blows --------------------------------------------------------------------------------

## Outside a bout partners stand on the player's side: nothing touches them.
func blow_side() -> int:
	return Sides.YARD if mode == SPARRING else Sides.PLAYER


func blow_radius() -> float:
	return Fighter.RADIUS


func blow_material() -> String:
	return weapon


func take_blow(blow: Dictionary) -> String:
	return fighter.suffer(blow)


# --- A bout, run by the yard --------------------------------------------------------------------

func come() -> void:
	mode = COMING
	talk.enabled = false
	fighter.fill()


func begin(with: PlayerCombat) -> void:
	foe = with
	mode = SPARRING
	_wait = 1.0
	_seen = -1.0
	_taken = 0
	_cover = false
	_guard_left = 0.0
	_warned = -1.0


## Goes back to their place, getting up first if they are down.
func leave() -> void:
	foe = null
	fighter.guard(false)
	_warned = -1.0
	fighter.get_up()
	mode = LEAVING


func go_home_now() -> void:
	mode = WAITING
	foe = null
	_warned = -1.0
	global_position = home
	velocity = Vector3.ZERO
	yaw = _yaw_to(centre)
	fighter.state = Fighter.READY
	fighter.guard(false)
	fighter.fill()
	talk.enabled = true
	_play("fight/" + Moves.clip_name(weapon, "stance"), 0.0)


# --- Each tick ------------------------------------------------------------------------------------

func _yaw_to(at: Vector3) -> float:
	var to := at - global_position
	return atan2(-to.x, -to.z)


func _physics_process(delta: float) -> void:
	_way = Vector3.ZERO
	match mode:
		WAITING:
			_idle(delta)
		COMING:
			if _go(centre + (home - centre).normalized() * 1.9, delta):
				mode = READY
		READY:
			yaw = _yaw_to(foe.global_position if foe else centre)
		SPARRING:
			_think(delta)
		LEAVING:
			if not fighter.is_down() and _go(home, delta):
				go_home_now()
	fighter.tick(delta)
	if fighter.state == Fighter.DOWN and mode == SPARRING:
		mode = YIELDED
	_model.rotation.y = lerp_angle(_model.rotation.y, yaw, minf(1.0, delta * (9.0 if fighter.state != Fighter.STRIKE else 3.0)))
	var flat := fighter.drive if fighter.busy() else _way
	velocity.x = move_toward(velocity.x, flat.x, 30.0 * delta) if not fighter.busy() else flat.x
	velocity.z = move_toward(velocity.z, flat.z, 30.0 * delta) if not fighter.busy() else flat.z
	velocity.y = -1.0 if is_on_floor() else velocity.y - 20.0 * delta
	if mode != WAITING or not is_on_floor():
		move_and_slide()
	_show(delta)


func _go(to: Vector3, _delta: float) -> bool:
	var way := to - global_position
	way.y = 0
	if way.length() < 0.15:
		return true
	yaw = atan2(-way.x, -way.z)
	_way = way.normalized() * minf(WALK, way.length() * 4.0)
	return false


## Waiting for a bout: works through blows alone, and stops when watched closely.
func _idle(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var near := player != null and player.global_position.distance_to(global_position) < 4.0
	yaw = _yaw_to(player.global_position if near else centre)
	_practice -= delta
	if near or _practice > 0.0 or villager.detail >= 2:
		return
	if _practice_step >= Moves.LIGHT[weapon].size():
		_practice_step = 0
		_practice = rng.randf_range(3.0, 7.0)
		return
	var m := Moves.light(weapon, _practice_step)
	_practice_step += 1
	_practice = m.next / 0.8 + 0.05
	_play("fight/" + Moves.clip_name(weapon, m.clip), 0.12)
	_alone = m.time / 0.8

var _alone := 0.0


## Deciding. Attacks are always announced (a flash at the hand and a note), and
## the more careful grades wait longer between them.
func _think(delta: float) -> void:
	var g: Dictionary = GRADES[grade]
	var to := foe.global_position - global_position
	to.y = 0
	var far := to.length()
	yaw = atan2(-to.x, -to.z)
	_wait -= delta
	_guard_left -= delta
	_side_left -= delta
	if _side_left <= 0.0:
		_side = -_side
		_side_left = rng.randf_range(1.4, 3.2)
	_taken_left -= delta
	if _cover and fighter.ready_to_act():
		_cover = false
		_guard_left = 0.9
		_sharp = false
		if grade > 1:
			fighter.dodge((global_position - foe.global_position).normalized())
		_wait = minf(_wait, 0.9)
	_answer(g, far)
	fighter.guard(_guard_left > 0.0 and _warned < 0.0, _sharp)
	if foe.fighter.is_down():
		fighter.guard(false)
		return
	if fighter.state == Fighter.STRIKE:
		if _follow > 0 and fighter.since > float(fighter.move.to) + 0.02 and far < _reach() + 0.5:
			_follow -= 1
			fighter.attack(false)
		return
	if fighter.busy():
		_warned = -1.0
		return
	var ahead := to / maxf(far, 0.01)
	if _warned >= 0.0:
		_warned -= delta
		_way = ahead * (1.2 if far > _reach() else 0.0)
		if _warned < 0.0:
			fighter.attack(_heavy)
			_wait = rng.randf_range(g.gap.x, g.gap.y) + Moves.HEAVY[weapon].time
		return
	if _guard_left > 0.0:
		return
	var step: float = Moves.LIGHT[weapon][0].step
	if _wait <= 0.0 and fighter.stamina > 25.0:
		if far < _reach() + step * 0.6:
			_heavy = rng.randf() < g.heavy
			_follow = 0 if _heavy else (int(rng.randf() < g.follow) + int(rng.randf() < g.follow * 0.6))
			_warned = g.warn * (1.35 if _heavy else 1.0)
			effects.warn(_hand(), _heavy)
		else:
			_way = ahead * 2.3
		return
	# Between attacks: keep just out of reach and circle.
	var want := _reach() + 0.75
	var across := ahead.cross(Vector3.UP) * _side
	_way = across * 0.9 + ahead * clampf((far - want) * 2.0, -1.4, 1.6)
	# Never back out of the ring.
	var out := global_position - centre
	out.y = 0
	if out.length() > 4.6 and _way.dot(out) > 0.0:
		_way -= out.normalized() * _way.dot(out.normalized())

var _sharp := false


func _reach() -> float:
	return Moves.HANDLING[weapon].reach + Fighter.RADIUS - 0.12


func _hand() -> Vector3:
	return villager.skeleton.global_transform * villager.skeleton.get_bone_global_pose(villager.skeleton.find_bone("hand_r")).origin


## One decision for each blow that comes, made as it starts.
func _answer(g: Dictionary, far: float) -> void:
	var f := foe.fighter
	if f.state != Fighter.STRIKE:
		_seen = -1.0
		return
	var fresh := _seen < 0.0 or f.since < _seen
	_seen = f.since
	if not fresh or fighter.busy() or _warned >= 0.0 or far > Moves.HANDLING[f.weapon].reach + 1.2:
		return
	var heavy: bool = f.move.clip == "heavy"
	if heavy and rng.randf() < g.dodge:
		fighter.dodge((global_position - foe.global_position).normalized().rotated(Vector3.UP, _side * 0.9))
	elif rng.randf() < g.guard:
		_sharp = rng.randf() < g.sharp
		_guard_left = float(f.move.to) + 0.35


## Nobody stands and takes it: after a few in a row they cover up and step off,
## so striking without a pause stops working.
func _on_hurt(result: String, _by: Node3D, _amount: float) -> void:
	if mode != SPARRING or fighter.is_down():
		return
	if result != "hit":
		return
	_taken = _taken + 1 if _taken_left > 0.0 else 1
	_taken_left = 1.6
	if _taken >= int(GRADES[grade].enough) and fighter.state != Fighter.STAGGER:
		_taken = 0
		_cover = true

var _taken := 0
var _taken_left := 0.0
var _cover := false


# --- Showing it --------------------------------------------------------------------------------------

func _on_moved(clip: String, fade: float) -> void:
	_play("fight/" + Moves.clip_name(weapon, clip), fade)
	if fighter.state == Fighter.STRIKE:
		effects.sound("swing_heavy" if clip == "heavy" else "swing", global_position + Vector3.UP * 1.2, 0.92)


func _play(clip: String, fade: float) -> void:
	if villager.animation.current_animation == clip:
		villager.animation.seek(0.0)
	else:
		villager.animation.play(clip, fade)
	_clip = clip


func _show(delta: float) -> void:
	_alone -= delta
	var camera := get_viewport().get_camera_3d()
	if camera:
		villager.set_detail(0 if mode != WAITING else Villager.detail_for(camera.global_position.distance_to(global_position)))
	if villager.detail >= 2:
		return
	var rate := 1.0
	if fighter.state == Fighter.STRIKE:
		rate = fighter.pace
		if fighter.since > float(fighter.move.from) - 0.08 and fighter.since < float(fighter.move.to) + 0.06:
			effects.trail(_held if _held.mesh else null, weapon)
	elif _alone > 0.0 and mode == WAITING:
		rate = 0.8
	elif not fighter.busy():
		var speed := Vector2(velocity.x, velocity.z).length()
		var want := "guard" if fighter.guarding else "stance"
		if speed > 0.25 and mode != WAITING:
			var ahead := -_model.global_basis.z
			var f := velocity.dot(ahead)
			var r := velocity.dot(ahead.cross(Vector3.UP))
			want = "step_" + (("f" if f > 0.0 else "b") if absf(f) >= absf(r) else ("r" if r > 0.0 else "l"))
			rate = clampf(speed / WALK, 0.5, 1.6)
		want = "fight/" + Moves.clip_name(weapon, want)
		if _clip != want:
			_play(want, 0.16)
	if fighter.holding():
		rate = 0.0
	_saved += delta
	if villager.detail == 1 and _saved < 0.1:
		return
	villager.feet.grip = 0.4 if fighter.state == Fighter.DODGE else 1.0
	villager.animation.speed_scale = rate
	villager.animation.advance(_saved)
	if villager.detail == 0:
		villager.look_toward(foe.global_position + Vector3.UP * 1.5 if foe else null)
		villager._small_motions(_saved)
	_saved = 0.0
