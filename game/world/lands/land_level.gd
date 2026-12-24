## The scene of a land across the sea: traveler, camera, screens, light and the
## land itself. What differs between lands is only the bank its Region loads.
class_name LandLevel
extends Level

@onready var region: FarLand = $Region


func _ready() -> void:
	super()
	for p: Array in region.bank.plan.get("walk", []):
		benchmark_route.append(Vector3(p[0], 0, p[1]))
	hud.set_reset("Back to the landing", _back_to_landing)
	hud.set_objective(region.bank.plan.get("words", ""))
	add_child(Frontier.new())
	region.step_ashore()
	Perf.record_load("Launch to %s ready" % World.title(region.id), Time.get_ticks_msec())


func _back_to_landing() -> void:
	hud.resume()
	if Foes.hunted() or player.combat.fighter.is_down():
		Game.say("Not now.")
		return
	region.step_ashore()


func _unhandled_input(event: InputEvent) -> void:
	# There is no market to reset here, and the story so far must not be cleared.
	if event.is_action_pressed("reset"):
		if not hud.is_paused() and not hud.in_dialogue():
			_back_to_landing()
		return
	super(event)
