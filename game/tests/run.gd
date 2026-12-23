# godot --headless --script tests/run.gd -- <test name>
# Loads a test node after the autoloads (Game, Perf) exist, so test scripts
# can use typed game classes. Test names: market, characters, regions,
# outskirts, env004, hours, assets, route_plan, interaction, scenes, leaks,
# villagers, greater [part], progress, horizon, horizon_pictures (needs a renderer), combat [part], tour, fight_pictures and
# fight_scene (pictures; need a renderer).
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
	root.add_child.call_deferred(test)
