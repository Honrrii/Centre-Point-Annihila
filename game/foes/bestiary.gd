## Every hostile creature, and every place one lives. Rows are plain data; each
## maker keeps their own file, and this puts them together.
##
## A KINDS row:
##   title      what the traveler reads
##   side       one of Sides
##   body       script of a FoeBody; the rest of the row is the body's to read
##   health, poise, harm (multiplies damage), pace (slows blows; 1 is full speed)
##   xp         experience for the first defeat; one that has returned pays half
##   loot       name of a loot table
##   walk, run  metres a second; radius, height in metres; matter: flesh, bone,
##              wood, stone or air, which decides sound and what flies off
##   resist     kind of harm -> share that gets through
##   sturdy     true if light blows don't make it flinch
##   weapon     a family in Moves, and items to pick from in the Armory; or attacks: a list of moves (see Fighter.use),
##              each also with: near, far (metres to the target's skin it suits),
##              weight, cool (seconds before the same again), warn (seconds)
##   senses     sight, cone (half angle), near (always noticed), hearing (1 is
##              ordinary), night (share of sight left in the dark)
##   temper     plan: band, pack, guardian, mindless, stalker, territorial;
##              gap (seconds between attacks), guard, sharp, dodge, follow, heavy
##              (chances), warn, enough (blows taken before covering up), keep
##              (metres outside its reach between attacks), flee (share of health
##              left when it runs), yields (chance to give up instead), leash
##              (metres from home), threat (seconds of warning before a fight),
##              shoots (nearest and farthest it likes to shoot from, for bows),
##              miss (metres it may miss by, for each metre away)
##              neutral (true: fights only once it is struck; curious: metres at
##              which it looks at who goes by; looks: for how many seconds)
##              hunts (false: leaves wild animals be, and they know it)
##   phases     how a great one changes as it is worn down (FoeMind._next_phase)
##   An attack may also have: ground (GroundBlast), open [from, to] (seconds in
##   which blows go deeper: Foe.open)
##   leads      true for one of a kind: never returns, and the others lose heart
##   turn       radians a second it can turn (9 if left out)
##
## A DENS row:
##   id, x, z   never a height: ask the region for that
##   land       the land it is in; left out, Bellhaven's
##   roam       metres they wander; who: kinds, one a head
##   back       game days until those beaten are replaced; 0 for never
##   hours      [from, to] when they are about; left out for always
##   camp       a plan in Camp.PLANS, if they have made themselves at home
##   about      one line on why they are there
class_name Bestiary
extends RefCounted

const BOOKS: PackedStringArray = ["res://foes/people_foes.gd", "res://foes/creature_foes.gd", "res://foes/far_foes.gd"]

static var _kinds := {}
static var _dens := []


static func kinds() -> Dictionary:
	if _kinds.is_empty():
		for path in BOOKS:
			if ResourceLoader.exists(path):
				var book := (load(path) as GDScript).get_script_constant_map()
				_kinds.merge(book.get("KINDS", {}))
				_dens.append_array(book.get("DENS", []))
	return _kinds


static func kind(id: StringName) -> Dictionary:
	return kinds()[id]


## The dens of one land.
static func dens(land := &"bellhaven") -> Array:
	kinds()
	return _dens.filter(func(d: Dictionary) -> bool: return d.get("land", &"bellhaven") == land)
