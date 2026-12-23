## What each weapon does: timing, reach, cost and harm of every move. The clip
## maker (tools/combat/make_combat_clips.gd) draws to the same times, so a blow lands when
## it looks like it lands. Tuning happens here and nowhere else.
##
## Nothing in this file knows what body is fighting. Reach and timing belong to
## the weapon, never to the species (design rule DR-04.03).
class_name Moves
extends RefCounted

## In the order of the number keys.
const WEAPONS: PackedStringArray = ["fists", "dagger", "longsword", "spear", "staff"]

const LABELS := {"fists": "Bare hands", "dagger": "Dagger", "longsword": "Longsword", "spear": "Spear", "staff": "Staff"}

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
}

## time: whole move, seconds. from, to: when it can land. next: when another blow
## may follow. arc: half angle in degrees. step: metres carried forward.
## poise: how hard it shakes the target.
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
}

const HEAVY := {
	"fists": {clip = "heavy", time = 0.95, from = 0.38, to = 0.50, next = 0.80, damage = 20, poise = 40, stamina = 24, arc = 45, step = 0.45},
	"dagger": {clip = "heavy", time = 0.92, from = 0.40, to = 0.50, next = 0.78, damage = 24, poise = 26, stamina = 22, arc = 26, step = 1.10},
	"longsword": {clip = "heavy", time = 1.20, from = 0.56, to = 0.68, next = 1.02, damage = 32, poise = 48, stamina = 30, arc = 36, step = 0.70},
	"spear": {clip = "heavy", time = 1.10, from = 0.50, to = 0.62, next = 0.94, damage = 27, poise = 34, stamina = 27, arc = 18, step = 1.00},
	"staff": {clip = "heavy", time = 1.15, from = 0.56, to = 0.68, next = 0.98, damage = 22, poise = 55, stamina = 26, arc = 34, step = 0.55},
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


## Every clip a body needs, with its length in seconds. Loops are marked negative.
static func clips(weapon: String) -> Dictionary:
	var out := {"stance": -2.4, "guard": -2.4, "step_f": -1.0, "step_b": -1.0, "step_l": -1.0, "step_r": -1.0,
		"dodge_f": DODGE.time, "dodge_b": DODGE.time, "dodge_l": DODGE.time, "dodge_r": DODGE.time,
		"block": BLOCK, "parry": PARRY, "flinch": FLINCH, "flinch_l": FLINCH, "flinch_r": FLINCH, "flinch_b": FLINCH, "fall_f": FALL, "fall_b": FALL, "stagger": STAGGER, "yield": YIELD, "rise": RISE, "draw": DRAW}
	for m: Dictionary in LIGHT[weapon]:
		out[m.clip] = m.time
	out["heavy"] = HEAVY[weapon].time
	return out
