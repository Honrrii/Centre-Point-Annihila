## Saved appearances, one file each in user://looks/. They hold a body, not a
## person: name, pronouns and voice stay out.
class_name LookShelf
extends RefCounted

static var folder := "user://looks/"


static func _path(title: String) -> String:
	return folder + title.validate_filename().left(48) + ".json"


static func titles() -> PackedStringArray:
	var out := PackedStringArray()
	if DirAccess.dir_exists_absolute(folder):
		for f in DirAccess.get_files_at(folder):
			if f.ends_with(".json"):
				out.append(f.get_basename())
	return out


static func has(title: String) -> bool:
	return FileAccess.file_exists(_path(title))


static func keep(title: String, look: CharacterLook) -> Error:
	title = CharacterLook.clean_name(title)
	if title.validate_filename() == "":
		return ERR_INVALID_PARAMETER
	var trouble := DirAccess.make_dir_recursive_absolute(folder)
	if trouble != OK:
		return trouble
	var d := look.to_dict()
	d.erase("identity")
	return CharacterLook.write_file(_path(title), d)


## null, and the reason in notes, if it can't be used.
static func take(title: String, notes: PackedStringArray) -> CharacterLook:
	return CharacterLook.read_file(_path(title), notes)


static func remove(title: String) -> Error:
	return DirAccess.remove_absolute(_path(title))
