## Chance, kept inside what a body allows. Never touches species, name, pronouns or
## voice, and leaves undeath alone unless that is what was asked for.
class_name LookDice
extends RefCounted

## Colours that belong together are drawn together.
const TOGETHER := ["coat_color", "coat_light", "coat_mark"]
## How far a slider strays: most people are near the middle, some are not.
const SPREAD := 0.38


## `category` "" throws for the whole appearance. Returns what changed.
static func throw(look: CharacterLook, rng: RandomNumberGenerator, category := "") -> PackedStringArray:
	var kind := SpeciesLibrary.species(look.species)
	var changed := PackedStringArray()
	var model := look.model()
	if category == "" and model != kind.models()[0]:
		model = kind.models()[0]  # a finished figure has no other faces, so chance starts from the kit
		look.edits.erase("model")
	var suit := -1
	var controls := kind.controls(model)
	for id: String in controls:
		var c: Dictionary = controls[id]
		if category == "" and c.category == "undead" or category != "" and c.category != category:
			continue
		var to: Variant
		match c.kind:
			"choice":
				to = c.options[rng.randi_range(0, c.options.size() - 1)].id
				if id in ["hat", "wear_drape", "beard"] and rng.randf() < 0.55:
					to = c.options[0].id  # not everyone wears everything
			"color":
				if id in TOGETHER:
					if suit < 0:
						suit = rng.randi_range(0, c.swatches.size() - 1)
					to = c.swatches[mini(suit, c.swatches.size() - 1)]
				elif c.get("auto", false) and rng.randf() < 0.7:
					to = ""
				else:
					to = c.swatches[rng.randi_range(0, c.swatches.size() - 1)]
			"toggle":
				to = rng.randf() < 0.5
			_:
				var low: float = c.get("min", -1.0)
				var high: float = c.get("max", 1.0)
				to = clampf(rng.randfn(0.0, SPREAD), low, high) if low < 0.0 else rng.randf_range(low, high) * rng.randf()
				if low >= 0.0 and id != "decay" and rng.randf() < 0.6:
					to = 0.0
		look.set_value(id, to)
		changed.append(id)
	return changed
