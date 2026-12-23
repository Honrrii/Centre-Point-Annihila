## What the traveler owns (autoload "Belongings"): coins, the Traveler's Pack, the
## belt, what has been looted, what still lies on the ground, and what every
## merchant has left. One file, written the moment anything changes hands, so
## nothing can be earned, sold or found twice by loading.
##
## This is the plain pack a traveler starts with. The Bag of Infinity is a gift
## from Dunamis at the Summit Garden (DR-13.08) and is never given here.
extends Node

## Something came into the pack: shown at the edge of the screen.
signal got(text: String)
signal changed
## A weapon or shield gave out.
signal broke(id: StringName)

const FILE := "belongings.json"
const VERSION := 1
## Kilograms. The same for every body (DR-04.03).
const CARRIES := 40.0
const BELT := 4
const PURSE := 25
## What a journey begins with: the four plain weapons of the training yard.
const START := [&"dagger", &"longsword", &"spear", &"staff"]
## Days a thing lies where it fell before the wilds have it, and how many are kept.
const LIES := 5.0
const MOST_PILES := 40
const WRITE_EVERY := 2.0

var coins := 0
## uid -> {id, wear}: weapons and shields, each one itself.
var gear := {}
## id -> count: everything that comes in numbers.
var goods := {}
## uids on the belt, "" for an empty place. Key 1 is always bare hands.
var belt: Array[String] = ["", "", "", ""]
## uid of the shield carried, "" for none.
var shield := ""
## Everything ever emptied: chests, caches, fallen foes.
var looted := {}
## key -> {scene, at, table, coins, items, day}: loot still on the ground.
var piles := {}
## One-of-a-kind weapons already found or bought.
var had := {}
## keeper -> what Shop keeps about them.
var shops := {}
## Makes this journey's rolls its own.
var fate := 0
var _uid := 0
var _stale := false
var _wait := 0.0


func _ready() -> void:
	add_to_group(&"journey")
	Foes.fell.connect(_on_fell)
	restore()


# --- Coming and going ------------------------------------------------------------------------

func weight() -> float:
	var w := 0.0
	for uid: String in gear:
		w += float(Arsenal.item(gear[uid].id).weight)
	for id: StringName in goods:
		w += float(Arsenal.item(id).weight) * goods[id]
	return w


func room_for(id: StringName, count := 1) -> bool:
	return weight() + float(Arsenal.item(id).weight) * count <= CARRIES + 0.001


func count(id: StringName) -> int:
	if Arsenal.is_gear(id):
		return gear.values().filter(func(g: Dictionary) -> bool: return g.id == id).size()
	return goods.get(id, 0)


## Puts things in the pack and returns how many fitted. Says nothing itself.
func add(id: StringName, many := 1, wear := 0.0) -> int:
	if Arsenal.item(id).is_empty():
		push_error("Belongings: there is no '%s'" % id)
		return 0
	var kilos := float(Arsenal.item(id).weight)
	var fits := many if kilos <= 0.0 else mini(many, int((CARRIES - weight()) / kilos + 0.001))
	if fits <= 0:
		return 0
	if Arsenal.is_gear(id):
		for i in fits:
			_uid += 1
			gear[str(_uid)] = {"id": id, "wear": wear}
		if Arsenal.one_of_a_kind(id):
			had[String(id)] = true
	else:
		goods[id] = goods.get(id, 0) + fits
	_changed()
	return fits


## Takes things out of the pack; false, and nothing taken, if there are too few.
func take(id: StringName, many := 1) -> bool:
	if goods.get(id, 0) < many:
		return false
	goods[id] -= many
	if goods[id] == 0:
		goods.erase(id)
	_changed()
	return true


## Lets go of one weapon or shield, from the belt too.
func part_with(uid: String) -> bool:
	if not gear.has(uid):
		return false
	gear.erase(uid)
	for i in BELT:
		if belt[i] == uid:
			belt[i] = ""
	if shield == uid:
		shield = ""
	_changed()
	return true


func earn(amount: int) -> void:
	coins += maxi(0, amount)
	_changed()


func pay(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	_changed()
	return true


## Takes a fee, or as much of it as there is. Returns what was paid. For waking at
## the inn after a defeat (DR-23.16): nobody is turned away for an empty purse.
func pay_up_to(limit: int) -> int:
	var paid := clampi(limit, 0, coins)
	coins -= paid
	if paid > 0:
		_changed()
	return paid


## Eats, drinks or applies one. Returns what it did: {health, breath}.
func use(id: StringName) -> Dictionary:
	var does: Dictionary = Arsenal.item(id).get("use", {})
	if does.is_empty() or not take(id):
		return {}
	return does


# --- The belt -----------------------------------------------------------------------------------

func id_of(uid: String) -> StringName:
	return gear[uid].id if gear.has(uid) else &""


func wear_of(uid: String) -> float:
	return gear[uid].wear if gear.has(uid) else 0.0


func is_broken(uid: String) -> bool:
	return gear.has(uid) and Arsenal.soundness(id_of(uid), wear_of(uid)) <= 0.0


## Hangs a weapon in a place on the belt, or a shield on the arm. Anything may be
## carried there; wielding it is another matter.
func hang(uid: String, place := -1) -> void:
	if not gear.has(uid):
		return
	if Arsenal.is_shield(id_of(uid)):
		shield = "" if shield == uid else uid
	else:
		var was := belt.find(uid)
		if place < 0:
			place = was if was >= 0 else maxi(0, belt.find(""))
		if was >= 0:
			belt[was] = belt[place]
		belt[place] = uid
	_changed()


func unhang(uid: String) -> void:
	var was := belt.find(uid)
	if was >= 0:
		belt[was] = ""
	if shield == uid:
		shield = ""
	_changed()


## A blow given or taken. Written a moment later, not in the middle of a fight.
func wear_down(uid: String, by := 1.0) -> void:
	if not gear.has(uid) or is_broken(uid):
		return
	gear[uid].wear = minf(gear[uid].wear + by, float(Arsenal.item(id_of(uid)).wears))
	_stale = true
	if is_broken(uid):
		broke.emit(id_of(uid))
		_changed()


# --- Loot ------------------------------------------------------------------------------------

func _dice(key: String) -> int:
	return hash([fate, key])


## Rolls what is in `key` and gives it, once ever. Returns false if it had been
## emptied. What does not fit stays: see `piles`.
func open(key: String, table: String) -> bool:
	if looted.has(key):
		return false
	if not piles.has(key):
		piles[key] = Arsenal.roll(table, _dice(key), had).merged({"table": table, "day": today()})
	return gather(key)


## Picks up what lies under `key`: coins first, then all that can be carried.
## True when nothing is left.
func gather(key: String) -> bool:
	if not piles.has(key):
		return false
	var pile: Dictionary = piles[key]
	var told: PackedStringArray = []
	if int(pile.coins) > 0:
		coins += int(pile.coins)
		told.append("%d coins" % int(pile.coins))
		pile.coins = 0
	for id: String in pile.items.keys():
		if Arsenal.one_of_a_kind(id) and had.has(id):  # found elsewhere since this was rolled
			pile.items.erase(id)
			continue
		var fits := add(StringName(id), int(pile.items[id]))
		if fits > 0:
			told.append(Arsenal.title(id) + (" ×%d" % fits if fits > 1 else ""))
		if fits >= int(pile.items[id]):
			pile.items.erase(id)
		else:
			pile.items[id] = int(pile.items[id]) - fits
	for line in told:
		got.emit(line)
	if pile.items.is_empty():
		piles.erase(key)
		looted[key] = true
	else:
		Game.say("The pack is full. The rest stays here.")
	_changed()
	return not piles.has(key)


func _on_fell(kind: StringName, source: String, at: Vector3, by: Node3D) -> void:
	if not by is PlayerController:
		return
	var key := "foe:" + source
	if looted.has(key) or piles.has(key):
		return
	var table: String = Bestiary.kind(kind).get("loot", "")
	if table == "":
		return
	var pile := Arsenal.roll(table, _dice(key), had)
	if int(pile.coins) == 0 and pile.items.is_empty():
		looted[key] = true
	else:
		var scene := get_tree().current_scene
		piles[key] = pile.merged({"table": table, "day": today(), "at": [at.x, at.y, at.z], "scene": scene.scene_file_path if scene else ""})
		_clear_old()
	_changed()


## The wilds take back what nobody comes for: loot never piles up for ever.
func _clear_old() -> void:
	var fallen := piles.keys().filter(func(k: String) -> bool: return piles[k].has("at"))
	for k: String in fallen:
		if today() - float(piles[k].day) > LIES:
			piles.erase(k)
			looted[k] = true
	fallen = fallen.filter(func(k: String) -> bool: return piles.has(k))
	for i in maxi(0, fallen.size() - MOST_PILES):
		piles.erase(fallen[i])
		looted[fallen[i]] = true


static func today() -> int:
	return int(Game.minutes / 1440.0)


# --- Keeping it (see Traveler) ------------------------------------------------------------------

func _changed() -> void:
	changed.emit()
	keep()


func _process(delta: float) -> void:
	_wait -= delta
	if _stale and _wait <= 0.0:
		_wait = WRITE_EVERY
		keep()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if _stale:
			keep()


func to_dict() -> Dictionary:
	return {"version": VERSION, "fate": fate, "coins": coins, "next": _uid, "gear": gear, "goods": goods, "belt": belt, "shield": shield,
		"looted": looted.keys(), "piles": piles, "had": had.keys(), "shops": shops}


## Takes a record in, leaving out anything that does not add up.
func from_dict(d: Dictionary) -> bool:
	if int(d.get("version", 0)) != VERSION or not d.get("gear") is Dictionary or not d.get("goods") is Dictionary:
		return false
	_empty()
	fate = int(d.get("fate", 0))
	coins = maxi(0, int(d.get("coins", 0)))
	for uid: String in d.gear:
		var g: Variant = d.gear[uid]
		if g is Dictionary and Arsenal.is_gear(StringName(str(g.get("id", "")))) and uid.is_valid_int():
			gear[uid] = {"id": StringName(g.id), "wear": maxf(0.0, float(g.get("wear", 0.0)))}
			_uid = maxi(_uid, int(uid))
	_uid = maxi(_uid, int(d.get("next", 0)))
	for id: String in d.goods:
		if not Arsenal.item(id).is_empty() and not Arsenal.is_gear(id) and int(d.goods[id]) > 0:
			goods[StringName(id)] = int(d.goods[id])
	var hung: Variant = d.get("belt", [])
	for i in BELT:
		var uid := str(hung[i]) if hung is Array and i < hung.size() else ""
		if gear.has(uid) and not uid in belt and not Arsenal.is_shield(id_of(uid)):
			belt[i] = uid
	var board := str(d.get("shield", ""))
	shield = board if gear.has(board) and Arsenal.is_shield(id_of(board)) else ""
	for key: Variant in d.get("looted", []):
		looted[str(key)] = true
	for id: Variant in d.get("had", []):
		had[str(id)] = true
	for key: String in d.get("piles", {}):
		var p: Variant = d.piles[key]
		if p is Dictionary and p.get("items") is Dictionary and not looted.has(key):
			piles[key] = p
	shops = d.shops if d.get("shops") is Dictionary else {}
	changed.emit()
	return true


func _empty() -> void:
	coins = 0
	gear = {}
	goods = {}
	belt = ["", "", "", ""]
	shield = ""
	looted = {}
	piles = {}
	had = {}
	shops = {}
	_uid = 0


## A new journey: the plain weapons of the yard and a light purse. Writes nothing.
func forget() -> void:
	_empty()
	fate = randi()
	coins = PURSE
	for i in START.size():
		_uid += 1
		gear[str(_uid)] = {"id": START[i], "wear": 0.0}
		belt[i] = str(_uid)
	_stale = false
	changed.emit()


func keep() -> void:
	_stale = false
	Traveler.write(FILE, to_dict())


func restore() -> bool:
	var there := Traveler.read(FILE)
	forget()
	return from_dict(there)
