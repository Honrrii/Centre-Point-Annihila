# xvfb-run godot --fixed-fps 12 --disable-vsync --script tests/run.gd -- wild_pictures <out_dir> <shot,..> [hour]
# Pictures of the peaceful animals and giants where they live. shots: a herd's
# id, a giant's id, swarm:number (its row in homes.json), or a den's id.
# herd@metres stands that far off. Needs a renderer. Not a pass/fail test.
extends "res://tests/test_foe_pictures.gd"


func den(shot: String) -> void:
	var parts := shot.split("@")
	var far := float(parts[1]) if parts.size() > 1 else 0.0
	var h := region.wildlife.herd(parts[0])
	if h:
		await herd(h, far if far > 0.0 else 9.0)
		return
	var g := region.colossus.giant(parts[0])
	if g:
		await giant(g, far if far > 0.0 else 26.0)
		return
	if parts[0].is_valid_int():
		await swarm(region.wildlife.swarms[int(parts[0])], far if far > 0.0 else 7.0)
		return
	await super(shot)


func herd(h: Herd, far: float) -> void:
	market.hud.hide()
	var c := Vector2(h.row.x, h.row.z)
	await stand(c + Vector2(0, 60), Vector3(c.x, region.height(c.x, c.y) + 3.0, c.y + 20))
	h.wake()
	await wait(9.0)
	var mid := Vector3.ZERO
	for a in h.animals:
		mid += a.global_position
	mid /= h.animals.size()
	var a: Animal = h.animals[0]
	for b in h.animals:
		if b.global_position.distance_to(mid) < a.global_position.distance_to(mid):
			a = b
	for turn: float in [0.4, 2.6]:
		var at := a.global_position
		var tall := float(a.kind.height)
		var eye := at + Vector3(sin(turn) * far, 0, cos(turn) * far)
		eye.y = maxf(region.height(eye.x, eye.z) + minf(1.6, 0.4 + tall), at.y + tall * 0.6)
		region.settle(at, eye)
		look(eye, at + Vector3.UP * tall * 0.5)
		await wait(0.4)
		await shoot("%s_%d" % [h.row.id, int(turn * 10)])


func giant(g: WildGiant, far: float) -> void:
	market.hud.hide()
	var now := g.stance(Game.minutes * Game.seconds_per_minute)
	while not now[2] and g.row.habit != "sleeps":
		Game.minutes += 0.1
		now = g.stance(Game.minutes * Game.seconds_per_minute)
	var at: Vector3 = now[0]
	var yaw: float = now[1]
	await stand(Vector2(at.x, at.z) + Vector2(-sin(yaw - 0.7), -cos(yaw - 0.7)) * 11.0, at + Vector3(0, 3, 20))
	for turn: float in [0.6, -1.0]:
		var eye := at + Vector3(-sin(yaw + turn) * far, 0, -cos(yaw + turn) * far)
		eye.y = region.height(eye.x, eye.z) + 1.7
		region.settle(at, eye)
		look(eye, at + Vector3.UP * 4.5)
		g.tend(camera, 0.05, true)
		await wait(1.0)
		await shoot("%s_%d" % [g.row.id, int(turn * 10)])


func swarm(s: Swarm, far: float) -> void:
	market.hud.hide()
	var c := Vector2(s.row.x, s.row.z)
	var high: float = s.row.get("over", 0.0)
	await stand(c + Vector2(0, 28), Vector3(c.x, region.height(c.x, c.y) + 3.0, c.y + 12))
	look(Vector3(c.x, region.height(c.x, c.y) + 3.0, c.y + 12), Vector3(c.x, 0, c.y))
	await wait(2.0)
	var at := s.places[0]
	for p in s.places:  # the one with most company
		if Array(s.places).filter(func(q: Vector3) -> bool: return q.distance_to(p) < far).size() > Array(s.places).filter(func(q: Vector3) -> bool: return q.distance_to(at) < far).size():
			at = p
	var eye := at + Vector3(far * 0.4, 0, far)
	eye.y = maxf(region.height(eye.x, eye.z) + 1.7, at.y + (2.2 if s.kind.get("swims", false) else 0.3) - high * 0.6)
	region.settle(at, eye)
	look(eye, at)
	await wait(0.2)
	await shoot("swarm_%s_%d" % [s.row.kind, s.get_index()])
