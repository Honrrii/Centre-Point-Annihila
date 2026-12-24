## Every thing that can be owned, read from items/*.json: weapons and shields,
## goods, and the tables loot is rolled from. Also what a weapon asks of the
## hands that want it, and what it does in them.
##
## A thing may always be carried, looked at, kept and sold. Only wielding it asks
## for skill (design rule DR-11.01), and never for a people (DR-04.03).
class_name Arsenal
extends RefCounted

const HERE := "res://items/"
## Which skill a family is learned under.
const SKILL := {
	"fists": &"fists", "knuckles": &"fists", "dagger": &"dagger", "shortsword": &"longsword", "longsword": &"longsword", "rapier": &"longsword",
	"sabre": &"curved", "greatsword": &"greatsword", "axe": &"axe", "greataxe": &"axe", "mace": &"hammer", "club": &"hammer", "warhammer": &"hammer",
	"spear": &"spear", "halberd": &"polearm", "glaive": &"polearm", "scythe": &"polearm", "staff": &"staff", "bow": &"bow", "crossbow": &"bow",
	"catalyst": &"focus", "wand": &"focus", "shield": &"shield",
}
const RARITIES := ["Common", "Uncommon", "Rare", "Exceptional", "Legendary", "Mythical", "Unique"]
const RARITY_COLOURS := {"Common": Color("d8cfbc"), "Uncommon": Color("9cc98a"), "Rare": Color("7fb4e0"), "Exceptional": Color("c59be8"), "Legendary": Color("f0b45a"), "Mythical": Color("ee7f6a"),
	"Unique": Color("fff3c4")}
## What a shield stops before its own share is counted, and what each point adds.
const SHIELD_STOPS := 0.76
const SHIELD_POINT := 0.003
## Extra things a few weapons do. All small, all written here.
const GIFTS := {
	"day": "Strikes a sixth harder while the sun is up", "night": "Strikes a sixth harder after dark",
	"breath": "Each hit gives back a little breath", "mend": "Each hit mends a little health",
}
const HOUR_GIFT := 1.16
const BREATH_GIFT := 3.0
const MEND_GIFT := 1.5
const KINDS := {"cut": "cutting", "pierce": "piercing", "blunt": "crushing", "fire": "fire", "frost": "frost", "spark": "lightning", "gloom": "gloom"}
## What flies from a family, if it needs feeding.
const AMMO := {"bow": &"arrow", "crossbow": &"bolt"}

static var _items := {}
static var _loot := {}


static func _table(file: String) -> Variant:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(HERE + file))
	assert(data != null, "items/%s can't be read" % file)
	return data


## Every item by its id.
static func items() -> Dictionary:
	if _items.is_empty():
		for row: Dictionary in _table("weapons.json") + _table("goods.json"):
			_items[StringName(row.id)] = row
	return _items


static func item(id: StringName) -> Dictionary:
	return items().get(id, {})


static func title(id: StringName) -> String:
	return item(id).get("name", String(id).capitalize())


## Weapons and shields: each one is itself, with its own wear.
static func is_gear(id: StringName) -> bool:
	return item(id).has("family")


static func is_shield(id: StringName) -> bool:
	return item(id).get("family", "") == "shield"


static func weapons() -> Array:
	return items().values().filter(func(r: Dictionary) -> bool: return r.has("family"))


static func rarity(id: StringName) -> int:
	return RARITIES.find(item(id).get("rarity", "Common"))


static func loot() -> Dictionary:
	if _loot.is_empty():
		_loot = _table("loot.json")
	return _loot


# --- In the hand -------------------------------------------------------------------------

## Why this can't be wielded yet, in words; empty if it can.
static func refusal(id: StringName, points := Callable()) -> String:
	if points.is_null():
		points = Progress.standing
	var lacking: PackedStringArray = []
	var needs: Dictionary = item(id).get("needs", {})
	for skill: String in needs:
		var held := int(points.call(StringName(skill)))
		if held < int(needs[skill]):
			lacking.append("%s %d (you have %d)" % ["mastery of " + Progress.title_of(StringName(skill)).to_lower() if Progress.DISCIPLINES.has(StringName(skill)) else Progress.title_of(StringName(skill)), int(needs[skill]), held])
	return "%s asks for %s." % [title(id), " and ".join(lacking)] if lacking else ""


## The next mastery at which some weapon of this discipline can be wielded, or 0.
static func next_asked(discipline: StringName, held: int) -> int:
	var best := 0
	for r: Dictionary in weapons():
		var ask := int(r.get("needs", {}).get(String(discipline), 0))
		if ask > held and (best == 0 or ask < best):
			best = ask
	return best


## 1 new, 0 broken.
static func soundness(id: StringName, wear: float) -> float:
	return clampf(1.0 - wear / float(item(id).get("wears", 1.0)), 0.0, 1.0)


static func condition(id: StringName, wear: float) -> String:
	var s := soundness(id, wear)
	return "Broken" if s <= 0.0 else "Failing" if s < 0.2 else "Worn" if s < 0.5 else "Used" if s < 0.85 else "Sound"


## An edge keeps its strength for half its life, then loses up to a quarter.
static func bite(id: StringName, wear: float) -> float:
	return 0.75 + 0.25 * minf(1.0, soundness(id, wear) * 2.0)


## What goes into Fighter.arm: this weapon's multipliers, and the shield's.
static func arm_of(id: StringName, wear := 0.0, shield := &"", shield_wear := 0.0, shield_points := 0) -> Dictionary:
	var out := {"item": id}
	var row := item(id)
	if row:
		out.merge(row.arm)
		out.damage *= bite(id, wear)
		if row.has("kind"):
			out.kind = row.kind
		out.gift = row.get("gift", "")
	if shield and row and row.family in Moves.ONE_HANDED:
		var board: Dictionary = item(shield).arm
		var stops := SHIELD_STOPS * float(board.guard) * (0.8 + 0.2 * soundness(shield, shield_wear)) + SHIELD_POINT * shield_points
		out.guard = stops / float(Moves.HANDLING[row.family].guard)
		out.speed = float(out.speed) * float(board.speed)
		out.stamina = float(out.stamina) * float(board.stamina)
	return out


## Puts a real weapon in anybody's hands: foes, partners, guards. The caller
## shows it, with Avatar.arm(family, id) or HeldArms.show_on().
static func equip(fighter: Fighter, id: StringName, shield := &"") -> void:
	fighter.weapon = item(id).family
	fighter.arm = arm_of(id, 0.0, shield)


## The numbers a person compares, for a move of ordinary weight.
static func figures(id: StringName, wear := 0.0) -> Dictionary:
	var row := item(id)
	if row.get("family", "") == "shield":
		return {"guard": SHIELD_STOPS * float(row.arm.guard) * 100.0, "weight": row.weight, "lasts": row.wears}
	var arm := arm_of(id, wear)
	var light: Array = Moves.LIGHT[row.family]
	var hurt := 0.0
	var span := 0.0
	var shake := 0.0
	var breath := 0.0
	for m: Dictionary in light:
		hurt += m.damage * arm.damage / light.size()
		shake += m.poise * arm.poise / light.size()
		breath += m.stamina * arm.stamina / light.size()
		span += m.next / arm.speed / light.size()
	var rule: Dictionary = Moves.HANDLING[row.family]
	return {"damage": hurt, "heavy": Moves.HEAVY[row.family].damage * arm.damage, "pace": 1.0 / span, "reach": rule.reach * arm.reach, "shake": shake, "breath": breath,
		"guard": clampf(rule.guard * arm.guard, 0.0, 0.97) * 100.0, "weight": row.weight, "lasts": row.wears}


# --- Loot ----------------------------------------------------------------------------------

## Rolls a table. The same seed always gives the same things, so loading an older
## moment never changes what was there. `had` names one-of-a-kind finds already
## made: those are left out rather than doubled.
static func roll(table: String, seed_: int, had := {}) -> Dictionary:
	var row: Dictionary = loot().get(table, loot().creature)
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	var out := {"coins": dice.randi_range(int(row.coins[0]), int(row.coins[1])), "items": {}}
	for always: Dictionary in row.always:
		_put(out.items, always, dice, had)
	for r: Dictionary in row.rolls:
		if dice.randf() >= float(r.chance):
			continue
		var total := 0.0
		for o: Dictionary in r.one_of:
			total += float(o.weight)
		var left := dice.randf() * total
		for o: Dictionary in r.one_of:
			left -= float(o.weight)
			if left <= 0.0:
				_put(out.items, o, dice, had)
				break
	return out


static func _put(into: Dictionary, what: Dictionary, dice: RandomNumberGenerator, had: Dictionary) -> void:
	var count := dice.randi_range(int(what.least), int(what.most))
	if not one_of_a_kind(what.item) or not had.has(String(what.item)):
		into[what.item] = int(into.get(what.item, 0)) + count


## Rare weapons have a history, and nobody finds the same history twice.
static func one_of_a_kind(id: StringName) -> bool:
	return is_gear(id) and rarity(id) >= 2


## Everywhere a thing can come from, for the catalogue and for the test that
## nothing is out of reach.
static func sources(id: StringName) -> PackedStringArray:
	var out: PackedStringArray = []
	var keepers: Dictionary = Shop.keepers()
	for who: String in keepers:
		if keepers[who].stock.has(String(id)):
			out.append("%s, %s" % [who, String(keepers[who].trade).to_lower()])
		elif String(id) in keepers[who].now_and_then:
			out.append("%s, now and then" % who)
	for table: String in loot():
		var row: Dictionary = loot()[table]
		var sure: bool = row.always.any(func(a: Dictionary) -> bool: return a.item == String(id))
		if sure or row.rolls.any(func(r: Dictionary) -> bool: return r.one_of.any(func(o: Dictionary) -> bool: return o.item == String(id))):
			out.append("%s: %s" % ["always from" if sure else "may come from", table.replace("_", " ")])
	return out
