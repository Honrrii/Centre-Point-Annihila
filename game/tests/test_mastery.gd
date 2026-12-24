# godot --headless --fixed-fps 60 --script tests/run.gd -- mastery [part]
# Weapon mastery: earned only by beating hostile creatures and by training, once
# for each kill, to the weapon that did it; kept in the record; and records from
# before it give their points back.
extends Node

var failures := 0
var level: Level
var player: PlayerController
var combat: PlayerCombat
var yard: TrainingYard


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
	if part in ["all", "rules"]:
		rules()
	if part in ["all", "yard", "kill"]:
		level = (load("res://world/bellhaven/market.tscn") as PackedScene).instantiate()
		add_child(level)
		player = level.player
		combat = player.combat
		await ticks(5)
		yard = level.get_node("TrainingYard")
		(level.get_node("Frontier") as Frontier).process_mode = Node.PROCESS_MODE_DISABLED
		Game.clock_running = false
		if part != "yard":
			await kill()
		if part != "kill":
			await training()
	print("PASS" if failures == 0 else "FAIL: %d" % failures)
	get_tree().leave(mini(failures, 1))


func rules() -> void:
	print("rules")
	Progress.forget()
	check(Progress.mastery_level(&"spear") == 0 and Progress.mastery_for(19) == 0 and Progress.mastery_for(20) == 1 and Progress.mastery_for(55) == 2, "levels turn where the table says")
	check(Progress.practise(&"spear", 60) == 60 and Progress.mastery_level(&"spear") == 2 and Progress.mastery_within(&"spear") == Vector2i(5, 55), "practice adds up")
	check(is_equal_approx(Progress.damage_factor(&"spear"), 1.10) and Progress.damage_factor(&"longsword") == 1.0, "and helps only that discipline")
	check(Progress.xp == 0 and Progress.points_left() == 0, "general experience is another thing")
	check(Progress.practise(&"vitality", 5) == 0 and Progress.practise(&"spear", -5) == 0, "nothing else can be practised, and nothing taken away")
	Progress.xp = 3000
	check(not Progress.invest({&"spear": 1}) and Progress.mastery_level(&"spear") == 2, "no skill point can raise it")
	check(Progress.discipline_of("shortsword") == Progress.discipline_of("rapier") and Progress.discipline_of("knuckles") == &"fists", "weapons of one discipline share it")
	for family: String in Moves.WEAPONS:
		if not Progress.DISCIPLINES.has(Progress.discipline_of(family)):
			check(false, "%s has a discipline" % family)
	Progress.practise(&"axe", 100000)
	check(Progress.mastery_level(&"axe") == Progress.rules().steps.size() and Progress.mastery_within(&"axe").y == 0, "past the last step it goes on counting")
	# Whose the kill was.
	var harm := {"last": "bow", "shares": {"longsword": 40.0, "dagger": 5.0, "bow": 10.0, "rapier": 1.0}}
	check(Progress.credit(harm) == &"bow", "the last blow has it")
	Progress.rules().attribution = "most_harm"
	check(Progress.credit(harm) == &"longsword", "or, if so set, the most harm")
	check(Progress.credit({"last": "bow", "shares": {"spear": 10.0, "bow": 10.0}}) == &"bow", "and the last blow if they are level")
	Progress.rules().attribution = "last_blow"
	# A foe's defeat, through the same door the game uses.
	Progress.forget()
	Foes.forget()
	var by := PlayerController.new()
	check(Foes.defeat(&"road_thief", "den/0", Vector3.ZERO, by, harm) and Progress.mastery == {&"bow": 8}, "a thief teaches 8 to the bow")
	check(not Foes.defeat(&"road_thief", "den/0", Vector3.ZERO, by, harm) and Progress.mastery == {&"bow": 8}, "once")
	var record := JSON.stringify(Progress.to_dict())
	Progress.forget()
	Foes.forget()  # as if the foes' own file had been lost
	Progress.from_dict(JSON.parse_string(record))
	Foes.defeat(&"road_thief", "den/0", Vector3.ZERO, by, harm)
	check(Progress.mastery == {&"bow": 8}, "not again after a reload that forgot the thief")
	var other := Node3D.new()
	Foes.defeat(&"road_thief", "den/1", Vector3.ZERO, other, harm)
	other.free()
	Foes.defeat(&"road_thief", "den/2", Vector3.ZERO, by)
	check(Progress.mastery == {&"bow": 8}, "nor for what others kill, nor without a weapon to thank")
	harm.shield = true
	Foes.defeat(&"road_thief", "den/3", Vector3.ZERO, by, harm)
	check(Progress.mastery == {&"bow": 16, &"shield": 4}, "a shield that stopped blows learns half")
	by.free()
	# Training tires.
	Progress.forget()
	Game.minutes = 12 * 60.0
	var paid := []
	for i in 6:
		paid.append(Progress.train(&"staff", 9.0))
	check(paid == [9, 9, 9, 5, 2, 1], "the same drill all day: %s" % [paid])
	check(Progress.train(&"dagger", 9.0) == 9, "another discipline is fresh")
	Game.minutes += 1440.0
	check(Progress.train(&"staff", 9.0) == 9, "and so is another day")
	Game.minutes = 12 * 60.0
	# Records.
	Progress.forget()
	var old := {"version": 1, "xp": 760, "done": ["brass_thread"], "spent": {"longsword": 6, "bow": 1, "vitality": 2}}
	check(Progress.from_dict(old) and Progress.points_in(&"vitality") == 2 and Progress.refunded == 7, "an old record gives 7 weapon points back and keeps the rest")
	check(Progress.points_left() == Progress.points_earned() - 2, "to be spent again (%d)" % Progress.points_left())
	check(Progress.mastery_level(&"longsword") == 0 and Progress.standing(&"longsword") == 6, "mastery starts at nothing, but what could be wielded still can")
	check(Arsenal.weapons().filter(func(r: Dictionary) -> bool: return int(r.needs.get("longsword", 0)) == 6).all(func(r: Dictionary) -> bool: return Arsenal.refusal(r.id) == ""), "such as the sword that asks for 6")
	var again: Dictionary = JSON.parse_string(JSON.stringify(Progress.to_dict()))
	check(Progress.from_dict(again) and Progress.points_left() == Progress.points_earned() - 2 and Progress.refunded == 7 and Progress.standing(&"longsword") == 6, "reading the new record gives nothing twice")
	Progress.from_dict({"version": 1, "xp": 0, "done": [], "spent": {"longsword": 6}})
	check(Progress.refunded == 0 and Progress.points_left() == 0 and Progress.earlier.is_empty(), "points that were never earned are not given back")
	Progress.save_path = "user://mastery_test_only.json"
	var f := FileAccess.open(Progress.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var beside := "user://mastery_test_only.before_mastery.json"
	check(Progress.restore() and FileAccess.file_exists(beside) and JSON.parse_string(FileAccess.get_file_as_string(beside)).spent.has("longsword"), "the old file is kept beside the new one")
	Progress.practise(&"focus", 33)
	Progress.forget()
	check(Progress.restore() and Progress.mastery == {&"focus": 33} and Progress.refunded == 7, "and mastery is in the new one")
	for path: String in [Progress.save_path, beside]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Progress.save_path = ""
	Progress.forget()
	check(Arsenal.next_asked(&"bow", 0) == 1 and Arsenal.next_asked(&"hammer", 4) == 7 and Arsenal.next_asked(&"hammer", 7) == 0, "what is asked for next is known")


func stand(at: Vector3, towards: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.face_towards(towards)
	level.camera_rig.snap_behind()
	await ticks(3)


func idle_out() -> void:
	for i in 300:
		if not combat.busy() and combat.fighter.state == Fighter.READY:
			return
		await ticks(1)


func kill() -> void:
	print("a kill")
	Progress.forget()
	Foes.forget()
	var region := level.get_node("Region") as GreaterBellhaven
	var den := FoeDen.new({id = "test", x = -226.0, z = 70.0, roam = 4.0, who = [&"road_thief"], back = 0.0}, region)
	level.add_child(den)
	var at := Vector3(-226, region.height(-226, 72) + 0.1, 72)
	region.settle(at)
	await stand(at, at + Vector3.FORWARD)
	await ticks(20)
	combat.raise("spear")
	await idle_out()
	check(combat.weapon == "spear" and combat.raised(), "a spear in hand")
	for i in 2:
		combat.attack(false)
		await idle_out()
	check(Progress.mastery.is_empty(), "swinging at air teaches nothing")
	var foe := den.add(&"road_thief", 0, at + Vector3(0, 0.1, -1.5))
	foe.fighter.health = 6.0
	foe.mind.rng.seed = 5
	for i in 40:
		if foe.down:
			break
		combat.attack(false)
		await idle_out()
	check(foe.down and Progress.mastery == {&"spear": 8} and Progress.xp == 8, "the spear learned from the thief: %s, %d XP" % [Progress.mastery, Progress.xp])
	foe.fall(player)
	check(Progress.mastery == {&"spear": 8}, "once, however often it is told to fall")
	# Somebody else's last blow.
	var bandit := Node3D.new()
	level.add_child(bandit)
	for v: Array in [[0.6, true, "most of the harm is the traveler's: the kill is too"], [0.3, false, "a scratch claims nothing"]]:
		Progress.forget()
		Foes.forget()
		var other := den.add(&"road_thief", 1, at + Vector3(2, 0.1, -3))
		other.fighter._note({"by": player, "weapon": "bow"}, other.fighter.health_most * float(v[0]))
		other.fall(bandit)
		check((Progress.xp > 0) == v[1] and (Progress.mastery.get(&"bow", 0) > 0) == v[1], "%s (%d XP)" % [v[2], Progress.xp])
		other.queue_free()
		await ticks(2)
	bandit.queue_free()
	combat.calm()
	den.queue_free()


## Does what the calls ask, as a person would.
func obey(drill: TrainingDrill) -> void:
	var ranged := Moves.is_ranged(combat.weapon)
	var given := ""
	for i in 60 * 90:
		if not drill.on:
			return
		if drill.call_ == "" or drill.post == null:
			given = ""
			await ticks(1)
			continue
		var out := (yard.global_position - drill.post.global_position).normalized()
		var spot := drill.post.global_position + out * (8.0 if ranged else 1.0)
		spot.y = (level.get_node("Region") as GreaterBellhaven).height(spot.x, spot.z) + 0.05
		if Vector2(player.global_position.x - spot.x, player.global_position.z - spot.z).length() > 0.5 and not combat.busy():
			await stand(spot, drill.post.global_position)
			given = ""
			continue
		player.face_towards(drill.post.global_position)
		combat.yaw = combat._yaw_to(drill.post.global_position)
		level.camera_rig.yaw = combat.yaw
		if combat.busy():
			await ticks(1)
			continue
		var did := false
		match drill.call_:
			"light", "combo":
				did = (given == "" or not ranged) and combat.attack(false)
			"heavy":
				did = (given == "" or not ranged) and combat.attack(true)
			"dodge":
				did = combat.fighter.dodge((drill.post.global_position - player.global_position).normalized() * 0.01) if given == "" else combat.attack(false)
			"wait":
				did = drill._turns_in <= 0.0 and (given == "" or not ranged) and combat.attack(false)
		if did:
			given = "x"
		await ticks(4 if did else 1)


func training() -> void:
	print("training")
	Progress.forget()
	yard.visit()
	await ticks(5)
	check(yard.board.prompt != "", "the board says: %s" % yard.board.prompt)
	yard.rack.open()
	check(yard.rack.visible and not player.input_enabled, "the rack opens")
	yard.rack.take(&"longsword")
	await idle_out()
	check(combat.lent == &"longsword" and player.input_enabled, "and lends")
	var drill := yard.drill
	# Doing nothing.
	drill.rng.seed = 3
	drill.start()
	for i in 60 * 80:
		if not drill.on:
			break
		await ticks(1)
	check(not drill.on and Progress.mastery.is_empty(), "standing there earns nothing")
	# Holding one button at one post.
	drill.start()
	for i in 60 * 80:
		if not drill.on:
			break
		if not combat.busy():
			await stand(yard.posts[1].global_position + Vector3(0.8, 0.05, -0.6), yard.posts[1].global_position)
			combat.attack(false)
		await ticks(6)
	check(Progress.mastery.is_empty(), "nor does beating one post without listening (%d met)" % drill.met)
	for d: StringName in Progress.DISCIPLINES:
		if d == &"shield":
			continue
		await idle_out()
		yard.rack.take(d)
		await idle_out()
		drill.start()
		await obey(drill)
		check(int(Progress.mastery.get(d, 0)) > 0, "%s: %d of 6, +%d" % [Progress.DISCIPLINES[d], drill.met, Progress.mastery.get(d, 0)])
	await idle_out()
	yard.rack.take(&"shield")
	await idle_out()
	check(combat.shield() == &"board_shield" and combat.fighter.arm.get("guard", 0.0) > 1.0, "a board and a short sword come together")
	await stand(yard.to_global(Vector3(0, 0.05, TrainingYard.KEEPS + 1.0)), yard.global_position)
	await ticks(10)
	check(combat.lent == &"" and combat.weapon == "fists", "practice weapons stay in the yard")
	# The panel says it all.
	var panel := level.hud.get_node("SkillsPanel") as SkillsPanel
	Progress.refunded = 4
	panel.open()
	check(panel._arms.size() == Progress.DISCIPLINES.size() and panel._rows.size() == 3 and panel._told.visible, "the panel keeps points and mastery apart, and tells of points given back")
	panel.close()
	check(Progress.refunded == 0, "once")
