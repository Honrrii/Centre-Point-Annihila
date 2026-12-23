# godot --headless --script tests/run.gd -- villagers
# The people kit: every species, trade and activity builds and moves, within
# its triangle budget, and faces the way the game expects.
extends Node3D

const NEEDED := ["idle", "talk", "sit", "sit_talk", "work_hammer", "work_counter", "sweep", "fish", "carry", "carry_walk", "eat", "farm", "read", "walk", "run"]
const FULL := 25000  # the codex's ceiling for standard residents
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
	await _facing()
	await get_tree().process_frame
	print("villagers: ", "all passed" if failures == 0 else "%d failed" % failures)
	get_tree().quit(1 if failures else 0)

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
