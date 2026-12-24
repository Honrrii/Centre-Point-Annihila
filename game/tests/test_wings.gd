# godot --headless --fixed-fps 60 --script tests/run.gd -- wings
# Wings on a back: that they fold close, open in the air, keep out of the ground and out
# of walls, never leap, and that they are nothing but looks.
# With a renderer: -- wings pictures <folder> [species:preset]
extends "res://tests/test_serpent.gd"


func _ready() -> void:
	_ground()
	var args := OS.get_cmdline_user_args()
	if args.size() > 2 and args[1] == "pictures":
		_out = args[2]
		await _pictures(args[3] if args.size() > 3 else "ember:0")
		get_tree().leave(0)
		return
	await get_tree().physics_frame
	var any := false
	for species: String in SpeciesLibrary.playable():
		var kind := SpeciesLibrary.species(species)
		if PeopleKit.shape("heads", CharacterLook.of(species).value("face")).get("wings", false):
			any = true
			for frame: Dictionary in kind.control("frame").options:
				await _winged(species, frame.id)
	check(any, "somebody has wings")
	print("WINGS " + ("OK" if _failed == 0 else "%d FAILED" % _failed))
	get_tree().leave(0 if _failed == 0 else 1)


## Ends of all flight feathers in the world, her left ones first.
func _tips() -> PackedVector3Array:
	var w := _who.villager.wings
	var body := _who.villager.skeleton
	var out := PackedVector3Array()
	for side in 2:
		for i in w._n:
			var b: Dictionary = w._frame[i]
			if (b.name as String).begins_with("quill"):
				var a := deg_to_rad(b.open)
				var end := Vector3((-1.0 if side == 0 else 1.0) * cos(a), sin(a), 0) * float(b.long) * w._scale
				out.append(body.global_transform * body.get_bone_global_pose(w._first + side * w._n + i) * end)
	return out


## Moves her and keeps the worst of what the feathers do.
func _watch(seconds: float, speed: float, turn := 0.0, airborne := false) -> Dictionary:
	var out := {low = 9.0, wide = 0.0, quick = 0.0, right = -99.0}
	var was := _tips()
	for f in int(seconds / DELTA):
		if airborne:
			_who.rotation.y += turn * DELTA
			_who.animate(DELTA, speed, true)
		else:
			_go(DELTA * 1.01, speed, 0.0, turn, false)
		var now := _tips()
		var middle := _who.villager.skeleton.global_transform * _who.villager.skeleton.get_bone_global_pose(_who.villager.skeleton.find_bone("spine_03")).origin
		for i in now.size():
			out.low = minf(out.low, now[i].y - _who.global_position.y)
			out.wide = maxf(out.wide, absf((now[i] - middle).dot(_who.global_basis.x.normalized())))
			out.right = maxf(out.right, now[i].x)
			out.quick = maxf(out.quick, now[i].distance_to(was[i]) / DELTA - (0.0 if airborne else _going.length()))
		was = now
	return out


func _winged(species: String, build: String) -> void:
	print("-- ", species, " ", build)
	var look := CharacterLook.of(species)
	look.set_value("frame", build)
	for size: float in [0.0, -1.0, 1.0]:
		for id in ["wing_size", "height"]:
			look.set_value(id, size)
		_body(look)
		_who.position = Vector3(0, 0, 14)
		await get_tree().physics_frame
		var w := _who.villager.wings
		var body := _who.villager.skeleton
		var tall := _who.height()
		check(w != null and _who.villager.triangles() <= 65000, "size %+.0f: a pair of wings, %d triangles in all" % [size, _who.villager.triangles()])
		_watch(1.0, 0.0)
		var at := _watch(3.0, 0.0)
		check(at.wide < 0.24 * tall and at.low > 0.10, "standing, they are folded: %.2f m to a side, %.2f m off the ground" % [at.wide, at.low])
		for step: Array in [["walking", 2.0, 1.5, 0.0], ["sprinting", 2.0, 7.2, 1.2], ["turning on the spot", 1.0, 0.0, 3.1]]:
			at = _watch(step[1], step[2], step[3])
			check(at.low > 0.02 and at.quick < 7.0, "%s: clear of the ground (%.2f m), no leaps (%.1f m/s)" % [step[0], at.low, at.quick])
		at = _watch(0.8, 4.0, 0.0, true)
		check(at.wide > 0.42 * tall and at.quick < 16.0, "in the air they open to %.2f m a side (%.1f m/s)" % [at.wide, at.quick])
		at = _watch(1.6, 0.0)
		check(w.open < 0.06, "and close again on the ground")
		for how: String in ["sit_ground", "sit", "kneel", "lie", "sleep"]:
			if not _who.villager.animation.has_animation(how) and not how in _who.villager.activities():
				continue
			_who.perform(how)
			_watch(1.5, 0.0)
			at = _watch(1.0, 0.0)
			check(at.low > -0.05, "%s: out of the ground (%.1f cm)" % [how, at.low * 100])
			_who.perform("")
			_watch(1.0, 0.0)
		# a wall at x = 9.8, half a metre to her right
		_who.position = Vector3(9.8 - 0.5, 0, 0)
		_who.rotation.y = 0.0
		_going = Vector2.ZERO
		await get_tree().physics_frame
		_watch(0.5, 0.0)
		at = _watch(1.0, 0.0, 0.0, true)
		check(at.right < 9.8, "beside a wall they stay out of it (%.2f m from it at the nearest)" % (9.8 - at.right))
		check(body.get_bone_count() == PeopleKit.shared().bones.size() + w.count() + 1, "no bones but hers and theirs")
	look.set_value("height", 0.0)
	look.set_value("wing_open", 1.0)
	_body(look)
	_who.position = Vector3(0, 0, 14)
	await get_tree().physics_frame
	var at := _watch(1.5, 0.0)
	check(at.wide > 0.5 and at.low > 0.02, "carried open by choice: %.2f m to a side" % at.wide)


func _pictures(who: String) -> void:
	_camera = Camera3D.new()
	_camera.fov = 32
	add_child(_camera)
	_camera.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("9fb0b8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b8bcc8")
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var look := CharacterLook.of(who.get_slice(":", 0))
	var preset: Dictionary = SpeciesLibrary.species(look.species).data.presets[who.get_slice(":", 1).to_int()]
	for id: String in preset.values:
		look.set_value(id, preset.values[id])
	_body(look)
	_who.position = Vector3(0, 0, 14)
	await get_tree().physics_frame
	_go(2.0, 0.0, 0, 0, false)
	for turn: Array in [["rest_front", 0.35], ["rest_side", 1.57], ["rest_back", 2.8]]:
		await _shoot(turn[0], turn[1], 4.4)
	_go(1.5, 7.0, 0, 0, false)
	await _shoot("sprint", 2.4, 4.8)
	_going = Vector2.ZERO
	for f in 24:
		_who.animate(DELTA, 3.0, true)
	await _shoot("leap_back", 2.8, 5.6)
	await _shoot("leap_front", 0.3, 5.6)
	_go(1.5, 0.0, 0, 0, false)
	_who.perform("sit_ground")
	_go(2.5, 0.0, 0, 0, false)
	await _shoot("sitting", 2.3, 4.0, 0.3)
	_who.perform("")
	look.set_value("decay", 0.6)
	_body(look)
	_who.position = Vector3(0, 0, 14)
	_go(1.0, 0.0, 0, 0, false)
	await _shoot("undead", 2.6, 4.2)
