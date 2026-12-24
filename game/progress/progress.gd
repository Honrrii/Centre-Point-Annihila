## Experience, levels and skill points (autoload "Progress").
##
## Henry's rule (DR-08.11): skill points come only from levelling up, and levels
## only from experience for missions, bosses and side missions, more for harder
## and longer ones. Each source pays once (DR-08.12), so beating the same partner
## twice, or hitting a post all day, earns nothing. Nothing here knows the
## player's species, and nothing may (DR-04.03).
##
## Weapon mastery is another thing entirely (Honri, The Unfolding World, part IV):
## it grows only by beating hostile creatures with a discipline and by training at
## a yard, both through practise(). No skill point can buy it. Its numbers are in
## mastery.json.
##
## Every number is a first guess to be tuned by playing.
extends Node

signal gained(title: String, amount: int)
signal levelled(level: int, points: int)
signal changed
## Weapon experience came in. `level` is the mastery reached by it, or 0.
signal practised(discipline: StringName, amount: int, level: int)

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

## What skill points can go into. Never weapons: those are learned by using them.
const SKILLS := {
	&"vitality": ["Vitality", "More health"],
	&"stamina": ["Stamina", "More breath for blows, guards and dodges"],
	&"fortitude": ["Fortitude", "Harder to stagger"],
}
## The disciplines a weapon can belong to (Arsenal.SKILL says which). A new one
## needs a line here and its families there; everything else follows.
const DISCIPLINES := {
	&"fists": "Bare hands",
	&"dagger": "Daggers",
	&"longsword": "Straight swords",
	&"spear": "Spears",
	&"staff": "Staffs",
	&"curved": "Curved swords",
	&"greatsword": "Greatswords",
	&"axe": "Axes",
	&"hammer": "Hammers and maces",
	&"polearm": "Polearms",
	&"bow": "Bows",
	&"focus": "Focuses",
	&"shield": "Shields",
}
## What each level of mastery adds.
const DAMAGE_PER_MASTERY := 0.05
const EASE_PER_MASTERY := 0.03
const HEALTH_PER_POINT := 10.0
const STAMINA_PER_POINT := 8.0
const POISE_PER_POINT := 5.0

var xp := 0
var done := {}  # source id -> true
var spent := {}  # skill id -> points
var mastery := {}  # discipline -> weapon experience
var trained := {}  # discipline -> [game day, sessions that day]
## Points a journey had put into weapons before mastery was earned by use. The
## points went back; this only keeps the journey able to wield what it could.
var earlier := {}
## How many points were given back, until somebody has been told.
var refunded := 0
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


# --- Weapon mastery ------------------------------------------------------------------------

static var _rules := {}

static func rules() -> Dictionary:
	if _rules.is_empty():
		_rules = JSON.parse_string(FileAccess.get_file_as_string("res://progress/mastery.json"))
	return _rules


static func discipline_of(family: String) -> StringName:
	return Arsenal.SKILL.get(family, &"")


static func title_of(skill: StringName) -> String:
	return DISCIPLINES[skill] if DISCIPLINES.has(skill) else SKILLS[skill][0]


static func mastery_for(total: int) -> int:
	var level := 0
	for need: float in rules().steps:
		total -= int(need)
		if total < 0:
			break
		level += 1
	return level


func mastery_level(discipline: StringName) -> int:
	return mastery_for(int(mastery.get(discipline, 0)))


## Weapon experience held towards the next level, and needed for it: 0 needed
## once past the last step written down. It keeps counting there, so that adding
## steps later loses nobody anything.
func mastery_within(discipline: StringName) -> Vector2i:
	var left := int(mastery.get(discipline, 0))
	for need: float in rules().steps:
		if left < int(need):
			return Vector2i(left, int(need))
		left -= int(need)
	return Vector2i(left, 0)


## How far somebody is trusted with a weapon that asks for something.
func standing(skill: StringName) -> int:
	if DISCIPLINES.has(skill):
		return maxi(mastery_level(skill), int(earlier.get(skill, 0)))
	return points_in(skill)


## The only way weapon experience comes in.
func practise(discipline: StringName, amount: int) -> int:
	if amount <= 0 or not DISCIPLINES.has(discipline):
		return 0
	var before := mastery_level(discipline)
	mastery[discipline] = int(mastery.get(discipline, 0)) + amount
	var now := mastery_level(discipline)
	practised.emit(discipline, amount, now if now > before else 0)
	changed.emit()
	keep()
	return amount


## Whose the kill was. `harm` is what the fallen one's Fighter noted down:
## {last = family of the blow that ended it, shares = {family: harm done}}.
## "last_blow" gives it to that blow; "most_harm" to the discipline that did the
## most, and to the last blow's if two are level.
static func credit(harm: Dictionary) -> StringName:
	var last := discipline_of(harm.get("last", ""))
	if rules().attribution != "most_harm":
		return last
	var sums := {}
	for family: String in harm.get("shares", {}):
		var d := discipline_of(family)
		sums[d] = sums.get(d, 0.0) + float(harm.shares[family])
	var best := last
	for d: StringName in DISCIPLINES:
		if sums.get(d, 0.0) > sums.get(best, 0.0) + 0.001:
			best = d
	return best


## Training pays in full a few times a day and then less and less, in each
## discipline by itself. A night's rest makes it fresh again.
func train(discipline: StringName, amount: float) -> int:
	return practise(discipline, roundi(amount * _freshness(discipline)))


func _freshness(discipline: StringName) -> float:
	var today := int(Game.minutes / 1440.0)
	var had: Array = trained.get(discipline, [today, 0])
	var count: int = int(had[1]) if int(had[0]) >= today else 0
	trained[discipline] = [today, count + 1]
	return pow(float(rules().training.stale), maxi(0, count + 1 - int(rules().training.fresh)))


func damage_factor(weapon: StringName) -> float:
	return 1.0 + DAMAGE_PER_MASTERY * mastery_level(discipline_of(weapon))


func effort_factor(weapon: StringName) -> float:
	return 1.0 - EASE_PER_MASTERY * mastery_level(discipline_of(weapon))


# --- Keeping it ----------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"version": VERSION, "xp": xp, "done": done.keys().map(func(k: StringName) -> String: return String(k)), "spent": spent.duplicate(),
		"mastery": mastery.duplicate(), "trained": trained.duplicate(true), "earlier": earlier.duplicate(), "refunded": refunded}


## Takes a record in, leaving out anything that does not add up.
func from_dict(d: Dictionary) -> bool:
	if int(d.get("version", 0)) != VERSION or not d.get("done") is Array or not d.get("spent") is Dictionary:
		return false
	xp = maxi(0, int(d.get("xp", 0)))
	done.clear()
	for id: Variant in d.done:
		done[StringName(str(id))] = true
	_take_points(d.spent, not d.has("mastery"))
	mastery.clear()
	trained.clear()
	for id: Variant in _table(d, "mastery"):
		if DISCIPLINES.has(StringName(str(id))):
			mastery[StringName(str(id))] = maxi(0, int(d.mastery[id]))
	for id: Variant in _table(d, "trained"):
		var row: Variant = d.trained[id]
		if DISCIPLINES.has(StringName(str(id))) and row is Array and row.size() == 2:
			trained[StringName(str(id))] = [int(row[0]), maxi(0, int(row[1]))]
	for id: Variant in _table(d, "earlier"):
		if DISCIPLINES.has(StringName(str(id))):
			earlier[StringName(str(id))] = clampi(int(d.earlier[id]), 0, MOST)
	refunded = maxi(refunded, int(d.get("refunded", 0)))
	changed.emit()
	return true


static func _table(d: Dictionary, key: String) -> Dictionary:
	return d[key] if d.get(key) is Dictionary else {}


## Points as they were spent. In a record from before weapon mastery, those in
## weapons go back to be spent again.
func _take_points(from: Dictionary, old: bool) -> void:
	spent.clear()
	earlier.clear()
	refunded = 0
	var used := 0
	var weapons := {}
	for id: Variant in from:
		var skill := StringName(str(id))
		var points := clampi(int(from[id]), 0, MOST)
		if SKILLS.has(skill):
			spent[skill] = points
		elif old and DISCIPLINES.has(skill) and points > 0:
			weapons[skill] = points
		else:
			continue
		used += points
	if used > points_earned():
		spent.clear()
		return
	earlier = weapons
	for skill: StringName in weapons:
		refunded += weapons[skill]


## A new journey starts with nothing learned. Writes nothing.
func forget() -> void:
	xp = 0
	done.clear()
	spent.clear()
	mastery.clear()
	trained.clear()
	earlier.clear()
	refunded = 0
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
	var old: bool = reader.data.get("spent") is Dictionary and not reader.data.has("mastery")
	if not from_dict(reader.data):
		return false
	if old and refunded > 0:  # the record as it was stays beside the new one
		DirAccess.copy_absolute(save_path, save_path.get_basename() + ".before_mastery.json")
		keep()
	return true
