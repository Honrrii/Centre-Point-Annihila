## What Greater Bellhaven remembers: people met, places found, goods taken, the
## hour, the weather and where you stood. Written only when asked, from the
## pause menu, so a fresh start stays a fresh start.
class_name RegionMemory
extends Node

const PATH := "user://greater_bellhaven.json"
const VERSION := 1
## [name, centre x, z, reach, how people refer to it]. Names of districts come from the brief.
const DISTRICTS := [
	["Golden Waterfront", -8.0, 122.0, 66.0], ["Artisan Quarter", -152.0, 72.0, 46.0], ["Grand Crossing", -40.0, -322.0, 46.0], ["Upper Bellhaven", -60.0, -480.0, 118.0],
	["The Bell Terrace", -62.0, -640.0, 40.0], ["The Farmlands", -260.0, 320.0, 130.0], ["Bellhaven Wilds", -330.0, -110.0, 130.0],
]
const FINDS := [
	["the old tower", -334.0, -56.0, 13.0], ["the hollow tree", -398.0, -120.0, 9.0], ["the cave", -478.0, -150.0, 16.0], ["the stone sleeper", -462.0, 82.0, 18.0],
	["the ring of cairns", -214.0, -44.0, 11.0], ["the still pond", -346.0, -124.0, 21.0],
]
const LANDMARKS := [
	["market hall", -2.0, 118.0, 17.0], ["inn", -31.0, 108.0, 10.0], ["harbor office", -29.0, 88.0, 9.0], ["boat shed", -12.0, 158.0, 9.0], ["piers", 20.0, 120.0, 34.0], ["waterfront", -20.0, 120.0, 60.0],
	["smithy", -152.0, 44.0, 8.0], ["guildhall", -188.0, 72.0, 13.0], ["bakery", -136.5, 101.0, 8.0], ["square", -152.0, 72.0, 34.0], ["library", -122.0, -508.0, 15.0], ["concert hall", 2.0, -510.0, 17.0],
	["academy", -108.0, -590.0, 17.0], ["council house", -12.0, -590.0, 16.0], ["big fountain", -62.0, -482.0, 20.0], ["city gate", -46.0, -396.0, 22.0], ["bridge", -40.0, -322.0, 50.0], ["bell", -62.0, -640.0, 30.0],
	["upper terraces", -62.0, -480.0, 140.0], ["old mill", -330.0, 204.0, 16.0], ["far mill", -412.0, 262.0, 16.0], ["orchard", -238.0, 400.0, 46.0], ["farms", -250.0, 320.0, 170.0],
	["ranger's hut", -274.0, -178.0, 24.0], ["woods", -330.0, -110.0, 170.0],
]

signal found(place: String)

var met := {}
var places := {}
var region: Land
## Set by the weather: returns the word for today's sky.
var sky := Callable()
var _clock := 1.0


## Notes a place, and says whether that is worth telling.
func _is_news(place: String) -> bool:
	if places.has(place):
		return false
	places[place] = int(Game.minutes)
	World.find(region.id, place)  # the map's own list outlasts going back to an earlier moment
	return true


## Rows as in DISTRICTS and FINDS, for the land this is.
func districts() -> Array:
	return DISTRICTS


func finds() -> Array:
	return FINDS


static func landmark(at: Vector3) -> String:
	for l: Array in LANDMARKS:
		if Vector2(at.x - l[1], at.z - l[2]).length() < l[3]:
			return l[0]
	return ""


func setup(of: Land) -> void:
	region = of
	var hud := of.level.hud
	hud.add_pause_button("Save this moment", save)
	hud.add_pause_button("Return to saved moment", restore)


func _process(delta: float) -> void:
	_clock -= delta
	if _clock > 0.0 or region == null:
		return
	_clock = 0.5
	var at := region.level.player.global_position
	if at.y < -10.0:
		return
	World.walk(region.id, at)
	for d: Array in districts() + finds():
		if Vector2(at.x - d[1], at.z - d[2]).length() < d[3] and _is_news(d[0]):
			var is_find: bool = d in finds()
			Game.say(("You found %s." if is_find else "%s") % d[0], 4.0)
			found.emit(d[0])


func to_dict() -> Dictionary:
	var d := _moment()
	d.met = met
	d.places = places
	d.taken = (region as GreaterBellhaven).people.shops.taken
	return d


## The part of a saved moment that is the same in every land.
func _moment() -> Dictionary:
	var p := region.level.player
	return {"version": VERSION, "land": String(region.id), "minutes": Game.minutes, "at": [p.global_position.x, p.global_position.y, p.global_position.z], "yaw": region.level.camera_rig.yaw,
		"flags": Game.flags.keys().filter(func(k: Variant) -> bool: return Game.flags[k]).map(func(k: Variant) -> String: return String(k)),
		"weather": region.weather.to_dict(), "avatar_y": p.rotation.y}


func save(path := PATH) -> bool:
	var level := region.level
	level.hud.resume()
	if level.player.global_position.y < -10.0:
		Game.say("Step outside first. Orren's cottage keeps its own memory.")
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		Game.say("The save could not be written: %s" % error_string(FileAccess.get_open_error()), 6.0)
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	Game.say("Saved. Day %d, %s." % [int(Game.minutes) / 1440 + 1, Game.clock_text().get_slice("  ", 1)])
	return true


func restore(path := PATH) -> bool:
	region.level.hud.resume()
	if not FileAccess.file_exists(path):
		Game.say("Nothing has been saved yet.")
		return false
	var reader := JSON.new()  # unlike parse_string, says nothing in the log about a bad file
	var d: Variant = reader.data if reader.parse(FileAccess.get_file_as_string(path)) == OK else null
	if d is not Dictionary or int(d.get("version", 0)) != VERSION or not d.has("at") or (d.at as Array).size() != 3:
		Game.say("That save can't be read, so nothing was changed.", 6.0)
		return false
	if World.land_of(d) != region.id:
		World.go_to_moment(d)  # it was saved in another land
		return true
	from_dict(d)
	Game.say("Back where you were.")
	return true


func from_dict(d: Dictionary) -> void:
	Game.minutes = float(d.minutes)
	Game.flags.clear()
	for f: String in d.get("flags", []):
		Game.set_flag(StringName(f))
	take_back(d)
	_stand(d)


## Leaving for another land: what this one remembers waits in World.kept.
func put_by() -> void:
	World.kept[String(region.id)] = {"met": met, "places": places, "taken": (region as GreaterBellhaven).people.shops.taken}


## Back from another land.
func come_home() -> void:
	if World.kept.has(String(region.id)):
		var d: Dictionary = World.kept[String(region.id)]
		met = d.met
		places = d.places
		(region as GreaterBellhaven).people.shops.taken = d.taken


## What this land itself remembers, without moving the traveler or the clock: for
## coming home from another land as well as for loading.
func take_back(d: Dictionary) -> void:
	met = d.get("met", {})
	places = d.get("places", {})
	var people := (region as GreaterBellhaven).people
	people.shops.taken = d.get("taken", {})
	for r in people.people:
		r.lag = 0.0
	region.weather.from_dict(d.get("weather", {}))


func _stand(d: Dictionary) -> void:
	var p := region.level.player
	if StringName(d.get("land", World.HOME)) != region.id:
		return  # kept in a land this version doesn't have: start from the door
	var at := Vector3(d.at[0], d.at[1], d.at[2])
	region.settle(at)
	p.global_position = at + Vector3.UP * 0.05
	p.velocity = Vector3.ZERO
	p.rotation.y = d.get("avatar_y", 0.0)
	region.level.camera_rig.yaw = d.get("yaw", 0.0)
