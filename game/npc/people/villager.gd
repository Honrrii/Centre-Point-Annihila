## A townsperson's body, built from a VillagerRecipe. Faces -Z like Npc.
## One mesh, one shared material. Placement, schedules and dialogue belong to
## whoever owns it; this node only knows how to look and move.
##
##     var who := Villager.new()
##     who.recipe = VillagerCasting.varied(12, "baker")
##     add_child(who)
##     who.play("work_counter")          # stays until the next play()
##     who.animate(delta, speed)         # every frame, speed in m/s
class_name Villager
extends Node3D

## The body is ready to be seen (it is assembled on a worker thread).
signal built

## Nothing under the skin to show: fungus and stone do not leave skeletons.
const BONELESS := ["mushroom", "construct"]
const CLIP_BLEND := 0.28
## Within this many metres of the camera, which hangs some way behind the player, a resident is drawn as finely as CLOSE_BUDGET triangles allow.
const CLOSE := 7.0
const CLOSE_BUDGET := 40000
## Worn under a belt, these need the wider one.
const BULKY := ["vest", "jerkin", "coat", "robe_top", "skirt_short", "skirt_long", "apron"]
## What wings rest on when it is worn, and how far that stands off the back, in metres.
const PADDING := {"vest": 0.014, "jerkin": 0.024, "robe_top": 0.012, "coat": 0.028, "scarf": 0.022}
## How far a head cocks to one side when something catches its eye, in radians.
const TILTS := {"strixis": 0.7, "wolf": 0.4, "lynx": 0.3, "otter": 0.35, "deer": 0.25, "pangolin": 0.3, "frog": 0.45}
const SITTING := ["sit", "sit_talk", "eat", "doze", "sew", "sit_ground"]
## Speed each gait was drawn for, and strides per second at that speed.
const GAITS := {"walk": [1.5, 0.95], "run": [4.2, 1.45], "carry_walk": [1.5, 0.95]}
## What the hands hold for an activity, unless hold() says otherwise.
const TOOLS := {"work_hammer": "hammer", "sweep": "broom", "farm": "hoe", "fish": "fishing_rod",
	"read": "book", "carry": "crate", "eat": "loaf", "write": "book", "chop": "axe", "stack": "crate",
	"drink": "mug", "stir": "ladle", "water_plants": "watering_can", "play_music": "lute", "sew": "needlework",
	"wash": "rag", "wipe": "rag"}
## What a serpent's body wears for what is made for legs and feet, see _worn_on().
const SERPENT := {"trousers": "tabard", "breeches": "tabard", "shins": "", "boots": "tail_rings", "shoes": "tail_rings", "shanks": ""}
## Getting down to the ground, or up from it, takes longer than a change of hands.
const LOW := ["sit_ground", "pet", "play_ground", "sit", "sit_talk", "eat", "doze", "sew"]
const LOW_BLEND := 0.75
## Said with the whole body already; only the jaw is added.
const OWN_WORDS := ["argue", "point", "laugh", "talk", "talk_both", "sit_talk", "sit_ground", "play_music"]

@export var recipe: VillagerRecipe

var skeleton := Skeleton3D.new()
var animation := AnimationPlayer.new()
var feet := FootPlant.new()
var activity := "idle"
var talking := false
var is_built := false
var detail := 0
var body: MeshInstance3D

static var _material: ShaderMaterial
static var _dead_material: ShaderMaterial
var decay := 0.0
var _has_bones := false
var _build: Dictionary
var _head: Dictionary
var _bones: Dictionary[String, int] = {}
var _far: MeshInstance3D
var _close: MeshInstance3D  # only while somebody stands near, see set_detail()
var _closing := -1
var _close_mesh: ArrayMesh
var _task := -1
## Somebody the camera comes very close to, such as the player: single locks of hair,
## and rounder faces and clothes. Set before the body is built.
var fine := false
var _merged := []
## The body before any face slider, kept once somebody has started to move them:
## per level {verts, normals, spans}, so a slider only redraws what it touches.
var _unshaped := []
var _face := {}  # what this head's sliders do: PeopleKit.shape("shapes", kin)
var _on_hair := {}
var _wanted := {}  # the slider values the worker is drawing
var _molding := false
var _marked := false
var _again := ""  # work asked for while the worker was busy: "", "shapes" or "all"
var _leg := 1.0
var _held := 0.0
var _clock := 0.0
var _speed := 0.0
var _blink := 3.0
var _look := Vector2.ZERO
var _tilt := 0.0
var _glance := -1.0
var _look_at: Variant = null
var _warned := {}
var _tool := MeshInstance3D.new()
var _tool_id := ""
var _tool_tip: Node3D
var _figure := {}
## Where the build puts every joint, before anybody's own proportions.
var _plain := PackedVector3Array()
var _next: VillagerRecipe
## In place of legs, for peoples who have none; null for everybody else.
var _heavy: HeavyTail
var serpent: Serpent
## Only on somebody whose head says so, see Wings.
var wings: Wings
## Arms held off a wide body, and how the back is carried.
var carriage := Carriage.new()

func _ready() -> void:
	if recipe == null:
		recipe = VillagerRecipe.new()
	_build = PeopleKit.shape("builds", recipe.build)
	_head = PeopleKit.shape("heads", recipe.head)
	scale = Vector3.ONE * recipe.stature
	decay = recipe.decay
	_make_skeleton()
	_make_animation()
	if serpent:
		serpent.settle()
	if wings:
		wings.settle()
	body = _mesh_node("Body")
	_far = _mesh_node("BodyFar")
	_far.visible = false
	feet.name = "Feet"
	feet.active = serpent == null
	skeleton.add_child(feet)
	carriage.name = "Carriage"
	skeleton.add_child(carriage)
	skeleton.move_child(carriage, 0)
	carriage.set_from(_figure)
	_tool.name = "Tool"
	_tool.visible = false
	_tool.visibility_range_end = 60.0
	skeleton.add_child(_tool)
	_clock = float(recipe.seed % 97) * 0.37
	_blink = 1.0 + fmod(_clock, 3.0)
	# Assembly is plain array work, so it runs beside the game.
	_start(_merge_all)

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _closing >= 0:
		WorkerThreadPool.wait_for_task_completion(_closing)
		_closing = -1

## Waits for the mesh instead of letting it appear when ready.
func finish() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_show_mesh()
	if _next:
		var to := _next
		_next = null
		change(to)
	elif _again != "":
		var what := _merge_all if _again == "all" else _merge_shapes
		_again = ""
		_start(what)

func _start(what: Callable) -> void:
	_step_back()
	_wanted = recipe.shapes.duplicate()
	_load_shapes()  # here, not on the worker: files loaded there leak at exit
	_task = WorkerThreadPool.add_task(what)
	set_process(true)

func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		finish()
	if _closing >= 0 and WorkerThreadPool.is_task_completed(_closing):
		_come_close()
	if _task < 0 and _closing < 0:
		set_process(false)

## Shows other choices on the same build and head: colours, clothes, hair. The
## old body stays up until the new one is ready, and only the newest is made.
func change(to: VillagerRecipe) -> void:
	if _task >= 0:
		_next = to
		return
	recipe = to
	_again = ""
	_molding = true
	_start(_merge_all)

## Proportions only, at once: moves joints and skin binds and leaves the mesh be.
func set_physique(values: Dictionary) -> void:
	recipe.physique = values
	_figure = Physique.solve(PeopleKit.shared().bones, PeopleKit.shared().parents, _plain, values)
	_pose_rests()
	_measure_serpent()
	_seat_wings()
	for m in [body, _far]:
		if m.mesh:
			m.skin = _skin()
	carriage.set_from(_figure)
	feet.measure()

# --------------------------------------------------------------- face and head

## The face and head sliders this person's head really has.
func shape_ids() -> PackedStringArray:
	return PeopleKit.shape_ids(recipe.head)

## -1 to 1, where 0 is the head as it was modelled. Cheap enough to call on
## every step of a dragged slider: the newest value always wins.
func set_shape(id: String, value: float) -> void:
	set_shapes({id: value})

func set_shapes(values: Dictionary) -> void:
	var who := _next if _next else recipe
	for id: String in values:
		if not id in PeopleKit.shape_ids(who.head):
			if not _warned.has(id):
				push_warning("Villager: a %s head has no '%s' to shape" % [who.species, id])
				_warned[id] = true
			continue
		var value := clampf(values[id], -1.0, 1.0)
		if absf(value) < 0.001:
			who.shapes.erase(id)
		else:
			who.shapes[id] = value
	if not is_inside_tree():
		return
	_molding = true
	_redo("shapes" if _unshaped.size() == 2 and not _has_bones else "all")

## Freckles, scars, tattoos, age, stripes...: what this head can carry.
func mark_ids() -> PackedStringArray:
	return PeopleKit.mark_ids(recipe.head)

## 0 to 1, shown at once.
func set_mark(id: String, value: float) -> void:
	if not id in mark_ids():
		push_warning("Villager: a %s head carries no '%s'" % [recipe.species, id])
		return
	recipe.marks[id] = clampf(value, 0.0, 1.0)
	show_marks()

## Call after changing recipe.marks or recipe.ink by hand.
func show_marks() -> void:
	var known := PeopleKit.marks(recipe.head)
	var any := recipe.marks.values().any(func(v: float) -> bool: return v > 0.0)
	var line := _hairline()
	var beard := recipe.beard != "" and _head.has("fits")
	if not is_built or known.is_empty() or not (any or _marked or beard or line > 0.0):
		return
	_marked = true
	var head_layer := recipe.face if _head.has("fits") else "head_" + str(_head.kin)
	if head_layer.is_empty():
		head_layer = "face_woman"
	var age: float = recipe.marks.get("age", 0.0)
	var on := Vector4(PeopleKit.shared().layers.find(head_layer), known[0], known[1], age)
	var amounts := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for i: int in known[2].size():
		var amount: float = recipe.marks.get(known[2][i], 0.0)
		if beard and known[2][i] == "stubble":  # a beard grows out of the skin, not on it
			amount = lerpf(0.7, 1.0, amount)
		amounts[i / 3][i % 3] = amount
	var ink := recipe.ink
	if not any and line <= 0.0:  # what the shader takes when nothing was ever said
		on = Vector4(-1.0, 0.0, 0.0, 0.0)
		ink = Color(0.10, 0.16, 0.22)
	var roots := Color(recipe.palette(VillagerRecipe.Slot.HAIR)[0].darkened(0.2), line) if line > 0.0 else Color(0, 0, 0, 0)
	for m: MeshInstance3D in [body, _far, _close]:
		if m == null:
			continue
		m.set_instance_shader_parameter("marks_on", on)
		for i in amounts.size():
			m.set_instance_shader_parameter("marks_" + "abcde"[i], amounts[i])
		m.set_instance_shader_parameter("marks_ink", ink)
		m.set_instance_shader_parameter("marks_roots", roots)

## Where painted roots start: 0 for none, 0.5 at the natural line, more is lower.
func _hairline() -> float:
	if not _head.has("fits") or recipe.hair in ["", "thin"]:
		return 0.0
	return 0.54 if _head.kin == "dwarf" else 0.5

func _redo(what: String) -> void:
	if _task >= 0:
		if _again != "all":
			_again = what
	else:
		_start(_merge_all if what == "all" else _merge_shapes)

func _load_shapes() -> void:
	_face = {}
	if recipe.shapes.is_empty() and not _molding:
		return
	_face = PeopleKit.face_shapes(recipe.head)
	if _head.has("fits"):
		_on_hair = PeopleKit.shape("shapes", "hair")

# ------------------------------------------------------------------- movement

## Hold an activity (idle, talk, sit, work_hammer, stir, dance, sit_ground...
## carry, eat, farm, read...) until the next call.
func play(id: String) -> void:
	if not animation.has_animation(id):
		if not _warned.has(id):
			push_warning("Villager: no activity '%s', idling instead" % id)
			_warned[id] = true
		id = "idle"
	if id != activity or _tool_id.is_empty():
		hold(TOOLS.get(id, ""))
	activity = id

## Puts a prop in the hands: a name from PeopleKit without its "prop_", or "".
func hold(id: String) -> void:
	if id == _tool_id:
		return
	_tool_id = id
	_tool.visible = id != ""
	if _tool_tip:
		_tool_tip.queue_free()
		_tool_tip = null
	if id.is_empty():
		return
	var piece: Dictionary = PeopleKit.shared().pieces["prop_" + id]
	_tool.mesh = prop_mesh(id)
	if piece.has("line"):
		var line := MeshInstance3D.new()
		line.mesh = prop_mesh(piece.line)
		_tool_tip = Node3D.new()
		_tool_tip.position = Vector3(-piece.tip[0], piece.tip[1], -piece.tip[2])
		_tool_tip.add_child(line)
		_tool.add_child(_tool_tip)
	_place_tool()

## Height against the kit's figure of size 1, for things that must fit the body.
func stature() -> float:
	return float(_build.size) * recipe.stature

func activities() -> PackedStringArray:
	return animation.get_animation_list()

## Turns the whole body toward a point in the world, over a few frames if
## `weight` is below 1.
func face_toward(point: Vector3, weight := 1.0) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		global_rotation.y = lerp_angle(global_rotation.y, atan2(-to.x, -to.z), weight)

## Eyes and head follow a point in the world; null looks ahead again.
func look_toward(point: Variant) -> void:
	_look_at = point

## -1: everything, with the finest fur, hair and lashes the budget allows.
## 0: everything. 1: about 10 poses a second, no small motions.
## 2: a frozen pose on one cheap mesh.
func set_detail(level: int) -> void:
	if level == detail:
		return
	detail = level
	if level > 0:
		_step_back()
	if is_built:
		body.visible = level < 2 and _close == null
		_far.visible = level >= 2
		if level < 0:
			_lean_in()
	_tool.visible = level < 2 and _tool_id != ""
	feet.active = level <= 0 and serpent == null
	feet.sunk = 0.0

## A sensible detail level for somebody this many metres from the camera.
static func detail_for(distance: float) -> int:
	return -1 if distance < CLOSE else (0 if distance < 16.0 else (1 if distance < 42.0 else 2))

## Makes the close body beside the game. It stays until they are well away again,
## so walking to and fro in front of somebody does not make it twice.
func _lean_in() -> void:
	if fine or _close or _closing >= 0 or _task >= 0 or _molding or _has_bones:
		return
	var parts := _parts()
	var finest := _spend(parts)
	if finest.is_empty():
		return
	_closing = WorkerThreadPool.add_task(func() -> void: _close_mesh = _mesh_of(_merge(parts, 0, finest)))
	set_process(true)

func _come_close() -> void:
	WorkerThreadPool.wait_for_task_completion(_closing)
	_closing = -1
	if detail > 0 or _task >= 0 or _has_bones:
		_close_mesh = null
		return
	_close = _mesh_node("BodyClose")
	_close.mesh = _close_mesh
	_close.skin = body.skin
	_close_mesh = null
	show_marks()
	body.visible = false

func _step_back() -> void:
	if _closing >= 0:
		WorkerThreadPool.wait_for_task_completion(_closing)
		_closing = -1
		_close_mesh = null
	if _close:
		_close.queue_free()
		_close = null
		body.visible = detail < 2

## Which pieces to draw at their finest within CLOSE_BUDGET, the face first.
func _spend(parts: Array) -> PackedStringArray:
	var kit := PeopleKit.shared()
	var left := CLOSE_BUDGET - triangles(0)
	var out := PackedStringArray()
	var wish := []
	for part: Array in parts:
		var piece: Dictionary = kit.pieces[part[0]]
		var finest: int = piece.get("fine", -1)
		if finest < 0:
			continue
		var plain := _cut(piece, 0)
		var more: int = piece.lods[finest].index.size() - (piece.lods[plain].index.size() if plain >= 0 else 0)
		var id: String = part[0]
		var turn := 1 if piece.kind == "hair" else 3
		if _head.pieces.has(id):
			turn = 2 if id.ends_with("_fur") or id.ends_with("_light") else 0
		wish.append([turn, more / 3, id])
	wish.sort()
	for w: Array in wish:
		if w[1] <= left:
			left -= w[1]
			out.append(w[2])
	return out

func animate(delta: float, speed := 0.0) -> void:
	_speed = lerpf(_speed, speed, minf(1.0, delta * 9.0))
	if detail >= 2:
		return
	_held += delta
	if detail == 1 and _held < 0.1:
		return
	delta = _held
	_held = 0.0
	_clock += delta
	var clip := activity
	var rate := 1.0
	if _speed > 0.15:
		clip = "run" if _speed > 2.8 else ("carry_walk" if activity == "carry" else "walk")
		var g: Array = GAITS[clip]
		# Strides lengthen as well as quicken, and long legs take fewer.
		rate = g[1] * pow(_speed / (g[0] * _leg), 0.8)
	elif talking:
		clip = activity if activity in OWN_WORDS else "sit_talk" if activity in SITTING else ("talk_both" if recipe.seed % 2 else "talk")
	elif activity == "idle" and _build.family != "large" and fmod(_clock + recipe.seed * 3.1, 23.0) > 15.0:
		clip = "idle_hands"
	feet.grip = 0.0 if clip in SITTING else 1.0
	feet.pace = _speed
	if animation.current_animation != clip:
		var low := (clip in LOW) != (animation.current_animation in LOW)
		animation.play(clip, LOW_BLEND if low else CLIP_BLEND)
	animation.speed_scale = rate
	animation.advance(delta)
	if serpent:
		serpent.advance(delta, speed)
	if wings:
		wings.advance(delta, speed, false, _lying())
	if detail <= 0:
		_small_motions(delta)
	if _tool.visible:
		_place_tool()

## Lays the tool's handle across the palm, or through both hands.
func _place_tool() -> void:
	var piece: Dictionary = PeopleKit.shared().pieces["prop_" + _tool_id]
	var size := clampf(_build.size, 0.75, 1.2)
	var right := skeleton.get_bone_global_pose(_bones.hand_r) * _palm("r")
	var left := skeleton.get_bone_global_pose(_bones.hand_l) * _palm("l")
	var at := right
	var working := _speed <= 0.15 and not talking
	if piece.hold == "between":
		var lift := Vector3(-piece.lift[0], piece.lift[1], -piece.lift[2]) * size
		at = Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(piece.tilt)), (right.origin + left.origin) * 0.5 + lift)
	elif piece.hold == "two" and working:
		var up := right.origin - left.origin
		# Hands seldom line up exactly; the head of the tool belongs near the ground.
		up = ((up if up.y > 0.0 else -up).normalized() + Vector3.UP * 0.6).normalized()
		var side := up.cross(Vector3.BACK).normalized()
		at = Transform3D(Basis(side, up, side.cross(up)), (right.origin + left.origin) * 0.5)
	elif piece.hold == "haft" and working:  # from hand to hand, the edge leading
		var y := (right.origin - left.origin).normalized()
		var x := (Vector3.RIGHT - y * y.x).normalized()
		at = Transform3D(Basis(x, y, x.cross(y)), (right.origin + left.origin) * 0.5)
	elif piece.hold == "span" and working:  # across the body, its face to the listener
		var y := (left.origin - right.origin).normalized()
		var x := y.cross(Vector3.BACK).normalized()
		at = Transform3D(Basis(x, y, x.cross(y)), right.origin)
	elif piece.hold in ["two", "haft", "span"]:  # carried upright beside the body
		at.basis = Basis(Vector3.RIGHT, -0.25)
	at.origin.y += feet.sunk
	_tool.transform = at.scaled_local(Vector3.ONE * size)
	if _tool_tip:
		_tool_tip.global_basis = Basis.IDENTITY.scaled(_tool.global_basis.get_scale())

## The palm in the hand bone's space: y across it toward the thumb, -z to the fingers.
func _palm(side: String) -> Transform3D:
	var joint := func(id: String) -> Vector3: return _build.joints[_bones[id + "_" + side]]
	var hand: Vector3 = joint.call("hand")
	var reach: Vector3 = joint.call("middle_01") - hand
	var along := reach.normalized()
	var thumb: Vector3 = joint.call("thumb_02") - hand
	thumb = (thumb - along * thumb.dot(along)).normalized()
	var inward := along.cross(thumb)
	if inward.y > 0.0:
		inward = -inward
	return Transform3D(Basis(thumb.cross(-along), thumb, -along), reach * 0.92 + inward * 0.030 * float(_build.size))

## Props share the people's material; their colours are their own.
static var _props := {}
static func prop_mesh(id: String) -> ArrayMesh:
	if not _props.has(id):
		var piece: Dictionary = PeopleKit.shared().pieces["prop_" + id]
		var lod: Dictionary = piece.lods[0]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = piece.shape[0][0]
		arrays[Mesh.ARRAY_NORMAL] = piece.shape[0][1]
		arrays[Mesh.ARRAY_TEX_UV] = lod.uv
		arrays[Mesh.ARRAY_COLOR] = lod.color
		arrays[Mesh.ARRAY_INDEX] = lod.index
		for c in 3:
			arrays[Mesh.ARRAY_CUSTOM0 + c] = _fill(Color(piece.tint[c] as String), lod.n)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, _format())
		mesh.surface_set_material(0, material())
		_props[id] = mesh
	return _props[id]

static func _fill(c: Color, n: int) -> PackedByteArray:
	var fill := PackedInt32Array()
	fill.resize(n)
	fill.fill(c.to_abgr32())
	return fill.to_byte_array()

static func _format() -> int:
	var format := 0
	for c in 3:
		format |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	return format

## Blinks, the talking jaw, the turning head, ears. On top of the clip.
func _small_motions(delta: float) -> void:
	_blink -= delta
	if _blink < -0.14:
		_blink = 2.0 + fmod(_clock * 7.7, 3.5)
	var lying := _lying()
	var shut := maxf(lying, sin(clampf(-_blink / 0.14, 0.0, 1.0) * PI))
	for lid in ["lid_l", "lid_r"]:
		var hinge := Vector3.RIGHT
		if _head.has("lid_rest"):  # eyes that look to the side close to the side
			hinge = hinge.rotated(Vector3.UP, _head.eye[lid.right(1)][4])
		_turn(lid, Quaternion(hinge, -maxf(shut, _head.get("lid_rest", 0.0)) * _head.get("lid_turn", 0.62)))
	var open := 0.0
	if talking:
		open = maxf(0.0, sin(_clock * 11.0) * 0.6 + sin(_clock * 17.3) * 0.4) * (0.6 + 0.4 * sin(_clock * 2.1))
	_turn("jaw", Quaternion(Vector3.RIGHT, -open * _head.get("jaw_turn", 0.085)))
	var want := Vector2.ZERO
	if _look_at != null:
		var h := skeleton.global_transform * skeleton.get_bone_global_pose(_bones.head).origin
		var to: Vector3 = global_basis.inverse() * ((_look_at as Vector3) - h)
		if to.z < 0.4 * Vector2(to.x, to.y).length():
			want = Vector2(clampf(atan2(-to.x, -to.z), -1.0, 1.0), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.4, 0.4))
	var tilt := 0.0
	if _look_at == null and _speed < 0.15 and not talking and animation.current_animation.begins_with("idle"):
		# Nobody stands like a post: every few seconds the eyes go somewhere else.
		var beat := _clock / 3.7
		if floorf(beat) != _glance:
			_glance = floorf(beat)
			if _chance(1) < 0.4:
				_blink = minf(_blink, 0.0)  # a turning head blinks
		if _chance(2) < 0.6:
			want = Vector2((_chance(3) - 0.5) * 0.9, (_chance(4) - 0.6) * 0.24)
			tilt = (_chance(5) - 0.5) * float(TILTS.get(_head.kin, 0.0))
	_tilt = lerpf(_tilt, tilt, minf(1.0, delta * 4.0))
	_look = _look.lerp(want, minf(1.0, delta * (5.0 if _look_at != null else 3.0)))
	for b in ["neck_01", "head"]:
		var q := Quaternion(Vector3.UP, _look.x * 0.5) * Quaternion(Vector3.RIGHT, _look.y * 0.5) * Quaternion(Vector3.BACK, _tilt * 0.5)
		skeleton.set_bone_pose_rotation(_bones[b], q * skeleton.get_bone_pose_rotation(_bones[b]))
	var reach := float(_head.get("ear_turn", 0.0))
	var back := 0.9 * clampf((_speed - 1.5) / 3.0, 0.0, 1.0)  # laid back at a run
	for side in 2:  # each listens for itself, and flicks now and then
		var t := _clock + recipe.seed + side * 1.9
		var flick := maxf(0.0, sin(t * 0.9)) ** 24 * sin(_clock * 23.0)
		var turn := reach * (flick + back + 0.35 * (1.0 - back) * sin(t * 0.43) * sin(t * 0.31))
		_turn("ear_l" if side == 0 else "ear_r", Quaternion(Vector3.UP, turn if side == 0 else -turn))
	var sway := sin(_clock * 1.7) * 0.02 + _speed * 0.03
	_turn("hair_01", Quaternion(Vector3.RIGHT, -sway))
	_turn("hair_02", Quaternion(Vector3.RIGHT, -sway * 1.6 - 0.02 * sin(_clock * 6.0) * minf(_speed, 2.0)))
	if _heavy:
		_heavy.advance(delta)
	elif lying > 0.0 and _head.has("tail_pieces") and not _head.tail_pieces.is_empty():
		_lay_tail(lying)

## 1 for somebody flat on the ground, or in bed; 0 for anybody upright or seated.
func _lying() -> float:
	var hips := skeleton.get_bone_global_pose(_bones.pelvis).basis * skeleton.get_bone_global_rest(_bones.pelvis).basis.inverse()
	return 1.0 - smoothstep(0.25, 0.55, hips.y.y / hips.y.length())

## A tail has weight: beside somebody on the ground it lies on the ground.
func _lay_tail(amount: float) -> void:
	var from := skeleton.get_bone_global_pose(_bones.tail_01)
	var way := (skeleton.get_bone_global_pose(_bones.tail_02).origin - from.origin).normalized()
	var flat := Vector3(way.x, 0.0, way.z)
	if flat.length() < 0.05:
		return
	var low := clampf(from.origin.y * 0.8, 0.0, 0.5)  # down from where it grows
	from.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(way, (flat.normalized() + Vector3.DOWN * low).normalized()), amount)) * from.basis
	skeleton.set_bone_global_pose(_bones.tail_01, from)

## The same number from 0 to 1 for as long as this glance lasts.
func _chance(of: int) -> float:
	return fposmod(sin((_glance + recipe.seed * 0.71) * 12.9898 + of * 78.233) * 43758.5453, 1.0)

func _turn(bone: String, q: Quaternion) -> void:
	skeleton.set_bone_pose_rotation(_bones[bone], q)

## A place that follows a bone: "hand_r", "hand_l", "head", "spine_03", "pelvis".
func socket(bone: String) -> BoneAttachment3D:
	var node := skeleton.get_node_or_null("Socket_" + bone) as BoneAttachment3D
	if node == null:
		node = BoneAttachment3D.new()
		node.name = "Socket_" + bone
		node.bone_name = bone
		skeleton.add_child(node)
	return node

# ------------------------------------------------------------------- building

func _mesh_node(id: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = id
	m.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 3.2, 2.4))
	if _head.has("tail_line"):
		m.custom_aabb = m.custom_aabb.grow(0.6)
	if serpent:  # all of it, wherever it lies
		m.custom_aabb = m.custom_aabb.grow(2.6)
	if wings:
		m.custom_aabb = m.custom_aabb.grow(0.5)
	skeleton.add_child(m)
	m.skeleton = NodePath("..")
	return m

func _make_skeleton() -> void:
	var kit := PeopleKit.shared()
	skeleton.name = "Skeleton"
	add_child(skeleton)
	var at: PackedVector3Array = _build.joints.duplicate()
	var size: float = _build.size
	var head_at := at[kit.bones.find("head")]
	var hs: float = _build.head_scale * _head.get("scale", 1.0)
	for i in kit.bones.size():
		var id := kit.bones[i]
		if i >= at.size():
			var p := Vector3.ZERO
			if id.begins_with("tail_"):
				p = _build.tail + (_vec(_head.tail_line[id.to_int() - 1]) if _head.has("tail_line") else Vector3(0, -0.05, 0.12) * (id.to_int() - 1)) * size
			else:
				p = head_at + _head.pivots.get(id, Vector3.ZERO) * hs
			at.append(p)
		_bones[id] = skeleton.add_bone(id)
	_plain = at
	_figure = Physique.solve(kit.bones, kit.parents, at, recipe.physique)
	var tail_bones := []
	if _build.has("serpent"):  # their places in the skins' weights come right after the kit's own bones
		for i in int(_build.serpent.bones):
			tail_bones.append(skeleton.add_bone("serpent_%02d" % i))
	if _head.get("wings", false) and _build.has("wings"):
		wings = Wings.new(skeleton, _bones.spine_03)
	# The hips' travel has a bone of its own, so clips need not know the build.
	_bones.hips_travel = skeleton.add_bone("hips_travel")
	for i in kit.bones.size():
		skeleton.set_bone_parent(i, kit.parents[i] if kit.parents[i] >= 0 else _bones.hips_travel)
	_pose_rests()
	for i in tail_bones.size():
		skeleton.set_bone_rest(tail_bones[i], Transform3D(Basis.IDENTITY, _build.serpent.root - Vector3(0, i * _build.serpent.step, 0)))
	_seat_wings()
	skeleton.reset_bone_poses()
	if tail_bones:
		serpent = Serpent.new(skeleton, tail_bones[0], _build)
		_measure_serpent()

func _pose_rests() -> void:
	var kit := PeopleKit.shared()
	var at: PackedVector3Array = _figure.joints
	for i in kit.bones.size():
		var parent := kit.parents[i]
		var from := at[parent] if parent >= 0 else Vector3.ZERO
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, at[i] - from))
		skeleton.set_bone_pose_position(i, at[i] - from)
	_leg = at[kit.bones.find("thigh_l")].y / 0.93
	# The hips travel as far as the legs are long.
	skeleton.motion_scale = float(_build.size) * at[kit.bones.find("thigh_l")].y / _plain[kit.bones.find("thigh_l")].y
	if _head.has("tail_line"):
		_weigh_tail()

func _weigh_tail() -> void:
	var last := PeopleKit.shared().bones.find("tail_05")
	var stretch: Basis = _figure.stretch[last]
	var thick := PackedFloat32Array(_head.tail_thick)
	var girth := 1.0 + 0.35 * clampf(recipe.physique.get("tail_size", 0.0), -1.0, 1.0)
	for i in thick.size():
		thick[i] *= float(_build.size) * girth
	_heavy = HeavyTail.new(skeleton, last - 4, stretch * (_vec(_head.tail_line[5]) - _vec(_head.tail_line[4])) * float(_build.size), thick)

static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func _measure_serpent() -> void:
	if serpent:
		var v := recipe.physique
		serpent.measure(1.0 + 0.25 * clampf(v.get("tail_length", 0.0), -1.0, 1.0),
			1.0 + 0.16 * clampf(v.get("tail_size", 0.0), -1.0, 1.0) + 0.07 * clampf(v.get("fat", 0.0), -1.0, 1.0))

func _seat_wings() -> void:
	if wings == null:
		return
	var v := recipe.physique
	var back: int = _bones.spine_03
	var held := 0.6 * clampf(v.get("wing_open", 0.0), 0.0, 1.0)
	# A coat or a wrap is thicker than the back it lies on, and they rest on it.
	var cloth := 0.0
	for id in PADDING:
		if recipe.outfit.has(id):
			cloth = maxf(cloth, PADDING[id])
	wings.seat((_figure.stretch[back] as Basis) * (_build.wings - _plain[back]) + Vector3(0, 0, cloth), _build.size, 1.0 + 0.2 * clampf(v.get("wing_size", 0.0), -1.0, 1.0))
	if held != wings.habit:  # at once, so that the slider answers the hand
		wings.habit = held
		wings.settle()

func _skin() -> Skin:
	var skin := Skin.new()
	for i in PeopleKit.shared().bones.size():
		skin.add_bind(i, Physique.bind(_figure, i, _plain[i]))
	if serpent:
		for i in int(_build.serpent.bones):
			skin.add_bind(PeopleKit.shared().bones.size() + i, serpent.bind(i, _figure, _build.serpent.root))
	if wings:
		for i in wings.count():
			skin.add_bind(PeopleKit.shared().bones.size() + i, wings.bind(i))
	skin.add_bind(_bones.hips_travel, Transform3D.IDENTITY)
	return skin

func _make_animation() -> void:
	animation.name = "AnimationPlayer"
	add_child(animation)
	animation.root_node = NodePath("..")
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation.add_animation_library("", PeopleKit.shared().clips[_build.family])
	animation.play("idle")
	animation.advance(0.0)

## Moves this person along the stages of DecayProfile, 0 to 1. The first step
## away from the living rebuilds the body once, with bones inside.
func set_decay(value: float) -> void:
	decay = value
	if not is_inside_tree():
		return
	if _task >= 0:  # the mesh being made may have been started without bones
		if value > 0.0 and not _has_bones and _head.kin not in BONELESS:
			_again = "all"
		return
	if value > 0.0 and not _has_bones and is_built:
		_start(_merge_all)
	_show_decay()

func _show_decay() -> void:
	var profile := recipe.undead if recipe.undead else DecayProfile.new()
	for m in [body, _far]:
		if m.mesh and _has_bones:
			m.mesh.surface_set_material(0, undead_material())
			profile.apply(m, decay)

## Bones and skull, for those with any flesh to lose.
func _bones_inside(on_head: Transform3D) -> Array:
	var kit := PeopleKit.shared()
	var out := []
	var joints := {}
	for i in kit.bones.size():
		if i < _build.joints.size():
			joints[kit.bones[i]] = _build.joints[i]
	for b: Array in UndeadBones.thread(joints, _build.size):
		if serpent and (b[1].begins_with("thigh") or b[1].begins_with("calf")):
			continue
		out.append([b[0], kit.pieces[b[0]].shape, b[2], _bones[b[1]]])
	if serpent:
		for b: Array in UndeadBones.serpent(_build.serpent, _build.size):
			out.append([b[0], kit.pieces[b[0]].shape, b[2], kit.bones.size() + int(b[1])])
	if wings:
		for b: Array in UndeadBones.wings(kit.pieces.wings.frame, _build.size):
			out.append([b[0], kit.pieces[b[0]].shape, b[2], kit.bones.size() + int(b[1])])
	for side in ["l", "r"]:
		var e := _eye(side)
		var at := Vector3(e[0], e[1], e[2])
		at += Vector3(0, 0, 0.5 * e[3]).rotated(Vector3.UP, e[4])
		out.append(["socket_light", kit.pieces.socket_light.shape, on_head * Transform3D(Basis.from_scale(Vector3.ONE * e[3] * 0.42), at)])
	return out

## One eye as [x, y, z, radius, turn], where the sliders have put it.
func _eye(side: String) -> Array:
	var e: Array = _head.eye[side].duplicate()
	for id: String in _wanted:
		var move: Dictionary = _face.get(id, {}).get("eye", {})
		if move.has(side):
			for k in 4:
				e[k] += move[side][k] * _wanted[id]
	return e

func _eye_place(side: String) -> Transform3D:
	var e := _eye(side)
	return Transform3D(Basis(Vector3.UP, e[4]).scaled(Vector3.ONE * e[3]), Vector3(e[0], e[1], e[2]))

## From the head's own units to the body at rest.
func _on_head() -> Transform3D:
	var hs: float = _build.head_scale * _head.get("scale", 1.0)
	return Transform3D(Basis.from_scale(Vector3.ONE * hs), _build.joints[PeopleKit.shared().bones.find("head")])

## How far the eyes sit above the root of the head, standing at rest.
func eye_height() -> float:
	return _eye("l")[1] * _build.head_scale * _head.get("scale", 1.0) if _head.has("eye") else 0.1

## Every piece this person wears: [topology, shapes per level, transform].
func _parts() -> Array:
	var kit := PeopleKit.shared()
	var out := []
	var on_head := _on_head()
	for id in _worn():
		if _build.pieces.has(id):
			out.append([id, _build.pieces[id], Transform3D.IDENTITY])
		else:
			push_warning("Villager: no garment '%s'" % id)
	var tail: Dictionary = _head.get("tail_pieces", {})
	for id: String in tail:
		out.append([id, tail[id], Transform3D(Basis.from_scale(Vector3.ONE * float(_build.size)), _build.tail)])
	if wings:
		out.append(["wings", kit.pieces.wings.shape, Transform3D(Basis.from_scale(Vector3.ONE * float(_build.size)), Vector3.ZERO)])
	_has_bones = decay > 0.0 and _head.kin not in BONELESS
	if _has_bones:
		out.append_array(_bones_inside(on_head))
	# A neck goes inside a collar, a scarf or a shawl, and its fur falls over them.
	var wrapped := "scarf" if recipe.outfit.has("scarf") or recipe.outfit.has("shawl") else "collar" if recipe.outfit.has("collar") else ""
	var tucked := {}
	for on: String in _head.get("under", {}):
		var fits: PackedStringArray = on.split(" ")  # the bodies it is made for, then what is worn
		if fits.has(recipe.build) and fits[-1] == wrapped:
			tucked = _head.under[on]
	for id: String in _head.pieces:
		if id.ends_with("_skull") and not _has_bones:
			continue
		out.append([id, tucked.get(id, _head.pieces[id]), on_head])
	for side in ["l", "r"]:
		if _head.has("eye") and _head.eye.has(side):
			out.append(["eye_%s_%s" % [_head.eye_kind, side], kit.eye, on_head * _eye_place(side)])
	var hair := "hair_" + recipe.hair
	if (recipe.outfit.has("shawl") or recipe.outfit.has("scarf")) and kit.pieces.has(hair + "_tucked"):
		hair += "_tucked"
	if recipe.hat != "" and kit.pieces.has(hair + "_hatted"):
		hair += "_hatted"
	for pair in [[hair, "hair"], ["hair_" + recipe.beard, "beard"], ["hat_" + recipe.hat, "hair"]]:
		if _head.has("fits") and kit.pieces.has(pair[0]):
			var f: Array = _head.fits[pair[1]]
			var xf := Transform3D(Basis.from_scale(Vector3(f[0], f[1], f[2])), Vector3(f[3], f[4], f[5]))
			# Braids are laid over the shoulders of each build.
			out.append([pair[0], _build.pieces.get(pair[0], kit.pieces[pair[0]].shape), on_head * xf])
	return out

## The outfit on this body: paws, hooves and talons go bare instead of booted.
func _worn() -> PackedStringArray:
	if serpent:
		return _worn_on(SERPENT, ["bust", "serpent"])
	var stone := recipe.outfit.has("stone_core")  # there is no skin to show
	var out := PackedStringArray([] if stone else ["bust"])
	var bulky := false
	for id in BULKY:
		bulky = bulky or recipe.outfit.has(id)
	for id in recipe.outfit:
		if bulky and id in ["belt", "sash"]:
			id += "_over"
		if _head.has("feet") and id in ["boots", "shoes", "shins"]:
			continue
		if id == "shins" and recipe.outfit.has("boots") and recipe.outfit.has("breeches"):
			continue  # they meet inside the boot, and skin would show at its rim
		out.append(id)
	if _head.has("feet"):
		out.append_array(["feet_" + str(_head.feet)] if stone else ["shanks", "feet_" + str(_head.feet)])
	out.append_array(_coat())
	return out

## The outfit on a body the kit's garments were not cut for: each piece it cannot wear
## becomes the piece in `cut`, or nothing. What it does is not a matter of its cut.
func _worn_on(cut: Dictionary, always: Array) -> PackedStringArray:
	var out := PackedStringArray(always)
	var bulky := BULKY.any(func(b: String) -> bool: return recipe.outfit.has(b))
	for id in recipe.outfit:
		if bulky and id in ["belt", "sash"]:
			id += "_over"
		id = cut.get(id, id)
		if id and not out.has(id):
			out.append(id)
	return out

## Fur, feathers, fins and claws, where the clothes leave room for them.
func _coat() -> PackedStringArray:
	var out := PackedStringArray()
	var coat: Dictionary = _head.get("coat", {})
	if coat.is_empty():
		return out
	var wears := func(any: Array) -> bool: return any.any(func(id: String) -> bool: return recipe.outfit.has(id))
	var sleeves: bool = wears.call(["shirt", "coat", "robe_top", "bracers"])
	var legs: bool = wears.call(["trousers", "skirt_long"])
	for place in ["always", "cuff" if sleeves else "arm", "hock" if legs else "leg"]:
		for id: String in coat[place]:
			if _build.pieces.has(id):
				out.append(id)
	return out

## Which painted layer a piece takes when this head's people differ from the kit's own.
func _paint_for(id: String, piece: Dictionary) -> String:
	if id == "human_head":
		return recipe.face
	if piece.kind == "hair" and _head.has("locks") and id != "hair_" + recipe.beard:
		return _head.locks
	if PeopleKit.shared().layers[piece.layer] == "limbs" and _head.get("limbs", "skin") != "skin":
		return "limbs_" + str(_head.limbs)
	return ""

func _merge_all() -> void:
	var parts := _parts()
	_unshaped = []
	_merged = [_merge(parts, 0), _merge(parts, 1)]

## The sliders alone have moved: only the head is drawn again.
func _merge_shapes() -> void:
	_merged = [_mold(_unshaped[0], 0), _mold(_unshaped[1], 1)]

func _mold(kept: Dictionary, level: int) -> Array:
	var arrays: Array = kept.arrays.duplicate()  # shares everything but what is replaced here
	var verts: PackedVector3Array = kept.arrays[Mesh.ARRAY_VERTEX].duplicate()
	var normals: PackedVector3Array = kept.arrays[Mesh.ARRAY_NORMAL].duplicate()
	for span: Array in kept.spans:
		var id: String = span[0]
		var base: int = span[1]
		var xf: Transform3D = span[2]
		if id.begins_with("eye_"):
			var side := id.right(1)
			var eye: PackedVector3Array = kept.on_head * _eye_place(side) * (PeopleKit.shared().eye[level][0] as PackedVector3Array)
			for i in eye.size():
				verts[base + i] = eye[i]
			continue
		var upright := Transform3D(xf.basis.orthonormalized(), Vector3.ZERO)
		var touched := PackedInt32Array()
		var from: Dictionary = _face if _head.pieces.has(id) else _on_hair
		for shape: String in _wanted:
			var moves: Array = from.get(shape, {}).get("pieces", {}).get(id, [])
			var cut: int = span[3]
			if cut >= moves.size():
				continue
			var amount: float = _wanted[shape]
			var at: PackedInt32Array = moves[cut][0]
			var by := Transform3D(xf.basis * amount, Vector3.ZERO) * (moves[cut][1] as PackedVector3Array)
			var tilt := Transform3D(upright.basis * amount, Vector3.ZERO) * (moves[cut][2] as PackedVector3Array)
			for k in at.size():
				var i := base + at[k]
				verts[i] += by[k]
				normals[i] += tilt[k]
			touched.append_array(at)
		for i in touched:
			normals[base + i] = normals[base + i].normalized()
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	return arrays

## Which of a piece's surfaces to use at a level: 0 near, 1 far; -1 for none.
func _cut(piece: Dictionary, level: int) -> int:
	var finest: int = piece.get("fine", -1)
	if level == 0 and fine and finest >= 0:
		return finest
	return -1 if level >= piece.lods.size() or level == finest else level

## `finest` names pieces to draw at their finest, for somebody who is only near for now.
func _merge(parts: Array, level: int, finest := PackedStringArray()) -> Array:
	var kit := PeopleKit.shared()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	var custom := [PackedByteArray(), PackedByteArray(), PackedByteArray()]
	var spans := []
	var shaped := not _face.is_empty()
	for part in parts:
		var piece: Dictionary = kit.pieces[part[0]]
		var cut: int = piece.fine if finest.has(part[0]) else _cut(piece, level)
		if cut < 0:
			continue
		var lod: Dictionary = piece.lods[cut]
		var shape: Array = part[1][cut]
		var xf: Transform3D = part[2]
		var base := verts.size()
		if shaped and (_head.pieces.has(part[0]) or piece.kind == "hair" or piece.kind == "eye"):
			spans.append([part[0], base, xf, cut])
		verts.append_array(xf * (shape[0] as PackedVector3Array))
		normals.append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * (shape[1] as PackedVector3Array))
		uvs.append_array(lod.uv)
		var tint: PackedColorArray = lod.color
		var other := _paint_for(part[0], piece)
		if other:
			tint = tint.duplicate()
			var a := (kit.layers.find(other) + 0.5) / PeopleKit.LAYERS
			for i in tint.size():
				tint[i].a = a
		colors.append_array(tint)
		if part.size() > 3:  # rides stiffly on one bone
			var one := PackedInt32Array()
			var full := PackedFloat32Array()
			one.resize(lod.n * 4)
			full.resize(lod.n * 4)
			for i in lod.n:
				one[i * 4] = part[3]
				full[i * 4] = 1.0
			bones.append_array(one)
			weights.append_array(full)
		else:
			bones.append_array(lod.bones)
			weights.append_array(lod.weights)
		var at := index.size()
		var from: PackedInt32Array = lod.index
		index.resize(at + from.size())
		for i in from.size():
			index[at + i] = from[i] + base
		var three := recipe.palette(piece.slot)
		if piece.kind == "eye" and recipe.eye_right.size() == 3 and (part[0] as String).ends_with("_r"):
			three = recipe.eye_right
		if piece.kind == "eye":  # the ring round the iris travels in the spare alphas
			three = three.duplicate()
			var ring := recipe.iris_ring
			for c in 3:
				three[c].a = minf(ring[c], 0.98) if ring.a > 0.0 else 1.0
		if piece.slot == VillagerRecipe.Slot.BONE and recipe.undead:
			three = recipe.undead.bone
		if piece.slot == VillagerRecipe.Slot.HAT and not recipe.colors.has(piece.slot):
			three = PackedColorArray(piece.tint.map(func(c): return Color(c as String)))
		for c in 3:
			custom[c].append_array(_fill(three[c], lod.n))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = index
	arrays[Mesh.ARRAY_CUSTOM0] = custom[0]
	arrays[Mesh.ARRAY_CUSTOM1] = custom[1]
	arrays[Mesh.ARRAY_CUSTOM2] = custom[2]
	if not shaped:
		return arrays
	var kept := {arrays = arrays, spans = spans, on_head = _on_head()}
	var out := _mold(kept, level)
	if finest.is_empty():
		_unshaped.append(kept)
	if level == 1 and not _molding:
		_unshaped = []  # a passer-by whose face stays as it is
	return out

## Eyelids turn about the eye, wherever the sliders have put it.
func _place_lids() -> void:
	if _face.is_empty():
		return
	var kit := PeopleKit.shared()
	for side in ["l", "r"]:
		if _head.eye.has(side):
			var e := _eye(side)
			_plain[kit.bones.find("lid_" + side)] = _on_head() * Vector3(e[0], e[1], e[2])
	_figure = Physique.solve(kit.bones, kit.parents, _plain, recipe.physique)
	_pose_rests()

func _show_mesh() -> void:
	_place_lids()
	var skin := _skin()
	var nodes := [body, _far]
	for i in 2:
		nodes[i].mesh = _mesh_of(_merged[i])
		nodes[i].skin = skin
	_merged = []
	is_built = true
	_show_decay()
	show_marks()
	body.visible = detail < 2
	_far.visible = detail >= 2
	if detail < 0:
		_lean_in()
	built.emit()

static func _mesh_of(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, _format())
	mesh.surface_set_material(0, material())
	return mesh

static func undead_material() -> ShaderMaterial:
	if _dead_material == null:
		_dead_material = ShaderMaterial.new()
		_dead_material.shader = load("res://npc/people/people_undead.gdshader")
		PeopleKit.dress(_dead_material)
	return _dead_material

## Everybody shares it, so a crowd is one shader and one texture.
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://npc/people/people.gdshader")
		PeopleKit.dress(_material)
	return _material

func triangles(level := 0) -> int:
	var mesh: ArrayMesh = (_far if level >= 2 else body).mesh
	return mesh.surface_get_array_index_len(0) / 3 if mesh else 0
