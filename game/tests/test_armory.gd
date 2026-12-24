# godot --headless --fixed-fps 60 --script tests/run.gd -- armory [part]
# parts: records pack loot trade wield shots panels finds loop
# records: every weapon, good, table and keeper is whole, and everything can be
# got somewhere. pack: weight, belt, wear. loot: rolls, once ever, no doubles.
# trade: buying, selling, mending, purses, new days. wield: what is asked of the
# hands, and every family strikes. shots: arrows and sparks fly, hit, and stop at
# walls. panels: the screens open, trade and close by key. finds: every chest in
# the wilds can be walked up to. loop: fight, loot, sell, buy, wield, reload.
extends Node

var market: Level
var player: PlayerController
var combat: PlayerCombat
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
	var args := OS.get_cmdline_user_args()
	var part := args[1] if args.size() > 1 else ""
	fresh()
	if not part in ["records", "pack", "loot"]:
		market = load("res://world/bellhaven/market.tscn").instantiate()
		get_tree().root.add_child(market)
		get_tree().current_scene = market
		player = market.player
		combat = player.combat
		region = market.get_node("Region")
		await ticks(3)
	for p in ["records", "pack", "loot", "trade", "wield", "shots", "panels", "finds", "loop", "cost"]:
		if part == p or part == "" and p != "cost":
			print(p)
			fresh()
			await call(p)
	Engine.time_scale = 1.0
	if market:
		combat.calm()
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


func fresh() -> void:
	Progress.forget()
	Foes.forget()
	Belongings.forget()
	Belongings.fate = 12345
	Game.minutes = 11.0 * 60.0
	Game.clock_running = false


## Skill enough for anything.
func learned() -> void:
	Progress.xp = 200000
	for id: StringName in Progress.SKILLS:
		Progress.spent[id] = 10
	for id: StringName in Progress.DISCIPLINES:
		Progress.mastery[id] = 100000


## The journey as it would be after quitting and starting again.
func reload() -> void:
	var kept := JSON.stringify(Belongings.to_dict())
	Belongings.forget()
	Belongings.from_dict(JSON.parse_string(kept))


func uid_of(id: StringName) -> String:
	for uid: String in Belongings.gear:
		if Belongings.id_of(uid) == id:
			return uid
	return ""


# --- Records -----------------------------------------------------------------------------------

func records() -> void:
	var all := Arsenal.weapons()
	var new := all.filter(func(r: Dictionary) -> bool: return r.status == "proposed")
	check(new.size() >= 40, "%d new weapons and shields, %d with the plain ones" % [new.size(), all.size()])
	var fields := ["name", "family", "origin", "rarity", "arm", "needs", "value", "weight", "wears", "materials", "mend", "about", "status"]
	var seen := {}
	var families := {}
	for r: Dictionary in all:
		var gone := fields.filter(func(f: String) -> bool: return not r.has(f))
		var mesh := WeaponArt.mesh(r.id)
		var family_known: bool = r.family == "shield" or Moves.WEAPONS.has(r.family)
		if gone or mesh == null or not family_known or not Arsenal.RARITIES.has(r.rarity) or not r.needs.keys().all(func(s: String) -> bool: return (Progress.SKILLS.has(StringName(s)) or Progress.DISCIPLINES.has(StringName(s))) and int(r.needs[s]) <= Progress.MOST):
			check(false, "%s is whole: %s" % [r.id, gone])
		var alike := "%s %s %s" % [r.family, r.arm, r.get("kind", "")]
		if seen.has(alike):
			check(false, "%s plays exactly like %s" % [r.id, seen[alike]])
		seen[alike] = r.id
		families[r.family] = families.get(r.family, 0) + 1
	check(seen.size() == all.size(), "no two play alike")
	check(PeopleKit.shared().layers[floori(WeaponArt._sheet() * PeopleKit.LAYERS)] == "props", "all are painted from the prop sheet")
	check(Array(Moves.WEAPONS).slice(1).all(func(f: String) -> bool: return families.has(f)) and families.has("shield"), "every family has at least one: %s" % families)
	for f: String in families:
		check(Arsenal.SKILL.has(f), "%s has a skill" % f) if not Arsenal.SKILL.has(f) else null
	var lost := all.filter(func(r: Dictionary) -> bool: return r.status == "proposed" and Arsenal.sources(r.id).is_empty())
	check(lost.is_empty(), "every one of them can be got somewhere %s" % str(lost.map(func(r: Dictionary) -> String: return r.id)))
	var wrong := []
	for table: String in Arsenal.loot():
		var row: Dictionary = Arsenal.loot()[table]
		for o: Dictionary in row.always + row.rolls.reduce(func(a: Array, r: Dictionary) -> Array: return a + r.one_of, []):
			if Arsenal.item(o.item).is_empty() or o.least > o.most:
				wrong.append([table, o.item])
	for who: String in Shop.keepers():
		for id: String in Shop.keepers()[who].stock.keys() + Shop.keepers()[who].now_and_then:
			if Arsenal.item(id).is_empty():
				wrong.append([who, id])
	for who: String in RegionShops.GOODS:
		for g: Array in RegionShops.GOODS[who]:
			if Arsenal.item(StringName(String(g[0]).replace(" ", "_"))).is_empty():
				wrong.append([who, g[0]])
	check(wrong.is_empty(), "tables, keepers and counters name only things there are %s" % str(wrong))
	for id: StringName in Bestiary.kinds():
		if not Arsenal.loot().has(Bestiary.kind(id).loot):
			check(false, "%s drops '%s', which has no table" % [id, Bestiary.kind(id).loot])
	var crafts := {}
	for who: String in Shop.keepers():
		for c: String in Shop.keepers()[who].mends:
			crafts[c] = true
	var beyond := all.filter(func(r: Dictionary) -> bool: return not crafts.has(r.mend)).map(func(r: Dictionary) -> String: return r.id)
	check(beyond == ["glass_needle"], "only the glass needle can't be mended in Bellhaven %s" % str(beyond))
	# What each point of rarity is worth: better, never overwhelming.
	var most := 0.0
	for r: Dictionary in all:
		if r.family != "shield":
			most = maxf(most, r.arm.damage * r.arm.speed)
	check(most < 1.35, "the best weapon does at most %.0f%% more than the plainest of its family" % ((most - 1.0) * 100.0))


# --- The pack ----------------------------------------------------------------------------------

func pack() -> void:
	check(Belongings.gear.size() == 4 and Belongings.coins == Belongings.PURSE, "a journey starts with four plain weapons and %d coins" % Belongings.coins)
	check(not Belongings.to_dict().has("bag") and Arsenal.item(&"bag_of_infinity").is_empty(), "and no Bag of Infinity")
	check(Belongings.add(&"iron_scrap", 3) == 3 and Belongings.count(&"iron_scrap") == 3, "things in numbers add up")
	var fits := Belongings.add(&"chairs", 50)
	check(fits > 0 and fits < 50 and Belongings.weight() <= Belongings.CARRIES + 0.01, "the pack has a limit: %d of 50 chairs, %.1f kg" % [fits, Belongings.weight()])
	check(Belongings.take(&"chairs", fits) and not Belongings.take(&"chairs"), "and nothing can be taken out twice")
	Belongings.add(&"tidebreaker")
	var uid := uid_of(&"tidebreaker")
	Belongings.hang(uid, 0)
	check(Belongings.belt[0] == uid and Belongings.gear.size() == 5, "anything can hang on the belt, ready for it or not")
	Belongings.hang(uid, 2)
	check(Belongings.belt.count(uid) == 1, "once")
	check(Arsenal.refusal(&"tidebreaker") != "" and "greatsword" in Arsenal.refusal(&"tidebreaker").to_lower(), "but: \"%s\"" % Arsenal.refusal(&"tidebreaker"))
	var hits := 0
	while not Belongings.is_broken(uid) and hits < 1000:
		Belongings.wear_down(uid)
		hits += 1
	check(hits == 320, "it breaks after %d blows and is still in the pack" % hits)
	check(Arsenal.bite(&"tidebreaker", 0) == 1.0 and is_equal_approx(Arsenal.bite(&"tidebreaker", 320), 0.75), "an edge dulls to three quarters")
	Belongings.add(&"board_shield")
	Belongings.hang(uid_of(&"board_shield"))
	check(Belongings.shield != "" and not Belongings.belt.has(Belongings.shield), "a shield goes on the arm")
	reload()
	check(Belongings.belt[2] == uid and Belongings.is_broken(uid) and Belongings.count(&"iron_scrap") == 3 and Belongings.shield != "" and Belongings.gear.size() == 6, "all of it survives saving")
	# The same through a real file, in a folder of its own.
	DirAccess.make_dir_recursive_absolute("user://armory_test")
	Traveler.folder = "user://armory_test/"
	Belongings.keep()
	var before := JSON.stringify(Belongings.to_dict())
	Belongings.forget()
	check(Belongings.restore() and JSON.stringify(Belongings.to_dict()) == before, "and through a file on disk")
	DirAccess.remove_absolute("user://armory_test/belongings.json")
	check(not Belongings.restore() and Belongings.gear.size() == 4, "with no file, a fresh pack")
	Traveler.folder = ""
	Belongings.from_dict(JSON.parse_string(before))
	Belongings.coins = 7
	check(Belongings.pay_up_to(12) == 7 and Belongings.coins == 0 and Belongings.pay_up_to(12) == 0, "a fee takes what there is and no more")
	check(not Belongings.from_dict({"version": 1, "gear": [], "goods": 3}) and Belongings.gear.size() == 6, "a broken record changes nothing")
	Belongings.from_dict({"version": 1, "gear": {"1": {"id": "excalibur"}, "x": 4, "2": {"id": "dagger", "wear": -4}}, "goods": {"moon": 3, "bread": -2, "apples": 2}, "belt": ["2", "2", "9"], "coins": -50})
	check(Belongings.gear.size() == 1 and Belongings.goods == {&"apples": 2} and Belongings.coins == 0 and Belongings.belt.count("2") == 1, "a tampered one loses only what makes no sense")


# --- Loot ----------------------------------------------------------------------------------------

func loot() -> void:
	for table: String in Arsenal.loot():
		var a := Arsenal.roll(table, 99)
		if str(a) != str(Arsenal.roll(table, 99)):
			check(false, "%s rolls the same for the same seed" % table)
	check(true, "the same seed always rolls the same")
	var coins := 0
	var arms := 0
	for i in 2000:
		var r := Arsenal.roll("road_thief", i)
		coins += r.coins
		arms += int(r.items.has("galley_knife") or r.items.has("quay_stiletto"))
	check(absf(coins / 2000.0 - 7.0) < 0.4, "a thief carries about %.1f coins" % (coins / 2000.0))
	check(absf(arms / 2000.0 - 0.10) < 0.03, "and %.0f in a hundred a knife worth taking" % (arms / 20.0))
	check(Belongings.open("chest:t", "cave") and Belongings.count(&"glacier_longsword") == 1, "a chest gives what it holds")
	var had := Belongings.coins
	check(not Belongings.open("chest:t", "cave") and Belongings.coins == had, "once")
	reload()
	check(not Belongings.open("chest:t", "cave") and Belongings.count(&"glacier_longsword") == 1, "and not again after loading")
	Belongings.open("chest:u", "cave")
	check(Belongings.count(&"glacier_longsword") == 1, "nobody finds the same history twice")
	Belongings.add(&"chairs", 100)
	Belongings.take(&"chairs", 0)
	check(not Belongings.open("chest:v", "sleeper_gift") and Belongings.piles.has("chest:v"), "what does not fit waits where it is")
	var waiting := str(Belongings.piles["chest:v"].items)
	reload()
	check(str(Belongings.piles["chest:v"].items) == waiting or Belongings.piles["chest:v"].items.size() > 0, "through saving too")
	Belongings.take(&"chairs", Belongings.count(&"chairs"))
	check(Belongings.gather("chest:v") and Belongings.count(&"masons_verdict") == 1 and Belongings.looted.has("chest:v"), "and can be fetched later")
	# Loading cannot change what a foe leaves.
	var by := PlayerController.new()
	Belongings._on_fell(&"toll_breaker", "den/4@0", Vector3(1, 2, 3), by)
	var first := str(Belongings.piles["foe:den/4@0"].items) + str(Belongings.piles["foe:den/4@0"].coins)
	Belongings.piles.clear()
	Belongings._on_fell(&"toll_breaker", "den/4@0", Vector3(1, 2, 3), by)
	check(str(Belongings.piles["foe:den/4@0"].items) + str(Belongings.piles["foe:den/4@0"].coins) == first, "beating the same foe again after a reload gives the same")
	Belongings.gather("foe:den/4@0")
	var purse := Belongings.coins
	Belongings._on_fell(&"toll_breaker", "den/4@0", Vector3(1, 2, 3), by)
	check(not Belongings.piles.has("foe:den/4@0") and Belongings.coins == purse, "and once taken, nothing")
	Belongings._on_fell(&"toll_breaker", "den/9@0", Vector3.ZERO, self_node())
	check(not Belongings.piles.has("foe:den/9@0"), "what others kill leaves nothing for the traveler")
	for i in 60:
		Belongings._on_fell(&"road_thief", "many/%d@0" % i, Vector3.ZERO, by)
	check(Belongings.piles.size() <= Belongings.MOST_PILES, "the ground never holds more than %d bundles" % Belongings.MOST_PILES)
	Game.minutes += 6 * 1440.0
	Belongings._clear_old()
	check(Belongings.piles.is_empty(), "and after %d days the wilds have them" % int(Belongings.LIES))
	by.free()


func self_node() -> Node3D:
	var n := Node3D.new()
	n.queue_free()
	return n


# --- Trade ------------------------------------------------------------------------------------------

func trade() -> void:
	var shops := region.people.shops
	var durra := Shop.new("Durra", shops)
	var offers := durra.offers()
	check(offers.any(func(o: Dictionary) -> bool: return o.id == &"shore_axe") and offers.any(func(o: Dictionary) -> bool: return o.id == &"nails"), "Durra has axes and nails (%d things)" % offers.size())
	var axe: Dictionary = offers.filter(func(o: Dictionary) -> bool: return o.id == &"shore_axe")[0]
	Belongings.coins = 10
	check(durra.buy(axe) != "" and Belongings.count(&"shore_axe") == 0 and Belongings.coins == 10, "no axe without coins: \"%s\"" % durra.buy(axe))
	Belongings.coins = 500
	var purse := durra.purse()
	check(durra.buy(axe) == "" and Belongings.count(&"shore_axe") == 1 and Belongings.coins == 500 - axe.price and durra.purse() == purse + axe.price, "bought for %d, and her purse is that much heavier" % axe.price)
	check(durra.buy(axe) == "" and durra.buy(axe) != "", "two on the shelf, not three")
	var uid := uid_of(&"shore_axe")
	var gives := durra.offer_for(&"shore_axe")
	check(gives < axe.price, "she gives %d for what she sells at %d" % [gives, axe.price])
	var before := Belongings.coins
	check(durra.sell(&"shore_axe", uid) == "" and Belongings.coins == before + gives and not Belongings.gear.has(uid), "sold, and gone from the pack")
	check(durra.sell(&"shore_axe", uid) != "", "and it can't be sold twice")
	var again := durra.offer_for(&"shore_axe")
	check(again < gives, "she gives less for a second one: %d" % again)
	var back: Dictionary = durra.offers().filter(func(o: Dictionary) -> bool: return o.from is int)[0]
	check(back.price > gives, "it can be bought back, for %d" % back.price)
	check(durra.sell(&"raw_meat") != "" and durra.offer_for(&"raw_meat") == 0, "a smith has no use for meat")
	# Money cannot be made by going round in circles.
	var worst := 0.0
	for id: StringName in Arsenal.items():
		var best := 0
		var cheapest := 1 << 30
		for who: String in Shop.keepers():
			var s := Shop.new(who, shops)
			best = maxi(best, s.offer_for(id))
			for o: Dictionary in s.offers():
				if o.id == id and not o.from is int:
					cheapest = mini(cheapest, o.price)
		if cheapest < 1 << 30:
			worst = maxf(worst, float(best) / cheapest)
			if best >= cheapest and Arsenal.item(id).value > 1:
				check(false, "%s sells for %d and buys for %d" % [id, best, cheapest])
	check(worst <= 1.0, "nothing can be bought in one shop and sold for more in another (at best %.0f%% back)" % (worst * 100.0))
	# Mending.
	Belongings.add(&"crossing_longsword")
	uid = uid_of(&"crossing_longsword")
	check(durra.mend(uid) != "" , "nothing to mend on a new sword")
	Belongings.wear_down(uid, 100.0)
	var half := durra.mending(uid)
	Belongings.wear_down(uid, 500.0)
	var whole := durra.mending(uid)
	check(half > 0 and whole > half, "mending costs more the worse it is: %d, broken %d" % [half, whole])
	Belongings.coins = whole
	check(durra.mend(uid) == "" and Belongings.coins == 0 and not Belongings.is_broken(uid), "a broken sword comes back whole")
	check(Shop.new("Barley", shops).mend(uid) != "", "a grocer can't")
	Belongings.add(&"staff", 1, 40.0)
	check(not durra.can_mend(&"staff") and Shop.new("Corin", shops).can_mend(&"staff"), "wood goes to the carpenter")
	# A purse runs out, and a new day fills it and the shelf.
	fresh()
	var hob := Shop.new("Hob", shops)
	Belongings.add(&"tidebreaker")
	check(hob.offer_for(&"tidebreaker") > hob.purse() and hob.sell(&"tidebreaker", uid_of(&"tidebreaker")) != "", "a stall can't pay for a great sword, and says so")
	Belongings.coins = 1000
	for i in 3:
		hob.buy(hob.offers().filter(func(o: Dictionary) -> bool: return o.id == &"galley_knife")[0])
	check(not hob.offers().any(func(o: Dictionary) -> bool: return o.id == &"galley_knife"), "sold out")
	reload()
	check(not Shop.new("Hob", shops).offers().any(func(o: Dictionary) -> bool: return o.id == &"galley_knife"), "and still sold out after loading")
	Game.minutes += 1440.0
	check(Shop.new("Hob", shops).offers().any(func(o: Dictionary) -> bool: return o.id == &"galley_knife"), "until tomorrow")
	Game.minutes -= 1440.0
	hob = Shop.new("Hob", shops)
	for o: Dictionary in hob.offers().filter(func(o: Dictionary) -> bool: return o.id == &"galley_knife"):
		hob.buy(o, o.count)
	check(not Shop.new("Hob", shops).offers().any(func(o: Dictionary) -> bool: return o.id == &"galley_knife"), "going back to an older day fills nothing")
	Game.minutes += 1440.0
	# Rare things come one at a time, and never twice.
	var rare := {}
	for d in 60:
		Game.minutes += 1440.0
		for o: Dictionary in Shop.new("Bryn", shops).offers():
			if Arsenal.one_of_a_kind(o.id):
				rare[o.id] = true
	check(rare.size() >= 4, "over sixty days the pawn shop shows %d rare pieces" % rare.size())
	Belongings.had = {}
	for id: StringName in rare:
		Belongings.had[String(id)] = true
	Game.minutes += 1440.0
	check(not Shop.new("Bryn", shops).offers().any(func(o: Dictionary) -> bool: return Arsenal.one_of_a_kind(o.id) and rare.has(o.id)), "and none the traveler has already had")
	# Food from an ordinary counter.
	var fenna := Shop.new("Fenna", shops)
	Game.minutes = floorf(Game.minutes / 1440.0) * 1440.0 + 400.0
	var loaf: Dictionary = fenna.offers()[0]
	Belongings.coins = 50
	var left := shops.stock("Fenna", "seed loaves")
	check(fenna.buy(loaf) == "" and shops.stock("Fenna", "seed loaves") == left - 1 and Belongings.count(loaf.id) == 1, "a loaf leaves the counter for the pack (%d coins)" % loaf.price)
	shops.taken.clear()


# --- In the hand -----------------------------------------------------------------------------------

func stand() -> void:
	await go(Vector2(-430, 46))


func go(at: Vector2, yaw := 0.0) -> void:
	var spot := Vector3(at.x, region.height(at.x, at.y) + 0.05, at.y)
	region.settle(spot)
	player.velocity = Vector3.ZERO
	player.global_position = spot
	player.avatar.rotation.y = yaw
	market.camera_rig.yaw = yaw
	await ticks(6)


func idle_out() -> void:
	for i in 200:
		await ticks(1)
		if not combat.fighter.busy() and combat.fighter.state == Fighter.READY:
			return


func wield() -> void:
	# The ruin's archers can see this far, and an arrow spoils a draw.
	market.get_node("Frontier").set_physics_process(false)
	market.get_node("Frontier").clear()
	await stand()
	combat.reach_for(2)
	check(combat.weapon == "longsword" and combat.holding == Belongings.belt[1], "key 3 takes the longsword from the belt")
	await idle_out()
	Belongings.add(&"tidebreaker")
	var uid := uid_of(&"tidebreaker")
	check(not combat.wield(uid) and combat.weapon == "longsword", "a sword beyond you stays in the pack")
	learned()
	check(combat.wield(uid) and combat.weapon == "greatsword" and is_equal_approx(combat.fighter.reach(), 2.5 * 1.06), "with the skill, it is in the hand, with its own reach")
	check(combat.fighter.kind_of_harm() == "frost", "and its own harm")
	await idle_out()
	Belongings.wear_down(uid, 319.0)
	var post := await bring(&"bone_walker", Vector2(-430, 40))
	combat._on_struck(post, "hit", player.global_position, Moves.LIGHT.greatsword[0])
	check(Belongings.is_broken(uid), "it gives out in the middle of things")
	post.queue_free()
	await idle_out()
	combat.lower()
	await ticks(4)
	combat.raise()
	check(combat.weapon == "fists", "and will not be raised again until it is mended")
	await idle_out()
	# A shield, where a hand is free for it.
	Belongings.add(&"watch_shortsword")
	Belongings.add(&"crossing_kite")
	combat.wield(uid_of(&"watch_shortsword"))
	var bare := float(combat.fighter.arm.guard) * float(combat.fighter.handling().guard)
	await idle_out()
	Belongings.hang(uid_of(&"crossing_kite"))
	var behind := float(combat.fighter.arm.guard) * float(combat.fighter.handling().guard)
	check(combat.shield() == &"crossing_kite" and player.avatar.arms().shield() != null and behind > bare + 0.1, "a shield goes up beside the sword: stops %.0f%% where the blade stopped %.0f%%" % [minf(behind, 0.97) * 100, bare * 100])
	await idle_out()
	combat.reach_for(3)
	check(combat.weapon == "spear" and combat.shield() == &"" and player.avatar.arms().shield() == null, "and comes down for a spear")
	await idle_out()
	# Selling what is in the hand empties the hand.
	combat.wield(uid_of(&"watch_shortsword"))
	await idle_out()
	Belongings.part_with(uid_of(&"watch_shortsword"))
	await ticks(4)
	await idle_out()
	check(combat.weapon == "fists" and combat.holding == "", "selling what you hold leaves bare hands")
	# Every design can be raised, struck with and put down.
	var bad := []
	for r: Dictionary in Arsenal.weapons():
		if r.family == "shield":
			continue
		Belongings.gear.clear()
		Belongings.goods = {&"arrow": 9, &"bolt": 9}
		Belongings.belt = ["", "", "", ""] as Array[String]
		combat.holding = ""
		Belongings.had.clear()
		Belongings.add(r.id)
		uid = uid_of(r.id)
		combat.fighter.fill()
		if not combat.wield(uid) or combat.weapon != r.family or player.avatar.held() == null:
			bad.append(r.id)
			continue
		await idle_out()
		for heavy in [false, true]:
			var ammo := Belongings.count(&"arrow") + Belongings.count(&"bolt")
			if not combat.attack(heavy) or combat.fighter.state != Fighter.STRIKE:
				bad.append([r.id, "will not strike"])
			await idle_out()
			if Arsenal.AMMO.has(r.family) and Belongings.count(&"arrow") + Belongings.count(&"bolt") != ammo - 1:
				bad.append([r.id, "ammunition"])
			combat.fighter.fill()
	check(bad.is_empty(), "every weapon can be raised and struck with %s" % str(bad))
	Belongings.goods.clear()
	Belongings.had.clear()
	Belongings.add(&"ash_shortbow")
	combat.wield(uid_of(&"ash_shortbow"))
	await idle_out()
	check(not combat.attack(false), "no arrows, no shot")
	combat.calm()


# --- Shots ---------------------------------------------------------------------------------------------

func bring(id: StringName, at: Vector2) -> Foe:
	var f := Foe.make(id, "test_%d/0" % randi(), 7)
	f.region = region
	f.position = Vector3(at.x, region.height(at.x, at.y) + 0.05, at.y)
	market.add_child(f)
	f.figure.rotation.y = PI
	f.yaw = PI
	await ticks(2)
	return f


func shots() -> void:
	learned()
	await stand()
	Belongings.add(&"arrow", 40)
	Belongings.add(&"bolt", 40)
	for row: Array in [[&"yew_longbow", 24.0], [&"hunting_crossbow", 24.0], [&"hazel_wand", 14.0], [&"choir_staff", 14.0]]:
		await go(Vector2(-430, 46))
		var f := await bring(&"bone_walker", Vector2(-430, 46 - row[1]))
		f.set_physics_process(false)
		Belongings.add(row[0])
		combat.wield(uid_of(row[0]))
		await idle_out()
		combat._look_for_target()
		check(combat.target == f, "%s: finds its mark at %d m" % [row[0], int(row[1])])
		for heavy in [false, true]:
			var before := f.fighter.health
			combat.attack(heavy)
			await idle_out()
			await ticks(70)
			check(f.fighter.health < before or f.down, "%s: a %s shot lands (%.0f harm)" % [row[0], "heavy" if heavy else "light", before - f.fighter.health])
			f.fighter.health = f.fighter.health_most
		f.queue_free()
		combat.calm()
		await ticks(3)
	# A wall between.
	await go(Vector2(-430, 46))
	var f := await bring(&"bone_walker", Vector2(-430, 34))
	f.set_physics_process(false)
	var wall := StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	(box.shape as BoxShape3D).size = Vector3(6, 8, 0.4)
	wall.add_child(box)
	market.add_child(wall)
	wall.global_position = Vector3(-430, region.height(-430, 40), 40)
	await ticks(3)
	combat.wield(uid_of(&"yew_longbow"))
	await idle_out()
	combat.attack(false)
	await idle_out()
	await ticks(40)
	check(f.fighter.health == f.fighter.health_most, "a wall stops an arrow")
	check(market.get_children().any(func(n: Node) -> bool: return n is Shot and n._stuck), "and keeps it")
	wall.queue_free()
	f.queue_free()
	await ticks(roundi(Shot.STAYS * 60) + 20)
	check(not market.get_children().any(func(n: Node) -> bool: return n is Shot), "for a while")
	# Foes can shoot too: the same call.
	var archer := await bring(&"road_thief", Vector2(-430, 34))
	archer.set_physics_process(false)
	Arsenal.equip(archer.fighter, &"ash_shortbow")
	archer.fighter.raised = true
	archer.fighter.loosed.connect(func(m: Dictionary) -> void: Shot.loose(archer.fighter, m, null, player.global_position + Vector3.UP * 1.1))
	combat.calm()
	archer.fighter.use(Moves.LIGHT.bow[0])
	for i in 90:
		archer.fighter.tick(1.0 / 60.0)
		await ticks(1)
	check(combat.fighter.health < combat.fighter.health_most, "an archer among the foes hurts the traveler (%.0f)" % (combat.fighter.health_most - combat.fighter.health))
	archer.queue_free()
	combat.calm()


# --- Screens ------------------------------------------------------------------------------------------------

func press(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func panels() -> void:
	await stand()
	var pack_panel: PackPanel = market.hud.get_node("PackPanel")
	await press("pack")
	check(pack_panel.visible and not player.input_enabled, "I opens the pack")
	check(pack_panel.rows.size() == 4, "with the four weapons in it")
	pack_panel.pick(3)
	pack_panel._do(pack_panel._doings(pack_panel.rows[3])[0][1])
	check(Belongings.id_of(Belongings.belt[0]) == &"staff", "a click moves the staff to key 2")
	Belongings.add(&"bread", 2)
	pack_panel.show_tab(1)
	combat.fighter.health = 50.0
	pack_panel._do(pack_panel._doings(pack_panel.rows[0])[0][1])
	check(combat.fighter.health == 62.0 and Belongings.count(&"bread") == 1, "bread mends a little")
	combat.fighter.fill()
	pack_panel._do(pack_panel._doings(pack_panel.rows[0])[0][1])
	check(Belongings.count(&"bread") == 1, "and is not wasted on the well")
	await press("pack")
	check(not pack_panel.visible and player.input_enabled, "I closes it")
	# A keeper at work.
	var people := region.people
	Game.minutes = 11 * 60.0
	people.look_up()
	var durra: RegionPeople.Resident = people.by_name.Durra
	region.settle(durra.at)
	player.global_position = durra.at + Vector3(0, 0.1, 1.6)
	people.gather(durra.at, true)
	await ticks(5)
	check(durra.talk != null and "[B]" in durra.talk.prompt, "a keeper at work says so: %s" % (durra.talk.prompt if durra.talk else "no body"))
	var counter: TradePanel = market.hud.get_node("TradePanel")
	check(people.trade("Durra") and counter.visible and counter.tabs == ["Buy", "Sell", "Mend"], "trade opens with buying, selling and mending")
	Belongings.coins = 400
	var i := 0
	while counter.rows[i].id != &"gate_mace":
		i += 1
	counter.pick(i)
	counter._do(counter._doings(counter.rows[i])[0][1])
	check(Belongings.count(&"gate_mace") == 1 and Belongings.coins < 400, "a mace changes hands")
	counter.show_tab(1)
	check(counter.rows.size() == 5, "selling lists all that she wants (%d)" % counter.rows.size())
	await press("trade")
	check(not counter.visible and player.input_enabled, "B closes it")
	Game.minutes = 23 * 60.0
	people.look_up()
	check(not people.trade("Durra") and not counter.visible, "at night nobody trades")
	Game.minutes = 11 * 60.0


# --- Finds -----------------------------------------------------------------------------------------------------

func finds() -> void:
	var spoils: Spoils = market.get_node("Spoils")
	for f: Array in Spoils.FINDS:
		var at := Vector2(f[3], f[4])
		var face := Vector2.from_angle(PI / 2 - deg_to_rad(f[5]))  # +z turned by yaw
		await go(at + face * 7.0)
		spoils.tend()
		await ticks(3)
		var chest: LootChest = spoils.here.get("find:" + String(f[0]))
		var y := region.height(at.x, at.y)
		var steep := 0.0
		for i in 8:
			var o := at + Vector2.from_angle(TAU * i / 8) * 1.2
			steep = maxf(steep, absf(region.height(o.x, o.y) - y))
		check(chest != null and y > region.wade_line(Vector3(at.x, 0, at.y)) + 0.45 and steep < 0.9, "%s: on dry ground (%.2f m rise)" % [f[0], steep])
		if chest == null:
			continue
		# Nothing standing on it, and a way to it on foot.
		var space := market.get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = SphereShape3D.new()
		(q.shape as SphereShape3D).radius = 0.35
		q.collision_mask = 1
		q.transform.origin = chest.global_position + Vector3.UP * 1.1
		check(space.intersect_shape(q, 1).is_empty(), "%s: clear above" % f[0])
		var got := false
		for i in 240:
			var to := chest.global_position - player.global_position
			to.y = 0
			player.scripted_move = to.normalized() if to.length() > 0.95 else Vector3.ZERO
			player.face_towards(chest.global_position)
			await ticks(1)
			if player.sensor.focus == chest.use:
				got = true
				break
		player.scripted_move = Vector3.ZERO
		check(got, "%s: walked up to (%.1f m left)" % [f[0], player.global_position.distance_to(chest.global_position)])
		if got:
			var had := Belongings.gear.size() + Belongings.goods.size() + Belongings.coins
			player.sensor.try_interact()
			check(chest.is_empty() or Belongings.piles.has(chest.key()), "%s: opened" % f[0])
			check(Belongings.gear.size() + Belongings.goods.size() + Belongings.coins != had, "%s: something in it" % f[0])
		Belongings.goods.clear()
		for uid: String in Belongings.gear.keys().slice(4):
			Belongings.gear.erase(uid)


# --- The whole loop --------------------------------------------------------------------------------------------

func loop() -> void:
	await stand()
	var spoils: Spoils = market.get_node("Spoils")
	var f := await bring(&"toll_breaker", Vector2(-430, 44.4))
	combat.raise("longsword")
	for i in 3000:
		combat.fighter.fill()
		if f.down:
			break
		var to := f.global_position - player.global_position
		to.y = 0
		player.scripted_move = to.normalized() if to.length() > 1.8 else Vector3.ZERO
		if to.length() < 2.2:
			combat.attack(false)
		await ticks(1)
	player.scripted_move = Vector3.ZERO
	await idle_out()
	check(f.down, "a toll breaker falls")
	check(Belongings.wear_of(Belongings.belt[1]) > 0.0, "and the sword is a little worn")
	await ticks(3)
	spoils.tend()
	var piles := spoils.here.values().filter(func(n: Node) -> bool: return n is LootPile)
	check(piles.size() == 1, "what they carried lies where they fell")
	combat.lower()
	var pile: LootPile = piles[0]
	print("       ", pile.use.prompt)
	for i in 240:
		var to := pile.global_position - player.global_position
		to.y = 0
		player.scripted_move = to.normalized() if to.length() > 0.6 else Vector3.ZERO
		player.face_towards(pile.global_position)
		await ticks(1)
		if player.sensor.focus == pile.use:
			break
	player.scripted_move = Vector3.ZERO
	check(player.sensor.focus == pile.use, "it can be reached")
	var coins := Belongings.coins
	player.sensor.try_interact()
	check(Belongings.coins > coins and Belongings.count(&"toll_token") > 0, "coins and tokens in the pack: %d" % Belongings.coins)
	spoils.tend()
	await ticks(3)
	check(not is_instance_valid(pile), "and the bundle is gone")
	# To town: the pawn shop takes the tokens, the smith a chest's find.
	Belongings.open("chest:loop", "guard")
	reload()
	var shops := region.people.shops
	var bryn := Shop.new("Bryn", shops)
	coins = Belongings.coins
	while Belongings.count(&"toll_token") > 0 and bryn.sell(&"toll_token") == "":
		pass
	Belongings.add(&"garnet")
	bryn.sell(&"garnet")
	check(Belongings.coins > coins, "sold in town: %d coins" % Belongings.coins)
	Belongings.coins += 20
	var hob := Shop.new("Hob", shops)
	var knife: Dictionary = hob.offers().filter(func(o: Dictionary) -> bool: return o.id == &"ranger_hatchet")[0]
	check(hob.buy(knife) == "", "and spent on a hatchet")
	Belongings.hang(uid_of(&"ranger_hatchet"), 0)
	combat.reach_for(1)
	check(combat.weapon == "axe", "which is on key 2 and in the hand")
	reload()
	var all := JSON.stringify(Belongings.to_dict())
	reload()
	check(JSON.stringify(Belongings.to_dict()) == all and Belongings.count(&"ranger_hatchet") == 1, "everything is still so after loading")
	combat.calm()
	f.queue_free()


# --- What it costs ------------------------------------------------------------------------------------------

## Median and worst of `n` goes at `what`, in milliseconds.
func took(what: String, n: int, go_at: Callable) -> void:
	var times: Array[float] = []
	for i in n:
		var from := Time.get_ticks_usec()
		go_at.call(i)
		times.append((Time.get_ticks_usec() - from) / 1000.0)
	times.sort()
	print("  %-44s median %7.3f ms   worst %7.3f ms   (%d)" % [what, times[n / 2], times[-1], n])


func triangles(root: Node) -> Vector2i:
	var out := Vector2i.ZERO
	for it: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if it.mesh and it.is_visible_in_tree():
			out += Vector2i(it.mesh.get_faces().size() / 3, it.mesh.get_surface_count())
	return out


## Only when asked for by name: processor time and shapes, never a frame rate.
func cost() -> void:
	learned()
	await stand()
	var ids := Arsenal.items().keys().filter(func(id: Variant) -> bool: return Arsenal.is_gear(id))
	took("shaping a weapon the first time", ids.size(), func(i: int) -> void: WeaponArt.mesh(ids[i]))
	took("and every time after", ids.size(), func(i: int) -> void: WeaponArt.mesh(ids[i]))
	var spoils: Spoils = market.get_node("Spoils")
	took("Spoils looking about, twice a second", 200, func(_i: int) -> void: spoils.tend())
	for i in 40:
		Belongings.add(ids[i % ids.size()])
	var pack_panel: PackPanel = market.hud.get_node("PackPanel")
	await press("pack")
	took("filling the pack screen", 40, func(i: int) -> void: pack_panel.show_tab(i % 2))
	await press("pack")
	took("working out a keeper's shelf", 100, func(_i: int) -> void: Shop.new("Durra", region.people.shops if "shops" in region.people else null).offers())
	took("saving belongings", 40, func(_i: int) -> void: Belongings.changed.emit())
	await go(Vector2(-330, -103))
	spoils.tend()
	await ticks(3)
	for key: String in spoils.here:
		var n := triangles(spoils.here[key])
		print("  %s: %d triangles in %d pieces" % [key, n.x, n.y])
	print("  finds and bundles standing here: %d" % spoils.here.size())
