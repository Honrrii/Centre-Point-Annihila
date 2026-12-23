## Makes varied townspeople. Looks come from the species, clothes from the
## occupation, and neither decides the other.
class_name VillagerCasting
extends RefCounted

const S := VillagerRecipe.Slot

## builds, heads, hair, beards, skin colours, hair colours, eye colours
const SPECIES := {
	"human": {
		"looks": [
			{builds = ["woman", "woman", "woman_full"], heads = ["f_soft", "f_keen", "f_calm", "f_warm", "f_strong"], hair = ["bun", "braid", "long_loose", "bob", "curls", "side_part", "twin_braids"], face = "face_woman"},
			{builds = ["man", "man_broad", "man_stout"], heads = ["m_open", "m_keen", "m_broad", "m_calm", "m_round"], hair = ["cropped", "side_part", "swept_back", "topknot", "curls"], beards = ["", "", "beard_short", "beard_full", "moustache"], face = "face_man"},
			{builds = ["elder", "elder_woman"], heads = ["m_old", "m_old2", "f_old", "f_old2"], hair = ["bun", "thin", "swept_back", "bob"], beards = ["", "beard_full"], face = "face_elder", grey = true},
		],
		"skin": ["e8bd9c", "d9a583", "c08a64", "9a6644", "74482f", "563323"],
		"hair": ["2b1d1c", "4a2c20", "6e4226", "9a6432", "c79a58", "7c3322"],
		"eyes": ["4a3524", "5a7a4a", "4f7288", "7a6a3a", "3a2a20"],
	},
	"elf": {
		"looks": [
			{builds = ["slender"], heads = ["elf_f", "elf_f2"], hair = ["long_loose", "braid", "crest", "bun"], face = "face_woman"},
			{builds = ["slender_man"], heads = ["elf_m", "elf_m2"], hair = ["long_loose", "swept_back", "braid", "topknot"], face = "face_woman"},
		],
		"skin": ["ecc7a8", "d8a987", "b98560", "8a5a40", "c9b0a8"],
		"hair": ["e0cfa6", "8c3a22", "3a2430", "c9c4c4", "5a3a24"],
		"eyes": ["5f8f56", "b08a3a", "6f86b0", "8a5f8f"],
	},
	"dwarf": {
		"looks": [
			{builds = ["dwarf"], heads = ["dwarf_m", "dwarf_m2"], hair = ["swept_back", "thin", "topknot", "braid"], beards = ["beard_full", "beard_braided", "beard_braided", "beard_short"], face = "face_man"},
			{builds = ["dwarf_woman"], heads = ["dwarf_f", "dwarf_f2"], hair = ["twin_braids", "braid", "bun", "curls"], beards = ["", "", "beard_short"], face = "face_woman"},
		],
		"skin": ["e2ae8a", "c98c66", "a06a48", "744a34"],
		"hair": ["a8481e", "5a3020", "c08a44", "2e2220", "a8a2a0"],
		"eyes": ["4a3524", "4f7288", "6a7a3a"],
	},
	"orc": {
		"looks": [
			{builds = ["woman_full"], heads = ["orc_f"], hair = ["braid", "topknot", "long_loose"], face = "face_woman"},
			{builds = ["man_broad"], heads = ["orc_m"], hair = ["topknot", "braid", "swept_back"], beards = ["", "", "beard_short"], face = "face_man"},
		],
		"skin": ["7f8a64", "6c7858", "8a8668", "626e60"],
		"hair": ["1c1719", "2e2220", "4a2c20"],
		"eyes": ["b08a3a", "8a4a2a", "4a3524"],
	},
	"goblin": {
		"looks": [
			{builds = ["goblin"], heads = ["goblin_m"], hair = ["crest", "cropped", "topknot"], face = "face_man"},
			{builds = ["goblin"], heads = ["goblin_f"], hair = ["crest", "bob", "bun"], face = "face_woman"},
		],
		"skin": ["6d8c88", "76907c", "86967a", "64808a"],
		"hair": ["1e1c24", "5a2a30", "3a3a4a"],
		"eyes": ["d0a030", "c8582a", "8fb04a"],
	},
	# Beastfolk. coats: [coat, belly and muzzle, markings]; the rest follows
	# from those unless a coat names its own. No fox, by the Species Codex.
	"lynx": {
		"looks": [{builds = ["lithe", "lean"], heads = ["lynx", "lynx_b", "lynx_c"]}],
		"coats": [["8a8480", "e0d8ca", "2a2628"], ["a5805a", "e8dcc4", "3a2820"], ["b8b2ac", "ece6dc", "4a4648"], ["6e5a4c", "cdbda4", "241c1c"]],
		"inner": "a8504a", "eyes": ["b8c04a", "8fae4a", "d0a83a"],
	},
	"otter": {
		"looks": [{builds = ["sleek"], heads = ["otter", "otter_b", "otter_c"]}],
		"coats": [["6a4632", "c4b6a4", "3a2620"], ["83604a", "d8c8ac", "46302a"], ["4a3630", "a8988a", "221a1a"], ["7a5a3e", "dccaa8", "3e2a20"]],
		"inner": "8a5a50", "eyes": ["3a2418", "4a3020", "2a1c18"],
	},
	"wolf": {
		"looks": [{builds = ["lean", "lithe", "lean"], heads = ["wolf", "wolf_b", "wolf_c"]}],
		"coats": [["66727e", "ddd2ba", "323a46"], ["8a8078", "e4dccc", "3a3230"], ["3a3a42", "8a8684", "18181e"], ["a88a66", "e8dcc4", "4a3628"], ["c4c0ba", "eeeae2", "77757a"]],
		"inner": "9a6a64", "eyes": ["8fae4a", "c89a3a", "6f98a8"],
	},
	"bear": {
		"looks": [{builds = ["bear"], heads = ["bear", "bear_b", "bear_c"]}],
		"coats": [["6a4630", "b08c62", "35221a"], ["3e302a", "a07a52", "1c1514"], ["96714a", "cfae7c", "543a28"], ["7a6a60", "bfae98", "3a302c"]],
		"inner": "7a5a48", "eyes": ["4a2c18", "6a4424", "2e1e16"],
	},
	"deer": {
		"looks": [{builds = ["graceful"], heads = ["deer", "deer_b", "deer_c"]}],
		"coats": [["b08258", "eadcc0", "4a3226"], ["8a4a2c", "d8b48c", "3a2018"], ["cdbfae", "f0e8dc", "7a6a60"], ["76604c", "d8c8ac", "32261e"]],
		"inner": "c89a88", "eyes": ["3a2418", "5a3a20", "2e2420"], "horn": ["6a4e38", "d8c8a4", "3a2a20"],
	},
	"highland": {
		"looks": [{builds = ["ox"], heads = ["highland", "highland_b", "highland_c"]}],
		"coats": [["a0562a", "d0a070", "6a3018"], ["c8a878", "e8d8b4", "8a6440"], ["3a2c28", "7a6454", "1c1514"], ["8a4422", "c08858", "2c1c18"]],
		"inner": "b87868", "eyes": ["3a2418", "4a3020"], "horn": ["d8ccb0", "4a3e36", "8a7a60"],
	},
	"ram": {
		"looks": [{builds = ["graceful", "ox"], heads = ["ram", "ram_b", "ram_c"]}],
		"coats": [["d8d0c0", "ece6da", "8a7a6a"], ["b8b0a8", "e4e0d8", "5a5250"], ["80604e", "d4bca4", "46302a"], ["5a4a44", "a89a8c", "2a2220"]],
		"inner": "c09488", "eyes": ["c09a4a", "8a6a34"], "horn": ["9a8060", "cdb88e", "4e3c2c"],
	},
	"strixis": {
		"looks": [{builds = ["plumed"], heads = ["strixis", "strixis_b", "strixis_c"]}],
		"coats": [["dcd6ca", "f0ece2", "7a6a5e"], ["8a6644", "dcc8a4", "3e2a20"], ["6e6a70", "c8c4c0", "2e2a32"], ["b88a54", "ecdcbc", "5a3a24"]],
		"inner": "c8a070", "eyes": ["d89a2a", "c8b43a", "3a2418"],
	},
	"dragonborn": {
		"looks": [{builds = ["scaled"], heads = ["dragonborn", "dragonborn_b", "dragonborn_c"]}],
		"coats": [["3e6480", "a8b4a8", "1e2e46"], ["8a3e2c", "d0a478", "3e1a1a"], ["4e6a48", "b8b488", "26342a"], ["7a6a58", "cdbb94", "3a2e2a"], ["4a4454", "a098a0", "201c28"]],
		"inner": "7a4a5a", "eyes": ["e0a83a", "c8582a", "8fc06a"], "horn": ["3a3438", "b8a88c", "1c181c"],
	},
	"aquatic": {
		"looks": [{builds = ["finned"], heads = ["aquatic", "aquatic_b", "aquatic_c"]}],
		"coats": [["5a7a4e", "d4cea4", "2a4438"], ["4a7480", "ccd2c0", "20384a"], ["8a7a4c", "e0d4a8", "4a3c26"], ["6a5a78", "ccbcc0", "322a46"]],
		"inner": "3e6a9a", "eyes": ["d0b84a", "c8783a", "8fb0a8"],
	},
	"mushroom": {
		"looks": [{builds = ["capped"], heads = ["mushroom", "mushroom_b", "mushroom_c"]}],
		"coats": [["d8c8ac", "ece0c8", "a08a70"], ["c4b0a0", "e4d8cc", "806a60"], ["b8b49a", "dcdac4", "76705a"]],
		"inner": "c8b090", "eyes": ["f0c860", "8fe0c8", "e8a0c0"],
		"horns": [["a04a34", "ecdcbc", "d8b894"], ["4a5a86", "d8d4e0", "b8a8b8"], ["8a6a34", "ead8a0", "c8a878"], ["6a3a5a", "e0c4c8", "c09aa0"]],
	},
	"construct": {  # stone all over, whatever their work
		"outfit": ["stone_core", "stone_body", "stone_moss", "arms"],
		"looks": [{builds = ["built"], heads = ["construct", "construct_b", "construct_c"]}],
		"coats": [["8a887e", "a8a696", "5a6a40"], ["77706a", "a09488", "4e5c3a"], ["6a727a", "9aa0a4", "48604a"]],
		"inner": "5e7a40", "fur": "566a38", "eyes": ["8fe08a", "78d8d0", "f0b850"],
	},
}

## Clothes by work. Several outfits each, so a trade is not a uniform.
const TRADES := {
	"baker": {activity = "work_counter", outfits = [["shirt_rolled", "skirt_long", "apron", "arms", "shoes"], ["shirt_rolled", "trousers", "apron", "arms", "shoes", "belt"]]},
	"merchant": {activity = "talk", outfits = [["shirt", "vest", "trousers", "boots", "belt", "buckle", "pouch", "arms"], ["shirt", "coat", "coat_tail", "trousers", "boots", "scarf", "arms"], ["shirt", "skirt_long", "vest", "sash", "shoes", "arms", "pouch"]]},
	"smith": {activity = "work_hammer", outfits = [["shirt_rolled", "jerkin", "apron", "trousers", "boots", "bracers", "belt", "arms"]]},
	"fisher": {activity = "fish", outfits = [["shirt_rolled", "jerkin", "breeches", "shins", "boots", "belt", "arms"], ["shirt", "coat", "trousers", "boots", "scarf", "belt", "arms"]]},
	"farmer": {activity = "farm", outfits = [["shirt_rolled", "breeches", "shins", "boots", "belt", "arms", "scarf"], ["shirt_rolled", "skirt_long", "apron", "arms", "boots"]]},
	"sweeper": {activity = "sweep", outfits = [["shirt_rolled", "trousers", "shoes", "sash", "arms"]]},
	"porter": {activity = "carry", outfits = [["shirt_rolled", "vest", "trousers", "boots", "belt", "arms"]]},
	"scholar": {activity = "read", outfits = [["robe_top", "skirt_long", "shawl", "sash", "arms", "shoes"], ["shirt", "coat", "coat_tail", "trousers", "boots", "collar", "strap", "satchel", "arms"]]},
	"traveller": {activity = "idle", outfits = [["shirt", "jerkin", "skirt_short", "trousers", "boots", "belt", "buckle", "cloak", "bracers", "arms"], ["shirt", "coat", "coat_tail", "trousers", "boots", "scarf", "strap", "satchel", "arms"]]},
	"resident": {activity = "idle", outfits = [["shirt", "vest", "trousers", "shoes", "arms", "belt"], ["shirt", "skirt_long", "sash", "arms", "shoes"], ["robe_top", "skirt_long", "sash", "arms", "shoes", "scarf"], ["shirt", "skirt_short", "trousers", "boots", "belt", "arms"]]},
}

## Muted sets, each with one saturated note: [top, over, legs, wrap].
const CLOTH := [
	["b9ab8e", "2f6a70", "5a4a48", "b5532f"],
	["ac9d80", "8a5a2c", "3f4a52", "2f7a78"],
	["bdb298", "5a3f5e", "4a4440", "c08a34"],
	["a8926a", "3f5238", "5e4a38", "a83f36"],
	["b3a690", "7a2f34", "46424e", "c9a04a"],
	["98958a", "33506e", "57483c", "d08a3a"],
	["b8a578", "4d5a3a", "6a4a34", "3f6f8a"],
	["a99a86", "6a4630", "3a4a48", "8a3f5a"],
]
const TRIMS := ["c9a45a", "b08a4a", "d8c8a0", "a8703c"]

static func varied(seed_value: int, occupation := "resident", species := "human") -> VillagerRecipe:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "villager"])
	var r := VillagerRecipe.new()
	r.seed = seed_value
	r.species = species
	r.occupation = occupation
	if not SPECIES.has(species):
		push_warning("VillagerCasting: no species '%s', casting a human" % species)
		species = "human"
	var kin: Dictionary = SPECIES[species]
	var look: Dictionary = _pick(rng, kin.looks)
	r.build = _pick(rng, look.builds)
	r.head = _pick(rng, look.heads)
	if r.head in ["m_old", "m_old2"]:
		r.build = "elder"
	elif r.head in ["f_old", "f_old2"]:
		r.build = "elder_woman"
	r.hair = _pick(rng, look.get("hair", [""]))
	r.beard = _pick(rng, look.get("beards", [""]))
	if r.head.begins_with("f_old"):
		r.beard = ""
	r.face = look.get("face", "")
	r.stature = rng.randf_range(0.96, 1.04)
	var trade: Dictionary = TRADES.get(occupation, TRADES.resident)
	r.outfit = PackedStringArray(_pick(rng, trade.outfits))
	if kin.has("outfit"):
		r.outfit = PackedStringArray(kin.outfit)
	dress(r, rng, kin, look.get("grey", false))
	return r

static func activity_for(occupation: String) -> String:
	return TRADES.get(occupation, TRADES.resident).activity

static func dress(r: VillagerRecipe, rng: RandomNumberGenerator, kin: Dictionary, grey := false) -> void:
	var cloth: Array = _pick(rng, CLOTH)
	var trim := Color(_pick(rng, TRIMS) as String)
	r.colors[S.TOP] = _three(rng, cloth[0], Color(cloth[0]).lerp(trim, 0.45), trim)
	r.colors[S.OVER] = _three(rng, cloth[1], trim, Color(cloth[0]))
	r.colors[S.LEGS] = _three(rng, cloth[2], Color(cloth[2]).lerp(trim, 0.35), trim)
	r.colors[S.WRAP] = _three(rng, cloth[3], trim, Color(cloth[0]))
	var leather := Color(_pick(rng, ["6a4630", "4e362c", "7a5636", "3e3234"]) as String)
	r.colors[S.LEATHER] = PackedColorArray([leather, leather.lightened(0.15), Color("c9a878")])
	if kin.has("coats"):
		_coat(r, rng, kin)
		return
	var skin := Color(_pick(rng, kin.skin) as String)
	var hair := Color(_pick(rng, kin.hair) as String)
	if grey:
		hair = hair.lerp(Color("c9c4c0"), rng.randf_range(0.7, 1.0))
	r.colors[S.SKIN] = PackedColorArray([skin, blush(skin), hair.darkened(0.25)])
	r.colors[S.HAIR] = PackedColorArray([hair, hair.lightened(0.28).lerp(Color("e8a860"), 0.25), hair])
	r.colors[S.EYES] = PackedColorArray([Color("e6dccf"), Color(_pick(rng, kin.eyes) as String), Color("101018")])

static func _coat(r: VillagerRecipe, rng: RandomNumberGenerator, kin: Dictionary) -> void:
	var set_: Array = _pick(rng, kin.coats)
	var c := _three(rng, set_[0], Color(set_[1]), Color(set_[2]))
	for i in 2:  # room above for the light
		c[i].v = minf(c[i].v, [0.64, 0.80][i])
	r.colors[S.SKIN] = c
	var fur := Color(kin.fur) if kin.has("fur") else c[0]
	r.colors[S.FUR] = PackedColorArray([fur, fur.lerp(c[1], 0.45), c[2]])
	r.colors[S.FUR_LIGHT] = PackedColorArray([c[1], c[1].lightened(0.25), c[0]])
	r.colors[S.EAR] = PackedColorArray([c[0], Color(kin.inner), c[2]])
	var horn: Array = _pick(rng, kin.horns) if kin.has("horns") else kin.get("horn", ["5a4a3c", "c8b894", "2e2628"])
	r.colors[S.HORN] = PackedColorArray([Color(horn[0]), Color(horn[1]), Color(horn[2])])
	r.colors[S.EYES] = PackedColorArray([Color("e6dccf"), Color(_pick(rng, kin.eyes) as String), Color("101018")])

## Lips and cheeks: the skin's own colour turned to blood.
static func blush(skin: Color) -> Color:
	return Color(minf(1.0, skin.r * 0.92), skin.g * 0.50, skin.b * 0.52)

static func _pick(rng: RandomNumberGenerator, from: Array) -> Variant:
	return from[rng.randi_range(0, from.size() - 1)]

static func _three(rng: RandomNumberGenerator, main: String, trim: Color, accent: Color) -> PackedColorArray:
	var c := Color(main)
	c = Color.from_hsv(fposmod(c.h + rng.randf_range(-0.02, 0.02), 1.0), clampf(c.s * rng.randf_range(0.85, 1.12), 0, 1), clampf(c.v * rng.randf_range(0.9, 1.08), 0, 1))
	return PackedColorArray([c, trim, accent])
