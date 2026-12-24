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
	# From the field guide (bible): a mother, and a kiln. She looks, and lets you by.
	&"korrum": {
		title = "Korrum, the Walking Kiln", side = Sides.WARDEN, body = BEAST, model = "korrum", loot = "korrum", xp = 95, leads = true, voice = 0.5, threat_sound = "roar", scale = 1.0, doing = ["idle", "graze", "lie", "look"],
		health = 540.0, poise = 190.0, harm = 1.0, walk = 0.95, run = 2.7, radius = 1.45, height = 3.0, matter = "flesh", sturdy = true, turn = 1.0,
		resist = {cut = 0.8, pierce = 0.85, blunt = 1.0, fire = 0.0, frost = 1.6},
		attacks = [
			{clip = "bite", time = 1.7, from = 0.70, to = 0.92, next = 1.4, damage = 26, poise = 40, arc = 24, reach = 4.9, far = 3.4, high = 2.4, weight = 1.3, cool = 1.8, warn = 0.44, kind = "pierce"},
			{clip = "tail", time = 3.0, from = 1.05, to = 1.85, next = 2.6, damage = 28, poise = 60, arc = 180, reach = 4.6, far = 3.6, high = 2.0, weight = 1.0, cool = 6.0, warn = 0.55, big = true, open = [1.95, 2.8]},
			{clip = "vent", time = 3.6, from = 1.7, to = 1.9, next = 3.1, damage = 0, poise = 0, arc = 0, reach = 0.0, far = 9.0, weight = 0.9, cool = 11.0, warn = 0.60, big = true, open = [1.9, 3.2],
				ground = {how = "ring", out = [3.4, 6.4, 9.6], count = 6, wide = 1.4, delay = 0.9, every = 0.45, damage = 22, poise = 40}},
		],
		senses = {sight = 26.0, cone = 150.0, near = 6.0, hearing = 0.6, night = 1.0},
		temper = {plan = "guardian", neutral = true, curious = 16.0, looks = 5.0, gap = Vector2(1.1, 2.2), warn = 0.50, enough = 99, keep = 1.6, leash = 32.0},
	},
	&"slagjaw": {
		title = "Slagjaw", side = Sides.BEAST, body = BEAST, model = "slagjaw", loot = "slagjaw", xp = 18, voice = 0.8, threat_sound = "growl", doing = ["lie", "lie", "idle"],
		health = 120.0, poise = 52.0, harm = 1.0, walk = 1.0, run = 4.7, radius = 0.55, height = 0.9, matter = "flesh", turn = 3.4,
		resist = {cut = 0.8, fire = 0.1, frost = 1.6},
		attacks = [
			{clip = "bite", time = 1.05, from = 0.44, to = 0.60, next = 0.88, damage = 14, poise = 18, arc = 32, reach = 2.0, far = 1.5, step = 0.4, weight = 1.3, cool = 1.1, warn = 0.38, kind = "pierce"},
			{clip = "roll", time = 1.7, from = 0.70, to = 1.15, next = 1.45, damage = 20, poise = 40, arc = 40, reach = 2.1, step = 1.6, near = 0.8, far = 2.8, weight = 1.0, cool = 4.5, warn = 0.48, big = true, kind = "pierce", open = [1.15, 1.6]},
			# What it swallows comes back.
			{clip = "spit", time = 2.2, from = 1.05, to = 1.2, next = 1.9, damage = 0, poise = 0, arc = 0, reach = 0.0, near = 3.0, far = 10.0, weight = 1.6, cool = 6.0, warn = 0.50, big = true, open = [1.2, 1.9],
				ground = {how = "line", out = [3.0, 10.5], count = 5, wide = 0.95, delay = 0.55, every = 0.09, damage = 15, poise = 22}},
		],
		senses = {sight = 17.0, cone = 110.0, near = 4.5, hearing = 1.3, night = 0.9},
		temper = {plan = "territorial", gap = Vector2(1.2, 2.5), warn = 0.42, enough = 4, keep = 2.6, flee = 0.18, leash = 34.0, threat = 3.0, ground = 14.0, close = 4.5, calls = 10.0},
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
	# A rose bush with a lamp in it. See its `sleep` clip: that is all there is to see.
	&"briar_lurker": {
		title = "Briar lurker", side = Sides.SPIRIT, body = GIANT, model = "briar_lurker", dormant = true, wake_sound = "creak", loot = "briar", xp = 30, voice = 1.1, threat_sound = "creak", weight = 0.1, airy = ["lash", "rake", "root"],
		health = 230.0, poise = 78.0, harm = 1.0, walk = 0.95, run = 3.9, radius = 0.60, height = 1.4, matter = "wood", turn = 4.0,
		resist = {cut = 1.1, pierce = 0.6, blunt = 0.85, fire = 1.8},
		attacks = [
			{clip = "lash", time = 1.35, from = 0.66, to = 0.86, next = 1.1, damage = 16, poise = 22, arc = 26, reach = 1.7, step = 0.7, far = 1.5, high = 1.8, weight = 1.4, cool = 1.2, warn = 0.42, kind = "cut"},
			{clip = "rake", time = 1.5, from = 0.70, to = 1.0, next = 1.25, damage = 15, poise = 20, arc = 85, reach = 1.7, far = 1.4, high = 1.6, weight = 1.1, cool = 2.4, warn = 0.44, kind = "cut"},
			{clip = "root", time = 2.4, from = 1.15, to = 1.3, next = 2.1, damage = 0, poise = 0, arc = 0, reach = 0.0, near = 1.8, far = 11.0, weight = 1.5, cool = 7.5, warn = 0.52, big = true, open = [1.3, 2.0],
				ground = {how = "rain", style = "thorn", out = 3.2, count = 5, wide = 1.1, delay = 0.85, every = 0.14, damage = 18, poise = 34, kind = "pierce"}},
		],
		senses = {sight = 6.5, cone = 180.0, near = 3.4, hearing = 0.3, night = 1.0},
		temper = {plan = "stalker", gap = Vector2(1.2, 2.4), dodge = 0.0, warn = 0.42, enough = 99, keep = 2.0, leash = 24.0},
	},
	# --- Aster Quay
	&"hullback": {
		title = "Hullback crab", side = Sides.BEAST, body = GIANT, model = "hullback", dormant = true, wake_sound = "creak", loot = "hullback", xp = 20, voice = 0.9, threat_sound = "chitter", weight = 0.12, airy = ["pinch", "sweep"],
		health = 210.0, poise = 90.0, harm = 1.0, walk = 0.95, run = 2.8, radius = 0.95, height = 1.4, matter = "wood", sturdy = true, turn = 2.4,
		# Somebody's good oak. A hammer still does what hammers do to boats.
		resist = {cut = 0.55, pierce = 0.6, blunt = 1.35, spark = 1.3},
		attacks = [
			{clip = "pinch", time = 1.5, from = 0.72, to = 0.88, next = 1.25, damage = 17, poise = 24, arc = 30, reach = 2.3, far = 1.5, step = 0.3, weight = 1.4, cool = 1.4, warn = 0.42},
			{clip = "sweep", time = 1.8, from = 0.86, to = 1.16, next = 1.5, damage = 15, poise = 34, arc = 75, reach = 2.0, far = 1.2, weight = 1.1, cool = 2.6, warn = 0.46},
			{clip = "slam", time = 2.1, from = 1.10, to = 1.26, next = 1.8, damage = 24, poise = 55, arc = 180, at = Vector3.ZERO, wide = 2.2, far = 1.0, weight = 1.0, cool = 5.5, warn = 0.52, big = true, open = [1.26, 1.95]},
		],
		senses = {sight = 13.0, cone = 180.0, near = 4.0, hearing = 0.6, night = 0.8},
		temper = {plan = "territorial", hunts = false, gap = Vector2(1.2, 2.5), warn = 0.44, enough = 99, keep = 1.6, flee = 0.2, leash = 20.0, threat = 6.0, ground = 10.0, close = 2.6},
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
	{id = "walking_kiln", land = &"varkhul", x = 20.0, z = 150.0, roam = 13.0, who = [&"korrum"], back = 0.0,
		about = "She goes round and round the warm ash with three eggs on her back. Let her."},
	{id = "ash_jaws", land = &"varkhul", x = -120.0, z = 170.0, roam = 11.0, who = [&"slagjaw", &"slagjaw"], back = 2.0,
		about = "Two of them by the beacon road, asleep in warm gravel to the eyes."},
	{id = "colossus_jaws", land = &"varkhul", x = 22.0, z = -196.0, roam = 11.0, who = [&"slagjaw", &"slagjaw", &"slagjaw"], back = 2.0,
		about = "They keep to the shade of the broken colossus and quarrel over it."},
	{id = "road_glass", land = &"varkhul", x = 34.0, z = -72.0, roam = 4.0, who = [&"glass_lancer"], back = 3.0,
		about = "A splinter of black glass standing beside the road to the ring. It turns its head."},
	{id = "court_glass", land = &"varkhul", x = 206.0, z = 30.0, roam = 5.0, who = [&"glass_lancer", &"glass_lancer"], back = 3.0,
		about = "Two that were set to see who comes to the court, and were never told to stop."},
	{id = "sylvan_table", land = &"sylvaris", x = 182.0, z = -36.0, roam = 7.0, who = [&"dolmen"], back = 6.0,
		about = "Four stones carrying a fifth about a lawn above the sea, looking for where it goes."},
	{id = "false_roses", land = &"sylvaris", x = -174.0, z = 117.0, roam = 5.0, who = [&"briar_lurker", &"briar_lurker"], back = 3.0,
		about = "Where the lower path gives out there are rose bushes, and two of them have a lamp."},
	{id = "far_roses", land = &"sylvaris", x = 150.0, z = -226.0, roam = 7.0, who = [&"briar_lurker"], back = 3.0,
		about = "One more, in the brown wood, where nobody has planted anything."},
	{id = "beached_boats", land = &"aster_quay", x = 214.0, z = 34.0, roam = 5.0, who = [&"hullback", &"hullback"], back = 3.0,
		about = "Two rowing boats drawn up in the cove, keel upward. The union asks that nobody launch them."},
]
