## The Traveler's Pack (I): what is carried, what hangs on the belt, and what
## the thing picked is good for.
class_name PackPanel
extends ItemsPanel


func _init(of: PlayerController) -> void:
	super(of)
	name = "PackPanel"
	tabs = ["Weapons", "Goods"]
	_hint.text = "The belt holds four weapons, on keys 2 to 5. Key 1 is bare hands. I or Esc closes."


func _title() -> String:
	return "Traveler's Pack"


func _things() -> Array:
	var out := []
	if tab == 0:
		for uid: String in Belongings.gear:
			out.append({"id": Belongings.id_of(uid), "uid": uid, "count": 1, "wear": Belongings.wear_of(uid)})
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _place(a) < _place(b))
	else:
		for id: StringName in Belongings.goods:
			out.append({"id": id, "count": Belongings.goods[id]})
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ka := KIND_ORDER.find(Arsenal.item(a.id).kind)
			var kb := KIND_ORDER.find(Arsenal.item(b.id).kind)
			return ka < kb if ka != kb else Arsenal.title(a.id) < Arsenal.title(b.id))
	return out


## Belt first, in its own order, then the rest as they came.
func _place(row: Dictionary) -> int:
	var at := Belongings.belt.find(row.uid)
	return at if at >= 0 else 4 if Belongings.shield == row.uid else 10 + int(row.uid)


func _mark(row: Dictionary) -> String:
	if not row.has("uid"):
		return ""
	var at := Belongings.belt.find(row.uid)
	return "belt, key %d" % (at + 2) if at >= 0 else "on the arm" if Belongings.shield == row.uid else ""


func _doings(row: Dictionary) -> Array:
	if not row.has("uid"):
		if Arsenal.item(row.id).has("use"):
			return [["Use one", _use.bind(row.id), true]]
		return []
	var uid: String = row.uid
	if Arsenal.is_shield(row.id):
		return [["Take off the arm" if Belongings.shield == uid else "Strap to the arm", Belongings.hang.bind(uid), true]]
	var out := []
	for i in Belongings.BELT:
		out.append([("Hang on key %d" if i == 0 else "Key %d") % (i + 2), Belongings.hang.bind(uid, i), Belongings.belt[i] != uid])
	if uid in Belongings.belt:
		out.append(["Off the belt", Belongings.unhang.bind(uid), true])
	return out


## Only what is needed is used up.
func _use(id: StringName) -> String:
	var f := player.combat.fighter
	var does: Dictionary = Arsenal.item(id).use
	if (not does.has("health") or f.health >= f.health_most) and (not does.has("breath") or f.stamina >= f.stamina_most):
		return "You don't need that now."
	does = Belongings.use(id)
	f.health = minf(f.health_most, f.health + float(does.get("health", 0.0)))
	f.stamina = minf(f.stamina_most, f.stamina + float(does.get("breath", 0.0)))
	return "Better."


func _unhandled_input(event: InputEvent) -> void:
	if not visible and event.is_action_pressed("pack") and _ready_to_open():
		appear()
		get_viewport().set_input_as_handled()
		return
	super(event)
