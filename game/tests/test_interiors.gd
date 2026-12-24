## Every building with an inside: can its door be opened by the rules, can the
## player's own body walk from the street to every place in the room and out
## again, is it remembered, and do residents come and go through the doors.
##
##   godot --headless --fixed-fps 60 --script tests/run.gd -- interiors [part] [address,address]
extends Node

var failures := 0
var checks := 0
var market: Level
var region: GreaterBellhaven
var houses: RegionInteriors


func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("ok    ", what)
	else:
		failures += 1
		printerr("FAIL  ", what)


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args[1] if args.size() > 1 and not args[1].begins_with("--") else ""
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	await ticks(3)
	region = market.get_node("Region")
	houses = region.interiors
	Game.clock_running = false
	Game.minutes = 11 * 60.0
	for part: String in ["census", "rules", "keep", "handle", "folk", "walks_wf", "walks_aq", "walks_up", "walks_fm", "walks_ov"]:
		if only == "" or only == part:
			print("-- ", part)
			if part.begins_with("walks_"):
				await _walks(part.right(2), args[2].split(",") if args.size() > 2 else PackedStringArray())
			else:
				await call("_" + part)
	print("%d checks, %d failed" % [checks, failures])
	market.queue_free()
	await ticks(3)
	get_tree().leave(1 if failures else 0)


func _stand(at: Vector3) -> void:
	market.player.global_position = at
	market.player.velocity = Vector3.ZERO
	region.settle(at)
	await ticks(4)


func _outside(d: RegionInteriors.Door, far := 1.5) -> Vector3:
	return d.at * Vector3(0, 0.12, far)


# --- What there is --------------------------------------------------------------------------

func _census() -> void:
	var kinds := {}
	var doorless := []
	var meshes := {}
	for h in houses.homes:
		kinds[h.kind()] = kinds.get(h.kind(), 0) + 1
		if h.doors.is_empty() and h.kind() != "open":
			doorless.append(h.id)
		if h.info.get("mesh", ""):
			meshes[h.info.mesh] = true
	print("      ", kinds)
	check(doorless.is_empty(), "every building with rules has a door to hang them on %s" % str(doorless))
	check(meshes.size() == houses.homes.filter(func(h: RegionInteriors.Home) -> bool: return h.info.get("mesh", "") != "").size(), "no two addresses share a room (%d rooms)" % meshes.size())
	var orphans := region.people.people.filter(func(r: RegionPeople.Resident) -> bool: return not houses.by_id.has(r.data.home))
	check(orphans.is_empty(), "everybody lives behind a door that opens (%d do not)" % orphans.size())
	var bare := houses.homes.filter(func(h: RegionInteriors.Home) -> bool: return h.info.has("mesh") and (not h.info.has("note") or h.info.get("lights", []).is_empty()))
	check(bare.is_empty(), "every room has a lamp and something to find in it %s" % str(bare.map(func(h: RegionInteriors.Home) -> String: return h.id)))
	var ids := {}
	for c in houses.chests():
		ids[c.id] = true
	check(ids.size() == houses.chests().size() and ids.size() > 40, "%d chests, each with a name of its own" % ids.size())


# --- Who may go in ------------------------------------------------------------------------------

func _rules() -> void:
	houses.forget()
	region.memory.met = {}
	var home: RegionInteriors.Home = houses.by_id.wf13
	var d := home.doors[0]
	Game.minutes = 11 * 60.0
	await _stand(_outside(d))
	check(d.use.prompt.begins_with("Knock"), "a stranger knocks: " + d.use.prompt)
	d.use.interact(market.player)
	check(d.want == 0.0, "nobody home, nobody opens")
	region.memory.met["Harl"] = 1
	houses.tend(market.player.global_position)
	check(d.use.prompt.begins_with("Open"), "a friend of Harl's may go in: " + d.use.prompt)
	d.use.cooldown_left = 0.0
	d.use.interact(market.player)
	await ticks(60)
	check(d.is_open() and d.solid.disabled and home.shown, "the door swings and lets them through")
	region.memory.met = {}
	houses.forget()
	Game.minutes = 23 * 60.0
	await _stand(_outside(d))
	d.want = 0.0
	d.by_player = false
	await ticks(90)
	check(not d.solid.disabled and not houses.welcome(home), "locked at night: " + houses.refusal(home))
	Game.minutes = 7.2 * 60.0
	region.people.look_up()
	var early: RegionInteriors.Home
	for h in houses.homes:
		if h.kind() == "home" and not early and h.info.owners.any(func(n: String) -> bool: return region.people.home_of(region.people.by_name[n]) == h.id):
			early = h
	if early:
		await _stand(_outside(early.doors[0]))
		early.doors[0].use.interact(market.player)
		check(early.doors[0].want != 0.0 and houses.state.friends.has(early.id), "somebody is in at %s and opens" % early.info.title)
	var shop: RegionInteriors.Home = houses.by_id.wf20
	Game.minutes = 11 * 60.0
	await _stand(_outside(shop.doors[0], 3.0))
	await ticks(90)
	check(shop.doors[0].is_open(), "the pawn shop stands open in its hours")
	Game.minutes = 20 * 60.0
	await ticks(200)
	check(not shop.doors[0].is_open() and houses.refusal(shop) == "Pawn shop is closed. It opens at 8:00.", "and is shut after them")
	await _stand(shop.middle + Vector3.UP * 0.2)
	check(houses.inside == shop and houses.welcome(shop), "nobody is ever locked in")
	var empty: RegionInteriors.Home = houses.by_id.up25
	Game.minutes = 11 * 60.0
	check(not houses.welcome(empty), "the empty house is locked: " + houses.refusal(empty))
	var office: RegionInteriors.Home = houses.by_id.up22
	await _stand(office.middle + Vector3.UP * 0.3)
	var key: Interactable
	for it: Interactable in office.room.find_children("*", "Interactable", true, false):
		if it.prompt.begins_with("Take the key"):
			key = it
	check(key != null, "its key hangs in the council house")
	if key:
		key.interact(market.player)
	check(houses.welcome(empty), "and opens it")
	var trade := houses.trade_at("aq0")
	check(trade.keeper == "Durra" and trade.open and trade.title == "Smithy", "shops can be asked for their keeper: %s" % str(trade))
	check(houses.trade_at("wf19").counter is Vector3 and houses.trade_at("wf19").customer is Vector3, "and for their counter")


# --- Remembering ---------------------------------------------------------------------------------

func _keep() -> void:
	var path := "user://test_homes.json"
	houses.forget()
	var h: RegionInteriors.Home = houses.by_id.aq10
	region.memory.met = {"Durra": 1}
	Game.minutes = 12 * 60.0
	await _stand(_outside(h.doors[0]))
	h.doors[0].use.interact(market.player)
	houses.state.dark["aq10"] = true
	houses.state.chests["aq10_chest0"] = true
	check(houses.write(path) == OK, "doors, lamps and chests are written")
	houses.forget()
	h.doors[0].want = 0.0
	h.doors[0].by_player = false
	await ticks(60)
	check(not h.doors[0].is_open(), "the door is shut again")
	check(houses.read(path), "and read back")
	await ticks(30)
	check(h.doors[0].is_open() and h.kept_dark and houses.state.chests.has("aq10_chest0"), "the door stands open, the lamps are out, the chest is up")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ nonsense")
	file.close()
	check(not houses.read(path) and houses.state.dark.has("aq10"), "a broken file changes nothing")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check("homes.json" in Traveler.FILES, "a new journey starts with every door as it was")
	houses.forget()
	region.memory.met = {}


# --- Things in rooms -----------------------------------------------------------------------------------

func _handle() -> void:
	var tried := 0
	var dumb := []
	Game.minutes = 12 * 60.0
	for h in houses.homes:
		houses._furnish(h) if h.room == null else null
		for it: Interactable in h.room.find_children("*", "Interactable", true, false):
			if it.prompt in ["", "Use"] or it.interacted.get_connections().is_empty():
				dumb.append(h.id)
			it.interact(market.player)
			tried += 1
			while market.hud.in_dialogue():
				market.hud.advance_dialogue()
	check(dumb.is_empty(), "all %d things to handle answer %s" % [tried, str(dumb)])
	check(market.player.input_enabled, "and give the player back")
	var full := houses.chests().filter(func(c: Dictionary) -> bool: return Belongings.looted.has("chest:" + String(c.id)) or Belongings.piles.has("chest:" + String(c.id)))
	check(full.size() == houses.chests().size(), "%d of %d chests give what they hold" % [full.size(), houses.chests().size()])
	houses.forget()
	for h in houses.homes:
		houses._drop_room(h)
	await ticks(2)


# --- Residents ----------------------------------------------------------------------------------------

func _folk() -> void:
	houses.forget()
	# Someone sets off in the morning; their own front door has to let them out.
	var r: RegionPeople.Resident = region.people.by_name["Durra"]
	var h: RegionInteriors.Home = houses.by_id[r.data.home]
	var leaving: Array = r.day.filter(func(row: Array) -> bool: return int(row[1]) == int(r.data.work))[0]
	Game.minutes = float(leaving[0]) - 0.5
	region.people.look_up()
	await _stand(_outside(h.doors[0], 6.0))
	Game.clock_running = true
	var opened := false
	var through := false
	for i in 60 * 40:
		await get_tree().physics_frame
		if r.body and r.at.distance_to(h.doors[0].at.origin) < 0.5:
			through = true
			opened = opened or h.doors[0].is_open()
	Game.clock_running = false
	check(through and opened, "Durra opens the door on the way out (%s, %s)" % [through, opened])
	check(not h.doors[0].is_open(), "and it is shut behind her")
	Game.minutes = 1440 + 180.0
	region.people.look_up()
	await _stand(h.middle + Vector3.UP * 0.2)
	region.people.gather(h.middle, true)
	await ticks(5)
	check(r.body != null and r.act == "sleep" and r.body.has_meta(&"covers"), "at three in the morning she is in bed")
	var flat := r.body != null and absf(r.body.global_basis.y.normalized().y) < 0.1
	check(flat, "lying down")
	# Fine paths through furniture: every walk indoors keeps clear of what stands there.
	var stuck := {}
	for id: String in houses.by_id:
		var home: RegionInteriors.Home = houses.by_id[id]
		var ways: Array = home.info.get("ways", [])
		for i in ways.size():
			for q: Array in ways[i]:
				for s: Array in home.info.solids:
					var local := Vector2(q[0] - s[0], q[1] - s[2]).rotated(deg_to_rad(s[6]))
					if absf(local.x) < s[3] * 0.5 + 0.15 and absf(local.y) < s[5] * 0.5 + 0.15 and s[1] - s[4] * 0.5 < home.info.bounds[1] + 1.0:
						stuck[id] = home.info.spots[i][0]
	check(stuck.is_empty(), "no indoor path runs through furniture %s" % str(stuck))


# --- The player's own feet --------------------------------------------------------------------------------

func _go(points: Array, limit := 14.0) -> float:
	var player := market.player
	var left := int(limit * 60)
	for p: Vector3 in points:
		while left > 0:
			var to := p - player.global_position
			to.y = 0.0
			if to.length() < 0.22:
				break
			player.scripted_move = to.normalized() * (0.5 if to.length() < 0.8 else 1.0)
			await get_tree().physics_frame
			left -= 1
	player.scripted_move = Vector3.ZERO
	var end: Vector3 = points[-1]
	return Vector2(player.global_position.x - end.x, player.global_position.z - end.z).length()


## From the street through the door to the farthest place in the room and back,
## with the player's capsule and nothing switched off but the crowd.
func _walks(district: String, wanted: PackedStringArray) -> void:
	market.player.input_enabled = false
	region.people.process_mode = Node.PROCESS_MODE_DISABLED
	Game.minutes = 12 * 60.0
	for h in houses.homes:
		if h.id.left(2) != district and not (district == "fm" and h.id.left(2) == "wd") or h.doors.is_empty() or (wanted and h.id not in wanted):
			continue
		var d := h.doors[0]
		await _stand(_outside(d, 1.35 if h.info.has("place") else 1.7))
		d.want = RegionInteriors.AJAR
		d.by_player = true
		await ticks(50)
		var start := market.player.global_position
		var points := [_outside(d, 0.4), d.at * Vector3(0, 0, -0.6)]
		var far := 0
		var ways: Array = h.info.get("ways", [])
		for i in ways.size():
			if ways[i].size() > ways[far].size() and not String(h.info.spots[i][0]).begins_with("sit"):
				far = i
		if ways.is_empty():
			points.append(d.at * Vector3(0, 0, -1.6))
		else:
			for q: Array in ways[far]:
				points.append(h.at * Vector3(q[0], h.info.bounds[1], q[1]))
		var gap := await _go(points)
		var level_ := market.player.global_position.y - (h.at * Vector3(0, h.info.bounds[1] if h.info.has("bounds") else 0.0, 0)).y
		var in_it: bool = houses.at_point(market.player.global_position) == h or not h.info.has("bounds")
		var hit := market.player.get_last_slide_collision()
		var by: String = str(hit.get_collider().name) if hit else "nothing"
		points.reverse()
		var back := await _go(points + [start])
		check(gap < 0.35 and in_it and back < 0.4, "%s %s: in and out (%.2f, %.2f m short, %.2f m up, at %s, last touched %s)" % [h.id, h.info.title, gap, back, level_, h.at.affine_inverse() * market.player.global_position if back > 0.4 else Vector3.ZERO, by])
		d.want = 0.0
		d.by_player = false
	market.player.input_enabled = true
	region.people.process_mode = Node.PROCESS_MODE_INHERIT
