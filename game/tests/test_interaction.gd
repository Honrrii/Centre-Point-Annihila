# godot --headless --script tests/run.gd -- interaction
# Interactable cooldown runs on game time: it counts physics ticks, so the
# same number of ticks gives the same result at any frame rate, while paused
# time doesn't count, slow motion stretches it, and a hitch can't skip it.
# Run it with --fixed-fps 60 too (CI does): the old wall-clock cooldown
# failed there.
extends Node

var failures := 0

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
	var tick := 1.0 / Engine.physics_ticks_per_second
	var thing := Interactable.new()
	thing.cooldown = 0.4
	add_child(thing)
	var uses := [0]
	thing.interacted.connect(func(_by): uses[0] += 1)
	var cd_ticks := ceili(thing.cooldown / tick)  # 24 at 60 ticks per second

	print("Cooldown in game time")
	check(thing.interact(null) and uses[0] == 1, "first use works")
	check(not thing.interact(null) and uses[0] == 1, "an immediate second use is refused")
	await ticks(cd_ticks - 3)
	check(not thing.can_interact(), "still cooling down %d ticks later" % (cd_ticks - 3))
	await ticks(4)
	check(thing.can_interact(), "ready again after %.2f s of ticks" % ((cd_ticks + 1) * tick))

	print("A hitch doesn't skip it")
	thing.interact(null)
	OS.delay_msec(int(thing.cooldown * 1000.0) + 200)  # a 0.6 s stall on the main thread
	await ticks(1)
	check(not thing.can_interact(), "one slow frame isn't the whole cooldown")

	print("Pause freezes it")
	await ticks(cd_ticks + 1)
	thing.interact(null)
	get_tree().paused = true
	for i in cd_ticks * 2:
		await get_tree().process_frame
	var still_cooling := not thing.can_interact()
	get_tree().paused = false
	check(still_cooling, "no cooldown passes while paused")

	print("Slow motion stretches it")
	await ticks(cd_ticks + 1)
	Engine.time_scale = 0.25
	thing.interact(null)
	await ticks(cd_ticks + 2)
	check(not thing.can_interact(), "at quarter speed, %d ticks is only a quarter of it" % (cd_ticks + 2))
	await ticks(cd_ticks * 3 + 2)
	check(thing.can_interact(), "ready after four times as many ticks")
	Engine.time_scale = 1.0

	print("Disabled stays disabled")
	await ticks(cd_ticks + 1)
	thing.enabled = false
	check(not thing.interact(null), "disabled refuses even when cooled down")

	print("PASS interaction" if failures == 0 else "FAILED %d check(s)" % failures)
	get_tree().leave(1 if failures else 0)
