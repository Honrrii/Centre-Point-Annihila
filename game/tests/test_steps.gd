# How far a foot that carries weight slides over the ground, in centimetres per step.
# godot --headless --fixed-fps 60 --script tests/run.gd -- steps   (it moves people a sixtieth of a second a frame)
extends Node3D

var bad := 0

func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		bad += 1

func _ready() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	add_child(ground)
	for id: String in ["human", "dwarf", "bear", "deer"]:
		for speed: float in [0.9, 1.5, 2.6, 4.5]:
			var loose: float = await walk(id, speed, 0.0, false)
			var held: float = await walk(id, speed, 0.0, true)
			print("%s at %.1f m/s: %.1f cm a step let loose, %.1f cm held" % [id, speed, loose * 100, held * 100])
			check(held < 0.035 and held <= loose + 0.004, "%s feet stay where they are put at %.1f m/s" % [id, speed])
	var turning_loose: float = await walk("human", 0.0, 1.6, false)
	var turning: float = await walk("human", 0.0, 1.6, true)
	print("turning on the spot: %.1f cm a second let loose, %.1f cm held" % [turning_loose * 100, turning * 100])
	check(turning < turning_loose * 0.6, "somebody turning on the spot steps round")
	for id: String in ["human", "wolf"]:
		await alive(id)
	print("STEPS PASSED" if bad == 0 else "STEPS FAILED: %d" % bad)
	get_tree().leave(1 if bad else 0)

## The head turns a corner before the hips, and a run is heard in the breath for a while.
func alive(id: String) -> void:
	var a := Avatar.new()
	add_child(a)
	a.wear(CharacterLook.of(id))
	a.figure().finish()
	var poise: Poise = a.figure().poise
	var skeleton := poise.get_skeleton()
	var yaw := func(bone: String) -> float:  # seen from outside: modifiers undo themselves after each frame
		var turned: Basis = (a.figure().villager.socket(bone) as Node3D).global_basis.orthonormalized() * skeleton.get_bone_global_rest(skeleton.find_bone(bone)).basis.inverse()
		return atan2(turned.z.x, turned.z.z)
	yaw.call("head")
	yaw.call("pelvis")
	var looks: Array[float] = []
	for turn: float in [0.0, 2.4]:
		var sum := 0.0
		for f in 180:
			a.rotation.y += turn / 60.0
			a.position -= a.global_basis.z * 2.6 / 60.0
			a.animate(1.0 / 60.0, 2.6, false)
			await get_tree().process_frame
			if f >= 60:  # over whole strides, since the hips swing
				sum += wrapf(yaw.call("head") - yaw.call("pelvis"), -PI, PI) / 120.0
		looks.append(sum)
	var ahead := looks[1] - looks[0]
	check(ahead > 0.06 and ahead < 0.6, "%s looks %.0f degrees into a turn" % [id, rad_to_deg(ahead)])
	for f in 480:
		a.animate(1.0 / 60.0, 6.0, false)
	var tired := poise.effort()
	for f in 900:
		a.animate(1.0 / 60.0, 0.0, false)
	check(tired > 0.6 and poise.effort() < 0.1, "%s is out of breath after a run (%.2f) and gets it back" % [id, tired])
	a.queue_free()

## Metres a loaded foot travels while loaded, per step (or per second on the spot).
func walk(id: String, speed: float, turn: float, held: bool) -> float:
	var a := Avatar.new()
	add_child(a)
	a.wear(CharacterLook.of(id))
	a.figure().finish()
	var feet: FootPlant = a.figure().villager.feet
	var balls := [a.figure().villager.socket("ball_l"), a.figure().villager.socket("ball_r")]
	var tall := feet.get_skeleton().global_basis.get_scale().y
	var slid := 0.0
	var steps := 0
	var was := [Vector3.INF, Vector3.INF]
	var delta := 1.0 / 60.0
	for f in 240:
		a.position.z -= speed * delta
		a.rotation.y += turn * delta
		if not held:
			feet._was = Vector3.INF
			feet.pace = 99.0
		a.animate(delta, speed, false)
		if not held:
			feet.pace = 99.0
		await get_tree().process_frame
		if f < 60:
			continue
		for i in 2:
			var at: Vector3 = (balls[i] as Node3D).global_position
			var down: bool = at.y - float(feet._legs[i].sole) * tall < 0.02
			if down and (was[i] as Vector3).is_finite():
				slid += Vector2(at.x - was[i].x, at.z - was[i].z).length()
			elif down:
				steps += 1
			was[i] = at if down else Vector3.INF
	a.queue_free()
	return slid / 3.0 if speed == 0.0 else slid / maxi(steps, 1)
