## Somebody hostile, whatever they are: a Fighter for the rules, a FoeMind for
## the will, a FoeBody for the looks. The row in Bestiary says the rest.
##
## Near the traveler they collide with the world; farther off they only follow
## the ground, because the land has no solid ground out there.
class_name Foe
extends CharacterBody3D

const SOLID := 24.0  # metres from the traveler within which the world is solid
const LIES := 40.0  # seconds a body stays where it fell
const OPEN := 1.6  # how much deeper a blow goes at the right moment

var kind_id: StringName
var kind: Dictionary
## "den/number"; empty for one that is nobody's (tests), which pays nothing.
var slot := ""
var den: Node3D  # FoeDen, or null
var home := Vector3.ZERO
var region: Land
var fighter := Fighter.new()
var effects := BlowEffects.new()
var figure: FoeBody
var mind: FoeMind
var yaw := 0.0
var down := false
var _side: int
var _since_down := 0.0
var _going := false
var _grounded := false  # this move's blow from the ground has been sent
var _shape := CollisionShape3D.new()


static func make(id: StringName, slot_: String, dice: int) -> Foe:
	var f := Foe.new()
	f.kind_id = id
	f.kind = Bestiary.kind(id)
	f.slot = slot_
	f.figure = (load(f.kind.body) as GDScript).new()
	f.figure.kind = f.kind
	f.figure.dice = dice
	f.mind = FoeMind.new(f, dice)
	return f


func _ready() -> void:
	name = String(kind_id).to_pascal_case()
	_side = kind.side
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(52)
	add_to_group(Fighter.GROUP)
	var capsule := CapsuleShape3D.new()
	capsule.radius = kind.radius
	capsule.height = maxf(kind.height, kind.radius * 2.0)
	_shape.shape = capsule
	_shape.position.y = capsule.height * 0.5
	add_child(_shape)
	add_child(figure)
	fighter.body = self
	fighter.side = _side
	fighter.facing = func() -> Vector3: return -figure.global_basis.z
	fighter.raised = true
	fighter.mortal = true
	fighter.sturdy = kind.get("sturdy", false)
	fighter.resist = kind.get("resist", {})
	fighter.pace = kind.get("pace", 1.0)
	fighter.damage_factor = kind.get("harm", 1.0)
	fighter.close = maxf(0.85, float(kind.radius) + 0.45)
	fighter.health_most = kind.health
	fighter.poise_most = kind.poise
	if kind.has("weapon"):
		fighter.weapon = kind.weapon
		if Arsenal.is_gear(figure.held_item()):
			Arsenal.equip(fighter, figure.held_item())
	else:
		fighter.moveset = {reach = 1.0, guard = 0.0, guard_cost = 1.0, kind = kind.get("harm_kind", "blunt")}
	fighter.fill()
	add_child(fighter)
	add_child(effects)
	fighter.moved.connect(_on_moved)
	fighter.loosed.connect(_on_loosed)
	fighter.hurt.connect(mind.on_hurt)
	fighter.struck.connect(_on_struck)
	fighter.beaten.connect(fall)
	home = global_position
	yaw = figure.rotation.y


# --- For blows and for being faced -------------------------------------------------------------

## Those who mind their own business are nobody's enemy until somebody makes them one.
func blow_side() -> int:
	return Sides.NEUTRAL if mind.minding() else _side


## False once there is no fight left in them: nobody aims at them any more.
func blow_open() -> bool:
	return not down


func blow_radius() -> float:
	return kind.radius


func blow_height() -> float:
	return minf(float(kind.height) * 0.68, 1.6)


func blow_material() -> String:
	return kind.get("matter", "flesh")


func take_blow(blow: Dictionary) -> String:
	if down:
		return ""
	if open():
		blow = blow.duplicate()
		blow.damage *= OPEN
	return fighter.suffer(blow)


## Is this a moment in which blows go deeper? A move may say when with `open`
## [from, to], in seconds; the great ones are open while they are staggered.
func open() -> bool:
	match fighter.state:
		Fighter.STRIKE: return fighter.move.has("open") and fighter.since >= float(fighter.move.open[0]) and fighter.since <= float(fighter.move.open[1])
		Fighter.STAGGER: return kind.has("phases")
	return false


# --- Each tick -----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var off := global_position.distance_to(player.global_position) if player else 0.0
	if down:
		if _since_down < 0.6 and _since_down + delta >= 0.6 and kind.get("matter") != "air" and mind.mode != FoeMind.GIVEN_UP:
			_dust()
		_since_down += delta
		if mind.mode != FoeMind.GIVEN_UP and _since_down > LIES and not _going:
			_going = true
			figure.go(queue_free)
	if not down or mind.mode == FoeMind.GIVEN_UP:
		mind.think(delta)
	fighter.tick(delta)
	if fighter.state == Fighter.STRIKE and fighter.move.has("ground") and not _grounded and fighter.since >= float(fighter.move.from):
		_grounded = true
		GroundBlast.make(self, fighter.move, mind.target)
	var turning: float = kind.get("turn", 9.0) * (0.33 if fighter.state == Fighter.STRIKE and fighter.since > float(fighter.move.from) * 0.5 else 1.0)
	if not down:
		figure.rotation.y = rotate_toward(figure.rotation.y, lerp_angle(figure.rotation.y, yaw, minf(1.0, delta * 9.0)), turning * delta)
	var flat := fighter.drive + (mind.way if fighter.state == Fighter.STRIKE else Vector3.ZERO) if fighter.busy() else mind.way
	var gain := 200.0 if fighter.busy() else float(kind.run) * 4.0
	velocity.x = move_toward(velocity.x, flat.x, gain * delta)
	velocity.z = move_toward(velocity.z, flat.z, gain * delta)
	_travel(delta, off)
	_show(delta, off)


func _travel(delta: float, off: float) -> void:
	var still := velocity.x == 0.0 and velocity.z == 0.0
	if off < SOLID or region == null:
		velocity.y = -1.0 if is_on_floor() else velocity.y - 20.0 * delta
		if not still or not is_on_floor():
			move_and_slide()
	elif not still:
		global_position += Vector3(velocity.x, 0, velocity.z) * delta
	if region and (off >= SOLID or global_position.y < region.height(global_position.x, global_position.z)):
		global_position.y = region.height(global_position.x, global_position.z)
		velocity.y = 0.0


func _show(delta: float, off: float) -> void:
	figure.set_detail(0 if off < 18.0 else (1 if off < 46.0 else 2))
	var mood := "fight" if mind.fighting() else ("wary" if mind.wary() else "calm")
	var tempo := fighter.tempo()
	if fighter.state == Fighter.DOWN and fighter.since > (Moves.FALL if down and mind.mode != FoeMind.GIVEN_UP else Moves.YIELD) - 0.2:
		tempo = 0.0
	figure.show_motion(delta, figure.global_basis.inverse() * velocity, mood, fighter.guarding, fighter.busy(), tempo)
	figure.work_weapon(fighter)
	if fighter.state == Fighter.STRIKE and fighter.since > float(fighter.move.from) - 0.08 and fighter.since < float(fighter.move.to) + 0.06:
		effects.trail(figure.held(), fighter.weapon, figure.held_item())


# --- What happens ---------------------------------------------------------------------------------

func _on_moved(clip: String, fade: float) -> void:
	figure.play(clip, fade)
	_grounded = false
	if fighter.state == Fighter.STRIKE:
		effects.sound(fighter.move.get("sound", "swing_heavy" if Fighter.is_big(fighter.move) else "swing"), global_position + Vector3.UP * 1.2, kind.get("voice", 0.92))


## Dust where something heavy comes down.
func _dust() -> void:
	effects.bits(global_position + Vector3.UP * 0.08, Color(0.42, 0.34, 0.24), 14, 1.5, 0.6)
	effects.sound("thud", global_position, 0.62)


## Archers aim at where you are, not at where you will be, and never perfectly.
func _on_loosed(move: Dictionary) -> void:
	if not is_instance_valid(mind.target):
		return
	var at: Vector3 = mind.target.global_position + Vector3.UP * 1.15
	var off := global_position.distance_to(at) * float(kind.temper.get("miss", 0.0))
	at += Vector3(mind.rng.randf_range(-off, off), mind.rng.randf_range(-off, off) * 0.5, mind.rng.randf_range(-off, off))
	Shot.loose(fighter, move, figure.held(), at)


func _on_struck(t: Node3D, result: String, at: Vector3, move: Dictionary) -> void:
	effects.landed(result, at, Fighter.is_big(move), fighter.weapon if kind.has("weapon") else String(kind.get("matter", "flesh")), t.blow_material())
	Foes.noise.emit(at, 16.0, self)


## Beaten, or giving up (`spared`): either way it counts once.
func fall(by: Node3D, _spared := false) -> void:
	if down:
		return
	down = true
	mind.over()
	collision_layer = 0
	if den:
		den.lost(self)
	if slot:
		var harm := fighter.harm_done()
		# Someone else's last blow doesn't take a kill the traveler did most of.
		if by is not PlayerController and fighter.mostly_travelers(float(Progress.rules().claim_share)):
			by = fighter.traveler
		if harm and by is PlayerController:
			harm.shield = (by as PlayerController).combat.held_off(self)
		Foes.defeat(kind_id, slot, global_position, by, harm)


## No fight left: kneels, and will be gone when the traveler lets them.
func give_up(by: Node3D) -> void:
	fighter.mortal = false
	fighter.guard(false)
	fighter.state = Fighter.DOWN
	fighter.since = 0.0
	fighter.drive = Vector3.ZERO
	figure.play("yield", 0.1)
	mind.mode = FoeMind.GIVEN_UP
	fall(by, true)
	_side = Sides.TOWN
