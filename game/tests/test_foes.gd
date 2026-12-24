# godot --headless --fixed-fps 60 --script tests/run.gd -- foes [part]
# parts: rows senses fight_people fight_dead fight_rest boss neutral record world defeat
# Hostile creatures. rows: every row in the bestiary is whole and every den is on
# dry, level ground away from residents. senses: seeing, hearing, warning, giving
# up the chase. fight: a scripted traveler beats each kind, and each kind can
# hurt them. record: a defeat pays once through saving and return. world: dens
# wake and sleep, sides fight one another, and nothing is left behind. defeat:
# boss: a great one changes as it is worn down, and begins again if left alone.
# neutral: those who mind their own business until they are struck.
# falling to a foe ends in a bed at the inn, with nothing lost but the fee.
extends Node

var market: Level
var player: PlayerController
var combat: PlayerCombat
var frontier: Frontier
var region: GreaterBellhaven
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
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	player = market.player
	combat = player.combat
	frontier = market.get_node("Frontier")
	region = market.get_node("Region")
	Progress.forget()
	Foes.forget()
	Game.clock_running = false
	await ticks(3)
	var args := OS.get_cmdline_user_args()
	var part := args[1] if args.size() > 1 else ""
	# Whoever lives nearby would join in: only the world part has them about.
	var lonely := func(p: String) -> void:
		frontier.set_physics_process(p in ["world", "defeat"])
		if p not in ["world", "defeat"]:
			frontier.clear()
	for p in ["rows", "senses", "fight_people", "fight_dead", "fight_rest", "boss", "neutral", "record", "world", "defeat"]:
		if part in ["", p]:
			print(p)
			lonely.call(p)
			await call(p)
	Engine.time_scale = 1.0
	for f in get_tree().get_nodes_in_group(Fighter.GROUP):
		if f is Foe:
			f.queue_free()
	await ticks(60)
	for effects: BlowEffects in market.find_children("*", "BlowEffects", true, false):
		effects.hush()
	var until := Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	print("PASS" if failures == 0 else "FAIL: %d" % failures)
	get_tree().leave(mini(failures, 1))


func go(at: Vector2, towards := Vector2.INF) -> void:
	var spot := Vector3(at.x, region.height(at.x, at.y) + 0.05, at.y)
	region.settle(spot)
	player.velocity = Vector3.ZERO
	player.global_position = spot
	if towards != Vector2.INF:
		player.face_towards(Vector3(towards.x, 0, towards.y))
	market.camera_rig.yaw = player.avatar.rotation.y
	await ticks(4)


## A clear, level place in the wilds with nobody about.
const GLADE := Vector2(-430, 46)

func bring(id: StringName, at: Vector2, yaw := 0.0, slot := "") -> Foe:
	var f := Foe.make(id, slot, 7)
	f.region = region
	f.position = Vector3(at.x, region.height(at.x, at.y) + 0.05, at.y)
	market.add_child(f)
	f.figure.rotation.y = yaw
	f.yaw = yaw
	await ticks(2)
	return f


# --- Rows ------------------------------------------------------------------------------------

func rows() -> void:
	var ids := Bestiary.kinds()
	check(ids.size() >= 7, "%d kinds in the bestiary" % ids.size())
	for id: StringName in ids:
		var k: Dictionary = ids[id]
		var gone := ["title", "side", "body", "health", "poise", "xp", "loot", "walk", "run", "radius", "height", "matter", "senses", "temper"].filter(func(f: String) -> bool: return not k.has(f))
		gone += ["sight", "cone", "near"].filter(func(f: String) -> bool: return not k.senses.has(f))
		gone += ["plan", "gap", "warn", "leash"].filter(func(f: String) -> bool: return not k.temper.has(f))
		var arms: bool = k.has("weapon") and Moves.WEAPONS.has(k.weapon) or k.has("attacks")
		check(gone.is_empty() and arms, "%s: its row is whole %s" % [id, gone])
		check(float(k.temper.warn) >= 0.25, "%s: warns before it strikes (%.2f s)" % [id, k.temper.warn])
	var at_home := []
	for p: Array in region.people._places:
		at_home.append(Vector2(p[0], p[2]))
	var seen := {}
	for d: Dictionary in Bestiary.dens():
		check(not seen.has(d.id) and d.who.all(func(w: StringName) -> bool: return ids.has(w)), "%s: its own name, and known kinds" % d.id)
		seen[d.id] = true
		var c := Vector2(d.x, d.z)
		var y := region.height(c.x, c.y)
		var steep := 0.0
		for i in 8:
			var o := c + Vector2.from_angle(TAU * i / 8) * minf(d.roam, 5.0)
			steep = maxf(steep, absf(region.height(o.x, o.y) - y))
		check(y > region.wade_line(Vector3(c.x, 0, c.y)) and steep < 3.0, "%s: dry and level enough (%.1f m over 5)" % [d.id, steep])
		var ground := region.habitat(c.x, c.y)
		check(not ground.water and ground.slope < 0.7, "%s: ground anything could live on (%.2f steep, %.0f m from water)" % [d.id, ground.slope, minf(ground.fresh, ground.shore)])
		var near := INF
		for p: Vector2 in at_home:
			near = minf(near, p.distance_to(c))
		check(near > 45.0, "%s: %.0f m from any resident's place" % [d.id, near])


# --- Senses --------------------------------------------------------------------------------------

func senses() -> void:
	Game.minutes = 12 * 60.0
	await go(GLADE + Vector2(0, 60))
	var f := await bring(&"road_thief", GLADE, 0.0)  # faces -z; the player is behind, at +z
	await ticks(60)
	check(f.mind.mode == FoeMind.REST, "sixty metres off, it minds its business")
	await go(GLADE + Vector2(0, 12), GLADE)
	f.yaw = 0.0
	f.figure.rotation.y = 0.0
	f.mind._linger = 99.0
	await ticks(50)
	check(f.mind.mode == FoeMind.REST, "standing twelve metres behind its back is not seen")
	Foes.noise.emit(player.global_position, 20.0, player)
	f.mind.hear(player.global_position, 20.0)
	check(f.mind.mode == FoeMind.SEEK, "a noise brings it to look")
	for i in 400:
		await ticks(1)
		if f.mind.fighting():
			break
	check(f.mind.fighting() and Foes.hunted(), "and it finds and hunts")
	var spot := f.global_position
	player.scripted_move = Vector3(0, 0, 1)
	player.scripted_sprint = true
	await ticks(300)
	check(f.global_position.distance_to(spot) > 5.0, "it runs after (%.0f m)" % f.global_position.distance_to(spot))
	for i in 1500:
		await ticks(1)
		if f.mind.mode in [FoeMind.HOME, FoeMind.REST]:
			break
	player.scripted_move = Vector3.ZERO
	player.scripted_sprint = false
	check(f.mind.mode in [FoeMind.HOME, FoeMind.REST] and not Foes.hunted(), "outrun, it gives up")
	await go(GLADE + Vector2(0, 80))
	for i in 2400:
		await ticks(1)
		if f.mind.mode == FoeMind.REST:
			break
	check(f.mind.mode == FoeMind.REST and f.global_position.distance_to(f.home) < 3.0, "and is home again (%.1f m)" % f.global_position.distance_to(f.home))
	f.queue_free()
	await go(GLADE + Vector2(0, 7), GLADE)
	f = await bring(&"cairn_warden", GLADE, PI)
	await ticks(100)
	check(f.mind.mode == FoeMind.WARN, "a guardian warns first")
	await go(GLADE + Vector2(0, 26), GLADE)
	await ticks(60)
	check(f.mind.mode != FoeMind.FIGHT, "leaving its ground is enough")
	f.queue_free()
	await ticks(2)


# --- Fighting --------------------------------------------------------------------------------------

## Plays like a careful person: closes, strikes when nothing is coming, guards
## what is announced. Returns seconds taken, or -1.
func duel(f: Foe, most := 90.0, passive := false) -> float:
	combat.calm()
	combat.fighter.fill()
	combat.raise("longsword")
	var t := 0.0
	while t < most:
		await ticks(1)
		t += 1.0 / 60.0
		if not is_instance_valid(f) or f.down or combat.fighter.is_down():
			break
		if passive:
			continue
		var to := f.global_position - player.global_position
		to.y = 0
		var coming := f.mind._warned >= 0.0 or (f.fighter.state == Fighter.STRIKE and f.fighter.since < float(f.fighter.move.to))
		var reach := combat.fighter.reach() + f.blow_radius()
		combat.hold_guard = coming and to.length() < 5.0
		player.scripted_move = to.normalized() if to.length() > reach - 0.2 else Vector3.ZERO
		if not coming and to.length() < reach + 0.3 and combat.fighter.stamina > 25.0:
			combat.attack(f.fighter.state == Fighter.STAGGER)
	combat.hold_guard = false
	player.scripted_move = Vector3.ZERO
	return t if not is_instance_valid(f) or f.down else -1.0


func fight_people() -> void:
	await fight(func(side: int) -> bool: return side == Sides.OUTLAW)
	await go(GLADE + Vector2(0, 17), GLADE)
	combat.fighter.fill()
	var f := await bring(&"ridge_archer", GLADE, PI)
	f.mind.told(combat)
	var hits := [0]
	combat.fighter.hurt.connect(func(_r: String, _by: Node3D, _much: float) -> void: hits[0] += 1)
	var nearest := INF
	for i in 14 * 60:
		await ticks(1)
		combat.fighter.fill()
		nearest = minf(nearest, f.global_position.distance_to(player.global_position))
	check(hits[0] >= 2 and nearest > 8.0, "an archer hits from afar (%d arrows) and keeps its distance (%.0f m at the nearest)" % [hits[0], nearest])
	f.queue_free()


func fight_dead() -> void:
	await fight(func(side: int) -> bool: return side == Sides.DEAD)


func fight_rest() -> void:
	await fight(func(side: int) -> bool: return side not in [Sides.OUTLAW, Sides.DEAD])


func fight(which: Callable) -> void:
	Game.minutes = 12 * 60.0
	var only := OS.get_environment("KIND")  # one kind alone, while tuning it
	for id: StringName in Bestiary.kinds():
		if only and only != id:
			continue
		if not which.call(int(Bestiary.kinds()[id].side)) or Bestiary.kind(id).has("phases"):
			continue
		await go(GLADE + Vector2(0, 6), GLADE)
		var before := Progress.xp
		var f := await bring(id, GLADE, PI, "test_%s/0" % id)
		f.mind.told(combat)
		var took := await duel(f)
		check(took > 0.0, "%s: beaten in %.0f s with %d health left" % [id, took, combat.fighter.health])
		check(Progress.xp > before, "%s: paid %d XP" % [id, Progress.xp - before])
		if is_instance_valid(f):
			f.queue_free()
		await ticks(5)
		f = await bring(id, GLADE, PI)
		await go(GLADE + Vector2(0, 5), GLADE)
		f.mind.told(combat)
		var harm := [0.0]
		var note := func(_r: String, _by: Node3D, amount: float) -> void:
			harm[0] += amount
			combat.fighter.fill()
		combat.fighter.hurt.connect(note)
		await duel(f, 14.0, true)
		combat.fighter.hurt.disconnect(note)
		var rate: float = harm[0] / 14.0
		check(rate > 1.0 and rate < 30.0, "%s: does %.1f harm a second to somebody who only stands there" % [id, rate])
		combat.calm()
		f.queue_free()
		await ticks(5)


## Every great one, fought by somebody who keeps getting their breath back.
func boss() -> void:
	Game.minutes = 23 * 60.0
	for id: StringName in Bestiary.kinds():
		var k := Bestiary.kind(id)
		if not k.has("phases"):
			continue
		await go(GLADE + Vector2(0, 14), GLADE)
		var f := await bring(id, GLADE, PI, "test_%s/0" % id)
		await ticks(5)
		var before := Progress.xp
		check(f.figure.asleep(), "%s: asleep until somebody comes" % id)
		f.mind.told(combat)
		for i in 900:
			await ticks(1)
			if f.figure.state == GiantBody.AWAKE:
				break
		check(f.figure.state == GiantBody.AWAKE, "%s: gets up" % id)
		var seen := {}
		var turns := []
		f.fighter.moved.connect(func(_c: String, _fade: float) -> void:
			if f.fighter.state == Fighter.STRIKE:
				seen["%d %s" % [f.mind.phase, f.fighter.move.clip]] = true)
		var turning := func(who: Foe, p: int) -> void: turns.append([p, snappedf(who.fighter.health / who.fighter.health_most, 0.01)])
		Foes.turned.connect(turning)
		var harm := [0.0, 0, 0]
		var hurt := func(_r: String, _by: Node3D, amount: float) -> void:
			harm[0] += amount
			harm[1] += 1
		combat.fighter.hurt.connect(hurt)
		var took := 0.0
		while took < 420.0 and not f.down:
			var part := await duel(f, 14.0)
			took += 14.0 if part < 0.0 else part
			if not f.down and (int(took) / 14) % 2 == 0:  # and now and then from a distance
				var at := f.global_position + Vector3(0, 0, 9.0)
				await go(Vector2(at.x, at.z), Vector2(f.global_position.x, f.global_position.z))
				await duel(f, 6.0, true)
				took += 6.0
			combat.fighter.fill()
			if combat.fighter.is_down():
				combat.calm()
		combat.fighter.hurt.disconnect(hurt)
		Foes.turned.disconnect(turning)
		check(f.down, "%s: falls in %.0f s, having done %.0f harm in %d blows" % [id, took, harm[0], harm[1]])
		check(turns.size() == (k.phases as Array).size(), "%s: changed %s" % [id, turns])
		var of_all := {}
		for m: Dictionary in k.attacks + k.phases.reduce(func(a: Array, p: Dictionary) -> Array: return a + p.attacks, []):
			of_all[m.clip] = true
		var used := {}
		for s: String in seen:
			used[s.split(" ")[1]] = true
		check(of_all.keys().all(func(c: String) -> bool: return used.has(c)), "%s: used %s of %s" % [id, used.keys(), of_all.keys()])
		check(Progress.xp - before == int(k.xp), "%s: paid once, %d XP" % [id, Progress.xp - before])
		f.queue_free()
		await ticks(300)
		check(market.find_children("GroundBlast*", "GroundBlast", true, false).is_empty(), "%s: nothing is left burning" % id)
		# Left alone, it begins again.
		f = await bring(id, GLADE, PI)
		f.mind.told(combat)
		f.fighter.health = f.fighter.health_most * 0.5
		for i in 600:
			await ticks(1)
			combat.fighter.fill()
			if f.mind.phase == 1 and f.fighter.state == Fighter.READY:
				break
		check(f.mind.phase == 1, "%s: worn down at once, it goes one page at a time" % id)
		var whole := float(f.fighter.resist.get("cut", 1.0))
		check(whole > 0.5, "%s: and can be hurt again after changing (%.2f)" % [id, whole])
		await go(GLADE + Vector2(0, 70))
		for i in 2400:
			await ticks(1)
			if f.mind.mode == FoeMind.REST and f.fighter.health >= f.fighter.health_most:
				break
		check(f.mind.phase == 0 and f.fighter.health >= f.fighter.health_most * 0.99, "%s: left alone, it mends and begins again (%d, %.0f, %.0f m from home)" % [id, f.mind.mode, f.fighter.health, f.global_position.distance_to(f.home)])
		f.queue_free()
		await ticks(5)


func neutral() -> void:
	Game.minutes = 12 * 60.0
	for id: StringName in Bestiary.kinds():
		var k := Bestiary.kind(id)
		if not k.temper.get("neutral", false):
			continue
		await go(GLADE + Vector2(0, 6), GLADE)
		var f := await bring(id, GLADE, PI)
		await ticks(300)
		check(not f.mind.fighting() and not Foes.hunted(), "%s: lets somebody stand beside it" % id)
		f.mind.hear(player.global_position, 30.0)
		check(not f.mind.fighting() and f.blow_side() == Sides.NEUTRAL, "%s: and does not mind noise" % id)
		var blow := combat.fighter.blow_of({clip = "light_1", damage = 6, poise = 4})
		blow.by = player
		f.take_blow(blow)
		check(f.mind.fighting() and f.blow_side() != Sides.NEUTRAL, "%s: struck, it defends itself" % id)
		await go(GLADE + Vector2(0, 90))
		for i in 3000:
			await ticks(1)
			if f.mind.mode == FoeMind.REST:
				break
		check(f.mind.minding() and f.blow_side() == Sides.NEUTRAL, "%s: left alone, it lets it go" % id)
		f.queue_free()
		await ticks(5)


# --- The record -------------------------------------------------------------------------------------

func record() -> void:
	var heard := []
	Foes.fell.connect(func(id: StringName, source: String, _at: Vector3, _by: Node3D) -> void: heard.append([id, source]))
	var paid := Foes.defeat(&"road_thief", "den/0", Vector3.ZERO, player)
	check(paid and Progress.xp == 8 and heard == [[&"road_thief", "den/0@0"]], "a defeat is recorded, paid and announced once")
	check(not Foes.defeat(&"road_thief", "den/0", Vector3.ZERO, player) and Progress.xp == 8 and heard.size() == 1, "the same one pays nothing twice")
	var kept := JSON.stringify(Foes.to_dict())
	var known := JSON.stringify(Progress.to_dict())
	Foes.forget()
	Progress.forget()
	Foes.from_dict(JSON.parse_string(kept))
	Progress.from_dict(JSON.parse_string(known))
	check(Foes.is_down("den/0") and not Foes.may_return("den/0", 3.0), "saved and loaded, it is still down")
	check(Progress.pay(&"den/0@0", "again", 8) == 0, "and its experience can't be had again")
	Game.minutes += 3.1 * 1440.0
	check(Foes.may_return("den/0", 3.0) and Foes.source_of("den/0") == "den/0@1", "days later another has come")
	Foes.defeat(&"road_thief", "den/0", Vector3.ZERO, player)
	check(Progress.xp == 12, "which pays half (%d)" % Progress.xp)
	Foes.defeat(&"ruin_captain", "den/1", Vector3.ZERO, player)
	Game.minutes += 100.0 * 1440.0
	check(not Foes.may_return("den/1", 0.0), "one of a kind never returns")
	var xp := Progress.xp
	Foes.defeat(&"road_thief", "den/2", Vector3.ZERO, frontier)
	check(Progress.xp == xp, "what others kill pays the traveler nothing")
	check("foes.json" in Traveler.FILES and Foes.is_in_group(&"journey"), "it belongs to the journey")


# --- The world ----------------------------------------------------------------------------------------

func world() -> void:
	frontier.visit()
	await ticks(30)
	var there := Vector2(player.global_position.x, player.global_position.z)
	check(there.distance_to(Frontier.EDGE) < 1.0 and player.is_on_floor(), "the pause menu's short cut lands on the path")
	check(there.distance_to(Vector2(frontier.den("road_ruin").position.x, frontier.den("road_ruin").position.z)) > 60.0, "well short of the first den")
	Game.minutes = 12 * 60.0
	var den := frontier.den("ruin_camp")
	await go(Vector2(den.row.x, den.row.z + 75))
	await ticks(60)
	check(den.awake and den.alive().size() == den.row.who.size(), "a den wakes as you come near: %d there" % den.alive().size())
	var feet := 0.0
	for f in den.alive():
		feet = maxf(feet, absf(f.global_position.y - region.height(f.global_position.x, f.global_position.z)))
	check(feet < 0.12, "all standing on the ground (%.2f m off)" % feet)
	check(not frontier.den("old_tower").awake, "the tower's garrison is not about at noon")
	await go(Vector2(-30, 60))
	await ticks(60)
	check(not den.awake and den.find_children("*", "Foe", true, false).is_empty(), "and sleeps when you are gone")
	check(not frontier.dens.any(func(d: FoeDen) -> bool: return d.awake), "no den is awake in town")
	await go(GLADE + Vector2(0, 40))
	var a := await bring(&"road_thief", GLADE, 0.0)
	var b := await bring(&"bone_walker", GLADE + Vector2(0, -6), PI)
	for i in 2400:
		await ticks(1)
		if a.down or b.down or a.mind.mode == FoeMind.RUN:
			break
	check(a.fighter.health < 62.0 and (a.down or b.down or a.mind.mode == FoeMind.RUN), "a thief and a bone walker fight until one falls or runs")
	a.queue_free()
	b.queue_free()
	await ticks(5)


# --- Being beaten ------------------------------------------------------------------------------------

func defeat() -> void:
	Game.minutes = 12 * 60.0
	Progress.xp = 200
	await go(GLADE + Vector2(0, 3), GLADE)
	var f := await bring(&"toll_breaker", GLADE, PI)
	f.mind.told(combat)
	combat.raise("longsword")
	await ticks(40)
	combat.fighter.health = 4.0
	for i in 900:
		await ticks(1)
		if combat.fighter.is_down():
			break
	check(combat.fighter.is_down() and combat.fighter.mortal, "the traveler falls")
	await ticks(30)
	check(f.mind.mode != FoeMind.FIGHT, "whoever won lets them lie")
	var waking: Waking = market.get_node("Waking")
	for i in 1500:
		await ticks(1)
		if not waking.asleep:
			break
	var inn := Vector2(Waking.RESTS[0][1], Waking.RESTS[0][2])
	check(Vector2(player.global_position.x, player.global_position.z).distance_to(inn) < 1.5 and player.is_on_floor(), "and wakes by the inn, on their feet")
	check(not combat.fighter.is_down() and combat.fighter.health == combat.fighter.health_most and player.input_enabled, "whole again, and free to go")
	check(Progress.xp == 200 and absf(Game.minutes - 19 * 60.0) < 1.0, "nothing learned is lost; seven hours are")
	check(not Foes.hunted() and Waking.fee() > Waking.FEE, "nobody is after them; the fee grows with level (%d)" % Waking.fee())
	f.queue_free()
	await ticks(3)
