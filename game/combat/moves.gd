## What each weapon does: timing, reach, cost and harm of every move. The clip
## maker (tools/combat/make_combat_clips.gd) draws to the same times, so a blow lands when
## it looks like it lands. Tuning happens here and nowhere else.
##
## Nothing in this file knows what body is fighting. Reach and timing belong to
## the weapon, never to the species (design rule DR-04.03).
class_name Moves
extends RefCounted

## In the order of the number keys.
const WEAPONS: PackedStringArray = ["fists", "dagger", "longsword", "spear", "staff", "shortsword", "sabre", "rapier", "greatsword", "axe", "greataxe",
	"mace", "club", "warhammer", "halberd", "glaive", "scythe", "knuckles", "catalyst", "wand", "bow", "crossbow"]

const LABELS := {"fists": "Bare hands", "dagger": "Dagger", "longsword": "Longsword", "spear": "Spear", "staff": "Quarterstaff", "shortsword": "Shortsword", "sabre": "Curved sword",
	"rapier": "Rapier", "greatsword": "Greatsword", "axe": "Axe", "greataxe": "Greataxe", "mace": "Mace", "club": "Club", "warhammer": "Warhammer", "halberd": "Halberd",
	"glaive": "Glaive", "scythe": "Scythe", "knuckles": "Fist weapon", "catalyst": "Magic staff", "wand": "Wand", "bow": "Bow", "crossbow": "Crossbow"}

## Families that need only one hand, and so leave the other for a shield.
const ONE_HANDED: PackedStringArray = ["dagger", "shortsword", "sabre", "rapier", "axe", "mace", "club", "wand"]
## Families held in the left hand; the right one draws.
const LEFT_HELD: PackedStringArray = ["bow"]

## Whose stance, footwork, guard and hurts a family borrows because it is held the same way.
const HELD_LIKE := {"sabre": "shortsword", "rapier": "shortsword", "axe": "shortsword", "mace": "shortsword", "club": "shortsword", "wand": "shortsword",
	"greatsword": "longsword", "greataxe": "staff", "warhammer": "staff", "halberd": "staff", "glaive": "staff", "scythe": "staff", "catalyst": "staff", "knuckles": "fists"}
## Families that ring when they meet.
const STEEL: PackedStringArray = ["dagger", "longsword", "spear", "shortsword", "sabre", "rapier", "greatsword", "axe", "greataxe", "mace", "warhammer", "halberd", "glaive", "scythe", "knuckles"]
const BLOWS: PackedStringArray = ["light1", "light2", "light3", "heavy"]
## With a shield on the arm these come from the shield's own set.
const SHIELDED: PackedStringArray = ["stance", "guard", "step_f", "step_b", "step_l", "step_r", "block", "parry"]

## reach: metres from the middle of the attacker to the skin of the target.
## kind: of harm, which some foes shrug off: blunt, cut, pierce; magical ones are
## named by whoever makes them (fire, frost, spark, gloom).
## guard: share of harm a raised guard stops. grip: metres to the lead hand.
const HANDLING := {
	"fists": {reach = 1.25, kind = "blunt", guard = 0.60, guard_cost = 1.25},
	"dagger": {reach = 1.45, kind = "cut", guard = 0.60, guard_cost = 1.15},
	"longsword": {reach = 2.05, kind = "cut", guard = 0.85, guard_cost = 0.90},
	"spear": {reach = 2.65, kind = "pierce", guard = 0.75, guard_cost = 1.00},
	"staff": {reach = 2.20, kind = "blunt", guard = 0.90, guard_cost = 0.75},
	"shortsword": {reach = 1.75, kind = "cut", guard = 0.75, guard_cost = 1.00},
	"sabre": {reach = 1.90, kind = "cut", guard = 0.72, guard_cost = 1.00},
	"rapier": {reach = 2.20, kind = "pierce", guard = 0.65, guard_cost = 1.10},
	"greatsword": {reach = 2.50, kind = "cut", guard = 0.88, guard_cost = 0.95},
	"axe": {reach = 1.70, kind = "cut", guard = 0.62, guard_cost = 1.15},
	"greataxe": {reach = 2.20, kind = "cut", guard = 0.78, guard_cost = 1.05},
	"mace": {reach = 1.65, kind = "blunt", guard = 0.65, guard_cost = 1.10},
	"club": {reach = 1.70, kind = "blunt", guard = 0.60, guard_cost = 1.15},
	"warhammer": {reach = 2.10, kind = "blunt", guard = 0.80, guard_cost = 1.00},
	"halberd": {reach = 2.80, kind = "cut", guard = 0.80, guard_cost = 0.95},
	"glaive": {reach = 2.65, kind = "cut", guard = 0.78, guard_cost = 0.95},
	"scythe": {reach = 2.40, kind = "cut", guard = 0.70, guard_cost = 1.10},
	"knuckles": {reach = 1.28, kind = "blunt", guard = 0.68, guard_cost = 1.05},
	"catalyst": {reach = 0.0, kind = "spark", guard = 0.85, guard_cost = 0.85},
	"wand": {reach = 0.0, kind = "spark", guard = 0.55, guard_cost = 1.25},
	"bow": {reach = 0.0, kind = "pierce", guard = 0.50, guard_cost = 1.30},
	"crossbow": {reach = 0.0, kind = "pierce", guard = 0.60, guard_cost = 1.20},
}

## time: whole move, seconds. from, to: when it can land. next: when another blow
## may follow. arc: half angle in degrees. step: metres carried forward.
## poise: how hard it shakes the target. shot: what leaves the weapon at `from`
## (combat/shot.gd); such a move touches nobody by itself.
const LIGHT := {
	"fists": [
		{clip = "light1", time = 0.44, from = 0.12, to = 0.20, next = 0.26, damage = 6, poise = 9, stamina = 8, arc = 32, step = 0.30},
		{clip = "light2", time = 0.50, from = 0.14, to = 0.23, next = 0.30, damage = 8, poise = 12, stamina = 9, arc = 32, step = 0.32},
		{clip = "light3", time = 0.64, from = 0.20, to = 0.30, next = 0.46, damage = 12, poise = 18, stamina = 12, arc = 50, step = 0.30},
	],
	"dagger": [
		{clip = "light1", time = 0.44, from = 0.13, to = 0.22, next = 0.26, damage = 7, poise = 7, stamina = 8, arc = 55, step = 0.35},
		{clip = "light2", time = 0.46, from = 0.13, to = 0.22, next = 0.27, damage = 7, poise = 7, stamina = 8, arc = 55, step = 0.35},
		{clip = "light3", time = 0.60, from = 0.20, to = 0.29, next = 0.44, damage = 14, poise = 12, stamina = 11, arc = 28, step = 0.60},
	],
	"longsword": [
		{clip = "light1", time = 0.72, from = 0.25, to = 0.37, next = 0.46, damage = 14, poise = 16, stamina = 14, arc = 62, step = 0.45},
		{clip = "light2", time = 0.72, from = 0.24, to = 0.36, next = 0.46, damage = 14, poise = 16, stamina = 14, arc = 70, step = 0.45},
		{clip = "light3", time = 0.86, from = 0.32, to = 0.43, next = 0.66, damage = 20, poise = 20, stamina = 18, arc = 26, step = 0.80},
	],
	"spear": [
		{clip = "light1", time = 0.62, from = 0.20, to = 0.30, next = 0.40, damage = 11, poise = 10, stamina = 12, arc = 18, step = 0.30},
		{clip = "light2", time = 0.62, from = 0.20, to = 0.30, next = 0.40, damage = 11, poise = 10, stamina = 12, arc = 18, step = 0.35},
		{clip = "light3", time = 0.88, from = 0.32, to = 0.48, next = 0.68, damage = 13, poise = 24, stamina = 17, arc = 80, step = 0.25},
	],
	"staff": [
		{clip = "light1", time = 0.58, from = 0.19, to = 0.29, next = 0.36, damage = 9, poise = 15, stamina = 10, arc = 50, step = 0.35},
		{clip = "light2", time = 0.58, from = 0.18, to = 0.28, next = 0.36, damage = 9, poise = 15, stamina = 10, arc = 50, step = 0.35},
		{clip = "light3", time = 0.80, from = 0.28, to = 0.42, next = 0.60, damage = 12, poise = 24, stamina = 15, arc = 95, step = 0.30},
	],
	"shortsword": [
		{clip = "light1", time = 0.54, from = 0.17, to = 0.27, next = 0.33, damage = 10, poise = 11, stamina = 10, arc = 58, step = 0.40},
		{clip = "light2", time = 0.54, from = 0.17, to = 0.27, next = 0.33, damage = 10, poise = 11, stamina = 10, arc = 58, step = 0.40},
		{clip = "light3", time = 0.70, from = 0.25, to = 0.34, next = 0.52, damage = 16, poise = 14, stamina = 14, arc = 22, step = 0.70},
	],
	"sabre": [
		{clip = "light1", time = 0.58, from = 0.19, to = 0.30, next = 0.35, damage = 11, poise = 10, stamina = 11, arc = 78, step = 0.42},
		{clip = "light2", time = 0.56, from = 0.17, to = 0.28, next = 0.33, damage = 11, poise = 10, stamina = 11, arc = 78, step = 0.42},
		{clip = "light3", time = 0.74, from = 0.29, to = 0.41, next = 0.54, damage = 17, poise = 15, stamina = 15, arc = 90, step = 0.50},
	],
	"rapier": [
		{clip = "light1", time = 0.50, from = 0.16, to = 0.25, next = 0.31, damage = 10, poise = 8, stamina = 10, arc = 16, step = 0.50},
		{clip = "light2", time = 0.50, from = 0.16, to = 0.25, next = 0.31, damage = 10, poise = 8, stamina = 10, arc = 16, step = 0.50},
		{clip = "light3", time = 0.72, from = 0.27, to = 0.37, next = 0.54, damage = 18, poise = 12, stamina = 15, arc = 14, step = 0.95},
	],
	"greatsword": [
		{clip = "light1", time = 1.02, from = 0.42, to = 0.56, next = 0.70, damage = 23, poise = 32, stamina = 22, arc = 88, step = 0.55},
		{clip = "light2", time = 0.98, from = 0.38, to = 0.52, next = 0.68, damage = 23, poise = 32, stamina = 22, arc = 88, step = 0.55},
		{clip = "light3", time = 1.16, from = 0.50, to = 0.62, next = 0.88, damage = 31, poise = 42, stamina = 27, arc = 38, step = 0.70},
	],
	"axe": [
		{clip = "light1", time = 0.68, from = 0.25, to = 0.35, next = 0.45, damage = 14, poise = 20, stamina = 14, arc = 48, step = 0.42},
		{clip = "light2", time = 0.70, from = 0.25, to = 0.36, next = 0.46, damage = 14, poise = 20, stamina = 14, arc = 60, step = 0.42},
		{clip = "light3", time = 0.84, from = 0.34, to = 0.45, next = 0.64, damage = 21, poise = 28, stamina = 18, arc = 32, step = 0.55},
	],
	"greataxe": [
		{clip = "light1", time = 1.06, from = 0.44, to = 0.57, next = 0.74, damage = 26, poise = 36, stamina = 24, arc = 66, step = 0.50},
		{clip = "light2", time = 1.04, from = 0.42, to = 0.55, next = 0.72, damage = 26, poise = 36, stamina = 24, arc = 76, step = 0.50},
		{clip = "light3", time = 1.22, from = 0.54, to = 0.66, next = 0.94, damage = 36, poise = 48, stamina = 30, arc = 34, step = 0.60},
	],
	"mace": [
		{clip = "light1", time = 0.66, from = 0.24, to = 0.34, next = 0.44, damage = 11, poise = 26, stamina = 13, arc = 50, step = 0.38},
		{clip = "light2", time = 0.66, from = 0.24, to = 0.34, next = 0.44, damage = 11, poise = 26, stamina = 13, arc = 55, step = 0.38},
		{clip = "light3", time = 0.86, from = 0.36, to = 0.47, next = 0.66, damage = 17, poise = 38, stamina = 18, arc = 32, step = 0.50},
	],
	"club": [
		{clip = "light1", time = 0.62, from = 0.21, to = 0.32, next = 0.41, damage = 9, poise = 22, stamina = 11, arc = 58, step = 0.40},
		{clip = "light2", time = 0.62, from = 0.21, to = 0.32, next = 0.41, damage = 9, poise = 22, stamina = 11, arc = 58, step = 0.40},
		{clip = "light3", time = 0.80, from = 0.32, to = 0.43, next = 0.60, damage = 14, poise = 34, stamina = 16, arc = 60, step = 0.45},
	],
	"warhammer": [
		{clip = "light1", time = 1.10, from = 0.46, to = 0.59, next = 0.78, damage = 20, poise = 52, stamina = 25, arc = 55, step = 0.45},
		{clip = "light2", time = 1.12, from = 0.48, to = 0.60, next = 0.80, damage = 20, poise = 52, stamina = 25, arc = 48, step = 0.45},
		{clip = "light3", time = 1.28, from = 0.58, to = 0.70, next = 1.00, damage = 28, poise = 70, stamina = 31, arc = 30, step = 0.55},
	],
	"halberd": [
		{clip = "light1", time = 0.84, from = 0.32, to = 0.43, next = 0.56, damage = 17, poise = 20, stamina = 17, arc = 18, step = 0.45},
		{clip = "light2", time = 0.96, from = 0.40, to = 0.52, next = 0.68, damage = 21, poise = 32, stamina = 21, arc = 40, step = 0.40},
		{clip = "light3", time = 1.08, from = 0.44, to = 0.58, next = 0.80, damage = 20, poise = 36, stamina = 23, arc = 88, step = 0.30},
	],
	"glaive": [
		{clip = "light1", time = 0.86, from = 0.33, to = 0.46, next = 0.58, damage = 17, poise = 20, stamina = 17, arc = 86, step = 0.40},
		{clip = "light2", time = 0.84, from = 0.31, to = 0.44, next = 0.56, damage = 17, poise = 20, stamina = 17, arc = 86, step = 0.40},
		{clip = "light3", time = 0.98, from = 0.40, to = 0.53, next = 0.74, damage = 24, poise = 26, stamina = 21, arc = 20, step = 0.80},
	],
	"scythe": [
		{clip = "light1", time = 0.94, from = 0.38, to = 0.52, next = 0.64, damage = 20, poise = 18, stamina = 18, arc = 102, step = 0.35},
		{clip = "light2", time = 0.92, from = 0.36, to = 0.50, next = 0.62, damage = 20, poise = 18, stamina = 18, arc = 102, step = 0.35},
		{clip = "light3", time = 1.08, from = 0.46, to = 0.60, next = 0.80, damage = 27, poise = 40, stamina = 23, arc = 50, step = 0.20},
	],
	"knuckles": [
		{clip = "light1", time = 0.44, from = 0.12, to = 0.20, next = 0.26, damage = 9, poise = 10, stamina = 8, arc = 32, step = 0.30},
		{clip = "light2", time = 0.50, from = 0.14, to = 0.23, next = 0.30, damage = 11, poise = 13, stamina = 9, arc = 32, step = 0.32},
		{clip = "light3", time = 0.64, from = 0.20, to = 0.30, next = 0.46, damage = 16, poise = 20, stamina = 12, arc = 50, step = 0.30},
	],
	"catalyst": [
		{clip = "light1", time = 0.66, from = 0.24, to = 0.30, next = 0.42, damage = 9, poise = 10, stamina = 12, arc = 0, step = 0.00, shot = "mote"},
		{clip = "light2", time = 0.66, from = 0.24, to = 0.30, next = 0.42, damage = 9, poise = 10, stamina = 12, arc = 0, step = 0.00, shot = "mote"},
		{clip = "light3", time = 0.92, from = 0.40, to = 0.46, next = 0.72, damage = 8, poise = 10, stamina = 20, arc = 0, step = 0.00, shot = "fan"},
	],
	"wand": [
		{clip = "light1", time = 0.46, from = 0.17, to = 0.23, next = 0.29, damage = 6, poise = 6, stamina = 8, arc = 0, step = 0.00, shot = "mote"},
		{clip = "light2", time = 0.46, from = 0.17, to = 0.23, next = 0.29, damage = 6, poise = 6, stamina = 8, arc = 0, step = 0.00, shot = "mote"},
		{clip = "light3", time = 0.62, from = 0.25, to = 0.31, next = 0.48, damage = 10, poise = 12, stamina = 12, arc = 0, step = 0.00, shot = "mote"},
	],
	"bow": [
		{clip = "light1", time = 1.00, from = 0.56, to = 0.62, next = 0.84, damage = 17, poise = 14, stamina = 13, arc = 0, step = 0.00, shot = "arrow"},
	],
	"crossbow": [
		{clip = "light1", time = 1.90, from = 0.22, to = 0.28, next = 1.80, damage = 30, poise = 28, stamina = 12, arc = 0, step = 0.00, shot = "bolt"},
	],
}

const HEAVY := {
	"fists": {clip = "heavy", time = 0.95, from = 0.38, to = 0.50, next = 0.80, damage = 20, poise = 40, stamina = 24, arc = 45, step = 0.45},
	"dagger": {clip = "heavy", time = 0.92, from = 0.40, to = 0.50, next = 0.78, damage = 24, poise = 26, stamina = 22, arc = 26, step = 1.10},
	"longsword": {clip = "heavy", time = 1.20, from = 0.56, to = 0.68, next = 1.02, damage = 32, poise = 48, stamina = 30, arc = 36, step = 0.70},
	"spear": {clip = "heavy", time = 1.10, from = 0.50, to = 0.62, next = 0.94, damage = 27, poise = 34, stamina = 27, arc = 18, step = 1.00},
	"staff": {clip = "heavy", time = 1.15, from = 0.56, to = 0.68, next = 0.98, damage = 22, poise = 55, stamina = 26, arc = 34, step = 0.55},
	"shortsword": {clip = "heavy", time = 0.98, from = 0.44, to = 0.55, next = 0.82, damage = 26, poise = 32, stamina = 23, arc = 40, step = 0.80},
	"sabre": {clip = "heavy", time = 1.06, from = 0.48, to = 0.60, next = 0.88, damage = 28, poise = 30, stamina = 25, arc = 100, step = 0.85},
	"rapier": {clip = "heavy", time = 1.00, from = 0.46, to = 0.57, next = 0.86, damage = 30, poise = 24, stamina = 24, arc = 14, step = 1.35},
	"greatsword": {clip = "heavy", time = 1.52, from = 0.76, to = 0.90, next = 1.28, damage = 48, poise = 72, stamina = 40, arc = 40, step = 0.85},
	"axe": {clip = "heavy", time = 1.10, from = 0.52, to = 0.63, next = 0.94, damage = 34, poise = 46, stamina = 28, arc = 34, step = 0.70},
	"greataxe": {clip = "heavy", time = 1.56, from = 0.80, to = 0.94, next = 1.32, damage = 54, poise = 78, stamina = 42, arc = 36, step = 0.80},
	"mace": {clip = "heavy", time = 1.12, from = 0.54, to = 0.65, next = 0.96, damage = 27, poise = 64, stamina = 27, arc = 34, step = 0.60},
	"club": {clip = "heavy", time = 1.02, from = 0.47, to = 0.59, next = 0.86, damage = 21, poise = 52, stamina = 23, arc = 44, step = 0.60},
	"warhammer": {clip = "heavy", time = 1.60, from = 0.84, to = 0.97, next = 1.36, damage = 46, poise = 98, stamina = 44, arc = 34, step = 0.70},
	"halberd": {clip = "heavy", time = 1.40, from = 0.70, to = 0.83, next = 1.18, damage = 42, poise = 58, stamina = 36, arc = 34, step = 0.60},
	"glaive": {clip = "heavy", time = 1.30, from = 0.62, to = 0.77, next = 1.08, damage = 38, poise = 44, stamina = 32, arc = 110, step = 0.70},
	"scythe": {clip = "heavy", time = 1.36, from = 0.66, to = 0.81, next = 1.14, damage = 40, poise = 42, stamina = 33, arc = 118, step = 0.45},
	"knuckles": {clip = "heavy", time = 0.95, from = 0.38, to = 0.50, next = 0.80, damage = 26, poise = 42, stamina = 24, arc = 45, step = 0.45},
	"catalyst": {clip = "heavy", time = 1.36, from = 0.78, to = 0.84, next = 1.16, damage = 30, poise = 48, stamina = 34, arc = 0, step = 0.00, shot = "orb"},
	"wand": {clip = "heavy", time = 1.02, from = 0.56, to = 0.62, next = 0.86, damage = 20, poise = 30, stamina = 24, arc = 0, step = 0.00, shot = "orb"},
	"bow": {clip = "heavy", time = 1.72, from = 1.22, to = 1.28, next = 1.52, damage = 42, poise = 44, stamina = 28, arc = 0, step = 0.00, shot = "arrow"},
	"crossbow": {clip = "heavy", time = 2.40, from = 0.62, to = 0.68, next = 2.28, damage = 44, poise = 46, stamina = 18, arc = 0, step = 0.00, shot = "bolt"},
}

## Moves everybody shares. Seconds, and metres travelled (negative is backward).
const DODGE := {time = 0.50, safe_from = 0.04, safe_to = 0.32, next = 0.42, stamina = 20, travel = 2.5}
const BLOCK := 0.28
const PARRY := 0.42
const FLINCH := 0.40
const STAGGER := 1.05
const YIELD := 1.30
const FALL := 1.25
const RISE := 1.10
const DRAW := 0.42
## A guard raised this shortly before a blow lands turns it aside.
const PARRY_WINDOW := 0.17
## Half angle a raised guard covers, degrees.
const GUARD_ARC := 75.0


static func light(weapon: String, chain: int) -> Dictionary:
	return LIGHT[weapon][chain % (LIGHT[weapon] as Array).size()]


## The clip a body plays for a move, without its library.
static func clip_name(weapon: String, clip: String, shielded := false) -> String:
	if shielded and clip in SHIELDED:
		return "shield_" + clip
	if clip in BLOWS and weapon != "knuckles":
		return "%s_%s" % [weapon, clip]
	return "%s_%s" % [HELD_LIKE.get(weapon, weapon), clip]


static func is_ranged(weapon: String) -> bool:
	return HEAVY[weapon].has("shot")


## Every clip a body needs, with its length in seconds. Loops are marked negative.
## Only those the family does not borrow.
static func clips(weapon: String) -> Dictionary:
	if weapon == "shield":
		var all := clips("shortsword")
		var some := {}
		for id in SHIELDED:
			some[id] = all[id]
		return some
	if weapon == "knuckles":
		return {}
	var out := {} if HELD_LIKE.has(weapon) else {"stance": -2.4, "guard": -2.4, "step_f": -1.0, "step_b": -1.0, "step_l": -1.0, "step_r": -1.0,
		"dodge_f": DODGE.time, "dodge_b": DODGE.time, "dodge_l": DODGE.time, "dodge_r": DODGE.time,
		"block": BLOCK, "parry": PARRY, "flinch": FLINCH, "flinch_l": FLINCH, "flinch_r": FLINCH, "flinch_b": FLINCH, "fall_f": FALL, "fall_b": FALL, "stagger": STAGGER, "yield": YIELD, "rise": RISE, "draw": DRAW}
	for m: Dictionary in LIGHT[weapon]:
		out[m.clip] = m.time
	out["heavy"] = HEAVY[weapon].time
	return out
