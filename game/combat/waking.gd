## What follows when the traveler falls to something that means it: darkness, then
## a bed at the nearest inn, some hours later and a little poorer (Honri's rule,
## DR-23.13). Nothing carried is lost, nothing learned is lost, and whoever won
## goes home. An afterlife to walk through may one day come between.
class_name Waking
extends Node

signal woke(at: String, paid: int)

## Where one can wake: [name, x, z, way to face in degrees]. Outside the door,
## clear of the tables.
const RESTS := [["the inn on the Golden Waterfront", -21.6, 108.0, 90.0]]
const HOURS := 7.0
## The night's price: some for everyone, more for the experienced.
const FEE := 8
const FEE_PER_LEVEL := 3

var level: Level
var asleep := false


func _ready() -> void:
	name = "Waking"
	level = get_parent()
	level.player.combat.yielded.connect(_on_fall)


static func fee() -> int:
	return FEE + FEE_PER_LEVEL * (Progress.level() - 1)


func _on_fall() -> void:
	var combat := level.player.combat
	if asleep or not combat.fighter.mortal:
		return
	asleep = true
	combat.set_slow(false)
	level.player.input_enabled = false
	Game.say("You fall.", 3.0)
	await get_tree().create_timer(2.4).timeout
	if not is_inside_tree():
		return
	await Realms._fade_to(1.0)
	var region := level.get_node_or_null("Region") as Land
	var rest := nearest(level.player.global_position, region.rests() if region else RESTS)
	var paid := lie_down(rest)
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	await Realms._fade_to(0.0)
	level.player.input_enabled = true
	asleep = false
	Game.say("You wake at %s.%s" % [rest[0], " The night cost %d coins." % paid if paid > 0 else " The keeper won't hear of payment."], 7.0)
	woke.emit(rest[0], paid)


static func nearest(from: Vector3, among: Array = RESTS) -> Array:
	var best: Array = among[0]
	for r: Array in among:
		if Vector2(from.x - r[1], from.z - r[2]).length() < Vector2(from.x - best[1], from.z - best[2]).length():
			best = r
	return best


## Everything that changes while the screen is dark. Returns what was paid.
func lie_down(rest: Array) -> int:
	var player := level.player
	for f in get_tree().get_nodes_in_group(&"frontier"):
		f.clear()
	Game.minutes += HOURS * 60.0
	var at := Vector3(rest[1], 0.0, rest[2])
	var region := level.get_node_or_null("Region") as Land
	if region:
		at.y = region.height(at.x, at.z)
		region.settle(at)
	player.global_position = at + Vector3.UP * 0.4
	player.velocity = Vector3.ZERO
	player.combat.calm()
	player.avatar.rotation.y = deg_to_rad(rest[3])
	if level.camera_rig:
		level.camera_rig.snap_behind()
	# Coins belong to the traveler's belongings, where there are any.
	var purse := get_node_or_null("/root/Belongings")
	return purse.pay_up_to(fee()) if purse and purse.has_method("pay_up_to") else 0
