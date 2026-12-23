# godot --headless --fixed-fps 60 --script tests/run.gd -- combat [rules|keys|bouts]
# Fighting, in parts. rules: reach, combos, guard, parry, dodge, stagger, and
# that both bodies fight alike. keys: the real input actions, slow time, the
# skills panel, lowering and resets. bouts: all three partners, won, lost and
# walked away from. With no part named, everything.
extends Node

var market: Level
var player: PlayerController
var combat: PlayerCombat
var yard: TrainingYard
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


func stand(at: Vector3, towards: Vector3) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = at
	player.face_towards(towards)
	market.camera_rig.yaw = player.avatar.rotation.y
	await ticks(4)


func idle_out() -> void:
	for i in 200:
		if not combat.busy() and combat.fighter.state == Fighter.READY:
			break
		await ticks(1)
	await ticks(35)


func _ready() -> void:
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	player = market.player
	combat = player.combat
	yard = market.get_node("TrainingYard")
	Progress.xp = 0
	Progress.done.clear()
	Progress.spent.clear()
	await ticks(3)
	yard.visit()
	await ticks(20)
	check(player.is_on_floor() and yard.near(), "the pause menu takes you to the yard, standing")
	var args := OS.get_cmdline_user_args()
	var part := args[1] if args.size() > 1 else ""
	if part in ["", "rules"]:
		await rules()
	if part in ["", "keys"]:
		await keys()
	if part in ["", "bouts"]:
		await bouts()
	Engine.time_scale = 1.0
	Input.action_release("guard")
	await ticks(60)
	# Sound plays in real time and this test runs faster than that. Quitting in
	# the middle of one leaves its playback behind, so let the mixer drop them.
	for effects: BlowEffects in market.find_children("*", "BlowEffects", true, false):
		effects.hush()
	var until := Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	print("PASS" if failures == 0 else "FAIL: %d" % failures)
	get_tree().leave(mini(failures, 1))


# --- Rules -------------------------------------------------------------------------------

func rules() -> void:
	print("rules")
	for weapon in Moves.WEAPONS:
		var fits := true
		for m: Dictionary in Moves.LIGHT[weapon] + [Moves.HEAVY[weapon]]:
			fits = fits and 0.0 < m.from and m.from < m.to and m.to < m.next and m.next <= m.time
		check(fits, "%s: every move lands, then recovers" % weapon)
	var a := Vector3.ZERO
	check(Fighter.reaches(a, Vector3.FORWARD, 1.25, 32, Vector3(0, 0, -1.5), 0.34), "in front and in reach is hit")
	check(not Fighter.reaches(a, Vector3.FORWARD, 1.25, 32, Vector3(0, 0, -1.7), 0.34), "just out of reach is not")
	check(not Fighter.reaches(a, Vector3.FORWARD, 1.25, 32, Vector3(0, 0, 1.2), 0.34), "nor is anybody behind")
	check(not Fighter.reaches(a, Vector3.FORWARD, 1.25, 32, Vector3(0, 2.0, -1.0), 0.34), "nor anybody a floor above")

	var post := yard.posts[1]
	var hits := []
	combat.struck.connect(func(t: Node3D, r: String, m: Dictionary) -> void: hits.append([t, r, m.clip]))
	var reports := {}
	for body: String in ["biped", "quadruped"]:
		player.avatar.build(body)
		await ticks(2)
		await stand(post.global_position + Vector3(1.0, 0.05, 1.0), post.global_position)
		combat.raise("fists")
		await idle_out()
		hits.clear()
		var before := combat.fighter.stamina
		for i in 3:
			combat.attack(false)
			while combat.fighter.state == Fighter.STRIKE and combat.fighter.since < float(combat.fighter.move.next):
				await ticks(1)
		await idle_out()
		var row := hits.map(func(h: Array) -> String: return h[2])
		check(row == ["light1", "light2", "light3"], "%s: three blows, each landing once: %s" % [body, row])
		hits.clear()
		combat.attack(true)
		await ticks(40)
		check(hits.size() == 1 and hits[0][2] == "heavy", "%s: a heavy blow lands once" % body)
		await idle_out()
		await stand(post.global_position + Vector3(2.2, 0.05, 2.2), post.global_position)
		hits.clear()
		combat.attack(false)
		await ticks(35)
		check(hits.is_empty(), "%s: too far away hits nothing" % body)
		reports[body] = [snappedf(before, 1), row]
		await idle_out()
	check(reports.biped == reports.quadruped, "both bodies fight alike")
	player.avatar.build("biped")
	await ticks(2)

	# Being attacked: a partner's own Fighter, driven by hand.
	var p := yard.partners[2]
	p.set_physics_process(false)
	p.mode = SparringPartner.SPARRING
	var spot := yard.global_position + Vector3(0, 0.05, 0)
	p.global_position = spot + Vector3(0, 0, -1.6)
	p._model.global_rotation.y = PI
	await stand(spot, p.global_position)
	combat.raise("longsword")
	await idle_out()
	var f := combat.fighter
	var got := func() -> String:
		await stand(spot, p.global_position)
		p.fighter.state = Fighter.READY
		p.fighter.stamina = 100.0
		p.fighter.chain = 0
		var seen := [""]
		var note := func(_t: Node3D, r: String, _at: Vector3, _m: Dictionary) -> void: seen[0] = r
		p.fighter.struck.connect(note)
		p.fighter.attack(false)
		for i in 40:
			p.fighter.tick(1.0 / 60.0)
			if _at_tick.has(i):
				_at_tick[i].call()
			await ticks(1)
		p.fighter.struck.disconnect(note)
		combat.hold_guard = false
		_at_tick.clear()
		return seen[0]
	f.fill()
	check(await got.call() == "hit" and f.health < 100.0 and f.health > 80.0, "an open stance is hit (%d health left)" % f.health)
	await idle_out()
	f.fill()
	combat.hold_guard = true
	await ticks(20)
	check(await got.call() == "blocked" and f.health > 97.0 and f.stamina < 100.0, "a raised guard takes it (%.1f health, %d breath)" % [f.health, f.stamina])
	await idle_out()
	f.fill()
	_at_tick[10] = func() -> void: combat.hold_guard = true
	check(await got.call() == "parried" and f.health == 100.0, "a guard raised just in time turns it aside")
	check(p.fighter.state == Fighter.STAGGER, "and staggers the attacker")
	await idle_out()
	f.fill()
	_at_tick[8] = func() -> void: f.dodge(Vector3.RIGHT)
	check(await got.call() == "" and f.health == 100.0, "a dodge in time is not touched")
	await idle_out()
	f.fill()
	combat.hold_guard = true
	await ticks(20)
	f.stamina = 3.0
	check(await got.call() == "broken", "out of breath, the guard breaks")
	await idle_out()
	f.fill()
	f.health = 5.0
	await got.call()
	check(f.health == 0.0 and f.state == Fighter.DOWN, "at no health you go down on a knee")
	check(await got.call() == "" and not combat.attack(false), "and are left alone until you get up")
	f.get_up()
	await idle_out()
	check(f.state == Fighter.READY, "then you get up")
	f.fill()
	p.mode = SparringPartner.WAITING
	hits.clear()
	combat.attack(false)
	await ticks(45)
	check(hits.is_empty() and p.fighter.health == p.fighter.health_most, "partners outside a bout cannot be hurt")
	p.set_physics_process(true)
	p.go_home_now()
	var others := 0
	for n in get_tree().get_nodes_in_group(Fighter.GROUP):
		# Wild animals can be hunted, though that pays nothing. Residents never.
		if not (n is PlayerCombat or n is TrainingPost or n is SparringPartner or n.blow_side() == Sides.PREY):
			others += 1
			print("       ", n.get_path())
	check(others == 0, "nobody in Bellhaven can be struck")
	combat.calm()

var _at_tick := {}


# --- Keys -----------------------------------------------------------------------------------

func press(action: String, hold := 2) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame  # input arrives by the frame, not the tick
		await get_tree().process_frame
		await ticks(hold)


func keys() -> void:
	print("keys")
	combat.calm()
	await stand(yard.posts[0].global_position + Vector3(1.0, 0.05, 0.6), yard.posts[0].global_position)
	await press("attack_light")
	check(combat.fighter.state == Fighter.READY, "a click does nothing with the hands down")
	await press("fight_ready")
	check(combat.raised(), "F raises the hands")
	for i in 5:
		await idle_out()
		await press("weapon_%d" % (i + 1))
		check(combat.weapon == Moves.WEAPONS[i], "%d takes the %s" % [i + 1, Moves.LABELS[Moves.WEAPONS[i]].to_lower()])
	await idle_out()
	check(player.avatar.held() != null, "and it is in her hand")
	await press("attack_light")
	check(combat.fighter.state == Fighter.STRIKE, "light blow")
	await idle_out()
	await press("attack_heavy")
	check(combat.fighter.state == Fighter.STRIKE and combat.fighter.move.clip == "heavy", "heavy blow")
	await idle_out()
	await press("dodge")
	check(combat.fighter.state == Fighter.DODGE, "dodge")
	await idle_out()
	Input.action_press("guard")
	await ticks(4)
	check(combat.fighter.guarding, "guard while held")
	Input.action_release("guard")
	await ticks(4)
	check(not combat.fighter.guarding, "and only while held")
	# The lesson: do all three on a post.
	combat.raise("staff")
	await idle_out()
	await stand(yard.posts[0].global_position + Vector3(1.1, 0.05, 0.6), yard.posts[0].global_position)
	for i in 3:
		combat.attack(false)
		while combat.fighter.state == Fighter.STRIKE and combat.fighter.since < float(combat.fighter.move.next):
			await ticks(1)
	await idle_out()
	await press("attack_heavy")
	await idle_out()
	check(Progress.done.has(&"yard_lesson") and Progress.xp == Progress.worth(&"yard_lesson"), "the lesson is learned and paid for (%s)" % [yard.learned.keys()])
	var xp := Progress.xp
	await press("dodge")
	await idle_out()
	check(Progress.xp == xp, "once")
	# Slow time.
	await press("slow_time")
	check(combat.slowed() and is_equal_approx(Engine.time_scale, 0.2), "Tab slows time")
	combat.attack(false)
	var spent := 0.0
	while combat.fighter.state == Fighter.STRIKE and spent < 3.0:
		spent += get_physics_process_delta_time()
		await ticks(1)
	check(absf(spent - Moves.LIGHT.staff[0].time) < 0.12, "a blow still takes its own time by the game's clock (%.2f s)" % spent)
	await press("slow_time")
	check(not combat.slowed() and Engine.physics_ticks_per_second == 60, "and Tab again brings it back (%.1f, %d)" % [Engine.time_scale, Engine.physics_ticks_per_second])
	# Skills panel.
	var panel := market.hud.get_node("SkillsPanel") as SkillsPanel
	Progress.xp = 200
	await idle_out()
	await press("skills_panel")
	check(panel.visible and not player.input_enabled, "K opens the skills")
	panel.plan_point(&"vitality")
	panel.plan_point(&"vitality")
	check(Progress.points_in(&"vitality") == 0, "planned points are not spent yet")
	panel.confirm()
	check(Progress.points_in(&"vitality") == 2 and combat.fighter.health_most == 120.0, "confirmed, they are, and health grows")
	await press("pause")
	check(not panel.visible and not market.hud.is_paused() and player.input_enabled, "Esc closes the panel and nothing else")
	await press("fight_ready")
	check(not combat.raised() and player.avatar.held() == null, "F lowers the weapon")
	combat.raise("spear")
	await ticks(5)
	combat.set_slow(true)
	Game.reset_scene_state()
	await ticks(5)
	check(not combat.raised() and not combat.slowed(), "a reset ends fighting and slow time")
	check(Progress.xp == 200, "and keeps experience")
	# Walking is as it was.
	await stand(yard.to_global(Vector3(0, 0.05, 14)), yard.global_position)
	var from := player.global_position
	player.scripted_move = Vector3.BACK
	await ticks(60)
	player.scripted_move = Vector3.ZERO
	check(player.global_position.distance_to(from) > 3.6, "with the hands down, walking is as fast as ever")
	yard.visit()
	await ticks(10)


# --- Bouts ----------------------------------------------------------------------------------------

func start(p: SparringPartner) -> void:
	yard.start(p)
	await stand(yard.to_global(Vector3(0, 0.05, 3.0)), yard.global_position)
	for i in 900:
		if p.mode == SparringPartner.SPARRING:
			break
		await ticks(1)


## A plain way to fight: guard what is announced, dodge what is heavy, answer,
## keep the breath up.
func fight(p: SparringPartner, seconds: float, skilful := true) -> Dictionary:
	var over := {}
	var note := func(_p: SparringPartner, won: bool) -> void: over.won = won
	yard.bout_over.connect(note)
	var tally := {}
	var count := func(r: String, _b: Node3D, amount: float) -> void: tally[r] = tally.get(r, Vector2.ZERO) + Vector2(1, amount)
	combat.fighter.hurt.connect(count)
	var took := 0.0
	var astray := 0.0
	while over.is_empty() and took < seconds:
		took += 1.0 / 60.0
		if skilful:
			var danger := p._warned >= 0.0 or (p.fighter.state == Fighter.STRIKE and p.fighter.since < float(p.fighter.move.to))
			if p._heavy and p.fighter.state == Fighter.STRIKE and p.fighter.since > float(p.fighter.move.from) - 0.12 and p.fighter.since < float(p.fighter.move.from):
				combat.fighter.dodge((player.global_position - p.global_position).normalized())
			combat.hold_guard = danger and combat.fighter.state != Fighter.STRIKE
			var way := p.global_position - player.global_position
			way.y = 0
			var reach: float = Moves.HANDLING[combat.weapon].reach + 0.2
			player.scripted_move = way.normalized() if way.length() > reach and not danger else Vector3.ZERO
			if not danger and way.length() < reach + 0.1 and combat.fighter.stamina > 35.0:
				combat.attack(p.fighter.state == Fighter.STAGGER)
		await ticks(1)
		var f := combat.fighter
		if f.state == Fighter.STRIKE and f.since >= float(f.move.from) and f.since < float(f.move.from) + 0.02:
			var to := p.global_position - player.global_position
			astray = maxf(astray, rad_to_deg(player.facing().angle_to(Vector3(to.x, 0, to.z))))
	check(astray < 12.0, "every blow of it was aimed at the partner (%.1f degrees off at most)" % astray)
	yard.bout_over.disconnect(note)
	combat.fighter.hurt.disconnect(count)
	print("       taken: ", tally)
	combat.hold_guard = false
	player.scripted_move = Vector3.ZERO
	over.seconds = took
	over.health = combat.fighter.health
	over.theirs = p.fighter.health
	return over


func settle_down(p: SparringPartner) -> void:
	for i in 900:
		if p.mode == SparringPartner.WAITING and yard.bout == null and not combat.busy():
			break
		await ticks(1)


func bouts() -> void:
	print("bouts")
	Progress.xp = 0
	Progress.done.clear()
	Progress.spent.clear()
	Progress.changed.emit()
	combat.calm()
	for i in 3:
		var p := yard.partners[i]
		combat.raise(["fists", "staff", "longsword"][i])
		await idle_out()
		await start(p)
		check(p.mode == SparringPartner.SPARRING and combat.opponent == p, "bout %d begins" % (i + 1))
		var end := await fight(p, 120.0)
		check(end.get("won", false), "bout %d can be won by guarding and answering: %.0f s, %d health left, theirs %d" % [i + 1, end.seconds, end.health, end.theirs])
		check(Progress.done.has(p.source) == end.get("won", false), "and is paid for")
		await settle_down(p)
		check(p.mode == SparringPartner.WAITING and p.global_position.distance_to(p.home) < 0.3 and combat.opponent == null, "the %s gets up and goes home" % p.label.to_lower())
	var xp := Progress.xp
	var hard := yard.partners[2]
	await start(hard)
	var lost := await fight(hard, 120.0, false)
	check(lost.get("won", true) == false, "standing still loses: %.0f s" % lost.seconds)
	await settle_down(hard)
	check(combat.fighter.state == Fighter.READY and combat.fighter.health == combat.fighter.health_most and Progress.xp == xp, "losing costs nothing")
	await start(yard.partners[0])
	await stand(yard.to_global(Vector3(0, 0.05, 11)), yard.global_position)
	await ticks(5)
	check(yard.bout == null and combat.opponent == null, "leaving the ring ends a bout")
	await settle_down(yard.partners[0])
	await start(yard.partners[1])
	Game.reset_scene_state()
	await ticks(5)
	check(yard.bout == null and yard.partners[1].mode == SparringPartner.WAITING and yard.partners[1].talk.enabled, "a reset sends everybody home")
