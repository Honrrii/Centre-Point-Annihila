# godot --headless --script tests/run.gd -- <test name>
# Loads a test node after the autoloads (Game, Perf) exist, so test scripts
# can use typed game classes. Test names: market, characters, regions,
# outskirts, env004, placement, hours, assets, route_plan, interaction, scenes, leaks,
# villagers, steps, greater [part], interiors [part], wild [part], armory [part], progress, horizon, combat [part],
# foes [part], creator [part], landscape [part],
# serpent, creator_speed; and with a renderer tour, fight_pictures, fight_scene, wild_pictures,
# horizon_pictures and creator_pictures.
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var test_name := args[0] if not args.is_empty() else "market"
	var script := load("res://tests/test_%s.gd" % test_name) as GDScript
	if script == null or not script.can_instantiate():
		# A missing test or one with a parse error: fail at once rather than
		# leave a CI job waiting for a quit that never comes.
		printerr("no test named ", test_name, ", or it failed to compile")
		quit(2)
		return
	var test: Node = script.new()
	test.name = "Test"
	# TRAVELER=dwarf plays any test as somebody made in the creator.
	if OS.has_environment("TRAVELER"):
		var who := CharacterLook.of(OS.get_environment("TRAVELER"))
		var start: Dictionary = SpeciesLibrary.species(who.species).presets()[-1]
		for id: String in start.values:
			who.set_value(id, start.values[id])
		root.get_node("Traveler").look = who
		print("Played as ", who.species)
	root.add_child.call_deferred(test)


var _leaving := false

## How every test ends, instead of quit(). A sound cut off by the program's end
## counts as a leak, and by now almost anything may be making one: chimes, doors,
## frogs. So the world is stopped, then hushed, then given a moment to let go.
func leave(code := 0) -> void:
	if _leaving:
		return
	_leaving = true
	Engine.time_scale = 1.0
	paused = true
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for player in root.find_children("*", kind, true, false):
			player.stop()
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(code)
