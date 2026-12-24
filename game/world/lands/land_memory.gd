## What a land across the sea adds to the journey's one saved moment: the places
## found here, where the traveler stands, and the ground they have seen. What
## Bellhaven remembers travels along untouched in World.kept, so there is still
## one file for a moment, whichever land it was kept in.
class_name LandMemory
extends RegionMemory


func districts() -> Array:
	return region.bank.plan.get("districts", [])


func finds() -> Array:
	return region.bank.plan.get("finds", [])


func _is_news(place: String) -> bool:
	return World.find(region.id, place)


func to_dict() -> Dictionary:
	var home: Dictionary = World.kept.get(String(World.HOME), {})
	var d := _moment()
	for key: String in ["met", "places", "taken"]:
		d[key] = home.get(key, {})
	return d


## Nothing to put by: what was found here is already in World.
func put_by() -> void:
	pass


func come_home() -> void:
	pass


func take_back(d: Dictionary) -> void:
	World.kept[String(World.HOME)] = {"met": d.get("met", {}), "places": d.get("places", {}), "taken": d.get("taken", {})}
	region.weather.from_dict(d.get("weather", {}))
