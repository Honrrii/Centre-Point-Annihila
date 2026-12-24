## Experience, levels and skill points (autoload "Progress").
##
## Henry's rule (DR-08.11): skill points come only from levelling up, and levels
## only from experience for missions, bosses and side missions, more for harder
## and longer ones. Each source pays once (DR-08.12), so beating the same partner
## twice, or hitting a post all day, earns nothing. Nothing here knows the
## player's species, and nothing may (DR-04.03).
##
## Every number below is a first guess to be tuned by playing.
extends Node

signal gained(title: String, amount: int)
signal levelled(level: int, points: int)
signal changed

const PATH := "user://progress.json"
const VERSION := 1
const POINTS_PER_LEVEL := 2
const MOST := 10  # points one skill can hold
## Experience for a minute of expected play, and how difficulty (1 to 4) raises it.
const PER_MINUTE := 10.0
const HARDER := [1.0, 1.5, 2.2, 3.2]

## id: title, kind, difficulty, and the minutes it is expected to take. The
## minutes are written here, never measured, so playing slowly earns no more.
const SOURCES := {
	&"brass_thread": {title = "Followed the brass thread", kind = "side mission", difficulty = 1, minutes = 4},
	&"lake_that_sings": {title = "The Lake That Sings", kind = "mission", difficulty = 2, minutes = 15},
	&"yard_lesson": {title = "First lesson at the yard", kind = "side mission", difficulty = 1, minutes = 4},
	&"yard_bout_1": {title = "Won the first bout", kind = "side mission", difficulty = 1, minutes = 4},
	&"yard_bout_2": {title = "Won the second bout", kind = "side mission", difficulty = 2, minutes = 5},
	&"yard_bout_3": {title = "Won the third bout", kind = "side mission", difficulty = 3, minutes = 6},
}

## What points can go into: the fighting families, then what the body can bear.
const SKILLS := {
	&"fists": ["Bare hands", "Harder, less tiring blows with fists and fist weapons"],
	&"dagger": ["Dagger", "Harder, less tiring blows with a dagger"],
	&"longsword": ["Straight swords", "Harder, less tiring blows with shortsword, longsword and rapier"],
	&"spear": ["Spear", "Harder, less tiring blows with a spear"],
	&"staff": ["Staff", "Harder, less tiring blows with a staff"],
	&"curved": ["Curved swords", "Harder, less tiring blows with sabres and scimitars"],
	&"greatsword": ["Greatsword", "Harder, less tiring blows with a greatsword"],
	&"axe": ["Axes", "Harder, less tiring blows with axes and greataxes"],
	&"hammer": ["Hammers and maces", "Harder, less tiring blows with anything blunt"],
	&"polearm": ["Polearms", "Harder, less tiring blows with halberds, glaives and scythes"],
	&"bow": ["Bows", "Harder, less tiring shots with bows and crossbows"],
	&"focus": ["Focus", "Stronger, less tiring casts with wands and magic staffs"],
	&"shield": ["Shield", "A shield stops more"],
	&"vitality": ["Vitality", "More health"],
	&"stamina": ["Stamina", "More breath for blows, guards and dodges"],
	&"fortitude": ["Fortitude", "Harder to stagger"],
}
const DAMAGE_PER_POINT := 0.05
const EASE_PER_POINT := 0.03
const HEALTH_PER_POINT := 10.0
const STAMINA_PER_POINT := 8.0
const POISE_PER_POINT := 5.0

var xp := 0
var done := {}  # source id -> true
var spent := {}  # skill id -> points
## Where it is kept. Empty keeps nothing: tests and benchmarks use that.
var save_path := PATH


func _ready() -> void:
	# Tests, tools and benchmarks run a script in place of the usual main loop.
	if get_tree().get_script() != null or DisplayServer.get_name() == "headless" or "--benchmark" in OS.get_cmdline_user_args():
		save_path = ""
	restore()


# --- Experience ------------------------------------------------------------------------

static func worth(source: StringName) -> int:
	var s: Dictionary = SOURCES[source]
	return roundi(s.minutes * PER_MINUTE * HARDER[clampi(s.difficulty, 1, HARDER.size()) - 1])


## Experience needed to go from this level to the next.
static func step(level: int) -> int:
	return 60 + 30 * (level - 1)


static func level_for(total: int) -> int:
	var level := 1
	while total >= step(level):
		total -= step(level)
		level += 1
	return level


func level() -> int:
	return level_for(xp)


## How far into this level: experience held, experience needed.
func within() -> Vector2i:
	var left := xp
	var at := 1
	while left >= step(at):
		left -= step(at)
		at += 1
	return Vector2i(left, step(at))


## Pays for something finished. Returns what it paid: nothing the second time.
func award(source: StringName) -> int:
	if not SOURCES.has(source):
		push_error("Progress: no source of experience called '%s'" % source)
		return 0
	if done.has(source):
		return 0
	return pay(source, SOURCES[source].title, worth(source))


## Pays for something that is not on the list above, such as one hostile foe.
## `id` names that very thing and pays once, ever. The ways to earn that are
## meant to come (exploring, training, crafting, discoveries, meetings) pay here.
func pay(id: StringName, title: String, amount: int) -> int:
	if done.has(id) or amount <= 0:
		return 0
	done[id] = true
	var before := level()
	xp += amount
	gained.emit(title, amount)
	if level() > before:
		levelled.emit(level(), points_left())
	changed.emit()
	keep()
	return amount


# --- Skill points ------------------------------------------------------------------------

func points_earned() -> int:
	return (level() - 1) * POINTS_PER_LEVEL


func points_left() -> int:
	var used := 0
	for skill: StringName in spent:
		used += spent[skill]
	return points_earned() - used


func points_in(skill: StringName) -> int:
	return spent.get(skill, 0)


## Puts points in all at once, or not at all. Only a monastery can take them
## back out (DR-08.10), so there is no way to here.
func invest(plan: Dictionary) -> bool:
	var total := 0
	for skill: StringName in plan:
		if not SKILLS.has(skill) or plan[skill] < 0 or points_in(skill) + plan[skill] > MOST:
			return false
		total += plan[skill]
	if total == 0 or total > points_left():
		return false
	for skill: StringName in plan:
		if plan[skill] > 0:
			spent[skill] = points_in(skill) + plan[skill]
	changed.emit()
	keep()
	return true


func damage_factor(weapon: StringName) -> float:
	return 1.0 + DAMAGE_PER_POINT * points_in(Arsenal.SKILL.get(String(weapon), weapon))


func effort_factor(weapon: StringName) -> float:
	return 1.0 - EASE_PER_POINT * points_in(Arsenal.SKILL.get(String(weapon), weapon))


# --- Keeping it ----------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"version": VERSION, "xp": xp, "done": done.keys().map(func(k: StringName) -> String: return String(k)), "spent": spent.duplicate()}


## Takes a record in, leaving out anything that does not add up.
func from_dict(d: Dictionary) -> bool:
	if int(d.get("version", 0)) != VERSION or not d.get("done") is Array or not d.get("spent") is Dictionary:
		return false
	xp = maxi(0, int(d.get("xp", 0)))
	done.clear()
	for id: Variant in d.done:
		done[StringName(str(id))] = true
	spent.clear()
	for id: Variant in d.spent:
		var skill := StringName(str(id))
		if SKILLS.has(skill):
			spent[skill] = clampi(int(d.spent[id]), 0, MOST)
	if points_left() < 0:
		spent.clear()
	changed.emit()
	return true


## A new journey starts with nothing learned. Writes nothing.
func forget() -> void:
	xp = 0
	done.clear()
	spent.clear()
	changed.emit()


func keep() -> void:
	if save_path.is_empty():
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		Game.say("Your progress could not be saved: %s" % error_string(FileAccess.get_open_error()), 6.0)
		return
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()


func restore() -> bool:
	if save_path.is_empty() or not FileAccess.file_exists(save_path):
		return false
	var reader := JSON.new()
	if reader.parse(FileAccess.get_file_as_string(save_path)) != OK or reader.data is not Dictionary:
		push_warning("Progress: %s can't be read, starting afresh" % save_path)
		return false
	return from_dict(reader.data)
