# xvfb-run godot --fixed-fps 12 --disable-vsync --script tests/run.gd -- wild_pictures <out_dir> <shot,..> [hour]
# Pictures of the peaceful animals and giants where they live. shots: a herd's
# id, a giant's id, swarm:number (its row in homes.json), or a den's id.
# herd@metres stands that far off. Needs a renderer. Not a pass/fail test.
extends "res://tests/test_foe_pictures.gd"


var shots := int(OS.get_environment("SHOTS")) if OS.has_environment("SHOTS") else 1  # of each


func den(shot: String) -> void:
	var parts := shot.split("@")
	var far := float(parts[1]) if parts.size() > 1 else 0.0
	var h := region.wildlife.herd(parts[0])
	if h:
		await herd(h, far if far > 0.0 else 9.0)
		return
	var g: WildGiant = region.colossus.giant(parts[0])
	if g:
		await giant(g, far if far > 0.0 else 19.0)
		return
	if parts[0].is_valid_int():
		await swarm(region.wildlife.swarms[int(parts[0])], far if far > 0.0 else 7.0)
		return
	await super(shot)


func herd(h: Herd, far: float) -> void:
	market.hud.hide()
	var c := Vector2(h.row.x, h.row.z)
	await stand(c + Vector2(0, 60), Vector3(c.x, region.height(c.x, c.y) + 3.0, c.y + 20))
	look(Vector3(c.x, region.height(c.x, c.y) + 20.0, c.y + 30), Vector3(c.x, 0, c.y))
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
	await wait(0.1)
	for turn: float in sides(a.global_position, far, float(a.kind.height), PI - a.rotation.y - 0.7).slice(0, shots):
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
	await wait(0.1)
	for turn: float in sides(at, far, 8.0, yaw + PI + 0.6).slice(0, shots):
		var eye := at + Vector3(sin(turn) * far, 0, cos(turn) * far)
		eye.y = region.height(eye.x, eye.z) + 1.7
		region.settle(at, eye)
		look(eye, at + Vector3.UP * minf(5.0, float(CreatureModel.kit(g.row.kind).facts.height) * 0.55))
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


## Two sides from which something `tall` can be seen from `far` off, past the trunks.
func sides(at: Vector3, far: float, tall: float, first: float) -> Array:
	var space := market.get_world_3d().direct_space_state
	var best := []
	for i in 24:
		var turn := first + TAU * i / 24.0
		var eye := at + Vector3(sin(turn) * far, 0, cos(turn) * far)
		eye.y = region.height(eye.x, eye.z) + 1.7
		var ball := PhysicsShapeQueryParameters3D.new()
		ball.shape = SphereShape3D.new()
		ball.shape.radius = minf(far * 0.4, 5.0)
		ball.transform.origin = eye + Vector3.UP * 3.0
		ball.collision_mask = 1
		var bad := 0.4 * space.intersect_shape(ball, 8).size() + 0.02 * minf(i, 24 - i) + absf(eye.y - at.y) * 0.15
		for up: float in [0.3, 0.6, 0.9]:
			for off: float in [-0.12, 0.0, 0.12]:
				var to := at + Vector3.UP * tall * up + (eye - at).cross(Vector3.UP) * off * tall / far * 1.6
				bad += float(not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, 1)).is_empty())
		best.append([bad, turn])
	best.sort()
	for other: Array in best.slice(1):
		if absf(angle_difference(other[1], best[0][1])) > 1.2:
			return [best[0][1], other[1]]
	return [best[0][1]]
