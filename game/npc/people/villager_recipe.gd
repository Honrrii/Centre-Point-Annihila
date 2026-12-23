## Who a townsperson is to look at. Holds choices only; Villager builds them.
## Species never decides occupation: any recipe can wear any outfit.
class_name VillagerRecipe
extends Resource

## Colour groups. Every piece belongs to one, and takes three colours from it.
enum Slot { TOP, OVER, LEGS, LEATHER, SKIN, HAIR, METAL, EYES, WRAP, FUR, FUR_LIGHT, EAR, HORN, HAT, BONE }

@export var species := "human"
## A key of PeopleKit.builds, which sets proportions and the skeleton family.
@export var build := "woman"
## A key of PeopleKit.heads.
@export var head := "f_soft"
@export var hair := "bun"
@export var beard := ""
## straw, baker, bonnet, cap, headscarf or nothing. For heads that can wear hair.
@export var hat := ""
## Painted face: face_woman, face_man, face_elder. Empty keeps the head's own.
@export var face := ""
@export var outfit: PackedStringArray = ["shirt", "trousers", "boots", "belt", "arms"]
## Slot -> [main, trim, accent].
@export var colors: Dictionary[int, PackedColorArray] = {}
## Face and head sliders, -1 to 1; what is not named stays as modelled. The names
## a head has come from PeopleKit.shape_ids(head).
@export var shapes: Dictionary[String, float] = {}
## Freckles, scars, ink, years: 0 to 1. Names from PeopleKit.mark_ids(head).
@export var marks: Dictionary[String, float] = {}
## Colour of tattoos and eye paint.
@export var ink := Color("2a3a48")
## The right eye, when it differs from the left: white, iris, pupil.
@export var eye_right := PackedColorArray()
## A second colour round the edge of the iris; transparent for none.
@export var iris_ring := Color.TRANSPARENT
@export var occupation := ""
## 1 is the build's own height.
@export_range(0.85, 1.15) var stature := 1.0
## Proportions of this one person, -1 to 1 each: see Physique.
@export var physique := {}
## 0 living, 1 bare bone: see DecayProfile.STAGES.
@export_range(0.0, 1.0) var decay := 0.0
@export var undead: DecayProfile
@export var seed := 0

func palette(slot: int) -> PackedColorArray:
	if colors.has(slot):
		return colors[slot]
	return DEFAULTS.get(slot, DEFAULTS[Slot.WRAP])

const DEFAULTS := {
	Slot.TOP: [Color("d9cdb4"), Color("b09a72"), Color("8a6a3c")],
	Slot.OVER: [Color("3f6f73"), Color("c9a45a"), Color("e8d9b0")],
	Slot.LEGS: [Color("5a4a48"), Color("7a6350"), Color("b09a72")],
	Slot.LEATHER: [Color("6a4630"), Color("8a6240"), Color("c9a878")],
	Slot.SKIN: [Color("d9a583"), Color("b8544a"), Color("4a2f24")],
	Slot.HAIR: [Color("5a3524"), Color("a86a40"), Color("5a3524")],
	Slot.METAL: [Color("c9a45a"), Color("e8d9b0"), Color("8a6a3c")],
	Slot.EYES: [Color("e6dccf"), Color("5a7a4a"), Color("101018")],
	Slot.WRAP: [Color("a8503c"), Color("d9b46a"), Color("e8d9b0")],
	Slot.FUR: [Color("8a7a68"), Color("b0a08a"), Color("4a3a30")],
	Slot.FUR_LIGHT: [Color("d8cdb8"), Color("e8e0d0"), Color("8a7a68")],
	Slot.EAR: [Color("8a7a68"), Color("b8786a"), Color("2e2628")],
	Slot.BONE: [Color("cfc2a2"), Color("94805e"), Color("2e2420")],
	Slot.HORN: [Color("5a4a3c"), Color("c8b894"), Color("2e2628")],
}
