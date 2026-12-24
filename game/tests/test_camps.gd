# godot --headless --fixed-fps 60 --script tests/run.gd -- camps [part]
# Camps of hostile people: everything stands on the ground, nothing runs into
# anything, everybody has a place they can reach, and they live in it.
extends Node

var failures := 0
var level: Level
var region: GreaterBellhaven
var frontier: Frontier


func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var part := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "all"
	level = (load("res://world/bellhaven/market.tscn") as PackedScene).instantiate()
	add_child(level)
	await ticks(3)
	region = level.get_node("Region")
	frontier = level.get_node("Frontier")
	frontier.set_physics_process(false)
	Game.clock_running = false
	level.player.input_enabled = false
	if part in ["all", "ground"]:
		await ground()
	if part in ["all", "life"]:
		await life()
	print("PASS" if failures == 0 else "FAIL: %d" % failures)
	get_tree().leave(mini(failures, 1))


func ground() -> void:
	for den in frontier.dens:
		if not den.row.has("camp"):
			continue
		print(den.row.id)
		var at := Vector3(den.row.x, region.height(den.row.x, den.row.z) + 60.0, den.row.z)
		region.settle(at)
		await ticks(4)
		var t := Time.get_ticks_usec()
		den._furnish()
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		await ticks(3)
		var plan: Dictionary = den.camp.plan
		check(den.camp.left_out.is_empty(), "all %d pieces found room, in %.0f ms %s" % [plan.pieces.size(), ms, den.camp.left_out])
		var near := get_tree().get_nodes_in_group(Placement.GROUP).filter(func(n: Node) -> bool: return den.is_ancestor_of(n))
		var things: Array = []
		for n: MeshInstance3D in near:
			var thing := PlacementCheck.of_node(n)
			thing.name = String(n.name)
			things.append(thing)
		var troubles := PlacementCheck.look(region, things)
		check(troubles.is_empty(), "%d things stand well%s" % [near.size(), "".join(troubles.map(func(w: PlacementCheck.Trouble) -> String: return "\n        " + w.words()))])
		var inside := []
		for n: Node3D in near:
			var seat_of := Placement.Box.of((n as MeshInstance3D).mesh, n.global_transform)
			seat_of.at.y += 0.25
			var own: Array[RID] = []
			for b in den.find_children("*", "StaticBody3D", true, false):
				own.append((b as StaticBody3D).get_rid())
			var hit := Placement.hits(level.get_world_3d(), seat_of, own)
			if hit:
				inside.append("%s in %s" % [n.name, hit.get_parent().name + "/" + hit.name])
		var through := []
		for kind: String in region.bank.flora:
			if RegionGrowth.TREES.has(kind) or kind in RegionGrowth.ROCKS or kind in RegionGrowth.LANDMARKS:
				continue
			var cell := Vector2i(floori(at.x / 32.0), floori(at.z / 32.0))
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var b: PackedFloat32Array = region.bank.flora[kind].get(cell + Vector2i(dx, dz), PackedFloat32Array())
					for i in range(0, b.size(), 16):
						for n: Node3D in near:
							if Vector2(b[i + 3] - n.global_position.x, b[i + 11] - n.global_position.z).length() < 1.0:
								through.append("%s through %s" % [kind, n.name])
		check(through.is_empty(), "no bush grows through it %s" % [through])
		check(inside.is_empty(), "and nothing of it is in what stood there before %s" % [inside])
		check(den.camp.posts.size() >= (den.row.who as Array).size(), "%d places for %d people" % [den.camp.posts.size(), den.row.who.size()])
		for p in den.camp.posts:
			var why := PlacementCheck.spawn(region, p.at)
			if why:
				check(false, "%s at %s: %s" % [p.doing, p.at, why])


## A few minutes of a quiet day: nobody stuck, off the ground or in a wall.
func life() -> void:
	for id: String in ["road_ruin", "ruin_camp", "hunters_rest"]:
		print("a day at ", id)
		var den := frontier.den(id)
		var away := Vector3(den.row.x + 60.0, 0, den.row.z + 20.0)
		away.y = region.height(away.x, away.z) + 0.1
		level.player.global_position = Vector3(away.x, 400.0, away.z)
		level.player.process_mode = Node.PROCESS_MODE_DISABLED
		region.settle(Vector3(den.row.x, region.height(den.row.x, den.row.z), den.row.z))
		await ticks(4)
		den.wake()
		var out := {}
		var visited := {}
		var off := 0.0
		var stuck := {}
		var last := {}
		for i in 60 * 100:
			await get_tree().physics_frame
			if i % 30:
				continue
			for f in den.alive():
				var p := f.global_position
				off = maxf(off, absf(p.y - region.height(p.x, p.z)))
				for k in den.camp.posts.size():
					if p.distance_to(den.camp.posts[k].at) < 0.9:
						visited.get_or_add(f.name, {})[k] = true
				if f.mind._goal != Vector3.INF and last.get(f, Vector3.INF).distance_to(p) < 0.05:
					stuck[f] = stuck.get(f, 0) + 1
				else:
					stuck[f] = 0
				if stuck[f] > 16:
					out["%s stuck at %s going to %s" % [f.name, p, f.mind._goal]] = true
				last[f] = p
		check(out.is_empty(), "nobody gets stuck %s" % [out.keys()])
		check(off < 0.5, "nobody leaves the ground (%.2f m at most)" % off)
		check(visited.size() == den.alive().size(), "everybody was at a post: %s" % [visited])
		den.sleep()
