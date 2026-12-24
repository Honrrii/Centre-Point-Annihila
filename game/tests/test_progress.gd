# godot --headless --script tests/run.gd -- progress
# Experience, levels and skill points: each source pays once, harder and longer
# pays more, points come only from levels, spending is all or nothing, and the
# record survives being written, read back and damaged.
extends Node

var failures := 0


func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)


func fresh() -> void:
	Progress.xp = 0
	Progress.done.clear()
	Progress.spent.clear()


func _ready() -> void:
	check(Progress.save_path == "", "tests never touch the player's record")
	fresh()
	check(Progress.level() == 1 and Progress.points_left() == 0, "starts at level 1 with nothing to spend")
	var levels := [0]
	var count := func(_l: int, _p: int) -> void: levels[0] += 1
	Progress.levelled.connect(count)
	var paid := Progress.award(&"brass_thread")
	check(paid == 40 and Progress.xp == 40, "the brass thread pays 40")
	check(Progress.award(&"brass_thread") == 0 and Progress.xp == 40, "and pays nothing the second time")
	check(Progress.worth(&"yard_bout_1") < Progress.worth(&"yard_bout_2") and Progress.worth(&"yard_bout_2") < Progress.worth(&"yard_bout_3"), "harder bouts are worth more")
	check(Progress.worth(&"lake_that_sings") > Progress.worth(&"yard_bout_3"), "a long mission is worth more than a bout")
	for id: StringName in Progress.SOURCES:
		Progress.award(id)
	var total := 0
	for id: StringName in Progress.SOURCES:
		total += Progress.worth(id)
	check(Progress.xp == total, "everything together pays %d" % total)
	check(levels[0] >= 1 and Progress.level() == Progress.level_for(total), "which is level %d" % Progress.level())
	check(Progress.points_left() == (Progress.level() - 1) * Progress.POINTS_PER_LEVEL, "%d points, from levels alone" % Progress.points_left())
	# Level boundaries.
	check(Progress.level_for(59) == 1 and Progress.level_for(60) == 2 and Progress.level_for(149) == 2 and Progress.level_for(150) == 3, "levels turn exactly where they should")
	# Spending.
	var had := Progress.points_left()
	check(not Progress.invest({&"vitality": had + 1}), "cannot spend more than there is")
	check(not Progress.invest({&"stamina": -1, &"vitality": 1}), "cannot take points out by the back door")
	check(not Progress.invest({&"flying": 1}), "cannot learn what does not exist")
	check(not Progress.invest({&"longsword": 1}), "and no point can go into a weapon")
	check(Progress.points_left() == had, "and a refused plan spends nothing")
	check(Progress.invest({&"stamina": 2, &"vitality": 1}) and Progress.points_left() == had - 3, "a good plan is spent whole")
	check(Progress.damage_factor(&"longsword") == 1.0, "and makes no weapon hit harder")
	# The record.
	var kept := JSON.parse_string(JSON.stringify(Progress.to_dict())) as Dictionary
	fresh()
	check(Progress.from_dict(kept) and Progress.xp == total and Progress.points_in(&"stamina") == 2 and Progress.award(&"brass_thread") == 0, "survives being kept and read back")
	Progress.save_path = "user://progress_test_only.json"
	Progress.keep()
	fresh()
	check(Progress.restore() and Progress.xp == total, "survives a file")
	var f := FileAccess.open(Progress.save_path, FileAccess.WRITE)
	f.store_string("{ broken")
	f.close()
	check(not Progress.restore() and Progress.xp == total, "a damaged file changes nothing")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.save_path))
	Progress.save_path = ""
	check(not Progress.from_dict({"version": 99}), "a record from another version is left alone")
	kept.spent = {"vitality": 10, "stamina": 10}
	Progress.from_dict(kept)
	check(Progress.points_left() >= 0, "more points spent than earned is not believed")
	Progress.levelled.disconnect(count)
	fresh()
	print("PASS" if failures == 0 else "FAIL: %d" % failures)
	get_tree().leave(mini(failures, 1))
