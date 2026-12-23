## Across a counter (B beside a keeper at work): buy, sell and, with those who do
## that work, mend.
class_name TradePanel
extends ItemsPanel

var shop: Shop


func _init(of: PlayerController) -> void:
	super(of)
	name = "TradePanel"


func open(with: Shop) -> void:
	if not _ready_to_open():
		return
	shop = with
	tabs = ["Buy"]
	if not shop.row.get("buys", []).is_empty():
		tabs.append("Sell")
	if shop.mends_anything():
		tabs.append("Mend")
	var buys: Array = shop.row.get("buys", [])
	_hint.text = ("Buys %s.  " % ", ".join(buys.map(func(k: String) -> String: return {"ammo": "arrows", "hide": "hides", "gem": "gems", "curio": "curios", "weapon": "weapons", "remedy": "remedies", "material": "materials", "construct": "construct parts"}.get(k, k))) if buys else "") \
		+ "Prices are for one. B or Esc leaves."
	appear()


func _title() -> String:
	return shop.title() + ("     purse %d" % shop.purse() if tabs.size() > 1 else "")


func _mode() -> String:
	return tabs[tab]


func _things() -> Array:
	var out := []
	match _mode():
		"Buy":
			out = shop.offers()
			out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ga := Arsenal.is_gear(a.id)
				return ga if ga != Arsenal.is_gear(b.id) else int(a.price) < int(b.price))
		"Sell":
			for uid: String in Belongings.gear:
				var id := Belongings.id_of(uid)
				if shop.wants(id):
					out.append({"id": id, "uid": uid, "count": 1, "wear": Belongings.wear_of(uid), "price": shop.offer_for(id, Belongings.wear_of(uid))})
			for id: StringName in Belongings.goods:
				if shop.wants(id):
					out.append({"id": id, "count": Belongings.goods[id], "price": shop.offer_for(id)})
		"Mend":
			for uid: String in Belongings.gear:
				var id := Belongings.id_of(uid)
				if shop.can_mend(id) and Belongings.wear_of(uid) > 0.0:
					out.append({"id": id, "uid": uid, "count": 1, "wear": Belongings.wear_of(uid), "price": shop.mending(uid)})
	return out


func _mark(row: Dictionary) -> String:
	if row.has("uid"):
		return "on the belt" if row.uid in Belongings.belt else "on the arm" if row.uid == Belongings.shield else ""
	return "yours before" if row.get("from") is int else ""


func _doings(row: Dictionary) -> Array:
	match _mode():
		"Buy":
			var out := [["Buy  ·  %d" % row.price, _buy.bind(row, 1), Belongings.coins >= int(row.price)]]
			for n: int in [5, 20]:
				if int(row.count) >= n:
					out.append(["%d  ·  %d" % [n, n * int(row.price)], _buy.bind(row, n), Belongings.coins >= n * int(row.price)])
			return out
		"Sell":
			return [["Sell  ·  %d" % row.price, shop.sell.bind(row.id, row.get("uid", "")), true]]
	return [["Mend  ·  %d" % row.price, shop.mend.bind(row.uid), Belongings.coins >= int(row.price)]]


func _buy(row: Dictionary, many: int) -> String:
	var trouble := shop.buy(row, many)
	return trouble if trouble else "Yours. It is in the pack."
