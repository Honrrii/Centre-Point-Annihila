# godot --headless --script tests/run.gd -- villagers
# The people kit: every species, trade and activity builds and moves, within
# its triangle budget, and faces the way the game expects.
extends Node3D

const NEEDED := ["idle", "talk", "sit", "sit_talk", "work_hammer", "work_counter", "sweep", "fish", "carry", "carry_walk", "eat", "farm", "read", "walk", "run", "lean", "look_out", "stretch", "drink", "laugh", "argue", "point", "clap", "dance", "play_music",
	"sit_ground", "doze", "chop", "stack", "knead", "stir", "wash", "water_plants", "pick", "sew", "write", "count", "inspect", "wipe", "pet", "feed", "play_ground", "skip"]
const FULL := 25000  # the codex's ceiling for standard residents
const UNDEAD_FULL := 40000  # detailed characters may go to 40000
const FAR := 2500  # the codex allows 3000 for the very distant
var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL  ", what)

func _ready() -> void:
	var kit := PeopleKit.shared()
	check(kit != null, "people kit loads")
	for family in kit.clips:
		for id in NEEDED:
			check(kit.clips[family].has_animation(id), "%s has clip %s" % [family, id])
	var most := 0
	var most_far := 0
	var i := 0
	var times: Array[float] = []
	for species: String in VillagerCasting.SPECIES:
		for trade: String in VillagerCasting.TRADES:
			i += 1
			var r := VillagerCasting.varied(i, trade, species)
			var again := VillagerCasting.varied(i, trade, species)
			check(r.head == again.head and r.outfit == again.outfit and r.colors == again.colors, "same seed, same person")
			check(kit.builds.has(r.build) and kit.heads.has(r.head), "%s %s has a body and a head" % [species, trade])
			for id in r.outfit:
				check(kit.pieces.has(id), "garment %s exists" % id)
			var v := Villager.new()
			v.recipe = r
			var t := Time.get_ticks_usec()
			add_child(v)
			var on_main := Time.get_ticks_usec() - t
			v.finish()
			if i > VillagerCasting.TRADES.size():
				times.append(on_main / 1000.0)
			most = maxi(most, v.triangles(0))
			most_far = maxi(most_far, v.triangles(2))
			v.play(VillagerCasting.activity_for(trade))
			for f in 12:
				v.animate(1.0 / 60.0, 0.0)
			check(v.animation.current_animation.trim_suffix("_hands").trim_suffix("_both") == VillagerCasting.activity_for(trade), "%s works" % trade)
			for f in 12:
				v.animate(1.0 / 60.0, 1.3)
			check(v.animation.current_animation in ["walk", "carry_walk"], "%s walks" % trade)
			v.queue_free()
	print("most triangles: %d near, %d far; %d people" % [most, most_far, i])
	check(most <= FULL, "%d triangles up close" % most)
	check(most_far <= FAR, "%d triangles far away" % most_far)
	times.sort()
	print("adding one to the scene: median %.1f ms on the main thread, worst %.1f" % [times[times.size() / 2], times[-1]])
	_faces()
	await _facing()
	await _closer()
	await _routines()
	_tools_and_hats()
	await _ground()
	_named()
	_undead()
	await get_tree().process_frame
	print("villagers: ", "all passed" if failures == 0 else "%d failed" % failures)
	get_tree().leave(1 if failures else 0)

func _facing() -> void:
	var v := Villager.new()
	v.recipe = VillagerCasting.varied(3, "merchant")
	add_child(v)
	await v.built
	check(v.is_built, "builds by itself on a worker thread")
	v.face_toward(Vector3(5, 0, 0))
	check((-v.global_basis.z).normalized().dot(Vector3.RIGHT) > 0.99, "face_toward turns -Z to the point")
	# The nose is on the -Z side of the head joint.
	var head := v.skeleton.get_bone_global_rest(v.skeleton.find_bone("head")).origin
	var eye := v.skeleton.get_bone_global_rest(v.skeleton.find_bone("lid_l")).origin
	check(eye.z < head.z, "eyes sit on the -Z side")
	v.animate(0.1)
	v.animate(0.1)
	var foot := v.skeleton.get_bone_global_pose(v.skeleton.find_bone("foot_l")).origin.y
	check(foot > 0.03 and foot < 0.2, "feet near the ground (%.2f)" % foot)
	var hand := v.socket("hand_r")
	check(hand.get_parent() == v.skeleton, "hand socket")
	v.set_detail(2)
	check(not v.body.visible, "far detail swaps the mesh")
	v.set_detail(0)
	check(v.body.visible, "and back")
	v.queue_free()

## Somebody one stands beside is drawn more finely, within a budget, and only for as long.
func _closer() -> void:
	var most := 0
	var worst := 0.0
	var took: Array[float] = []
	for species: String in VillagerCasting.SPECIES:
		var v := Villager.new()
		v.recipe = VillagerCasting.varied(11, "resident", species)
		add_child(v)
		v.finish()
		var plain := v.triangles(0)
		v.set_detail(-1)
		for i in 600:
			if v._closing < 0 or WorkerThreadPool.is_task_completed(v._closing):
				break
			await get_tree().process_frame
		if v._closing >= 0:
			var from := Time.get_ticks_usec()
			v._come_close()
			took.append((Time.get_ticks_usec() - from) / 1000.0)
		if v._close:
			var n: int = v._close.mesh.surface_get_array_index_len(0) / 3
			most = maxi(most, n)
			check(n > plain and not v.body.visible, "%s gains detail up close" % species)
			v.set_detail(0)
			check(v._close != null, "%s keeps it a step further away" % species)
		else:
			check(v.body.visible, "%s stays as it is" % species)
		v.set_detail(1)
		check(v._close == null and v.body.visible, "%s lets go of it again" % species)
		v.free()
	took.sort()
	check(most <= Villager.CLOSE_BUDGET, "%d triangles for somebody close" % most)
	print("closer: at most %d triangles; shown in %.1f ms (median), %.1f at worst, for %d peoples" % [most, took[took.size() / 2], took[-1], took.size()])

func _points(v: Villager) -> PackedVector3Array:
	v.finish()
	return (v.body.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func _furthest(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var most := 0.0
	for i in a.size():
		most = maxf(most, a[i].distance_squared_to(b[i]))
	return sqrt(most)

## Every slider of every head does something one can see, and lets go of it again.
func _faces() -> void:
	var step: Array[float] = []
	var sliders := 0
	for species: String in VillagerCasting.SPECIES:
		var v := _build(VillagerCasting.varied(5, "resident", species))
		var plain := _points(v)
		var triangles := v.triangles(0)
		check(v.shape_ids().size() >= 7, "%s has %d sliders" % [species, v.shape_ids().size()])
		for id in v.shape_ids():
			sliders += 1
			var moved: Array[PackedVector3Array] = []
			for value: float in [1.0, -1.0]:
				var t := Time.get_ticks_usec()
				v.set_shape(id, value)
				v.finish()
				step.append((Time.get_ticks_usec() - t) / 1000.0)
				moved.append(_points(v))
				var far := _furthest(plain, moved[-1])
				var hair_only := id in ["ruff", "crest", "horn_length", "horn_spread", "horn_curve", "antler_branches", "ear_size", "ear_turn", "ear_shape", "whisker_length", "lure_length", "fin_size", "cap_width", "cap_height"]
				check(far > 0.002 and far < (0.35 if hair_only else 0.06), "%s %s at %d moves the head %.1f mm" % [species, id, value, far * 1000.0])
			check(_furthest(moved[0], moved[1]) > 0.004, "%s %s: its ends differ" % [species, id])
			v.set_shape(id, 0.0)
		check(_furthest(plain, _points(v)) < 0.0001, "%s: all sliders at 0 is the head as modelled" % species)
		check(v.triangles(0) == triangles, "%s keeps its triangles" % species)
		var all := {}
		for id in v.shape_ids():
			all[id] = 1.0 if hash(id) % 2 else -1.0
		v.set_shapes(all)
		var worn := _points(v)
		v.set_decay(0.7)
		v.finish()
		check(species in ["mushroom", "construct"] or v.triangles(0) > triangles, "%s has bones under a changed face" % species)
		v.set_decay(0.0)
		v.set_shapes(all)
		check(_furthest(worn, _points(v)) < 0.0001, "%s keeps its face through undeath" % species)
		for id in v.mark_ids():
			v.set_mark(id, 1.0)
		check(v.mark_ids().is_empty() or v.body.get_instance_shader_parameter("marks_on").z > 0.0, "%s carries marks" % species)
		var other := VillagerCasting.varied(5, "resident", species)
		other.shapes = v.recipe.shapes.duplicate()
		v.change(other)
		check(_furthest(worn, _points(v)) < 0.0001, "%s keeps its face in other clothes" % species)
		v.queue_free()
	# a ring round the iris travels in alphas nothing else uses
	var ringed := VillagerCasting.varied(5, "resident", "elf")
	var spare := func(v: Villager) -> int:
		var custom: PackedByteArray = v.body.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
		var low := 0
		for i in range(3, custom.size(), 4):
			low += int(custom[i] < 250)
		return low
	var plain_eyes := _build(ringed)
	ringed = ringed.duplicate()
	ringed.iris_ring = Color(0.8, 0.5, 0.1)
	var ringed_eyes := _build(ringed)
	check(spare.call(plain_eyes) == 0 and spare.call(ringed_eyes) > 50, "an iris ring is drawn in the eyes and nowhere without one")
	plain_eyes.queue_free()
	ringed_eyes.queue_free()
	for id: String in PeopleKit.shared().builds:  # bare arms are arms: no strip of leg among them
		var build: Dictionary = PeopleKit.shape("builds", id)
		var low := 10.0
		for p: Vector3 in build.pieces.arms[0][0]:
			low = minf(low, p.y)
		check(low > 0.35 * float(build.height), "%s: arms end above the knee (%.2f m)" % [id, low])
	step.sort()
	print("%d sliders; one step is drawn in %.1f ms (median), %.1f at worst" % [sliders, step[step.size() / 2], step[-1]])

func _build(r: VillagerRecipe) -> Villager:
	var v := Villager.new()
	v.recipe = r
	add_child(v)
	v.finish()
	return v

## People keep busy, stay near their spot, and never walk into walls or off the edge.
func _routines() -> void:
	var world := Node3D.new()
	add_child(world)
	for part in [[Vector3(14, 1, 14), Vector3(0, -0.5, 0)], [Vector3(14, 3, 0.4), Vector3(0, 1.5, 1.6)]]:  # a floor, and a wall behind
		var solid := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = part[0]
		solid.add_child(shape)
		solid.position = part[1]
		world.add_child(solid)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var known: PackedStringArray = PeopleKit.shared().clips["humanoid"].get_animation_list()
	for row: Array in VillagerRoutine.JOBS:
		for beat: String in row[1]:
			check(known.has(beat.trim_prefix("@")), "job beat %s has a clip" % beat)
	for id: String in VillagerRoutine.SETS:
		check(PeopleKit.shared().pieces.has("prop_" + str(VillagerRoutine.SETS[id])), "%s has something to work on" % id)
	var walked := 0
	var cases := [["baker", 41, "work_counter"], ["forester", 35, "idle"], ["dock porter", 38, "carry"], ["student", 9, "idle"], ["cabbage farmer", 52, "farm"], ["inn musician", 27, "talk"], ["seamstress", 66, "sit"], ["guild clerk", 47, "idle"]]
	for i in cases.size():
		var c: Array = cases[i]
		var v := Villager.new()
		v.recipe = VillagerCasting.varied(300 + i, "resident", ["human", "bear", "dwarf", "otter"][i % 4])
		world.add_child(v)
		v.finish()
		var life := VillagerRoutine.new(v, c[0], c[1], 40 + i)
		life.settle(c[2], Vector3.ZERO, 0.0)
		var seen := {}
		var far := 0.0
		var wall := -INF
		var steps := 0
		for f in 5400:  # three minutes
			life.step(1.0 / 30.0)
			seen[life.doing] = true
			far = maxf(far, life.offset.length())
			wall = maxf(wall, life.offset.z)
			steps += int(life.speed > 0.0)
			check(absf(life.offset.y) < 0.1 or f % 100 != 0, "%s stays on the floor" % c[0])
		check(seen.size() >= 3, "%s does %d things: %s" % [c[0], seen.size(), ", ".join(PackedStringArray(seen.keys()))])
		check(far < 3.6 and wall < 1.2, "%s keeps to their area (%.1f m, %.1f m toward the wall)" % [c[0], far, wall])
		check(c[2] != "sit" or steps == 0, "%s stays seated" % c[0])
		walked += int(steps > 0)
		life.clear()
		v.queue_free()
	check(walked >= 5, "%d of %d people walk about" % [walked, cases.size()])
	world.queue_free()
	await get_tree().process_frame

func _tools_and_hats() -> void:
	var kit := PeopleKit.shared()
	for activity: String in Villager.TOOLS:
		check(kit.pieces.has("prop_" + Villager.TOOLS[activity]), "%s has its tool" % activity)
	for hat in ["straw", "baker", "bonnet", "cap", "headscarf"]:
		check(kit.pieces.has("hat_" + hat), "hat %s exists" % hat)

func _named() -> void:
	for id in ["orren", "nell", "iva", "jo", "mina"]:
		var r := load("res://npc/recipes/%s.tres" % id) as VillagerRecipe
		check(r != null, "%s has a recipe" % id)
		if r:
			var v := _build(r)
			check(v.triangles(0) > 5000 and v.triangles(0) <= FULL, "%s is built (%d triangles)" % [id, v.triangles(0)])
			v.queue_free()

## Every species can be taken through the six stages and back.
func _undead() -> void:
	var most := 0
	for species: String in VillagerCasting.SPECIES:
		var v := _build(VillagerCasting.varied(11, "farmer", species))
		var living := v.triangles(0)
		for stage: Dictionary in DecayProfile.STAGES:
			v.set_decay(stage.decay)
			v.finish()
			check(v.is_built, "%s stands at %s" % [species, stage.name])
		most = maxi(most, v.triangles(0))
		var fleshless: bool = v._head.kin in Villager.BONELESS
		check((v.triangles(0) > living) != fleshless, "%s has bones inside, or is of a kind without any" % species)
		v.set_decay(0.0)
		v.finish()
		# The bones stay in the mesh; the shader hides them while decay is 0.
		check(is_zero_approx(float(v.body.get_instance_shader_parameter("decay") if v.body.get_instance_shader_parameter("decay") != null else 0.0)), "%s comes back to life" % species)
		v.queue_free()
	print("most triangles undead: %d near" % most)
	check(most <= UNDEAD_FULL, "%d triangles for the largest undead" % most)

## One foot on a 16 cm step: that foot stands on it, the other reaches the floor.
func _ground() -> void:
	var step := StaticBody3D.new()
	for part in [[Vector3(0, -0.5, 50), Vector3(9, 1, 9)], [Vector3(-2.0, 0.08, 50), Vector3(4, 0.16, 4)]]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[1]
		shape.shape = box
		shape.position = part[0]
		step.add_child(shape)
	add_child(step)
	for species in ["human", "dwarf", "wolf", "deer", "bear"]:
		var v := _build(VillagerCasting.varied(5, "resident", species))
		var level := {}
		for y in [0.0, 0.16]:
			v.position = Vector3(20.0 if y == 0.0 else 0.0, y, 50)
			for f in 40:
				await get_tree().physics_frame
				v.animate(1.0 / 60.0)
			for side in ["l", "r"]:
				level[side + str(y)] = v.socket("foot_" + side).global_position.y
		# Bodies look along -Z, so their left is -X: the side with the step.
		check(absf(level["l0.16"] - 0.16 - level["l0.0"]) < 0.02, "%s left foot stands on the step (%.3f)" % [species, level["l0.16"] - level["l0.0"]])
		check(absf(level["r0.16"] - level["r0.0"]) < 0.03, "%s right foot reaches the floor (%.3f)" % [species, level["r0.16"] - level["r0.0"]])
		v.queue_free()
	step.queue_free()
