# godot --headless --fixed-fps 60 --script tests/run.gd -- serpent
# The body of a people without legs: that it lies on what is under it, goes where
# she went, keeps its length and never folds, through everything the player can do.
# Also the tails that lie on the ground: see HeavyTail.
# With a renderer: -- serpent pictures <folder> [species:preset]
extends Node

const DELTA := 1.0 / 60.0
var _failed := 0
var _who: PlayerBody
var _out := ""
var _camera: Camera3D
var _going := Vector2.ZERO


func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok    ", what)
	else:
		_failed += 1
		print("  FAIL  ", what)


func _ready() -> void:
	_ground()
	var args := OS.get_cmdline_user_args()
	if args.size() > 2 and args[1] == "pictures":
		_out = args[2]
		await _pictures(args[3] if args.size() > 3 else "lamia:0")
		get_tree().leave(0)
		return
	await get_tree().physics_frame
	for build: String in PeopleKit.shared().builds:
		var data := PeopleKit.shape("builds", build)
		if data.has("serpent"):
			await _all(build)
	_dressed()
	for species: String in SpeciesLibrary.playable():
		_tailed(species)
	print("SERPENT " + ("OK" if _failed == 0 else "%d FAILED" % _failed))
	get_tree().leave(0 if _failed == 0 else 1)


## A yard with stairs of the town's own rise, a ledge and a wall.
func _ground() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	for i in 8:
		_box(Vector3(0, 0.085 * (i + 1), -8.0 - 0.32 * i - 2.0), Vector3(4, 0.17 * (i + 1), 4.0))
	_box(Vector3(10, 1, 0), Vector3(0.4, 2, 12))


func _box(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var seen := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("8c8474")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.5
	var n := GradientTexture2D.new()
	n.fill = GradientTexture2D.FILL_SQUARE
	n.fill_from = Vector2(0.5, 0.5)
	n.fill_to = Vector2(1.0, 0.5)
	n.gradient = Gradient.new()
	n.gradient.offsets = PackedFloat32Array([0.0, 0.96, 1.0])
	n.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0.72, 0.70, 0.68)])
	m.albedo_texture = n
	mesh.material = m
	seen.mesh = mesh
	body.add_child(seen)
	body.position = at
	add_child(body)


func _body(look: CharacterLook) -> void:
	if _who:
		_who.free()
	_who = PlayerBody.new(look)
	add_child(_who)
	_who.finish()


func _look(build: String) -> CharacterLook:
	var look := CharacterLook.of("lamia")
	look.set_value("frame", build)
	return look


# --- What can be measured ---------------------------------------------------------------------

## Worst of everything seen while something was done.
var _worst := {}
var _frame := 0

func _forget() -> void:
	_frame = 0
	_worst = {stretch = 0.0, bend = 9.0, under = 0.0, over = 0.0, quick = 0.0}


func _see(before: PackedVector3Array, speed: float, airborne := false) -> void:
	_frame += 1
	var s := _who.villager.serpent
	var pitch := s._step * s._long * _who.villager.scale.y
	var line := s.line
	var column := _column()
	for i in range(1, line.size()):
		var d := line[i].distance_to(line[i - 1])
		if absf(d / pitch - 1.0) > _worst.stretch:
			_worst.stretch = absf(d / pitch - 1.0)
			_worst.part = i
		if i < line.size() - 1:
			var a := (line[i] - line[i - 1]).angle_to(line[i + 1] - line[i])
			if a > 0.01:
				if pitch / a < _worst.bend:
					_worst.bend = pitch / a
					_worst.where = "part %d, %d down to the ground" % [i, column - 1]
		if i > column and i < line.size() - 5 and not airborne:
			var at := line[i]
			var hit := _who.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 1.5, 1))
			var clear: float = at.y - (hit.position.y if hit else 0.0) - s._girth[i] * 0.90 * _who.villager.scale.y
			_worst.under = minf(_worst.under, clear)
			_worst.over = maxf(_worst.over, clear)
		if before.size() == line.size():
			var v := line[i].distance_to(before[i]) / DELTA - speed
			if v > _worst.quick:
				_worst.quick = v
				_worst.leapt = "part %d by %.2v at %d" % [i, line[i] - before[i], _frame]


func _column() -> int:
	return _who.villager.serpent._contact() + 1


## Moves her for some seconds: metres a second ahead and to the right, turning as it goes.
func _go(seconds: float, ahead: float, right := 0.0, turn := 0.0, see := true) -> void:
	for f in int(seconds / DELTA):
		_who.rotation.y += turn * DELTA
		_going = _going.move_toward(Vector2(ahead, right), 24.0 * DELTA)  # as the player gathers speed
		var way := -_who.global_basis.z * _going.x + _who.global_basis.x * _going.y
		_who.global_position += Vector3(way.x, 0, way.z) * DELTA
		var hit := _who.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_who.global_position + Vector3.UP * 0.6, _who.global_position + Vector3.DOWN * 3, 1))
		_who.global_position.y = lerpf(_who.global_position.y, hit.position.y if hit else 0.0, 0.25)
		var before := _who.villager.serpent.line.duplicate() if _who.villager.serpent else PackedVector3Array()
		_who.animate(DELTA, _going.length(), false)
		if see:
			_see(before, _going.length() + absf(turn) * 0.6)


func _fine(what: String, quick := 4.0, bend := 0.15, off := 0.16, length := 0.22) -> void:
	var w := _worst
	check(w.stretch < length, "%s: it keeps its length (off by %.0f%% at worst, part %d)" % [what, w.stretch * 100, w.get("part", 0)])
	check(w.bend > bend, "%s: it never folds (tightest %.2f m, %s)" % [what, w.bend, w.get("where", "")])
	check(w.under > -0.09, "%s: it stays above the ground (%.1f cm at worst)" % [what, w.under * 100])
	check(w.over < off, "%s: it lies on the ground (%.1f cm off at worst)" % [what, w.over * 100])
	check(w.quick < quick, "%s: no part of it jumps (%.1f m/s faster than she goes, %s)" % [what, w.quick, w.get("leapt", "")])


func _all(build: String) -> void:
	print("-- ", build)
	_body(_look(build))
	_who.position = Vector3(-12, 0, 20)
	await get_tree().physics_frame
	var s := _who.villager.serpent
	_who.animate(DELTA, 0.0, false)
	s.settle()
	check(s != null and s.line.size() == int(PeopleKit.shape("builds", build).serpent.bones), "%s has a serpent's body" % build)
	_forget()
	_go(4.0, 0.0)
	_fine("standing", 5.0)
	var far := 0.0
	for p in s.line:
		far = maxf(far, Vector2(p.x - _who.position.x, p.z - _who.position.z).length())
	check(far < 1.9, "%s: at rest it is gathered within %.2f m" % [build, far])
	for gait: Array in [["gliding", 1.5, 6.0], ["running", 4.2, 4.0], ["sprinting", 7.2, 3.0]]:
		_who.position = Vector3(-12, 0, 30)
		_who.rotation.y = 0.0
		_go(1.5, gait[1], 0, 0, false)
		_forget()
		var was := PackedVector2Array()
		var side := 0.0
		var off := 0.0
		for i in int(gait[2] / 0.25):
			_go(0.25, gait[1])
			var c := s.line[_column() + 1]
			was.append(Vector2(c.x, c.z))
			side = maxf(side, absf(c.x + 12.0))
			if was.size() > 14:
				var tail := Vector2(s.line[20].x, s.line[20].z)
				var near := 9.0
				for k in range(1, was.size()):
					near = minf(near, tail.distance_to(Geometry2D.get_closest_point_to_segment(tail, was[k - 1], was[k])))
				off = maxf(off, near)
		_fine(gait[0], 6.0)
		check(side > 0.08 and side < 0.40, "%s: it weaves (%.0f cm to a side)" % [gait[0], side * 100])
		if gait[1] < 2.0:
			check(off < 0.08, "%s: the tail passes where the front has been (%.1f cm off)" % [gait[0], off * 100])
	_forget()
	_go(2.0, 0.0)
	_fine("stopping after a sprint", 5.0)
	_forget()
	_go(2.0, 0.0, 0.0, 2.5)
	_go(2.0, 0.0, 0.0, -2.5)
	_fine("turning on the spot", 7.0)
	_forget()
	_go(2.0, -1.4)
	_go(1.0, 0.0)
	_go(1.5, -1.9)
	_fine("going backward", 6.0)
	_forget()
	_go(1.5, 0.0, 1.9)
	_go(1.5, 0.0, -1.9)
	_fine("stepping aside", 8.0)
	_forget()
	_go(1.6, 4.2, 0.0, 2.6)
	_go(1.6, 4.2, 0.0, -2.6)
	_fine("running in curves", 7.0)
	_who.position = Vector3(0, 0, -3)
	_who.rotation.y = 0.0
	_go(1.0, 0.0, 0, 0, false)
	_forget()
	_go(4.6, 1.5)
	_fine("up a flight of stairs", 8.5, 0.15, 0.27)
	_who.rotation.y = PI
	_go(1.0, 0.0, 0, 0, false)
	_forget()
	_go(5.0, 1.5)
	_fine("down again", 11.0, 0.12, 0.27, 0.40)  # it lay over the edge when she turned
	# beside a wall: nothing of it ends up behind
	_who.position = Vector3(9.2, 0, 0)
	_who.rotation.y = 0.0
	_go(4.0, 0.0, 0, 0, false)
	var through := 0
	for i in range(_column(), s.line.size()):
		through += int(s.line[i].x > 9.95)
	check(through == 0, "%s: coiled beside a wall, %d parts are behind it" % [build, through])


## Every choice of clothing gives something to wear, and nothing of it needs legs.
func _dressed() -> void:
	var kind := SpeciesLibrary.species("lamia")
	for id in ["wear_legs", "wear_feet", "wear_top", "wear_over", "wear_waist", "wear_drape", "wear_wrists", "tail_end"]:
		for o: Dictionary in kind.control(id).options:
			var look := CharacterLook.of("lamia")
			look.set_value(id, o.id)
			_body(look)
			var worn := _who.villager._worn()
			for never in ["boots", "shoes", "trousers", "breeches", "shins", "shanks"]:
				check(not worn.has(never), "%s %s: no %s" % [id, o.id if o.id else "nothing", never])
			for p: String in o.pieces:
				check(worn.has(p) or worn.has(p + "_over"), "%s %s: shows %s" % [id, o.id, p])
				check(PeopleKit.shape("builds", "lamia").pieces.has(p) and PeopleKit.shape("builds", "lamia_man").pieces.has(p), "%s is cut for both bodies" % p)
	var recipe := LookRecipe.from(CharacterLook.of("lamia"))
	recipe.outfit = PackedStringArray(["arms", "shirt", "trousers", "boots"])
	var who := Villager.new()
	who.recipe = recipe
	add_child(who)
	who.finish()
	check(who._worn().has("tabard") and who._worn().has("tail_rings"), "trousers and boots become a tabard and rings")


# --- What has to be looked at --------------------------------------------------------------

func _pictures(who: String) -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("9fb4c4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b8c0d0")
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 145, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = 32
	add_child(_camera)
	_camera.current = true
	var look := CharacterLook.of(who.get_slice(":", 0))
	var start: Dictionary = SpeciesLibrary.species(look.species).presets()[who.get_slice(":", 1).to_int()]
	for id: String in start.values:
		look.set_value(id, start.values[id])
	_body(look)
	_who.position = Vector3(0, 0, 12)
	await get_tree().physics_frame
	if _who.villager.serpent:
		_who.villager.serpent.settle()
	_go(3.0, 0.0, 0, 0, false)
	await _shoot("stand_front", 0.35, 5.0)
	await _shoot("stand_back", 2.6, 5.0)
	await _shoot("stand_side", 1.6, 5.0)
	await _shoot("stand_above", 0.4, 5.6, 0.9)
	_go(3.0, 1.5, 0, 0, false)
	await _shoot("glide_side", 1.6, 6.5)
	await _shoot("glide_back", 2.7, 6.5, 0.5)
	_go(1.0, 0.0, 0.0, 3.1, false)
	await _shoot("turned", 0.5, 5.5, 0.5)
	_go(1.2, -1.6, 0, 0, false)
	await _shoot("backing", 1.2, 6.0, 0.5)
	_go(1.2, 0.0, 1.9, 0, false)
	await _shoot("aside", 0.6, 6.0, 0.5)
	_go(1.5, 4.2, 0, 0.6, false)
	await _shoot("run_side", 1.6, 6.5)
	await _shoot("run_back", 2.8, 6.5, 0.4)
	_go(1.2, 7.2, 0, 0, false)
	await _shoot("sprint", 1.9, 7.5)
	_who.position = Vector3(0, 0, -5)
	_who.rotation.y = 0.0
	_go(1.0, 0.0, 0, 0, false)
	_go(3.4, 1.5, 0, 0, false)
	await _shoot("stairs", 1.6, 7.0)
	await _shoot("stairs_back", 2.6, 7.0, 0.3)
	_who.rotation.y = PI
	_go(1.2, 0.0, 0, 0, false)
	await _shoot("top_turned", 0.6, 7.0, 0.4)
	_go(2.0, 1.5, 0, 0, false)
	await _shoot("down", 1.3, 7.0, 0.2)
	_who.position = Vector3(0, 0, 14)
	_who.arm("longsword")
	for i in 60:
		_who.hold_stance(DELTA, Vector2.ZERO, false, false, 1.0)
		_who.animate(DELTA, 0.0, false)
	await _shoot("stance", 0.5, 5.0)
	_who.blow("light1", 0.05)
	for i in 16:
		_who.hold_stance(DELTA, Vector2.ZERO, false, false, 1.0)
		_who.animate(DELTA, 0.0, false)
	await _shoot("blow", 0.7, 5.0)
	_who.arm("")
	for i in 60:
		_who.hold_stance(DELTA, Vector2.ZERO, false, false, 1.0)
		_who.animate(DELTA, 0.0, false)
	for a in ["sit_ground", "sleep", "sit"]:
		if _who.villager.animation.has_animation(a):
			_who.perform(a)
			_go(3.5, 0.0, 0, 0, false)
			await _shoot(a, 0.6, 5.0, 0.35)
	_who.perform("")
	_go(2.5, 0.0, 0, 0, false)
	for i in 20:
		_who.position.y = 0.045 * i
		_who.animate(DELTA, 0.0, true)
	await _shoot("jump", 1.2, 6.0)
	_who.position.y = 0.0
	_go(1.0, 0.0, 0, 0, false)
	_who.arm("longsword")
	_who.blow("fall_b", 0.1)
	_go(0.5, 0.0, 0, 0, false)
	await _shoot("falling", 0.8, 6.0, 0.35)
	_go(0.5, 0.0, 0, 0, false)
	await _shoot("fallen", 0.8, 6.0, 0.5)
	for stage: float in [0.55, 1.0]:
		look.set_value("decay", stage)
		_body(look)
		_who.position = Vector3(0, 0, 14)
		_go(3.0, 0.0, 0, 0, false)
		await _shoot("undead_%d" % (stage * 100), 0.5, 5.0)


## A tail with weight stays on top of the ground, keeps up, and never leaps.
func _tailed(species: String) -> void:
	var look := CharacterLook.of(species)
	if not PeopleKit.shape("heads", look.value("face")).has("tail_line"):
		return
	print("-- the tail of ", species)
	for size: float in [-1.0, 1.0]:
		for id in ["tail_length", "tail_size", "height"]:
			look.set_value(id, size)
		_body(look)
		var body := _who.villager.skeleton
		var last := body.find_bone("tail_05")
		var under := 0.0
		var lifted := 0.0
		var quick := 0.0
		_who.position = Vector3(0, 0, 14)
		_go(1.0, 0.0, 0, 0, false)
		var was := body.global_transform * body.get_bone_global_pose(last).origin
		for step: Array in [[1.0, 0.0, 0.0, 0.0, ""], [2.0, 1.5, 0.0, 0.0, ""], [1.5, 7.0, 0.0, 0.8, ""], [1.0, 0.0, 0.0, 3.1, ""], [1.0, -1.6, 0.0, 0.0, ""], [2.5, 0.0, 0.0, 0.0, "sit_ground"], [1.0, 0.0, 0.0, 0.0, ""], [2.5, 0.0, 0.0, 0.0, "sit"], [2.0, 0.0, 0.0, 0.0, ""]]:
			_who.perform(step[4])
			for f in int(step[0] / DELTA):
				_go(DELTA * 1.01, step[1], step[2], step[3], false)
				var end := body.global_transform * body.get_bone_global_pose(last).origin
				under = minf(under, end.y)
				quick = maxf(quick, end.distance_to(was) / DELTA - _going.length())
				was = end
		lifted = was.y
		check(under > -0.02, "it stays out of the ground (%.1f cm at worst)" % (under * 100))
		if size > 0.0:  # the shortest one does not reach down
			check(lifted < 0.16, "it lies down again when they stand still (%.1f cm up)" % (lifted * 100))
		check(quick < 7.0, "it swings and never leaps (%.1f m/s faster than they go)" % quick)


## `turn` is how far round from her face, `up` radians above the level.
func _shoot(id: String, turn: float, far: float, up := 0.16) -> void:
	var at := _who.global_position + Vector3(0, 0.75, 0)
	var way := (-_who.global_basis.z).rotated(Vector3.UP, turn) * cos(up) + Vector3.UP * sin(up)
	_camera.look_at_from_position(at + way * far, at)
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(id + ".png"))
