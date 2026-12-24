## Who stands with whom. Everything that can be hit answers `blow_side()` with
## one of these. Numbers, not names, so a blow costs one comparison.
class_name Sides
extends RefCounted

enum {
	PLAYER,  ## the traveler, and whoever cannot be harmed by them
	YARD,    ## partners in a bout, and posts to hit
	OUTLAW,  ## hostile people
	BEAST,   ## hunters and beasts that defend their ground
	DEAD,    ## the undead
	SPIRIT,  ## magical beings
	WARDEN,  ## hostile constructs
	PREY,    ## harmless wildlife: hunted by beasts, never hostile, pays nothing
	TOWN,    ## peaceful people: nobody's blow lands on them
	NEUTRAL, ## minds its own business until it is struck; nobody hunts it
}

## Who goes looking for whom. The traveler is everyone's business; the rest is
## what makes the wilds go on without them.
const HUNTS := {
	OUTLAW: [PLAYER],
	BEAST: [PLAYER, PREY, OUTLAW],
	DEAD: [PLAYER, OUTLAW, BEAST],
	SPIRIT: [PLAYER, OUTLAW],
	WARDEN: [PLAYER, OUTLAW, DEAD],
}


## Does somebody of side `a` seek out somebody of side `b`?
static func hunts(a: int, b: int) -> bool:
	return b in HUNTS.get(a, [])


## Can a blow from `a` land on `b` at all? Friends pass through one another.
static func can_hurt(a: int, b: int) -> bool:
	return a != b and b != TOWN and not (a == YARD and b != PLAYER) and not (b == YARD and a != PLAYER)
