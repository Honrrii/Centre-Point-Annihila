## Counters and what is on them.
##
## Goods come from somewhere: fields feed the mills, mills the bakeries, boats
## the fish stalls. A counter's stock follows its keeper's hours and yesterday's
## supply, so a closed mill is felt at the bread stall. There is no money yet;
## `take()` and `supply_of()` are the two hooks a later economy needs.
class_name RegionShops
extends RefCounted

## maker (resident) -> [goods, made per working day, what each needs from whom]
const GOODS := {
	"Hanne": [["wheat", 90, ""]], "Angus": [["wheat", 60, ""]], "Dorrit": [["cabbages", 70, ""]], "Perrin": [["pears", 60, ""], ["apples", 80, ""]],
	"Joren": [["milk", 40, ""]], "Bruin": [["honey", 12, ""]], "Ilka": [["eggs", 48, ""]], "Nessa": [["mint", 30, ""], ["feverfew", 14, ""]],
	"Isla": [["fine flour", 50, "Hanne"]], "Haldor": [["coarse flour", 40, "Angus"]], "Ragna": [["cider", 18, "Perrin"]], "Coralie": [["farm cheese", 9, "Joren"]],
	"Dabney": [["silver trout", 34, ""]], "Oona": [["mussels", 60, ""], ["blue crabs", 14, ""]], "Harl": [["silver trout", 30, "Dabney"], ["lake perch", 24, ""]],
	"Brann": [["smoked trout", 16, "Harl"]], "Fenna": [["seed loaves", 32, "Isla"], ["plum rolls", 24, "Isla"]], "Sable": [["seed loaves", 20, "Fenna"], ["honey cake", 8, "Bruin"]],
	"Bettany": [["crusty rolls", 40, "Fenna"], ["plum jam", 10, ""]], "Doran": [["dark bread", 26, "Haldor"]], "Jory": [["pears", 30, "Perrin"], ["apples", 40, "Perrin"]],
	"Barley": [["pumpkins", 14, ""], ["cabbages", 20, "Dorrit"]], "Durra": [["hinges", 12, ""], ["nails", 200, ""]], "Hob": [["hinges", 10, "Durra"], ["lanterns", 5, "Durra"]],
	"Bryn": [["hammers", 6, "Durra"], ["chisels", 9, "Durra"]], "Ambrose": [["boots", 3, ""], ["belts", 6, ""]], "Elspeth": [["coats", 2, "Aurel"], ["mended things", 7, ""]],
	"Aurel": [["lake-blue cloth", 9, ""], ["linen", 14, ""]], "Marigold": [["wool cloth", 12, ""]], "Ansel": [["moon-blue cloth", 3, ""]], "Anouk": [["patterned wool", 5, ""]],
	"Orsolya": [["silver rings", 4, ""], ["glass beads", 30, ""]], "Vesper": [["willow tonic", 8, "Nessa"], ["burn salve", 6, "Nessa"]], "Magda": [["glazed bowls", 12, ""]],
	"Idris": [["tall jugs", 8, ""], ["determined vases", 3, ""]], "Ysolde": [["lake lilies", 20, ""]], "Wren": [["purple ones", 26, ""]], "Liriel": [["white roses", 18, "Sorcha"]],
	"Zinnia": [["pepper", 20, "Bastian"], ["saffron", 2, "Bastian"]], "Juniper": [["mint tea", 30, "Nessa"], ["chamomile", 24, ""]], "Tobin": [["lamp oil", 16, ""], ["rope", 9, ""]],
	"Hilde": [["fish soup", 22, "Harl"], ["cider", 12, "Ragna"]], "Thessaly": [["smoked trout", 10, "Harl"]], "Sorcha": [["white roses", 24, ""]], "Bastian": [["pepper", 30, ""], ["saffron", 4, ""]],
	"Isolde": [["pearls", 3, ""], ["confident pebbles", 12, ""]], "Garrick": [["oars", 4, ""]], "Corin": [["chairs", 2, ""]], "Thane": [["small drawers", 5, ""]],
}

var people: RegionPeople
var taken := {}  # "name/goods/day" -> how many went to the player


func _init(of: RegionPeople) -> void:
	people = of


## How well a maker is supplied today, 0..1: their own day, times their supplier's.
## Seeded by the day, so it is the same however often it is asked.
func supply_of(maker: String, day := -1) -> float:
	if day < 0:
		day = int(Game.minutes / 1440.0)
	var own := 0.55 + 0.45 * fposmod(absi(hash([maker, day])) * 0.6180339, 1.0)
	var chain := 1.0
	for g: Array in GOODS.get(maker, []):
		if g[2] != "":
			chain = minf(chain, 0.35 + 0.65 * supply_of(g[2], day - 1 if day > 0 else 0) if g[2] != maker else 1.0)
	return own * chain


## Units of `goods` still on this counter.
func stock(maker: String, goods: String) -> int:
	var r: RegionPeople.Resident = people.by_name[maker]
	var day := int(Game.minutes / 1440.0)
	var minute := fmod(Game.minutes, 1440.0)
	for g: Array in GOODS.get(maker, []):
		if g[0] == goods:
			var made: float = g[1] * supply_of(maker, day)
			var sold := smoothstep(float(r.data.hours[0]), float(r.data.hours[1]) + 40.0, minute)
			return maxi(0, int(made * (1.0 - 0.9 * sold)) - int(taken.get("%s/%s/%d" % [maker, goods, day], 0)))
	return 0


func take(maker: String, goods: String, count := 1) -> bool:
	if stock(maker, goods) < count:
		return false
	var key := "%s/%s/%d" % [maker, goods, int(Game.minutes / 1440.0)]
	taken[key] = int(taken.get(key, 0)) + count
	return true


func open(maker: String) -> bool:
	var r: RegionPeople.Resident = people.by_name[maker]
	return r.act != "walk" and r.place == int(r.data.work)


## What a keeper says is for sale, or "" for people without a counter.
func counter(r: RegionPeople.Resident) -> String:
	var rows: Array = GOODS.get(r.data.name, [])
	if rows.is_empty() or not open(r.data.name):
		return ""
	var parts: PackedStringArray = []
	for g: Array in rows:
		var n := stock(r.data.name, g[0])
		parts.append("%d %s" % [n, g[0]] if n > 0 else "no %s left" % g[0])
	var said := "On the counter: %s." % " and ".join(parts)
	var from: String = rows[0][2]
	if from != "" and supply_of(from, maxi(0, int(Game.minutes / 1440.0) - 1)) < 0.68:
		said += " It's thin today. %s sent less than usual." % from
	return said
