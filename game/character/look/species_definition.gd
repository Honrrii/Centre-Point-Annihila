## One people, as data: which bodies it has, what can be changed about them and
## how far, its ancestries and starting looks. Read from character/species/<id>.json.
##
## Nothing here touches strength, speed, reach or health, and nothing may
## (DR-04.03): a species is a body, a history and a face.
class_name SpeciesDefinition
extends RefCounted

## What a body must be able to do before anyone can be sent into the world in it.
const CLIPS := ["idle", "walk", "run", "sprint", "jump_start", "fall", "land", "interact"]

var id := ""
var title := ""
var data := {}
## id -> {name, about, status, values}
var ancestries := {}
var _offered := {}  # model -> {control id: its settings here}


func _init(species_id: String, from: Dictionary) -> void:
	id = species_id
	data = from
	title = from.get("name", species_id)
	for a: Dictionary in from.get("ancestries", []):
		if a.get("status", "") == "approved" or SpeciesLibrary.rules().get("show_proposed_ancestries", false):
			ancestries[a.id] = a


func models() -> PackedStringArray:
	return PackedStringArray((data.models as Dictionary).keys())


## Every control this people has on one of its models, in the order of controls.json.
func controls(model := "") -> Dictionary:
	if model == "" or not data.models.has(model):
		model = models()[0]
	if not _offered.has(model):
		_offered[model] = _gather(model)
	return _offered[model]


## {} when this people has no such control.
func control(control_id: String, model := "") -> Dictionary:
	return controls(model).get(control_id, {})


## The control on whichever model has it.
func any_control(control_id: String) -> Dictionary:
	for model in models():
		var c := control(control_id, model)
		if not c.is_empty():
			return c
	return {}


func _gather(model: String) -> Dictionary:
	var library := SpeciesLibrary.controls()
	var here: Dictionary = data.models[model]
	var wanted := {}
	for name: String in here.get("sets", []):
		for c: String in library.sets.get(name, []):
			wanted[c] = true
	for c: String in here.get("add", []):
		wanted[c] = true
	for c: String in here.get("remove", []):
		wanted.erase(c)
	var shapes := _shapes(model)
	var out := {}
	for c: String in library.controls:
		var base: Dictionary = library.controls[c]
		var drives: String = base.get("drives", "")
		if drives.begins_with("shape:"):
			if not shapes.has(drives.trim_prefix("shape:")):
				continue  # the model has nothing to move
		elif not wanted.has(c):
			continue
		var mine := base.duplicate()
		mine.id = c
		mine.merge(data.get("controls", {}).get(c, {}), true)
		mine.merge(here.get("controls", {}).get(c, {}), true)
		if mine.kind in ["choice", "color"] and (mine.get("options", mine.get("swatches", [])) as Array).is_empty():
			continue
		out[c] = mine
	return out


## The face shapes every head of this people really has, so that no slider is idle.
func _shapes(model: String) -> Dictionary:
	var out := {}
	if model != "kit":
		for s: String in data.models[model].get("shapes", []):
			out[s] = true
		return out
	var heads: Array = data.controls.face.options
	for i in heads.size():
		var names := PeopleKit.shape_ids(heads[i].id)
		if i == 0:
			for s in names:
				out[s] = true
		else:
			for s: String in out.keys():
				if not names.has(s):
					out.erase(s)
	return out


func default_for(control_id: String) -> Variant:
	var c := any_control(control_id)
	return null if c.is_empty() else default_of(c)


static func default_of(c: Dictionary) -> Variant:
	if c.has("default"):
		return usable(c, c.default)
	match c.kind:
		"choice":
			return c.options[0].id
		"color":
			return "" if c.get("auto", false) else str(c.swatches[0])
		"toggle":
			return false
	return clampf(0.0, c.get("min", -1.0), c.get("max", 1.0))


## The value as the control can take it, or null when it can't be used at all.
static func usable(c: Dictionary, value: Variant) -> Variant:
	match c.kind:
		"choice":
			for o: Dictionary in c.options:
				if value is String and o.id == value:
					return value
			return null
		"color":
			if value is String and value == "" and c.get("auto", false):
				return ""
			if value is String and Color.html_is_valid(value):
				return "#" + Color.html(value).to_html(false)
			return null
		"toggle":
			return value if value is bool else null
	if (value is float or value is int) and is_finite(value):
		return clampf(float(value), c.get("min", -1.0), c.get("max", 1.0))
	return null


func ancestry_values(ancestry: String) -> Dictionary:
	return ancestries[ancestry].get("values", {}) if ancestries.has(ancestry) else {}


## An ancestry is offered once this people can show it: every value it sets must
## be one the model answers to.
func shows_ancestry(ancestry: String, model := "") -> bool:
	var values := ancestry_values(ancestry)
	if values.is_empty():
		return false
	for c: String in values:
		if control(c, model).is_empty():
			return false
	return true


func presets() -> Array:
	return data.get("presets", [])


func option(control_id: String, value: String, model := "") -> Dictionary:
	for o: Dictionary in control(control_id, model).get("options", []):
		if o.id == value:
			return o
	return {}


# --- May it be played? ----------------------------------------------------------------------

## What stands between this people and the world. Empty when nothing does. Asked
## of the assets themselves, so a people opens by itself once its parts arrive.
func missing() -> PackedStringArray:
	var out := PackedStringArray()
	var status: String = data.get("status", "")
	if status == "provisional" and not SpeciesLibrary.rules().get("play_provisional_species", false):
		out.append("It waits for approval.")
	elif status != "approved" and status != "provisional":
		out.append("Its design has not been approved.")
	for reason: String in data.get("needs", []):
		out.append(reason)
	if not data.get("models", {}).has("kit"):
		return out if not out.is_empty() else PackedStringArray(["It has no model."])
	var families := {}
	for o: Dictionary in data.controls.frame.options:
		if not PeopleKit.shared().builds.has(o.id):
			out.append("The body '%s' is missing." % o.id)
		else:
			families[PeopleKit.shared().builds[o.id].family] = true
	for o: Dictionary in data.controls.face.options:
		if not PeopleKit.shared().heads.has(o.id):
			out.append("The head '%s' is missing." % o.id)
	for family: String in families:
		var lib: AnimationLibrary = PeopleKit.shared().clips.get(family)
		var gone := CLIPS.filter(func(c: String) -> bool: return lib == null or not lib.has_animation(c))
		if not gone.is_empty():
			out.append("The %s skeleton has no clip for: %s." % [family, ", ".join(gone)])
		if not ResourceLoader.exists(fight_library(family)):
			out.append("The %s skeleton has no fighting moves yet." % family)
	return out


func is_playable() -> bool:
	return missing().is_empty()


static func fight_library(family: String) -> String:
	return PeopleKit.PATH + "combat/%s.res" % family
