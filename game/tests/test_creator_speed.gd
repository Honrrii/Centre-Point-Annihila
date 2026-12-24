# godot --script tests/run.gd -- creator_speed [rounds]
# How long the creator takes to answer, and whether memory settles. Times without
# a renderer leave out drawing; run it with one for frame times.
extends Node


func _ready() -> void:
	var rounds := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 5
	var room := FittingRoom.new()
	add_child(room)
	var swap := {}
	var memory := []
	for r in rounds:
		for id in SpeciesLibrary.playable():
			var l := dressed(id)
			var worst := 0.0
			room.show_look(l)
			var last := Time.get_ticks_usec()
			while not room.is_settled() or room.avatar.look.species != id:
				await get_tree().process_frame
				worst = maxf(worst, (Time.get_ticks_usec() - last) / 1000.0)
				last = Time.get_ticks_usec()
			if not swap.has(id):
				swap[id] = [room.last_swap_ms, 0.0, 0.0]  # first time reads from disk
			swap[id][1] = maxf(swap[id][1], room.last_swap_ms if r else 0.0)
			swap[id][2] = maxf(swap[id][2], worst if r else 0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		memory.append([snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1)])
	print("| People | First time (ms) | After that, slowest (ms) | Longest frame meanwhile (ms) |\n|---|---|---|---|")
	for id: String in swap:
		print("| %s | %.0f | %.0f | %.1f |" % [id, swap[id][0], swap[id][1], swap[id][2]])
	print("After each round of all peoples [static MB, objects, orphans, video MB]: ", memory)
	print("| Change | Median (ms) | Slowest (ms) |\n|---|---|---|")
	room.show_look(dressed("human"))
	room.finish()
	for id: String in ["height", "fat", "shoulders", "decay", "skin_color", "hair", "wear_over", "face"]:
		var c := SpeciesLibrary.species("human").control(id, "kit")
		var times := []
		for i in 24:
			var l := room.avatar.look.copy()
			l.set_value(id, c.options[i % c.options.size()].id if c.kind == "choice" else (c.swatches[i % c.swatches.size()] if c.kind == "color" else lerpf(c.get("min", -1.0), c.get("max", 1.0), i / 23.0)))
			var began := Time.get_ticks_usec()
			room.show_look(l)
			while not room.is_settled():
				await get_tree().process_frame
			times.append((Time.get_ticks_usec() - began) / 1000.0)
		times.sort()
		print("| %s | %.1f | %.1f |" % [c.name, times[12], times[-1]])
	var settled: bool = memory.size() < 3 or absf(memory[-1][0] - memory[1][0]) < 12.0 and memory[-1][1] <= memory[1][1] + 20
	print("ok" if settled else "FAIL memory grows")
	get_tree().leave(0 if settled else 1)


func dressed(species: String) -> CharacterLook:
	var l := CharacterLook.of(species)
	var p: Dictionary = SpeciesLibrary.species(species).presets()[-1]
	for id: String in p.values:
		l.set_value(id, p.values[id])
	return l
