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
	var skin := Color(_pick(rng, kin.skin) as String)
	var hair := Color(_pick(rng, kin.hair) as String)
	if grey:
		hair = hair.lerp(Color("c9c4c0"), rng.randf_range(0.7, 1.0))
	r.colors[S.SKIN] = PackedColorArray([skin, blush(skin), hair.darkened(0.25)])
	r.colors[S.HAIR] = PackedColorArray([hair, hair.lightened(0.28).lerp(Color("e8a860"), 0.25), hair])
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
