## Something that has left the hand: an arrow, a bolt, or a thrown spark. It
## carries the blow it was given when it left and hands it to whatever it meets,
## through the same take_blow() as a sword.
##
## For anybody who shoots: connect Fighter.loosed and call Shot.loose().
class_name Shot
extends Node3D

## speed, metres a second. fall: share of gravity. wide: metres it may miss by.
## many and spread: how many leave, over how many degrees. burst: metres hurt
## around the place it ends.
const KINDS := {
	"arrow": {speed = 44.0, fall = 0.45, wide = 0.06, life = 2.2, sound = "swing"},
	"bolt": {speed = 58.0, fall = 0.30, wide = 0.06, life = 1.8, sound = "wood"},
	"mote": {speed = 21.0, fall = 0.0, wide = 0.14, life = 1.5, size = 0.10, sound = "cue"},
	"fan": {speed = 19.0, fall = 0.0, wide = 0.14, life = 0.8, size = 0.10, many = 3, spread = 24.0, sound = "cue"},
	"orb": {speed = 15.0, fall = 0.0, wide = 0.30, life = 2.4, size = 0.24, burst = 1.9, sound = "cue_heavy"},
}
const COLOURS := {"fire": Color("ff8a3c"), "frost": Color("9ad8ff"), "spark": Color("ffe58a"), "gloom": Color("b48af0")}
## Seconds an arrow stays in the wood it struck.
const STAYS := 12.0

var what: Dictionary
var blow: Dictionary
var move: Dictionary
var velocity := Vector3.ZERO
var _by: Fighter
var _body: Node3D
var _side := 0
var _left := 0.0
var _stuck := false
var _glow: MeshInstance3D
static var _looks := {}
static var _round: SphereMesh
static var _halos := {}
## Places it has just been, for the tail of light.
var _tail: Array[MeshInstance3D] = []
var _past: Array[Vector3] = []


## Sends off whatever this move sends. `from` is what it leaves; `at` where it is
## meant to go. Returns the shots.
static func loose(by: Fighter, move_: Dictionary, from: Node3D, at: Vector3) -> Array[Shot]:
	var out: Array[Shot] = []
	var kind: Dictionary = KINDS[move_.shot]
	var body := by.body
	var start := body.global_position + Vector3.UP * 1.25
	if from:
		start = from.global_position
		if not move_.shot in ["arrow", "bolt"]:
			start = from.global_transform * Vector3(0, WeaponArt.trail_of(String(by.arm.get("item", by.weapon))).y, 0)
	# Never out of a wall the hand has gone through.
	var chest := body.global_position + Vector3.UP * 1.25
	var ray := PhysicsRayQueryParameters3D.create(chest, start, 1, [body.get_rid()] if body is CollisionObject3D else [])
	if not body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		start = chest
	var many: int = kind.get("many", 1)
	for i in many:
		var shot := Shot.new()
		shot.what = kind
		shot.move = move_
		shot.blow = by.blow_of(move_)
		shot._by = by
		shot._body = body
		shot._side = by.side
		var way := at - start
		var far := way.length()
		# Aim a little high, so that what falls still arrives.
		way += Vector3.UP * 0.5 * 9.8 * float(kind.fall) * pow(far / float(kind.speed), 2.0)
		way = way.normalized() if far > 0.05 else body.global_basis.z * -1.0
		if many > 1:
			way = way.rotated(Vector3.UP, deg_to_rad(float(kind.spread) * (float(i) / (many - 1) - 0.5)))
		shot.velocity = way * float(kind.speed)
		shot.position = start
		body.get_parent().add_child(shot)
		shot.top_level = true
		shot.global_position = start
		shot._face()
		out.append(shot)
	return out


func _ready() -> void:
	_left = what.life
	_glow = MeshInstance3D.new()
	add_child(_glow)
	if move.shot in ["arrow", "bolt"]:
		_glow.mesh = WeaponArt.mesh(move.shot)
	else:
		if _round == null:
			_round = SphereMesh.new()
			_round.radius = 0.5
			_round.height = 1.0
			_round.radial_segments = 12
			_round.rings = 6
		_glow.mesh = _round
		_glow.scale = Vector3.ONE * float(what.size) * 0.55
		_glow.material_override = _look(blow.kind)
		_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in 6:
			var it := MeshInstance3D.new()
			it.mesh = _halo(blow.kind)
			it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			it.top_level = true
			add_child(it)
			it.scale = Vector3.ONE * float(what.size) * (4.2 if i == 0 else 2.6 - 0.36 * i)
			it.global_position = position
			_tail.append(it)


static func colour(kind: String) -> Color:
	return COLOURS.get(kind, COLOURS.spark)


## A soft round light that always faces the eye.
static func _halo(kind: String) -> QuadMesh:
	if not _halos.has(kind):
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.95))
		fade.set_color(1, Color(1, 1, 1, 0))
		fade.add_point(0.22, Color(1, 1, 1, 0.42))
		fade.add_point(0.55, Color(1, 1, 1, 0.10))
		var round_ := GradientTexture2D.new()
		round_.gradient = fade
		round_.fill = GradientTexture2D.FILL_RADIAL
		round_.fill_from = Vector2(0.5, 0.5)
		round_.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_color = colour(kind)
		m.albedo_texture = round_
		var quad := QuadMesh.new()
		quad.material = m
		_halos[kind] = quad
	return _halos[kind]


## The light trails behind, thinner the older it is.
func _process(_delta: float) -> void:
	if _tail.is_empty():
		return
	_past.push_front(global_position)
	if _past.size() > 12:
		_past.pop_back()
	for i in _tail.size():
		_tail[i].global_position = _past[mini(i * 2, _past.size() - 1)]


static func _look(kind: String) -> StandardMaterial3D:
	if not _looks.has(kind):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = colour(kind).lightened(0.6)
		m.emission_enabled = true
		m.emission = colour(kind)
		m.emission_energy_multiplier = 2.4
		_looks[kind] = m
	return _looks[kind]


func _face() -> void:
	if velocity.length() > 0.1:
		quaternion = Quaternion(Vector3.UP, velocity.normalized())


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		if not _stuck and what.has("burst"):
			_end(global_position)
		queue_free()
		return
	if _stuck:
		return
	var from := global_position
	velocity.y -= 9.8 * float(what.fall) * delta
	var to := from + velocity * delta
	var skip: Array[RID] = []
	if is_instance_valid(_body) and _body is CollisionObject3D:
		skip.append((_body as CollisionObject3D).get_rid())
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, skip))
	if wall:
		to = wall.position
	var met: Node3D
	var nearest := INF
	for t in _targets():
		var u := _meets(t, from, to)
		if u < nearest:
			nearest = u
			met = t
	if met:
		var at := from.lerp(to, nearest)
		global_position = at
		if what.has("burst"):
			_end(at)
		else:
			_strike(met, at)
		queue_free()
		return
	global_position = to
	_face()
	if wall:
		if what.has("burst"):
			_end(to)
			queue_free()
		elif move.shot in ["arrow", "bolt"]:
			_stuck = true
			_left = STAYS
			_sound("wood", to)
		else:
			queue_free()


func _targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for t: Node3D in get_tree().get_nodes_in_group(Fighter.GROUP):
		if t != _body and Sides.can_hurt(_side, t.blow_side()):
			out.append(t)
	return out


## How far along this step it touches a target, 0 to 1; INF if it passes by.
## A target is an upright post as thick as it says and as tall as it looks.
func _meets(t: Node3D, from: Vector3, to: Vector3) -> float:
	var high := (float(t.blow_height()) if t.has_method("blow_height") else 1.18) * 1.65
	var foot := t.global_position
	var head := foot + Vector3.UP * high
	var near := Geometry3D.get_closest_points_between_segments(from, to, foot, head)
	if near[0].distance_to(near[1]) > float(t.blow_radius()) + float(what.wide):
		return INF
	return from.distance_to(near[0]) / maxf(from.distance_to(to), 0.001)


func _strike(t: Node3D, at: Vector3) -> void:
	if not is_instance_valid(_by):
		return
	var result: String = t.take_blow(blow)
	if result:
		_by.struck.emit(t, result, at, move)


## Everything near the end of a burst is hurt, less the farther off it is.
func _end(at: Vector3) -> void:
	var hit := []
	for t in _targets():
		var whole: Node3D = t.blow_owner() if t.has_method("blow_owner") else t
		var off := (t.global_position + Vector3.UP * 1.0).distance_to(at) - float(t.blow_radius())
		if off > float(what.burst) or whole in hit:
			continue
		hit.append(whole)
		var full: float = blow.damage
		blow.damage = full * lerpf(1.0, 0.5, clampf(off / float(what.burst), 0.0, 1.0))
		_strike(t, t.global_position + Vector3.UP * 1.1)
		blow.damage = full
	var effects := _effects()
	if effects:
		effects.burst(at, colour(blow.kind), 1.5, 0.3)
	_sound("thud", at)


func _effects() -> BlowEffects:
	var combat: Variant = _body.get("combat") if is_instance_valid(_body) else null
	return combat.effects if combat is PlayerCombat else null


func _sound(id: String, at: Vector3) -> void:
	var effects := _effects()
	if effects:
		effects.sound(id, at)
