## Voices a traveler can have, from character/voices/voices.json. Any voice goes
## with any body. A voice counts only when its recording is there, and until one
## is, the creator does not mention voices at all.
class_name VoiceLibrary
extends RefCounted

const LIST := "res://character/voices/voices.json"

static var _voices := {}
static var _read := false


static func _load() -> void:
	if _read:
		return
	_read = true
	if not FileAccess.file_exists(LIST):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	if d is Dictionary:
		for v: Dictionary in d.get("voices", []):
			if ResourceLoader.exists(str(v.get("preview", ""))):
				_voices[v.id] = v


static func ids() -> PackedStringArray:
	_load()
	return PackedStringArray(_voices.keys())


static func voice(id: String) -> Dictionary:
	_load()
	return _voices.get(id, {})


static func play(id: String, from: Node) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load(voice(id).preview)
	player.finished.connect(player.queue_free)
	from.add_child(player)
	player.play()
