# godot --headless --fixed-fps 60 --script tests/run.gd -- cost [land]
# What a frame costs the processor, without any drawing, at places all over the
# region. Without --fixed-fps an idle limiter hides everything. For comparing two versions on one computer, one after the other; the
# numbers mean nothing by themselves. Not a pass/fail test, and no substitute for
# F7 and Ctrl+F7 on a computer with a graphics card.
extends Node

const PLACES := {"market": Vector2(0, 8), "waterfront": Vector2(-19, 112), "artisan quarter": Vector2(-150, 72), "farmland": Vector2(-160, 306),
	"edge of the wilds": Vector2(-226, 70), "far ruin": Vector2(-430, 36), "stag wood": Vector2(-384, -222), "upper bellhaven": Vector2(-60, -470)}
const FAR := {
	"aster_quay": {"landing": Vector2(-24, 58), "the square": Vector2(0, -50), "headland": Vector2(236, -14)},
	"sylvaris": {"landing": Vector2(-6, 206), "the moot": Vector2(-46, 30), "the grown homes": Vector2(110, 84)},
	"varkhul": {"landing": Vector2(-226, 20), "ring of cinders": Vector2(120, -80), "the court": Vector2(226, 100)},
}
const FRAMES := 900


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var land := args[1] if args.size() > 1 and FAR.has(args[1]) else ""
	var places: Dictionary = FAR[land] if land else PLACES
	var market: Level = load("res://world/lands/%s/%s.tscn" % [land, land] if land else "res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	var region: Node3D = market.get_node("Region")
	Game.minutes = 11.0 * 60.0
	for place: String in places:
		var at: Vector2 = places[place]
		var spot := Vector3(at.x, region.height(at.x, at.y) + 0.1, at.y)
		region.settle(spot)
		market.player.global_position = spot
		market.player.velocity = Vector3.ZERO
		var until := Time.get_ticks_msec() + 3500
		while Time.get_ticks_msec() < until:
			await get_tree().process_frame
		var spans: Array[float] = []
		for i in FRAMES:
			# One step of physics to a frame, as at 60 a second.
			var before := Time.get_ticks_usec()
			await get_tree().process_frame
			spans.append((Time.get_ticks_usec() - before) / 1000.0)
		spans.sort()
		var sum := 0.0
		for s in spans:
			sum += s
		print("COST %-18s average %5.2f ms   worst in a hundred %5.2f ms   nodes %d" % [place, sum / FRAMES, spans[int(FRAMES * 0.99)], Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	print("COST memory %.0f MB" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0))
	get_tree().leave()
