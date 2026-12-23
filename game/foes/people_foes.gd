## Hostile people, the dead and shades, and where they are. See bestiary.gd for
## what a row holds. Titles, places and reasons are proposals until Honri agrees;
## bandits belong to Eldervale's roads in the source book, the counted dead to
## Gravenholt, shades and wandering lights to other lands.
##
## No hostile person is of a people that is always hostile: outlaws come from
## every people of the region.
extends RefCounted

const PERSON := "res://foes/person_body.gd"
const SHADE := "res://foes/shade_body.gd"
const WISP := "res://foes/wisp_body.gd"
const S := VillagerRecipe.Slot
const PEOPLES := ["human", "human", "lynx", "otter", "elf"]
const ROUGH := ["shirt", "jerkin", "trousers", "boots", "belt", "bracers", "scarf", "strap", "arms"]
const HEAVY := ["shirt_rolled", "jerkin", "skirt_short", "trousers", "boots", "belt", "buckle", "bracers", "scarf", "arms"]
const RAGS := {S.TOP: "6f6250", S.OVER: "4a3a30", S.LEGS: "3a3734", S.WRAP: "7a2f2a", S.LEATHER: "3e2e24"}
const GRAVE := {S.TOP: "6a6a5c", S.OVER: "3c4742", S.LEGS: "37393a", S.WRAP: "4f5a55", S.LEATHER: "2e2924"}

const KINDS := {
	&"road_thief": {
		title = "Road thief", side = Sides.OUTLAW, body = PERSON, weapon = "dagger", items = [&"galley_knife", &"quay_stiletto", &"dagger"], loot = "road_thief", xp = 8,
		health = 62.0, poise = 26.0, harm = 0.75, pace = 0.86, walk = 1.4, run = 4.9, radius = 0.34, height = 1.75, matter = "flesh",
		cast = {species = PEOPLES, looks = [21, 44, 63, 87, 102, 135], outfit = ROUGH, dye = RAGS}, doing = ["idle", "idle", "sit_ground", "talk"],
		senses = {sight = 27.0, cone = 70.0, near = 2.6, hearing = 1.0, night = 0.55},
		temper = {plan = "band", gap = Vector2(1.3, 2.4), guard = 0.12, sharp = 0.0, dodge = 0.45, follow = 0.6, heavy = 0.12, warn = 0.36, enough = 2, keep = 1.1, flee = 0.30, yields = 0.55, leash = 55.0, calls = 20.0},
	},
	&"toll_breaker": {
		title = "Toll breaker", side = Sides.OUTLAW, body = PERSON, weapon = "warhammer", items = [&"long_sledge", &"beaked_hammer"], loot = "toll_breaker", xp = 14,
		health = 125.0, poise = 62.0, harm = 1.05, pace = 0.74, walk = 1.2, run = 3.9, radius = 0.36, height = 1.85, matter = "flesh",
		cast = {species = ["human", "orc", "dwarf"], looks = [12, 33, 58, 91], outfit = HEAVY, dye = RAGS, stature = 1.08}, doing = ["idle", "sit_ground"],
		senses = {sight = 23.0, cone = 62.0, near = 2.6, hearing = 0.9, night = 0.5},
		temper = {plan = "band", gap = Vector2(1.8, 3.0), guard = 0.30, sharp = 0.0, dodge = 0.0, follow = 0.35, heavy = 0.45, warn = 0.46, enough = 5, keep = 0.7, flee = 0.18, yields = 0.6, leash = 50.0, calls = 18.0},
	},
	&"ridge_spear": {
		title = "Ridge spear", side = Sides.OUTLAW, body = PERSON, weapon = "spear", items = [&"boar_spear", &"spear"], loot = "ridge_spear", xp = 11,
		health = 84.0, poise = 36.0, harm = 0.85, pace = 0.84, walk = 1.5, run = 4.6, radius = 0.34, height = 1.8, matter = "flesh",
		cast = {species = PEOPLES, looks = [17, 29, 71, 96, 120], outfit = ROUGH, dye = RAGS}, doing = ["idle", "idle", "sit_ground"],
		senses = {sight = 34.0, cone = 82.0, near = 3.0, hearing = 1.2, night = 0.6},
		temper = {plan = "band", gap = Vector2(1.3, 2.3), guard = 0.30, sharp = 0.05, dodge = 0.20, follow = 0.5, heavy = 0.22, warn = 0.38, enough = 3, keep = 1.0, flee = 0.24, yields = 0.5, leash = 60.0, calls = 34.0},
	},
	&"ridge_archer": {
		title = "Ridge archer", side = Sides.OUTLAW, body = PERSON, weapon = "bow", items = [&"ash_shortbow", &"horn_recurve"], loot = "ridge_spear", xp = 12,
		health = 56.0, poise = 22.0, harm = 0.75, pace = 0.72, walk = 1.5, run = 4.7, radius = 0.33, height = 1.75, matter = "flesh",
		cast = {species = PEOPLES, looks = [24, 48, 66, 90, 111], outfit = ROUGH, dye = RAGS}, doing = ["idle", "idle", "sit_ground"],
		senses = {sight = 38.0, cone = 82.0, near = 2.6, hearing = 1.1, night = 0.6},
		temper = {plan = "band", gap = Vector2(1.5, 2.8), shoots = Vector2(8.0, 24.0), miss = 0.025, guard = 0.0, dodge = 0.35, follow = 0.0, heavy = 0.15, warn = 0.42, enough = 1, keep = 9.0, flee = 0.35, yields = 0.6, leash = 58.0, calls = 34.0},
	},
	&"ruin_captain": {
		title = "Captain of the ruin", side = Sides.OUTLAW, body = PERSON, weapon = "greatsword", items = [&"cinder_flamberge"], loot = "ruin_captain", xp = 70, leads = true,
		health = 210.0, poise = 66.0, harm = 0.82, pace = 0.88, walk = 1.5, run = 4.6, radius = 0.36, height = 1.85, matter = "flesh",
		cast = {species = "human", looks = [40], occupation = "traveller", dye = {S.TOP: "5a4a40", S.OVER: "5c1f22", S.LEGS: "2a2628", S.WRAP: "8a2a26", S.LEATHER: "2c211c"}, stature = 1.08}, doing = ["idle", "sit_ground"],
		senses = {sight = 28.0, cone = 72.0, near = 3.0, hearing = 1.1, night = 0.55},
		temper = {plan = "band", gap = Vector2(0.9, 1.7), guard = 0.55, sharp = 0.22, dodge = 0.35, follow = 0.7, heavy = 0.30, warn = 0.30, enough = 2, keep = 0.7, flee = 0.12, yields = 1.0, leash = 46.0, calls = 40.0},
	},
	&"bone_walker": {
		title = "Bone walker", side = Sides.DEAD, body = PERSON, weapon = "shortsword", items = [&"watch_shortsword", &"harbor_hanger"], loot = "bone_walker", xp = 9,
		health = 58.0, poise = 22.0, harm = 0.75, pace = 0.72, walk = 1.0, run = 2.9, radius = 0.32, height = 1.75, matter = "bone", voice = 0.8,
		resist = {blunt = 1.5, pierce = 0.55, cut = 0.85},
		cast = {species = ["human", "elf", "human"], looks = [15, 26, 38, 73], occupation = "farmer", decay = 1.0, dye = GRAVE}, doing = ["idle"],
		senses = {sight = 17.0, cone = 80.0, near = 4.5, hearing = 0.8, night = 1.0},
		temper = {plan = "mindless", gap = Vector2(0.9, 2.0), follow = 0.3, heavy = 0.15, warn = 0.44, leash = 36.0, calls = 9.0},
	},
	&"grave_bound": {
		title = "Grave-bound", side = Sides.DEAD, body = PERSON, weapon = "fists", loot = "grave_bound", xp = 12,
		health = 150.0, poise = 90.0, harm = 1.25, pace = 0.60, walk = 0.8, run = 1.9, radius = 0.36, height = 1.8, matter = "flesh", voice = 0.68, sturdy = true, turn = 3.0,
		resist = {blunt = 0.75, cut = 1.25, fire = 1.6},
		cast = {species = ["human", "orc", "human"], looks = [19, 52, 68], occupation = "porter", decay = 0.65, dye = GRAVE, stature = 1.06}, doing = ["idle"],
		senses = {sight = 13.0, cone = 95.0, near = 5.0, hearing = 1.4, night = 1.0},
		temper = {plan = "mindless", gap = Vector2(1.2, 2.4), follow = 0.5, heavy = 0.4, warn = 0.55, leash = 30.0, calls = 8.0},
	},
	&"cairn_warden": {
		title = "Cairn warden", side = Sides.DEAD, body = PERSON, weapon = "scythe", items = [&"dusk_scythe"], loot = "cairn_warden", xp = 45, leads = true,
		health = 190.0, poise = 85.0, harm = 0.72, pace = 0.85, walk = 1.1, run = 3.6, radius = 0.36, height = 1.95, matter = "bone", voice = 0.72,
		resist = {blunt = 1.3, pierce = 0.5, cut = 0.8},
		cast = {species = "elf", looks = [31], occupation = "traveller", decay = 0.82, light = "9fd0ff", dye = {S.TOP: "3e4a52", S.OVER: "27323c", S.LEGS: "2a2e33", S.WRAP: "56707c", S.LEATHER: "262322"}, stature = 1.12}, doing = ["idle"],
		senses = {sight = 22.0, cone = 90.0, near = 5.0, hearing = 1.0, night = 1.0},
		temper = {plan = "guardian", gap = Vector2(1.1, 2.1), guard = 0.45, sharp = 0.12, dodge = 0.0, follow = 0.55, heavy = 0.35, warn = 0.36, enough = 3, keep = 0.8, leash = 26.0, calls = 26.0, threat = 5.0, ground = 11.0, close = 4.0},
	},
	&"hollow_shade": {
		title = "Hollow shade", side = Sides.SPIRIT, body = SHADE, weapon = "dagger", loot = "hollow_shade", xp = 18,
		health = 70.0, poise = 30.0, harm = 0.95, pace = 0.92, walk = 1.3, run = 5.2, radius = 0.32, height = 1.8, matter = "air", voice = 0.6,
		resist = {cut = 0.7, pierce = 0.7, blunt = 0.7, spark = 1.5, fire = 1.5},
		cast = {species = ["human", "elf"], looks = [23, 47, 82], occupation = "scholar"}, doing = ["idle"],
		senses = {sight = 24.0, cone = 100.0, near = 5.0, hearing = 1.2, night = 1.0},
		temper = {plan = "stalker", gap = Vector2(1.6, 3.2), guard = 0.0, dodge = 0.75, follow = 0.75, heavy = 0.30, warn = 0.34, enough = 1, keep = 4.2, leash = 44.0, calls = 12.0},
	},
	&"wandering_light": {
		title = "Wandering light", side = Sides.SPIRIT, body = WISP, loot = "wandering_light", xp = 10, harm_kind = "spark",
		health = 38.0, poise = 18.0, harm = 1.0, pace = 1.0, walk = 1.1, run = 4.4, radius = 0.38, height = 1.7, matter = "air", voice = 1.5,
		resist = {blunt = 0.8, spark = 0.2},
		attacks = [
			{clip = "lash", time = 1.05, from = 0.44, to = 0.60, next = 0.95, damage = 11, poise = 18, arc = 180, step = 0.2, at = Vector3(0, 0.6, 0), wide = 1.7, far = 1.3, weight = 1.0, cool = 1.8, warn = 0.42, big = true, kind = "spark", sound = "spark"},
			{clip = "dart", time = 0.85, from = 0.26, to = 0.52, next = 0.78, damage = 8, poise = 10, arc = 40, step = 3.0, reach = 1.0, near = 1.6, far = 3.8, weight = 1.3, cool = 2.6, warn = 0.36, kind = "spark", sound = "spark"},
		],
		senses = {sight = 22.0, cone = 180.0, near = 3.0, hearing = 0.6, night = 1.0},
		temper = {plan = "stalker", gap = Vector2(1.4, 2.8), dodge = 0.35, warn = 0.36, enough = 2, keep = 2.6, leash = 34.0, calls = 14.0, threat = 6.0, ground = 9.0, close = 3.2},
	},
}

const DENS := [
	{id = "road_ruin", x = -289.0, z = 3.0, roam = 9.0, who = [&"road_thief", &"toll_breaker", &"road_thief"], back = 3.0,
		props = [["cargo_a", 5.5, 3.5, 20.0, 0.8], ["cargo_b", -5.8, 2.4, -35.0, 0.8]],
		about = "Thieves watch the south trail from the roofless hall beside it."},
	{id = "ruin_camp", x = -442.0, z = -11.0, roam = 11.0, who = [&"ruin_captain", &"ridge_spear", &"toll_breaker", &"road_thief", &"ridge_archer"], back = 5.0,
		props = [["ranger_camp", -9.0, 11.0, 150.0, 1.0], ["ranger_camp", 9.5, 9.0, 215.0, 1.0], ["banner_pole", 0.0, 13.0, 0.0, 1.0], ["cargo_a", 11.0, -4.0, 60.0, 0.9], ["cargo_b", -11.5, -2.0, 10.0, 0.9], ["timber_store", 14.0, 1.5, 90.0, 0.8]],
		about = "The band's own camp, in the far ruin. Its captain never returns once beaten."},
	{id = "west_cairns", x = -499.0, z = -60.0, roam = 8.0, who = [&"cairn_warden", &"bone_walker", &"bone_walker", &"grave_bound", &"bone_walker"], back = 4.0,
		about = "Old graves under the western cairns. They do not leave their ring."},
	{id = "old_tower", x = -340.0, z = -64.0, roam = 9.0, who = [&"bone_walker", &"bone_walker"], back = 2.0, hours = [20.5, 5.0],
		about = "At night the tower's last garrison walks its round."},
	{id = "cap_lights", x = -440.0, z = -196.0, roam = 9.0, who = [&"wandering_light", &"wandering_light", &"wandering_light"], back = 1.0, hours = [19.5, 5.5],
		about = "Lights gather over the glowing caps by the upper stream. From afar they pass for lanterns."},
	{id = "hollow_road", x = -372.0, z = -92.0, roam = 14.0, who = [&"hollow_shade", &"wandering_light", &"hollow_shade"], back = 2.0, hours = [21.5, 4.5],
		about = "Between the pond and the tower, where the fallen oak lies, something keeps the shape of people."},
]
