## The one record of who a traveler is to look at, and what they are called.
## The creator edits it, the save holds it, and the playable body is built from
## it, so the three can never disagree.
##
## Only what the player chose is stored (`edits`), beside the species and the
## ancestry. What is shown is always worked out afresh:
##     the species' own value, then the ancestry's, then the player's.
## So trying an ancestry and going back leaves every choice as it was (DR-05.02).
class_name CharacterLook
extends RefCounted

const VERSION := 1

var species := "human"
var ancestry := ""
## Control id -> number, name or "#rrggbb". See character/species/controls.json.
var edits := {}
var name := ""
## subject, object, possessive: "they", "them", "their".
var pronouns: Array = ["they", "them", "their"]
var voice := ""


static func of(species_id: String) -> CharacterLook:
	var look := CharacterLook.new()
	look.species = species_id
	return look


func copy() -> CharacterLook:
	return from_dict(to_dict())


func same_as(other: CharacterLook) -> bool:
	return other != null and JSON.stringify(to_dict()) == JSON.stringify(other.to_dict())


## What to show for a control.
func value(id: String) -> Variant:
	if edits.has(id):
		return edits[id]
	return inherited(id)


func model() -> String:
	var m: Variant = value("model")
	return m if m is String else "kit"


## What it would be without the player's own choice.
func inherited(id: String) -> Variant:
	var kind := SpeciesLibrary.species(species)
	if kind == null:
		return null
	return kind.ancestry_values(ancestry).get(id, kind.default_for(id))


## The same value the body would have anyway is no choice, so it is not kept.
func set_value(id: String, to: Variant) -> void:
	if to is float or to is int:
		to = snappedf(float(to), 0.001)
	var plain: Variant = inherited(id)
	if typeof(to) == typeof(plain) and to == plain:
		edits.erase(id)
	else:
		edits[id] = to


func to_dict() -> Dictionary:
	var kept := {}
	var ids := edits.keys()
	ids.sort()
	for id: String in ids:
		kept[id] = edits[id]
	return {"version": VERSION, "species": species, "ancestry": ancestry, "edits": kept,
		"identity": {"name": name, "pronouns": pronouns.duplicate(), "voice": voice}}


## Reads a record as it is. Call mend() before showing one from outside.
static func from_dict(d: Dictionary) -> CharacterLook:
	var look := CharacterLook.new()
	look.species = str(d.get("species", ""))
	look.ancestry = str(d.get("ancestry", ""))
	var kept: Variant = d.get("edits", {})
	look.edits = (kept as Dictionary).duplicate() if kept is Dictionary else {}
	var who: Variant = d.get("identity", {})
	if who is Dictionary:
		look.name = clean_name(str(who.get("name", "")))
		look.voice = str(who.get("voice", ""))
		var said: Variant = who.get("pronouns", [])
		if said is Array and said.size() == 3:
			look.pronouns = said.map(func(w: Variant) -> String: return str(w).strip_edges().left(16))
	return look


static func clean_name(text: String) -> String:
	var out := ""
	for c in text.strip_edges():
		if c.unicode_at(0) >= 32:
			out += c
	return out.left(32)


## Puts right what a damaged or older record got wrong, and says what. Nothing is
## swapped for something else: a value that cannot be used goes back to the
## body's own. Returns null in `fatal` cases, when there is no such body at all.
static func read(d: Variant, notes: PackedStringArray = []) -> CharacterLook:
	if d is not Dictionary:
		notes.append("This is not a character record.")
		return null
	var version := int(d.get("version", 0)) if d.get("version", 0) is float or d.get("version", 0) is int else 0
	if version < 1:
		notes.append("The record has no version.")
		return null
	if version > VERSION:
		notes.append("The record was made by a newer version of the game (%d)." % version)
		return null
	var look := from_dict(d)
	var kind := SpeciesLibrary.species(look.species)
	if kind == null:
		notes.append("There is no species called '%s'." % look.species)
		return null
	if look.ancestry and not kind.ancestries.has(look.ancestry):
		notes.append("%s has no ancestry called '%s'." % [kind.title, look.ancestry])
		look.ancestry = ""
	for id: String in look.edits.keys():
		var control := kind.any_control(id)
		if control.is_empty():
			notes.append("%s has no '%s'." % [kind.title, id])
			look.edits.erase(id)
			continue
		var good: Variant = SpeciesDefinition.usable(control, look.edits[id])
		if good == null:
			notes.append("'%s' can't be %s." % [control.name, look.edits[id]])
			look.edits.erase(id)
		elif good is float and not is_equal_approx(good, float(look.edits[id])):
			notes.append("'%s' was outside its range." % control.name)
			look.edits[id] = good
	return look


# --- On disk ------------------------------------------------------------------------------

## Written beside the old file first, so a crash never leaves half a character.
static func write_file(path: String, content: Dictionary) -> Error:
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(content, "\t"))
	var trouble := file.get_error()
	file.close()
	if trouble != OK:
		return trouble
	return DirAccess.rename_absolute(path + ".new", path)


static func read_file(path: String, notes: PackedStringArray = []) -> CharacterLook:
	var reader := JSON.new()
	if not FileAccess.file_exists(path):
		notes.append("There is no such file.")
		return null
	if reader.parse(FileAccess.get_file_as_string(path)) != OK:
		notes.append("The file is damaged and can't be read.")
		return null
	return read(reader.data, notes)
