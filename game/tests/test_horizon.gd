# godot --headless --fixed-fps 60 --script tests/run.gd -- horizon
# The First Horizon: every land is complete, changing lands is safe however it is
# asked for, the camera never finds an edge, and the ground is where feet expect it.
extends Node

const SCENE := "res://world/first_horizon/first_horizon.tscn"
var failures := 0
var horizon: FirstHorizon


func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Pictures load in real time, whatever the frame rate.
func arrived(id: String, seconds := 20.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if horizon._going_to == null and horizon.current_id == id:
			return true
		await get_tree().process_frame
	return false


func _ready() -> void:
	horizon = (load(SCENE) as PackedScene).instantiate()
	add_child(horizon)
	var camera := Camera3D.new()
	add_child(camera)
	horizon.view_camera = camera
	await frames(3)

	print("Lands")
	var lands := horizon.landscapes()
	check(lands.size() >= 22, "%d lands found" % lands.size())
	check(horizon.current_id == FirstHorizon.FIRST, "opens on Greater Bellhaven")
	var ids := {}
	for land in lands:
		ids[land.id] = true
		var gaps: Array = ["picture", "sky", "motion", "maps"].filter(func(f: String) -> bool: return land.file(f) == "")
		var silent := land.ambience.keys().filter(func(s: String) -> bool: return not HorizonSound.LOOPS.has(s) or not ResourceLoader.exists(HorizonSound.LOOPS[s]))
		var strange := land.air.keys().filter(func(k: String) -> bool: return not HorizonAir.KINDS.has(k))
		check(gaps.is_empty() and silent.is_empty() and strange.is_empty() and land.title != "" and land.ambience.size() > 0,
			"%s is complete %s" % [land.id, gaps + silent + strange if gaps or silent or strange else ""])
	check(ids.size() == lands.size(), "every id is its own")
	check(lands.filter(func(l: HorizonLandscape) -> bool: return l.name_is_canon).map(func(l: HorizonLandscape) -> String: return l.id) == ["greater_bellhaven"],
		"only Greater Bellhaven claims a canon name")

	var underfoot := 0
	for kind: String in cliff_data().plants:
		for p: Array in cliff_data().plants[kind]:
			if absf(p[0]) < 1.0 and p[2] > -0.5 and p[2] < 2.0:
				underfoot += 1
	check(underfoot == 0, "nothing grows where feet and tails are looked at")

	print("Changing lands")
	var heard := []
	horizon.landscape_changed.connect(func(id: String) -> void: heard.append("changed " + id))
	horizon.transition_finished.connect(func(id: String) -> void: heard.append("finished " + id))
	horizon.landscape_chosen.connect(func(id: String) -> void: heard.append("chosen " + id))
	horizon.show_landscape("golden_plains", 0.5)
	check(heard == ["chosen golden_plains"], "a label can answer at once")
	check(await arrived("golden_plains"), "a slow change arrives")
	check(heard == ["chosen golden_plains", "changed golden_plains", "finished golden_plains"], "and says so once each: %s" % str(heard))
	horizon.show_landscape("crystal_caverns", 0.0)
	check(horizon.current_id == "crystal_caverns", "a change without time is immediate")
	horizon.next()
	await frames(4)
	horizon.next()
	horizon.previous()
	horizon.next()
	horizon.show_landscape("undersea_city", 0.3)
	check(await arrived("undersea_city"), "impatient clicking ends on the last wish")
	horizon.show_landscape("undersea_city", 0.3)
	check(horizon._going_to == null, "asking for the land in view changes nothing")
	for i in lands.size():
		horizon.next()
		while horizon._going_to:
			horizon._seconds = 0.05
			await get_tree().process_frame
	check(horizon.current_id == "undersea_city", "next goes all the way round")
	horizon.show_landscape("no_such_place", 0.0)
	check(horizon.current_id == lands[0].id, "an unknown land falls back to the first")
	horizon.auto_seconds = 0.2
	horizon.auto_cycle = true
	await frames(40)
	horizon.auto_cycle = false
	check(horizon._going_to != null or horizon.current_id != lands[0].id, "the slow tour moves by itself")
	while horizon._going_to:
		horizon._seconds = 0.05
		await get_tree().process_frame
	var here := horizon.current_id
	await frames(60)
	check(horizon.current_id == here and horizon._going_to == null, "and stays put when it is off")

	print("A picture alone, layers, a built place")
	var bare := HorizonLandscape.new()
	bare.title = "Bare"
	bare.id = "bare"
	horizon.backdrop._dress(horizon.backdrop._present, bare, {"picture": load(lands[0].file("picture")), "sky": null, "motion": null, "maps": null})
	check(horizon.backdrop._present.material_override.get_shader_parameter("bare") == true, "a land with only its picture is shown whole")
	var layer := HorizonLayer.new()
	layer.texture = load(lands[0].file("sky"))
	layer.drift = 0.01
	bare.layers = [layer, HorizonLayer.new()]
	horizon.backdrop._show_layers(horizon.backdrop._present, bare, 1.0)
	check(horizon.backdrop._present.get_child_count() == 1, "painted layers are added and empty ones skipped")
	horizon.show_landscape(lands[5].id, 0.0)
	check(horizon.backdrop._present.get_child_count() == 0, "and go with their land")

	print("Camera")
	var worst := -99.0
	var inside := true
	for land in lands:
		horizon.show_landscape(land.id, 0.0)
		for fov in [22.0, 30.0, 40.0]:
			for x in [-3.0, 0.0, 3.0]:
				for aim in [-9.0, -2.0, 0.0, 2.0, 9.0]:
					var view := horizon.clamp_view(Vector3(x, 1.4, 5.0), Vector3(aim, 1.0, 0.0), fov)
					var ahead := -view.basis.z
					var yaw := rad_to_deg(atan2(ahead.x, -ahead.z)) + land.facing_degrees
					worst = maxf(worst, absf(yaw) + horizon._half_width(fov) - land.arc_degrees * 0.5)
					inside = inside and FirstHorizon.CAMERA_BOX.grow(0.001).has_point(view.origin)
	check(worst < 0.0, "no allowed view reaches a picture's edge (%.1f degrees to spare)" % -worst)
	check(inside, "the camera stays in its box")
	check(horizon.max_yaw(30.0) > 5.0, "a portrait can still turn %.0f degrees" % horizon.max_yaw(30.0))
	var odd := horizon.clamp_view(Vector3(0, 1, 2), Vector3(0, 1, 2), 30.0)
	check(odd.is_finite(), "looking at itself gives a usable view")

	print("Ground")
	var level := 0.0
	var gap := 0.0
	await get_tree().physics_frame
	var space := horizon.get_world_3d().direct_space_state
	for i in 40:
		var at := Vector2.from_angle(i * 0.7) * (0.95 * i / 40.0)
		var height := horizon.ground_height(at.x, at.y)
		level = maxf(level, absf(height))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 1, at.y), Vector3(at.x, -1, at.y)))
		gap = maxf(gap, absf(hit.position.y - height) if hit else 9.0)
	check(level < 0.02, "level within a metre of the stand (%.3f m)" % level)
	check(gap < 0.02, "the ground the feet are told of is the ground there is (%.3f m)" % gap)

	print("Settings")
	for i in FirstHorizon.LEVELS.size():
		horizon.set_quality(i)
		await frames(1)
	check(FirstHorizon.LEVELS.size() == Quality.LEVELS.size(), "as many graphics levels as Bellhaven")
	horizon.neutral_light = 1.0
	check(horizon._key.light_color.is_equal_approx(Color.WHITE), "neutral light is white")
	horizon.neutral_light = 0.0
	horizon.reduced_motion = true
	var before := horizon._clock
	await frames(20)
	check(horizon.backdrop.still and horizon.cliff.calm and horizon._clock - before < 0.15, "reduced motion calms everything")
	horizon.set_focus(1.1, 0.7)
	horizon.set_focus(4.0, 0.0)
	check(not horizon._lens.dof_blur_far_enabled, "no blur when none is asked for")
	# untone.png undoes exactly this tone curve; docs/first-horizon.md says how to remake it.
	var env := horizon._env
	check([env.tonemap_mode, snappedf(env.tonemap_exposure, 0.001), snappedf(env.adjustment_contrast, 0.001), snappedf(env.adjustment_saturation, 0.001)]
		== [Environment.TONE_MAPPER_AGX, 1.06, 1.04, 1.08], "the tone curve is the one the paintings were prepared for")

	print("Leaving")
	horizon.show_landscape(lands[3].id, 2.0)
	await frames(1)
	remove_child(horizon)
	horizon.free()
	var objects := []
	for i in 3:
		var again: FirstHorizon = (load(SCENE) as PackedScene).instantiate()
		add_child(again)
		await frames(5)
		again.free()
		await frames(5)
		objects.append(Performance.get_monitor(Performance.OBJECT_COUNT))
	check(objects[2] <= objects[1], "nothing is left behind: %s" % str(objects))

	print("PASS horizon" if failures == 0 else "FAILED %d check(s)" % failures)
	get_tree().leave(1 if failures else 0)


func cliff_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/first_horizon/cliff.json"))
