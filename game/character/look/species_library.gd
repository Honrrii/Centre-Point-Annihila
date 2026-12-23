## The peoples a traveler can belong to. One JSON file each in character/species/,
## read when first asked for; controls.json says what each control is. Adding a
## people means adding a file and naming it in index.json. No code names one.
class_name SpeciesLibrary
extends RefCounted

const FOLDER := "res://character/species/"

static var _index := {}
static var _controls := {}
static var _known := {}


static func index() -> Dictionary:
	if _index.is_empty():
		_index = _json(FOLDER + "index.json")
	return _index


## Every people in the registry, in the order they are shown.
static func ids() -> PackedStringArray:
	return PackedStringArray(index().get("species", []))


## null when there is none, or when its file can't be used.
static func species(id: String) -> SpeciesDefinition:
	if not _known.has(id):
		if not ids().has(id):
			return null
		var data := _json(FOLDER + id + ".json")
		_known[id] = SpeciesDefinition.new(id, data) if not data.is_empty() else null
	return _known[id]


## Those that can be finished and played today.
static func playable() -> PackedStringArray:
	var out := PackedStringArray()
	for id in ids():
		var kind := species(id)
		if kind and kind.is_playable():
			out.append(id)
	return out


static func controls() -> Dictionary:
	if _controls.is_empty():
		_controls = _json(FOLDER + "controls.json")
	return _controls


static func rules() -> Dictionary:
	return index().get("rules", {})


static func _json(path: String) -> Dictionary:
	var reader := JSON.new()
	if not FileAccess.file_exists(path):
		push_error("SpeciesLibrary: %s is missing" % path)
		return {}
	if reader.parse(FileAccess.get_file_as_string(path)) != OK or reader.data is not Dictionary:
		push_error("SpeciesLibrary: %s, line %d: %s" % [path, reader.get_error_line(), reader.get_error_message()])
		return {}
	return reader.data


## For tests, and after editing the files while the game runs.
static func forget() -> void:
	_index = {}
	_controls = {}
	_known = {}
