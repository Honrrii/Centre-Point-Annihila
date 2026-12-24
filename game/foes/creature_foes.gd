## Hostile beasts and constructs, and where they are. See bestiary.gd for what a
## row holds, wildlife/beast_body.gd and constructs/giant_body.gd for `model`,
## `glint`, `dormant` and the rest. Peaceful animals are in wildlife/species.gd.
##
## Every name, place and reason here is a proposal until Honri agrees. Attack
## times are those of the clips (assets/*/facts): if a clip changes, change both.
extends RefCounted

const BEAST := "res://wildlife/beast_body.gd"
const GIANT := "res://constructs/giant_body.gd"

const KINDS := {
	# --- Beasts
	&"boar": {
		title = "Bristleback boar", side = Sides.BEAST, body = BEAST, model = "boar", loot = "boar", xp = 7, voice = 1.25,
		health = 78.0, poise = 44.0, harm = 1.0, walk = 1.0, run = 6.4, radius = 0.42, height = 1.0, matter = "flesh", turn = 4.0, doing = ["graze", "graze", "idle", "lie"],
		attacks = [
			{clip = "gore", time = 1.0, from = 0.52, to = 0.70, next = 0.85, damage = 11, poise = 18, arc = 50, step = 0.5, reach = 1.15, far = 1.3, weight = 1.0, cool = 1.0, warn = 0.42},
			{clip = "charge", time = 1.3, from = 0.50, to = 1.0, next = 1.1, damage = 16, poise = 34, arc = 34, step = 5.0, reach = 1.0, near = 2.2, far = 5.0, weight = 1.6, cool = 4.5, warn = 0.60, big = true},
		],
		senses = {sight = 22.0, cone = 95.0, near = 3.0, hearing = 1.3, night = 0.5},
		temper = {plan = "territorial", gap = Vector2(1.2, 2.6), warn = 0.42, enough = 4, keep = 1.6, flee = 0.28, leash = 34.0, threat = 5.0, ground = 13.0, close = 4.5, calls = 12.0},
	},
	&"rake": {
		title = "Rake", side = Sides.BEAST, body = BEAST, model = "rake", loot = "wolf", xp = 9, voice = 1.1,
		health = 56.0, poise = 24.0, harm = 0.85, walk = 1.35, run = 6.8, radius = 0.38, height = 1.0, matter = "flesh", turn = 6.0, doing = ["idle", "look", "lie"],
		attacks = [
			{clip = "bite", time = 0.90, from = 0.38, to = 0.52, next = 0.75, damage = 10, poise = 10, arc = 42, step = 0.7, reach = 1.2, far = 1.4, weight = 1.4, cool = 0.9, warn = 0.36, kind = "pierce"},
			{clip = "leap", time = 1.25, from = 0.50, to = 0.82, next = 1.1, damage = 14, poise = 26, arc = 40, step = 3.2, reach = 1.0, near = 1.8, far = 3.8, weight = 1.0, cool = 4.0, warn = 0.48, big = true, kind = "cut"},
		],
		senses = {sight = 34.0, cone = 100.0, near = 4.0, hearing = 1.5, night = 0.9},
		temper = {plan = "pack", gap = Vector2(1.3, 2.6), dodge = 0.35, warn = 0.36, enough = 2, keep = 2.4, flee = 0.30, leash = 70.0, calls = 40.0},
	},
	&"thornback": {
		title = "Old Thornback", side = Sides.BEAST, body = BEAST, model = "thornback", loot = "bear", xp = 60, voice = 0.72, threat_sound = "roar",
		health = 330.0, poise = 110.0, harm = 1.0, walk = 1.15, run = 5.4, radius = 0.80, height = 1.9, matter = "flesh", sturdy = true, turn = 2.6, doing = ["idle", "lie", "look"],
		resist = {cut = 0.8, blunt = 0.9, fire = 1.4},
		attacks = [
			{clip = "maul", time = 1.5, from = 0.68, to = 0.92, next = 1.25, damage = 20, poise = 30, arc = 80, step = 0.6, reach = 1.7, far = 1.8, weight = 1.3, cool = 1.6, warn = 0.44},
			{clip = "bite", time = 1.15, from = 0.46, to = 0.64, next = 0.95, damage = 16, poise = 20, arc = 32, step = 0.8, reach = 1.7, far = 1.9, weight = 1.0, cool = 1.4, warn = 0.38, kind = "pierce"},
			{clip = "slam", time = 2.1, from = 1.18, to = 1.32, next = 1.8, damage = 30, poise = 60, arc = 180, at = Vector3(0, 0, -1.6), wide = 2.1, far = 2.4, weight = 0.8, cool = 7.0, warn = 0.55, big = true},
			{clip = "charge", time = 1.7, from = 0.68, to = 1.35, next = 1.5, damage = 26, poise = 55, arc = 34, step = 6.0, reach = 1.5, near = 3.2, far = 7.0, weight = 1.6, cool = 6.0, warn = 0.60, big = true},
		],
		senses = {sight = 26.0, cone = 90.0, near = 4.0, hearing = 1.1, night = 0.7},
		temper = {plan = "territorial", gap = Vector2(1.1, 2.2), warn = 0.42, enough = 99, keep = 1.6, leash = 46.0, threat = 4.5, ground = 17.0, close = 6.0},
	},
	&"gloomcrawler": {
		title = "Gloomcrawler", side = Sides.BEAST, body = BEAST, model = "gloomcrawler", loot = "spider", xp = 12, voice = 0.9, threat_sound = "chitter",
		health = 74.0, poise = 40.0, harm = 0.9, walk = 1.1, run = 4.3, radius = 0.50, height = 0.9, matter = "bone", turn = 5.0, doing = ["idle", "idle", "lie"],
		resist = {cut = 0.8, blunt = 1.25, fire = 1.3},
		attacks = [
			{clip = "scythe", time = 1.05, from = 0.46, to = 0.62, next = 0.90, damage = 14, poise = 18, arc = 60, step = 0.6, reach = 1.4, far = 1.6, weight = 1.2, cool = 1.5, warn = 0.42, kind = "cut"},
			{clip = "bite", time = 0.95, from = 0.42, to = 0.56, next = 0.80, damage = 10, poise = 12, arc = 34, step = 0.8, reach = 1.2, far = 1.4, weight = 1.0, cool = 1.0, warn = 0.36, kind = "pierce"},
		],
		# No eyes: it feels steps through the stone, on any side, and light means nothing.
		senses = {sight = 11.0, cone = 180.0, near = 6.0, hearing = 2.0, night = 1.0},
		temper = {plan = "mindless", gap = Vector2(1.0, 2.2), warn = 0.38, enough = 3, leash = 26.0, calls = 14.0},
	},
	&"hollow_stag": {
		title = "Hollow stag", side = Sides.SPIRIT, body = BEAST, model = "hollow_stag", loot = "stag", xp = 40, voice = 0.6, threat_sound = "roar",
		health = 180.0, poise = 72.0, harm = 1.0, walk = 1.2, run = 7.0, radius = 0.55, height = 1.9, matter = "bone", turn = 4.0, doing = ["idle", "look", "graze"],
		resist = {pierce = 0.8, spark = 0.6, fire = 1.4},
		attacks = [
			{clip = "gore", time = 1.3, from = 0.67, to = 0.90, next = 1.10, damage = 18, poise = 26, arc = 46, step = 0.7, reach = 1.7, far = 1.9, weight = 1.2, cool = 1.2, warn = 0.42, kind = "pierce"},
			{clip = "rear", time = 1.7, from = 0.98, to = 1.14, next = 1.45, damage = 22, poise = 44, arc = 60, at = Vector3(0, 0, -1.3), wide = 1.5, far = 1.7, weight = 0.8, cool = 5.0, warn = 0.50, big = true},
			{clip = "charge", time = 1.5, from = 0.62, to = 1.12, next = 1.3, damage = 22, poise = 48, arc = 32, step = 6.0, reach = 1.5, near = 3.0, far = 7.0, weight = 1.8, cool = 4.5, warn = 0.58, big = true, kind = "pierce"},
		],
		senses = {sight = 30.0, cone = 110.0, near = 5.0, hearing = 1.4, night = 1.0},
		temper = {plan = "stalker", gap = Vector2(1.4, 2.8), dodge = 0.3, warn = 0.42, enough = 4, keep = 2.4, leash = 60.0, threat = 4.0, ground = 16.0, close = 7.0},
	},
	# --- Constructs
	&"cairnling": {
		title = "Cairnling", side = Sides.WARDEN, body = GIANT, model = "cairnling", dormant = true, loot = "construct", xp = 7, threat_sound = "grind", voice = 1.7, weight = 0.12, airy = ["punch", "throw"],
		health = 52.0, poise = 34.0, harm = 0.9, walk = 1.3, run = 3.6, radius = 0.40, height = 1.1, matter = "stone", turn = 7.0,
		resist = {blunt = 1.45, cut = 0.6, pierce = 0.5},
		attacks = [
			{clip = "punch", time = 1.1, from = 0.48, to = 0.62, next = 0.95, damage = 9, poise = 16, arc = 36, step = 0.4, reach = 0.95, far = 1.1, weight = 1.4, cool = 0.8, warn = 0.36},
			{clip = "slam", time = 1.5, from = 0.78, to = 0.92, next = 1.3, damage = 14, poise = 30, arc = 180, at = Vector3(0, 0, -0.6), wide = 0.95, step = 0.5, far = 1.1, weight = 0.8, cool = 3.5, warn = 0.48, big = true},
			{clip = "throw", time = 1.6, from = 0.85, to = 1.0, next = 1.4, damage = 9, poise = 18, arc = 16, reach = 3.2, near = 1.6, far = 3.0, weight = 1.0, cool = 3.0, warn = 0.44},
		],
		senses = {sight = 9.0, cone = 180.0, near = 3.5, hearing = 0.7, night = 1.0},
		temper = {plan = "pack", gap = Vector2(1.2, 2.6), warn = 0.36, enough = 99, keep = 0.9, leash = 26.0, threat = 1.7, ground = 12.0, close = 0.5, calls = 9.0},
	},
	&"shard_sentinel": {
		title = "Shard sentinel", side = Sides.WARDEN, body = GIANT, model = "shard_sentinel", dormant = true, loot = "great_construct", xp = 90, leads = true, voice = 1.3, threat_sound = "waking", glint = "core", weight = 0.8, airy = ["lance", "whirl"],
		health = 380.0, poise = 170.0, harm = 1.0, walk = 1.0, run = 2.4, radius = 1.5, height = 5.0, matter = "stone", sturdy = true, turn = 1.3,
		resist = {blunt = 1.4, cut = 0.7, pierce = 0.6, spark = 0.3},
		attacks = [
			{clip = "lance", time = 2.2, from = 1.0, to = 1.2, next = 1.8, damage = 24, poise = 40, arc = 11, reach = 7.0, near = 1.6, far = 6.6, high = 3.0, weight = 1.6, cool = 2.6, warn = 0.55, big = true, kind = "pierce"},
			{clip = "whirl", time = 3.4, from = 1.3, to = 2.4, next = 2.9, damage = 22, poise = 34, arc = 180, reach = 2.7, far = 2.6, high = 3.0, weight = 1.2, cool = 5.0, warn = 0.55, big = true, kind = "cut"},
			{clip = "burst", time = 3.6, from = 1.9, to = 2.1, next = 3.1, damage = 32, poise = 60, arc = 180, at = Vector3.ZERO, wide = 5.2, far = 4.0, high = 3.0, weight = 0.7, cool = 12.0, warn = 0.65, big = true, kind = "spark", sound = "spark"},
		],
		senses = {sight = 17.0, cone = 180.0, near = 7.0, hearing = 0.4, night = 1.0},
		temper = {plan = "guardian", gap = Vector2(1.3, 2.4), warn = 0.55, enough = 99, keep = 1.6, leash = 28.0, threat = 6.5, ground = 15.0, close = 3.2},
	},
	&"hollow_grove": {
		title = "The hollow grove", side = Sides.WARDEN, body = GIANT, model = "hollow_grove", dormant = true, loot = "great_construct", xp = 120, leads = true, voice = 0.7, threat_sound = "waking", glint = "seed", leg = 0.75, weight = 1.3, airy = ["lash"],
		health = 560.0, poise = 210.0, harm = 1.0, walk = 0.86, run = 1.5, radius = 1.1, height = 5.0, matter = "wood", sturdy = true, turn = 0.7,
		resist = {cut = 1.2, pierce = 0.6, blunt = 0.9, fire = 1.7},
		attacks = [
			{clip = "stomp", time = 3.0, from = 1.3, to = 1.5, next = 2.5, damage = 28, poise = 60, arc = 180, at = Vector3(0, 0, -3.7), wide = 2.6, far = 4.6, high = 3.0, weight = 1.3, cool = 2.4, warn = 0.55, big = true},
			{clip = "lash", time = 3.4, from = 1.42, to = 1.85, next = 2.8, damage = 24, poise = 44, arc = 80, reach = 6.2, near = 1.4, far = 5.8, high = 3.0, weight = 1.2, cool = 4.0, warn = 0.60, big = true, kind = "cut"},
			{clip = "slam", time = 4.2, from = 2.12, to = 2.35, next = 3.5, damage = 36, poise = 80, arc = 180, at = Vector3(0, 0, -6.2), wide = 3.4, near = 1.2, far = 8.2, high = 3.0, weight = 1.0, cool = 7.0, warn = 0.65, big = true},
		],
		senses = {sight = 18.0, cone = 180.0, near = 8.0, hearing = 0.4, night = 1.0},
		temper = {plan = "guardian", gap = Vector2(1.2, 2.2), warn = 0.55, enough = 99, keep = 2.4, leash = 26.0, threat = 8.0, ground = 17.0, close = 4.4},
	},
	# --- The great one of Varkhul: see constructs/castellan_body.gd for its body.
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
		temper = {plan = "guardian", gap = Vector2(1.2, 2.2), warn = 0.55, enough = 99, keep = 2.6, leash = 25.0, threat = 9.0, ground = 21.0, close = 6.0},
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
	{id = "oak_sounder", x = -398.0, z = 112.0, roam = 14.0, who = [&"boar", &"boar", &"boar"], back = 2.0,
		about = "A sounder of boar roots under the southern oaks. They mind their own business until crowded."},
	{id = "south_rakes", x = -498.0, z = 168.0, roam = 20.0, who = [&"rake", &"rake", &"rake", &"rake"], back = 3.0,
		about = "A line of four works the empty south-western valley, and hunts the deer there."},
	{id = "night_rakes", x = -330.0, z = -262.0, roam = 18.0, who = [&"rake", &"rake", &"rake"], back = 3.0, hours = [20.0, 5.0],
		about = "After dark a second line comes down through the northern woods."},
	{id = "thornback_wood", x = -500.0, z = 292.0, roam = 13.0, who = [&"thornback"], back = 8.0,
		about = "One great beast to a valley. The far copse is this one's."},
	{id = "cave_mouth", x = -474.0, z = -158.0, roam = 6.0, who = [&"gloomcrawler", &"gloomcrawler", &"gloomcrawler"], back = 2.0, hours = [18.5, 7.0],
		about = "By night they come up as far as the cave's mouth. By day the cave keeps them."},
	{id = "stag_wood", x = -400.0, z = -248.0, roam = 16.0, who = [&"hollow_stag"], back = 6.0, hours = [21.0, 5.0],
		about = "Something wears a stag, and walks the upper wood at night."},
	{id = "cave_stones", x = -446.0, z = -132.0, roam = 2.0, who = [&"cairnling", &"cairnling", &"cairnling", &"cairnling"], back = 2.0,
		about = "Four cairns by the path to the cave. Three metres off, they are not cairns."},
	{id = "spire_watch", x = -470.0, z = -110.0, roam = 0.4, who = [&"shard_sentinel"], back = 0.0,
		about = "Crystal set to watch the spires. It wakes, and gives you time to leave."},
	{id = "sleeping_grove", x = -444.0, z = 106.0, roam = 0.4, who = [&"hollow_grove"], back = 0.0,
		about = "A thicket below the old walls, with roots that were not there last year."},
]
