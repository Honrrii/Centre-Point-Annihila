## Hostile and neutral creatures of the lands beyond Bellhaven. See bestiary.gd
## for what a row holds. Attack times are those of the clips (assets/*/facts): if
## a clip changes, change both.
##
## Beings marked "bible" are from the project's own field guide; everything else
## here, names included, is a proposal until Honri agrees.
extends RefCounted

const BEAST := "res://wildlife/beast_body.gd"
const GIANT := "res://constructs/giant_body.gd"

const KINDS := {
	# --- Varkhûl
	# The great one: see constructs/castellan_body.gd for its body.
	&"castellan": {
		title = "The Ember Castellan", side = Sides.WARDEN, body = "res://constructs/castellan_body.gd", model = "castellan", dormant = true, loot = "castellan", xp = 420, leads = true, voice = 0.62, threat_sound = "waking", glint = "head", leg = 1.15, weight = 1.6, airy = ["backhand", "hail", "cast", "sweep"],
		health = 1500.0, poise = 260.0, harm = 1.0, walk = 1.22, run = 2.1, radius = 1.6, height = 8.0, matter = "stone", sturdy = true, turn = 1.0,
		resist = {blunt = 1.15, cut = 0.6, pierce = 0.5, spark = 0.6, fire = 0.1, frost = 1.5},
		attacks = [_HAMMER, _SWEEP, _STOMP],
		phases = [
			# The gate comes open: the fire can be reached, and so can you.
			{below = 0.68, move = {clip = "unbank", time = 5.0, from = 2.9, to = 3.1, next = 4.8, damage = 16, poise = 60, arc = 180, at = Vector3.ZERO, wide = 6.0, high = 3.0, big = true, kind = "fire", sound = "spark"},
				resist = {blunt = 1.2, cut = 0.8, pierce = 0.85, spark = 0.7, fire = 0.1, frost = 1.7}, attacks = [_HAMMER, _SWEEP, _STOMP, _BACKHAND, _HAIL]},
			# Nothing holds it in any more.
			{below = 0.33, move = {clip = "unbank", time = 5.0, from = 2.9, to = 3.1, next = 4.8, damage = 18, poise = 60, arc = 180, at = Vector3.ZERO, wide = 6.0, high = 3.0, big = true, kind = "fire", sound = "spark",
					ground = {how = "ring", out = [8.5], count = 10, wide = 1.7, delay = 1.1, damage = 18, poise = 40}},
				resist = {blunt = 1.3, cut = 0.95, pierce = 1.0, spark = 0.8, fire = 0.1, frost = 2.0}, pace = 1.18, gap = Vector2(0.7, 1.4), attacks = [_HAMMER_LATE, _SWEEP, _STOMP, _BACKHAND, _HAIL, _CAST, _ERUPT]},
		],
		senses = {sight = 26.0, cone = 180.0, near = 9.0, hearing = 0.4, night = 1.0},
		temper = {plan = "guardian", gap = Vector2(1.2, 2.2), warn = 0.55, enough = 99, keep = 2.6, leash = 25.0, threat = 9.0, ground = 22.0, close = 6.0},
	},
	&"glass_lancer": {
		title = "Glass lancer", side = Sides.WARDEN, body = GIANT, model = "glass_lancer", dormant = true, loot = "glass_construct", xp = 26, voice = 1.8, threat_sound = "chime", glint = "lance", leg = 0.16, weight = 0.06, airy = ["thrust", "pinwheel"],
		health = 120.0, poise = 46.0, harm = 1.0, walk = 1.6, run = 5.2, radius = 0.55, height = 2.4, matter = "stone", turn = 6.5,
		# Glass: it turns an edge, and cannot take a hammer.
		resist = {cut = 0.45, pierce = 0.35, blunt = 1.7, fire = 0.3, frost = 1.5},
		attacks = [
			{clip = "thrust", time = 1.7, from = 0.78, to = 1.12, next = 1.45, damage = 20, poise = 28, arc = 14, step = 3.6, reach = 2.7, near = 1.6, far = 5.4, high = 2.0, weight = 1.7, cool = 2.4, warn = 0.46, big = true, kind = "pierce", open = [1.12, 1.6]},
			{clip = "pin", time = 1.5, from = 0.72, to = 0.84, next = 1.25, damage = 17, poise = 24, arc = 180, at = Vector3(0, 0, -1.6), wide = 0.75, far = 1.7, high = 2.0, weight = 1.2, cool = 1.6, warn = 0.40, kind = "pierce"},
			{clip = "pinwheel", time = 2.3, from = 0.80, to = 1.65, next = 2.0, damage = 15, poise = 30, arc = 180, reach = 1.9, step = 1.6, far = 2.2, high = 2.0, weight = 1.0, cool = 5.5, warn = 0.50, big = true, kind = "cut"},
		],
		senses = {sight = 15.0, cone = 180.0, near = 6.0, hearing = 0.9, night = 1.0},
		temper = {plan = "stalker", gap = Vector2(1.1, 2.3), dodge = 0.45, warn = 0.40, enough = 3, keep = 2.6, leash = 38.0, calls = 14.0},
	},
	# --- Sylvaris
	&"dolmen": {
		title = "Wandering dolmen", side = Sides.WARDEN, body = GIANT, model = "dolmen", loot = "great_construct", xp = 45, voice = 0.9, threat_sound = "grind", glint = "chest", leg = 0.52, weight = 0.7, doing = ["idle", "idle", "look"],
		health = 460.0, poise = 180.0, harm = 1.0, walk = 0.66, run = 1.35, radius = 1.2, height = 3.6, matter = "stone", sturdy = true, turn = 0.8,
		resist = {blunt = 1.25, cut = 0.5, pierce = 0.45, frost = 0.6, fire = 0.8},
		attacks = [
			{clip = "drop", time = 3.4, from = 1.45, to = 1.62, next = 2.9, damage = 30, poise = 70, arc = 180, at = Vector3(0, 0, -2.6), wide = 1.7, far = 3.4, high = 2.5, weight = 1.4, cool = 3.0, warn = 0.55, big = true, open = [1.65, 2.6]},
			{clip = "swat", time = 2.6, from = 1.0, to = 1.4, next = 2.1, damage = 20, poise = 44, arc = 110, reach = 2.7, far = 2.6, high = 2.5, weight = 1.2, cool = 3.0, warn = 0.48, big = true},
			{clip = "sit", time = 3.6, from = 1.55, to = 1.72, next = 3.1, damage = 34, poise = 80, arc = 180, at = Vector3.ZERO, wide = 2.6, far = 1.3, high = 2.5, weight = 2.2, cool = 4.0, warn = 0.55, big = true, open = [1.75, 2.8]},
		],
		senses = {sight = 20.0, cone = 180.0, near = 6.0, hearing = 0.5, night = 1.0},
		temper = {plan = "guardian", neutral = true, curious = 12.0, looks = 6.0, gap = Vector2(1.4, 2.6), warn = 0.55, enough = 99, keep = 2.0, leash = 26.0},
	},
}

## Its blows, shared by its phases. `open`: when it is stuck, or its fire is bare.
const _HAMMER := {clip = "hammer", time = 4.2, from = 1.72, to = 1.95, next = 3.5, damage = 40, poise = 90, arc = 180, at = Vector3(1.2, 0, -4.4), wide = 2.5, near = 1.6, far = 5.0, high = 3.0, weight = 1.5, cool = 4.0, warn = 0.55, big = true, open = [2.0, 3.2]}
const _HAMMER_LATE := {clip = "hammer", time = 4.2, from = 1.72, to = 1.95, next = 3.5, damage = 40, poise = 90, arc = 180, at = Vector3(1.2, 0, -4.4), wide = 2.5, near = 1.6, far = 9.0, high = 3.0, weight = 1.5, cool = 4.0, warn = 0.55, big = true, open = [2.0, 3.2],
	ground = {how = "line", out = [6.5, 17.0], count = 7, wide = 1.35, delay = 0.65, every = 0.10, damage = 20, poise = 36}}
const _SWEEP := {clip = "sweep", time = 3.4, from = 1.35, to = 1.95, next = 2.8, damage = 28, poise = 60, arc = 95, reach = 5.2, near = 0.8, far = 5.0, high = 3.0, weight = 1.3, cool = 4.0, warn = 0.50, big = true}
const _STOMP := {clip = "stomp", time = 2.4, from = 1.0, to = 1.18, next = 2.0, damage = 26, poise = 60, arc = 180, at = Vector3(1.3, 0, -1.5), wide = 2.6, far = 3.0, high = 3.0, weight = 1.6, cool = 2.4, warn = 0.42, big = true}
const _BACKHAND := {clip = "backhand", time = 2.6, from = 1.0, to = 1.45, next = 2.15, damage = 24, poise = 44, arc = 85, reach = 5.4, near = 1.0, far = 5.2, high = 3.0, weight = 1.2, cool = 3.4, warn = 0.40, big = true}
const _HAIL := {clip = "hail", time = 3.6, from = 1.6, to = 1.8, next = 3.0, damage = 0, poise = 0, arc = 0, reach = 0.0, near = 2.0, far = 20.0, weight = 1.1, cool = 11.0, warn = 0.60, big = true, open = [1.8, 3.2],
	ground = {how = "rain", style = "stone", out = 8.5, count = 9, wide = 1.8, delay = 1.25, every = 0.16, damage = 26, poise = 50, kind = "blunt"}}
const _CAST := {clip = "cast", time = 3.0, from = 1.25, to = 1.65, next = 2.6, damage = 30, poise = 60, arc = 12, reach = 10.5, near = 4.0, far = 10.0, high = 3.0, weight = 2.6, cool = 5.0, warn = 0.55, big = true}
const _ERUPT := {clip = "erupt", time = 5.0, from = 2.5, to = 2.75, next = 4.4, damage = 0, poise = 0, arc = 0, reach = 0.0, near = 0.0, far = 12.0, weight = 1.2, cool = 16.0, warn = 0.70, big = true, open = [2.75, 4.4],
	ground = {how = "ring", out = [4.2, 8.2, 12.4, 16.6], count = 7, wide = 1.75, delay = 0.9, every = 0.55, damage = 26, poise = 50}}

const DENS := [
	{id = "ember_ring", land = &"varkhul", x = 150.0, z = -90.0, roam = 0.4, who = [&"castellan"], back = 0.0,
		about = "The last keeper of a ring the empire broke, kneeling in the middle of it. Its fire never went out."},
]
