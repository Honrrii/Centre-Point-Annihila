## Who the player is (autoload "Traveler"): the character of this journey, kept in
## user://character.json. The world builds the body from here and from nowhere else.
##
## A journey is that file and the other saves that belong to it. Beginning a new
## one never overwrites the last: its files move to user://journeys/, whole.
extends Node

signal changed

const PATH := "user://character.json"
## Everything that belongs to one journey: one file for each system that keeps
## anything. To add one, name its file here, keep it with write() and read(), and
## put the node in the group "journey" with forget() (start clean, write nothing)
## and restore() (take in what is on disk).
const FILES := ["character.json", "progress.json", "greater_bellhaven.json", "lake_song.cfg", "foes.json", "belongings.json", "wildlife.json", "homes.json", "world.json"]

## null until someone has been made: older saves walk on as they were.
var look: CharacterLook
## What was wrong with the save, if anything was.
var notes := PackedStringArray()
## Empty keeps nothing: tests, tools and benchmarks use that.
var folder := "user://"
## Earlier journeys, each in a folder of its own.
var set_aside: String:
	get: return folder + "journeys/"


func _ready() -> void:
	if get_tree().get_script() != null or DisplayServer.get_name() == "headless" or "--benchmark" in OS.get_cmdline_user_args():
		folder = ""
	restore()


func restore() -> bool:
	notes.clear()
	look = null
	if folder and FileAccess.file_exists(folder + "character.json"):
		look = CharacterLook.read_file(folder + "character.json", notes)
		if look and not _can_play(look):
			look = null
		for n in notes:
			push_warning("Traveler: " + n)
	changed.emit()
	return look != null


func _can_play(who: CharacterLook) -> bool:
	var kind := SpeciesLibrary.species(who.species)
	if kind.is_playable():
		return true
	notes.append("%s can't be played yet." % kind.title)
	return false


## Is there anything to continue? Journeys from before the creator count too.
func has_journey() -> bool:
	return folder != "" and FILES.any(func(f: String) -> bool: return FileAccess.file_exists(folder + f))


## The character file is there but can't be used.
func is_damaged() -> bool:
	return look == null and not notes.is_empty()


## Starts a journey as this person. Returns OK, or what went wrong, in which case
## nothing has changed.
func begin(who: CharacterLook) -> Error:
	if not _can_play(who):
		return ERR_UNAVAILABLE
	if has_journey():
		var trouble := put_away()
		if trouble != OK:
			return trouble
	look = who.copy()
	_start_clean()
	var kept := keep()
	changed.emit()
	return kept


## Writes the character. Called after any change to them.
func keep() -> Error:
	if folder == "" or look == null:
		return OK
	return CharacterLook.write_file(folder + "character.json", look.to_dict())


## Same journey, another look.
func become(who: CharacterLook) -> Error:
	if not _can_play(who):
		return ERR_UNAVAILABLE
	look = who.copy()
	changed.emit()
	return keep()


## A new body for a journey whose character file could not be read. The bad file is
## kept beside it, and progress stays.
func mend(who: CharacterLook) -> Error:
	if not _can_play(who):
		return ERR_UNAVAILABLE
	if folder and FileAccess.file_exists(folder + "character.json"):
		var trouble := DirAccess.rename_absolute(folder + "character.json", folder + "character.unreadable.json")
		if trouble != OK:
			return trouble
	notes.clear()
	return become(who)


func _start_clean() -> void:
	Progress.forget()
	get_tree().call_group(&"journey", &"forget")
	Game.flags.clear()
	Game.minutes = 11.0 * 60.0 + 45.0


# --- Earlier journeys ----------------------------------------------------------------------

## Moves this journey's files onto the shelf together.
func put_away() -> Error:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", " ")
	var place := set_aside + stamp
	var n := 2
	while DirAccess.dir_exists_absolute(place):
		place = set_aside + "%s (%d)" % [stamp, n]
		n += 1
	var trouble := DirAccess.make_dir_recursive_absolute(place)
	if trouble != OK:
		return trouble
	var moved := []
	for f: String in FILES:
		if not FileAccess.file_exists(folder + f):
			continue
		trouble = DirAccess.rename_absolute(folder + f, place + "/" + f)
		if trouble != OK:  # all or nothing
			for back: String in moved:
				DirAccess.rename_absolute(place + "/" + back, folder + back)
			return trouble
		moved.append(f)
	return OK


## [{place, title, about}], newest first.
func shelf() -> Array:
	var out := []
	if folder == "" or not DirAccess.dir_exists_absolute(set_aside):
		return out
	var places := DirAccess.get_directories_at(set_aside)
	places.reverse()
	for place in places:
		var who := CharacterLook.read_file(set_aside + place + "/character.json")
		var title := describe(who) if who else "Liora"
		out.append({"place": place, "title": title, "about": "Set aside " + place.left(10)})
	return out


## Takes an earlier journey up again and shelves the present one.
func take_up(place: String) -> Error:
	if has_journey():
		var trouble := put_away()
		if trouble != OK:
			return trouble
	for f: String in FILES:
		if FileAccess.file_exists(set_aside + place + "/" + f):
			var trouble := DirAccess.rename_absolute(set_aside + place + "/" + f, folder + f)
			if trouble != OK:
				return trouble
	DirAccess.remove_absolute(set_aside + place)  # only ever removes an empty folder
	_start_clean()
	Progress.restore()
	get_tree().call_group(&"journey", &"restore")
	restore()
	return OK


# --- Keeping things ------------------------------------------------------------------------

## Writes one of FILES whole: beside the old one first, so that a crash or a full
## disk never leaves half a file. Keeps nothing in tests and benchmarks.
func write(file: String, d: Dictionary) -> Error:
	assert(file in FILES)
	if folder == "":
		return OK
	var out := FileAccess.open(folder + file + ".new", FileAccess.WRITE)
	if out == null:
		Game.say("%s could not be saved: %s" % [file.get_basename().capitalize(), error_string(FileAccess.get_open_error())], 6.0)
		return FileAccess.get_open_error()
	out.store_string(JSON.stringify(d, "\t"))
	out.close()
	return DirAccess.rename_absolute(folder + file + ".new", folder + file)


## Reads one back; empty if there is none or it can't be read. A file that can't
## be read is set aside, never written over.
func read(file: String) -> Dictionary:
	if folder == "" or not FileAccess.file_exists(folder + file):
		return {}
	var reader := JSON.new()
	if reader.parse(FileAccess.get_file_as_string(folder + file)) == OK and reader.data is Dictionary:
		return reader.data
	push_warning("Traveler: %s can't be read; it is kept as %s.unreadable" % [file, file])
	DirAccess.rename_absolute(folder + file, folder + file + ".unreadable")
	return {}


static func describe(who: CharacterLook) -> String:
	var kind := SpeciesLibrary.species(who.species)
	return "%s, %s" % [who.name if who.name else "Traveler", kind.title if kind else who.species]
