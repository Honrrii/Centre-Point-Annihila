# godot --headless --script tests/run.gd -- leaks
# Repeats the realm jump and the harbor stream several times and checks that
# the engine's object count comes back to the same number each cycle. A count
# that climbs every cycle is a leak even if it is small (the old sub-thread
# loading added 4 objects per realm jump). CI also fails any test whose log
# says ObjectDB instances were leaked at exit.
extends Node

const CYCLES := 4
var failures := 0

func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func objects() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_COUNT))

func _ready() -> void:
	var market: Node3D = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	Game.clock_running = false
	var player: PlayerController = market.player
	var streamer: RegionStreamer = market.get_node("HarborStreamer")
	# The first line of village chatter, a few seconds in, creates its font objects
	# once. Have it happen before counting, not somewhere in the middle.
	market.get_node("Neighbors").say("Counting")
	await frames(10)
	while streamer.state != RegionStreamer.State.LOADED:
		await get_tree().process_frame

	# Greater Bellhaven keeps loading what is in view for a while; count once it is done.
	var region := market.get_node_or_null("Region") as GreaterBellhaven
	if region:
		for spot: Vector3 in [Vector3(-50, 7, 8), Vector3(5, 0, -36), player.global_position]:
			region.settle(spot)
			while not region.settled():
				region.settle(spot)
				await get_tree().process_frame

	print("Realm jump and return, %d times" % CYCLES)
	var counts: Array[int] = []
	for k in CYCLES:
		Realms.jump(Level.REALM_TEST)
		while Realms.busy or get_tree().current_scene == market:
			await get_tree().process_frame
		Realms.back()
		while Realms.busy or get_tree().current_scene != market:
			await get_tree().process_frame
		await frames(5)
		counts.append(objects())
	print("       objects after each cycle: ", counts)
	check(settles(counts), "objects do not pile up after the first cycle (%s)" % [counts])

	# The region hands bodies and near models back and forth as the player moves;
	# test_greater.gd counts those. This is about the harbor alone.
	if region:
		region.process_mode = Node.PROCESS_MODE_DISABLED
	print("Harbor stream out and in, %d times" % CYCLES)
	counts.clear()
	for k in CYCLES:
		player.global_position = Vector3(-50, 7, 8)
		while streamer.state != RegionStreamer.State.UNLOADED:
			await get_tree().process_frame
		await frames(3)
		player.global_position = Vector3(5, 0, -36)
		while streamer.state != RegionStreamer.State.LOADED:
			await get_tree().process_frame
		await frames(3)
		counts.append(objects())
	print("       objects after each cycle: ", counts)
	check(settles(counts), "objects do not pile up after the first cycle (%s)" % [counts])

	print("PASS leaks" if failures == 0 else "FAILED %d check(s)" % failures)
	get_tree().leave(1 if failures else 0)


## A leak adds objects on every cycle and never gives them back. A townsperson
## changing to a finer or plainer body meanwhile moves the count a little either
## way, so the count only has to come back to where it was, or below.
func settles(counts: Array[int]) -> bool:
	return mini(counts[2], counts[3]) <= counts[1]
