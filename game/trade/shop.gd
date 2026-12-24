## One keeper's trade: what they have today, what they pay, what they mend.
##
## Shelves come from two places. Farmers, bakers and fishers sell what is on their
## counter (RegionShops: made that day, shorter when a supplier had a bad one).
## Those listed in items/merchants.json also keep a stock of gear and materials,
## filled again each morning, and a purse that can run out.
##
## Whatever the traveler sells stays on the shelf for some days and can be bought
## back. The more of a thing a keeper already has, the less they give for it.
## All of it is kept by Belongings, in the same file as the purse, so a sale is
## either wholly done or not done at all.
class_name Shop
extends RefCounted

## Share of its worth a keeper gives for a thing in good order.
const GIVES := 0.45
## How much each one already on the shelf takes off that.
const GLUT := 0.14
## Days a thing the traveler sold stays for sale.
const KEEPS := 6
## Share of their usual purse a keeper earns back each day.
const EARNS := 0.5
## Repair: how rarity stands in for the weight of an item's history.
const SIGNIFICANCE := [1.0, 1.15, 1.4, 1.8, 2.4, 3.0, 3.0]
## What each kind of mending is called.
const CRAFTS := {"smith": "metal", "carpenter": "wood", "leather": "leather", "jeweler": "stone and silver", "mason": "stone", "bonework": "bone and shell"}

static var _keepers := {}

var keeper: String
## What the counter holds, for keepers in Greater Bellhaven; null elsewhere.
var counter: RegionShops
var row: Dictionary


func _init(who: String, with_counter: RegionShops = null) -> void:
	keeper = who
	counter = with_counter
	row = keepers().get(who, {})
	_morning()


static func keepers() -> Dictionary:
	if _keepers.is_empty():
		_keepers = Arsenal._table("merchants.json")
	return _keepers


static func serves(who: String) -> bool:
	return keepers().has(who) or RegionShops.GOODS.has(who)


func title() -> String:
	return "%s  ·  %s" % [keeper, row.get("trade", "Counter")]


# --- The shelf --------------------------------------------------------------------------------

func _state() -> Dictionary:
	return Belongings.shops.get(keeper, {})


## Fills the shelf again, once for each new day. Going back to a saved moment is
## not a new day.
func _morning() -> void:
	if row.is_empty():
		return
	var today := Belongings.today()
	var s := _state()
	if s and today <= int(s.day):
		return
	var usual := int(row.cash)
	var purse := usual
	if s:
		var purse_now := int(s.cash) + int(usual * EARNS) * (today - int(s.day))
		purse = maxi(int(s.cash), mini(usual, purse_now))
	var fresh := {}
	for id: String in row.stock:
		if not _once_only(id):
			fresh[id] = int(row.stock[id])
	var others: Array = (row.now_and_then as Array).filter(func(id: String) -> bool: return not _once_only(id))
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([Belongings.fate, keeper, today])
	for i in mini(int(row.get("often", 1)), others.size()):
		fresh[others.pop_at(dice.randi() % others.size())] = 1
	var bought: Array = s.get("bought", []).filter(func(b: Dictionary) -> bool: return today - int(b.day) <= KEEPS)
	Belongings.shops[keeper] = {"day": today, "cash": purse, "stock": fresh, "bought": bought}


func _once_only(id: String) -> bool:
	return Arsenal.one_of_a_kind(id) and Belongings.had.has(id)


func purse() -> int:
	return int(_state().get("cash", 0))


## Everything for sale: [{id, count, price, wear, from}]. `from` says which shelf:
## "stock", "counter", or the number of a thing the traveler sold here.
func offers() -> Array:
	_morning()
	var out := []
	for g: Array in RegionShops.GOODS.get(keeper, []) if counter else []:
		var id := StringName(String(g[0]).replace(" ", "_"))
		var n := counter.stock(keeper, g[0])
		if n > 0:
			out.append({"id": id, "count": n, "price": price(id), "wear": 0.0, "from": "counter"})
	var s := _state()
	for id: String in s.get("stock", {}):
		if int(s.stock[id]) > 0 and not _once_only(id):
			out.append({"id": StringName(id), "count": int(s.stock[id]), "price": price(id), "wear": 0.0, "from": "stock"})
	for i in (s.get("bought", []) as Array).size():
		var b: Dictionary = s.bought[i]
		out.append({"id": StringName(b.id), "count": int(b.count), "price": maxi(int(b.paid) + 1, _worn(price(b.id), b.id, b.wear)), "wear": float(b.wear), "from": i})
	return out


# --- Prices --------------------------------------------------------------------------------------

## Everything that will ever move a price in this place: scarcity now, and later
## the region's own index, the keeper's regard for the traveler, and roads cut off.
func _index(id: StringName) -> float:
	var out := float(row.get("rank", 1.0))
	var maker := String(id).replace("_", " ")
	for g: Array in RegionShops.GOODS.get(keeper, []) if counter else []:
		if g[0] == maker:
			out *= 1.35 - 0.4 * counter.supply_of(keeper)  # thin days are dear days
	return out


func price(id: StringName) -> int:
	return maxi(1, ceili(float(Arsenal.item(id).value) * _index(id)))


func _worn(amount: float, id: StringName, wear: float) -> int:
	return int(amount * (0.35 + 0.65 * Arsenal.soundness(id, wear))) if Arsenal.is_gear(id) else int(amount)


func _held(id: StringName) -> int:
	var n := 0
	for b: Dictionary in _state().get("bought", []):
		if b.id == String(id):
			n += int(b.count)
	return n


## Would this keeper want it at all?
func wants(id: StringName) -> bool:
	var kind: String = "weapon" if Arsenal.is_gear(id) else Arsenal.item(id).get("kind", "")
	return kind in row.get("buys", [])


## What they give for the next one of these; 0 if they don't want it.
func offer_for(id: StringName, wear := 0.0) -> int:
	if not wants(id):
		return 0
	var worth := float(Arsenal.item(id).value) * GIVES * float(row.get("margin", 1.0)) / (1.0 + GLUT * _held(id))
	return maxi(1, _worn(worth, id, wear))


# --- Doing business. Each returns an empty string, or why not. ------------------------------------

func buy(offer: Dictionary, many := 1) -> String:
	var now: Dictionary = {}
	for o: Dictionary in offers():
		if typeof(o.from) == typeof(offer.from) and o.from == offer.from and o.id == offer.id:
			now = o
	if now.is_empty() or int(now.count) < many or many < 1:
		return "That is gone."
	var cost := int(now.price) * many
	if Belongings.coins < cost:
		return "You need %d more coins." % (cost - Belongings.coins)
	if not Belongings.room_for(now.id, many):
		return "The pack can't take that much more."
	var s := _state()
	if now.from is int:
		s.bought[now.from].count = int(s.bought[now.from].count) - many
		if int(s.bought[now.from].count) <= 0:
			s.bought.remove_at(now.from)
	elif now.from == "counter":
		if not counter.take(keeper, String(now.id).replace("_", " "), many):
			return "That is gone."
	else:
		s.stock[String(now.id)] = int(s.stock[String(now.id)]) - many
	if s:
		s.cash = int(s.cash) + cost
	Belongings.coins -= cost
	Belongings.add(now.id, many, now.wear)
	return ""


## Sells goods by their id, or one weapon by its uid.
func sell(id: StringName, uid := "") -> String:
	if uid and Belongings.id_of(uid) != id or not uid and (Arsenal.is_gear(id) or Belongings.count(id) < 1):
		return "You don't have that."
	var wear := Belongings.wear_of(uid)
	var paid := offer_for(id, wear)
	if paid <= 0:
		return "%s has no use for that." % keeper
	if purse() < paid:
		return "%s is out of coins until tomorrow." % keeper
	var s := _state()
	s.cash = int(s.cash) - paid
	var shelf: Array = s.bought
	var same := shelf.filter(func(b: Dictionary) -> bool: return b.id == String(id) and not uid)
	if same:
		same[0].count = int(same[0].count) + 1
		same[0].paid = maxi(int(same[0].paid), paid)
		same[0].day = Belongings.today()
	else:
		shelf.append({"id": String(id), "count": 1, "wear": wear, "day": Belongings.today(), "paid": paid})
	Belongings.coins += paid
	if uid:
		Belongings.part_with(uid)
	else:
		Belongings.take(id)
	return ""


## What mending this costs here (DR-12.07): its worth, how damaged it is, how much
## history hangs on it, and the hand that does it. 0 when there is nothing to mend.
func mending(uid: String) -> int:
	var id := Belongings.id_of(uid)
	if id == &"" or Belongings.wear_of(uid) <= 0.0:
		return 0
	var harm := 1.0 - Arsenal.soundness(id, Belongings.wear_of(uid))
	return maxi(1, ceili(float(Arsenal.item(id).value) * 0.5 * harm * SIGNIFICANCE[Arsenal.rarity(id)] * _index(id)))


func can_mend(id: StringName) -> bool:
	return Arsenal.is_gear(id) and Arsenal.item(id).mend in row.get("mends", [])


func mends_anything() -> bool:
	return not row.get("mends", []).is_empty()


func mend(uid: String) -> String:
	var id := Belongings.id_of(uid)
	if id == &"":
		return "You don't have that."
	if not can_mend(id):
		return "%s doesn't work in that." % keeper
	var cost := mending(uid)
	if cost == 0:
		return "There is nothing to mend."
	if Belongings.coins < cost:
		return "You need %d more coins." % (cost - Belongings.coins)
	var s := _state()
	s.cash = int(s.cash) + cost
	Belongings.gear[uid].wear = 0.0
	Belongings.pay(cost)
	return ""
