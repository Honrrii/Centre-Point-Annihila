## How the opening and the creator behave for this player: text size, motion and
## the last landscape. Kept apart from any character, in user://comfort.cfg.
class_name Comfort
extends RefCounted

const PATH := "user://comfort.cfg"

static var ui_scale := 1.0
static var reduced_motion := false
static var camera_moves := true
static var landscape := ""
static var cycle := false
static var volume := 0.8
static var _read := false


static func restore() -> void:
	if _read or DisplayServer.get_name() == "headless":
		return
	_read = true
	var f := ConfigFile.new()
	if f.load(PATH) != OK:
		return
	ui_scale = clampf(float(f.get_value("screen", "ui_scale", 1.0)), 0.8, 1.35)
	reduced_motion = bool(f.get_value("screen", "reduced_motion", false))
	camera_moves = bool(f.get_value("screen", "camera_moves", true))
	landscape = str(f.get_value("horizon", "landscape", ""))
	cycle = bool(f.get_value("horizon", "cycle", false))
	volume = clampf(float(f.get_value("horizon", "volume", 0.8)), 0.0, 1.0)


static func keep() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var f := ConfigFile.new()
	f.set_value("screen", "ui_scale", ui_scale)
	f.set_value("screen", "reduced_motion", reduced_motion)
	f.set_value("screen", "camera_moves", camera_moves)
	f.set_value("horizon", "landscape", landscape)
	f.set_value("horizon", "cycle", cycle)
	f.set_value("horizon", "volume", volume)
	f.save(PATH)
