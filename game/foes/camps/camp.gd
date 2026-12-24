## A camp somebody set up on purpose: where they sleep, cook, sit, keep things and
## stand guard. Plans are data, laid out round the middle of a den; every piece is
## seated by Placement, so the same plan stands on any ground in any land.
##
## A plan:
##   turn      degrees the whole of it is turned
##   pieces    [piece, x, z, yaw, more]: a CampArt piece, "kit:" and a piece of the
##             region's kit, or "rack". `more` may hold rule, size, reach (metres it
##             may move to find room) and with (the number of the piece before it
##             that it belongs on, like a pot over a fire).
##   lights    [x, z, y, size]: flames, by the piece at the same place
##   paths     [[x, z], [x, z], half width]: ground worn bare
##   posts     [x, z, yaw, activity, seat]: where people stand or sit, and what they
##             do there. Those listed first are taken first; `seat` true is on a log.
class_name Camp
extends Node3D

const RULE := {
	"tent": Placement.LEVEL, "tent_captain": Placement.LEVEL, "lean_to": Placement.LEVEL, "fire_ring": Placement.LEAN, "cook_tripod": Placement.LEVEL, "table": Placement.LEVEL, "rack": Placement.LEVEL,
	"log_seat": Placement.LEAN, "bedroll": Placement.LEAN, "bedroll_b": Placement.LEAN, "crate": Placement.LEAN, "crates": Placement.LEAN, "barrel": Placement.LEAN, "sacks": Placement.LEAN,
	"stakes": Placement.POST, "torch": Placement.POST, "hide_frame": Placement.POST,
}

## Metres kept free of bushes round a piece, where it is not one and a half.
const CLEARS := {"fire_ring": 2.6, "tent": 2.6, "tent_captain": 3.2, "lean_to": 2.4, "table": 2.0}
## Metres of grass pressed flat under a piece.
const FLATTENS := {"tent": 1.3, "tent_captain": 1.8, "lean_to": 1.2, "bedroll": 1.0, "bedroll_b": 1.0}

const PLANS := {
	## Four thieves and a road to watch: nothing here they could not leave behind.
	&"lookout": {
		turn = 0.0,
		pieces = [
			["fire_ring", 0.0, 5.2, 0.0], ["log_seat", -1.75, 5.4, 80.0], ["log_seat", 0.3, 7.0, 185.0],
			["bedroll", 3.4, 7.4, 60.0], ["bedroll_b", 3.9, 5.4, 85.0], ["lean_to", -4.6, 7.6, 215.0],
			["crates", 5.6, 2.4, 20.0], ["sacks", 4.4, 1.2, -15.0], ["barrel", 6.6, 1.0, 0.0],
			["stakes", -6.4, 2.0, 80.0], ["torch", -5.2, -0.4, 0.0],
		],
		lights = [[0.0, 5.2, 0.0, 1.0], [-5.2, -0.4, 1.72, 0.30]],
		paths = [[[0, 6], [0, -1], 1.3], [[0, 5], [5, 2], 0.8], [[0, 5], [-5, 1], 0.9]],
		posts = [[-4.2, 1.0, 80.0, "look_out", false], [-1.72, 5.4, -100.0, "sit_talk", true], [0.3, 6.98, 0.0, "sit", true], [4.2, 3.0, -60.0, "count", false], [1.4, 4.0, 130.0, "drink", false]],
	},
	## The band's home: one way in, a captain's tent that sees it, and a wall of
	## stakes where the ground does not guard itself.
	&"stronghold": {
		turn = 0.0,
		pieces = [
			["fire_ring", 0.0, 5.5, 0.0], ["cook_tripod", 0.0, 5.5, 0.0, {with = 0}],
			["log_seat", -2.3, 5.4, 90.0], ["log_seat", 2.3, 5.6, 90.0], ["log_seat", 0.1, 7.9, 180.0],
			["tent_captain", 0.0, 13.2, 0.0], ["kit:banner_pole", 2.9, 11.6, 0.0],
			["tent", -7.2, 10.4, -40.0], ["tent", -9.6, 6.2, -70.0], ["tent", 7.4, 10.6, 40.0],
			["table", 6.2, 5.2, 80.0], ["barrel", 7.6, 3.9, 0.0], ["sacks", 7.8, 6.3, 70.0],
			["crates", 10.4, 1.6, 95.0], ["crate", 10.6, 3.4, 60.0], ["barrel", 9.3, 0.4, 0.0], ["kit:cargo_b", 11.4, -1.6, 10.0, {size = 0.8}],
			["rack", -6.6, 2.0, 90.0], ["hide_frame", -10.4, 2.6, 75.0],
			["stakes", -12.6, 0.6, 85.0], ["stakes", -12.9, 4.0, 95.0], ["stakes", -12.6, 7.4, 105.0], ["stakes", 13.2, 4.4, -95.0], ["stakes", 13.0, 7.8, -100.0],
			["stakes", -6.2, 15.2, 160.0], ["stakes", 6.2, 15.4, 200.0],
			["torch", -9.6, -1.6, 0.0], ["torch", 8.4, -2.4, 0.0], ["torch", -1.9, 11.0, 0.0],
		],
		lights = [[0.0, 5.5, 0.0, 1.0], [-9.6, -1.6, 1.72, 0.30], [8.4, -2.4, 1.72, 0.30], [-1.9, 11.0, 1.72, 0.30]],
		paths = [[[0, 11], [0, -1], 1.5], [[0, 5], [-7, 9], 1.0], [[0, 5], [7, 9], 1.0], [[0, 4], [10, 0], 1.0], [[0, 4], [-10, -1], 1.0]],
		posts = [
			[0.0, 10.4, 0.0, "idle_hands", false], [-9.0, 0.0, 30.0, "look_out", false], [-2.27, 5.4, -90.0, "sit_talk", true], [2.27, 5.6, 90.0, "eat", true], [8.2, -1.0, -20.0, "look_out", false],
			[0.1, 7.88, 0.0, "sit", true], [5.2, 5.2, -100.0, "work_counter", false], [9.0, 2.2, -90.0, "count", false], [0.9, 4.2, 145.0, "stir", false], [-5.6, 2.2, 90.0, "inspect", false],
		],
	},
	## Hunters on the move: two slopes of hide, a kill to work on, no walls.
	&"hunters": {
		turn = 0.0,
		pieces = [
			["fire_ring", 0.0, 0.0, 0.0], ["log_seat", -1.9, 0.2, 95.0],
			["lean_to", -1.0, 4.2, 0.0], ["lean_to", 3.8, 2.6, 50.0],
			["hide_frame", 4.6, -1.8, -40.0], ["hide_frame", 2.9, -3.6, -20.0], ["sacks", -4.6, 2.6, 30.0], ["bedroll_b", 1.6, 2.4, 20.0],
		],
		lights = [[0.0, 0.0, 0.0, 1.0]],
		paths = [[[0, 0], [4, -2], 0.9], [[0, 0], [-1, 3], 0.9]],
		posts = [[-1.87, 0.2, -85.0, "sew", true], [3.9, -1.0, 140.0, "inspect", false], [0.5, -1.5, 160.0, "drink", false], [-4.0, -2.0, 20.0, "look_out", false]],
	},
}

var plan: Dictionary
var land: Node3D
var seats: Array[Placement.Seat] = []
## What found no room, for the test: [piece, why].
var left_out := []
## Where people belong: {at, yaw, doing}. The land's coordinates.
var posts: Array[Dictionary] = []


func _init(id: StringName, on: Node3D) -> void:
	plan = PLANS[id]
	land = on
	name = "Camp"


var done := false
var _turn := 0.0
var _taken: Array = []


## A place in the plan, on the land.
func _out(x: float, z: float) -> Vector2:
	var v := Vector3(x, 0, z).rotated(Vector3.UP, _turn)
	return Vector2(global_position.x + v.x, global_position.z + v.z)


## Puts everything down round where this node stands.
func build() -> void:
	while not done:
		step()


## The next piece only, so that a camp can rise over many frames while the
## traveler is still far off.
func step() -> void:
	if done:
		return
	_turn = deg_to_rad(float(plan.turn))
	if seats.size() < (plan.pieces as Array).size():
		_piece(plan.pieces[seats.size()])
		return
	for row: Array in plan.lights:
		_light(_out(row[0], row[1]), row)
	for row: Array in plan.posts:
		_post(row)
	done = true


func _piece(row: Array) -> void:
	var id: String = row[0]
	var more: Dictionary = row[4] if row.size() > 4 else {}
	var kit := id.begins_with("kit:")
	var key := id.trim_prefix("kit:")
	var mesh: Mesh = load(RegionPlaces.KIT % key) if kit else YardArt.piece("rack") if id == "rack" else CampArt.camp_piece(id)
	var at: Vector2 = _out(row[1], row[2])
	var rule: StringName = more.get("rule", RULE.get(id, Placement.POST if key == "banner_pole" else Placement.LEAN))
	var size: float = more.get("size", 1.0)
	var yaw := float(row[3]) + float(plan.turn)
	var seat: Placement.Seat
	if more.has("with"):
		var on: Placement.Seat = seats[more.with]
		if on == null:
			seats.append(null)
			return
		seat = Placement.seat(land, mesh, on.transform.origin.x, on.transform.origin.z, yaw, rule, {size = size, foot = ""})
	else:
		seat = Placement.seat_near(land, mesh, at.x, at.y, yaw, rule, {size = size, taken = _taken, world = get_world_3d()}, float(more.get("reach", 3.0)))
	if not seat.ok:
		left_out.append([id, seat.words()])
		seats.append(null)
		return
	seats.append(seat)
	var solids: Array = land.bank.kit[key].get("solids", []) if kit else CampArt.SOLIDS.get(id, [])
	var it := Placement.put(self, seat, Looks.painted() if kit else null, solids.filter(func(s: Array) -> bool: return s.size() < 9))
	_leaning(seat, solids)
	it.name = key.to_pascal_case()
	if more.has("with") or id == "fire_ring":
		it.set_meta(&"placed_group", 7)
	# As it stands, with a little air round it so that people can pass.
	var box := Placement.Box.of(mesh, seat.transform, 0.96)
	box.half += Vector3(0.12, 0.0, 0.12)
	_taken.append(box)


## Tent walls, whose collision leans to the side: a ninth number, its roll.
func _leaning(seat: Placement.Seat, solids: Array) -> void:
	var body := StaticBody3D.new()
	for s: Array in solids:
		if s.size() < 9:
			continue
		var shape := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = Vector3(s[3], s[4], s[5])
		shape.shape = form
		shape.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(-float(s[8]))), Vector3(s[0], s[1], s[2]))
		body.add_child(shape)
	if body.get_child_count() == 0:
		body.free()
		return
	add_child(body)
	body.global_transform = seat.transform.orthonormalized()


## The flame goes where its fire or torch really came to stand.
func _light(at: Vector2, row: Array) -> void:
	var best: Placement.Seat
	var near := 4.5
	for i in seats.size():
		if seats[i] and plan.pieces[i][0] == ("fire_ring" if float(row[2]) < 1.0 else "torch"):
			var o := seats[i].transform.origin
			var off := Vector2(o.x, o.z).distance_to(at)
			if off < near:
				near = off
				best = seats[i]
	if best:
		var fire := CampFire.new(row[3])
		add_child(fire)
		fire.global_position = best.transform * Vector3(0, row[2], 0)


func _post(row: Array) -> void:
	var p: Vector2 = _out(row[0], row[1])
	var yaw := deg_to_rad(float(row[2])) + _turn
	if row[4]:
		# On the log nearest to it, wherever that ended up, facing the fire.
		var log_: Placement.Seat
		var near := 3.5
		for i in seats.size():
			if seats[i] and plan.pieces[i][0] == "log_seat":
				var o := seats[i].transform.origin
				if Vector2(o.x, o.z).distance_to(p) < near:
					near = Vector2(o.x, o.z).distance_to(p)
					log_ = seats[i]
		if log_ == null:
			return
		var fire := seats[0].transform.origin if seats[0] else global_position
		var o := log_.transform.origin
		var to := Vector2(fire.x - o.x, fire.z - o.z)
		# They stand before it and sit back onto it.
		var by := Vector2(o.x, o.z) + to.normalized() * 0.72
		posts.append({"at": Vector3(by.x, land.height(by.x, by.y), by.y), "yaw": atan2(-to.x, -to.y), "doing": row[3], "seat": log_.transform * Vector3(0, 0.43, 0)})
		return
	var at := Placement.spot(land, p.x, p.y, Placement.PERSON, get_world_3d(), 3.0)
	if at == Vector3.INF:
		return
	var room := Placement.Box.make(Transform3D(Basis(), at), Vector3.UP, Vector3(0.7, 1.4, 0.7))
	for other: Placement.Box in _taken:
		if room.meets(other):
			return
	posts.append({"at": at, "yaw": yaw, "doing": row[3]})


## Ground worn by feet, asked of the land once, before anybody comes near.
static func tread(id: StringName, x: float, z: float, on: Node3D) -> void:
	var plan_: Dictionary = PLANS[id]
	var turn := deg_to_rad(float(plan_.turn))
	var rows := []
	for p: Array in plan_.paths:
		var ends := []
		for e: Array in [p[0], p[1]]:
			var v := Vector3(e[0], 0, e[1]).rotated(Vector3.UP, turn)
			ends.append(Vector2(x + v.x, z + v.z))
		rows.append([ends[0], ends[1], p[2]])
	# Grass is pressed flat under beds and canvas, and no bush grows through them.
	var rounds := []
	for p: Array in plan_.pieces:
		var v := Vector3(p[1], 0, p[2]).rotated(Vector3.UP, turn)
		var at := Vector2(x + v.x, z + v.z)
		rounds.append([at, CLEARS.get(p[0], 1.5)])
		if p[0] in FLATTENS:
			rows.append([at, at, FLATTENS[p[0]]])
	if on.get("land") and on.land.has_method("tread"):
		on.land.tread(rows)
	if on.get("growth") and on.growth.has_method("clear"):
		on.growth.clear(rounds)
