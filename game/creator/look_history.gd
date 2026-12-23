## Undo and redo for a character being made. Holds whole records, which are small,
## so going back is exact. One drag of one slider is one step.
class_name LookHistory
extends RefCounted

const MOST := 200

var _past: Array[Dictionary] = []
var _ahead: Array[Dictionary] = []
var _now := {}
var _last := ""


func _init(start: CharacterLook) -> void:
	_now = start.to_dict()


## Call after a change. Changes with the same non-empty `what` join into one step
## until seal() is called.
func note(look: CharacterLook, what := "") -> void:
	var next := look.to_dict()
	if JSON.stringify(next) == JSON.stringify(_now):
		return
	if what == "" or what != _last:
		_past.append(_now)
		if _past.size() > MOST:
			_past.pop_front()
	_ahead.clear()
	_now = next
	_last = what


func seal() -> void:
	_last = ""


func can_undo() -> bool:
	return not _past.is_empty()


func can_redo() -> bool:
	return not _ahead.is_empty()


func undo() -> CharacterLook:
	_ahead.append(_now)
	_now = _past.pop_back()
	_last = ""
	return CharacterLook.from_dict(_now)


func redo() -> CharacterLook:
	_past.append(_now)
	_now = _ahead.pop_back()
	_last = ""
	return CharacterLook.from_dict(_now)
