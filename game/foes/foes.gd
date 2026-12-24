## What became of every hostile creature in this journey (autoload "Foes").
##
## A foe has a slot, "den/number", which never changes, and a source,
## "den/number@turn": the turn goes up each time the slot is filled again. A
## source falls once and pays once, in experience and in loot, however often the
## game is saved, left or loaded. Written the moment something changes.
extends Node

## Somebody hostile was beaten, or gave up. Loot listens here.
signal fell(kind_id: StringName, source: String, at: Vector3, by: Node3D)
## A foe began or stopped coming after somebody.
signal roused(foe: Node3D, target: Node3D)
signal calmed(foe: Node3D)
## A great one began to fight another way: `phase` counts from 1.
signal turned(foe: Node3D, phase: int)
## Something loud enough to be looked into: metres it carries.
signal noise(at: Vector3, carries: float, by: Node3D)

const FILE := "foes.json"
const VERSION := 1
## A slot filled again is worth this share of the first.
const RETURN_SHARE := 0.5

## slot -> {turn, at}: the turn it is in, and the minute it fell (-1: still up).
var slots := {}
## Foes that are after the traveler now.
var hunters: Array[Node3D] = []


func _ready() -> void:
	add_to_group(&"journey")
	restore()


func source_of(slot: String) -> String:
	return "%s@%d" % [slot, int(slots.get(slot, {}).get("turn", 0))]


func is_down(slot: String) -> bool:
	return float(slots.get(slot, {}).get("at", -1.0)) >= 0.0


## Fills a slot again once enough game days have passed. `days` 0 means never:
## some are one of a kind, and stay beaten.
func may_return(slot: String, days: float) -> bool:
	if not is_down(slot):
		return true
	if days <= 0.0 or Game.minutes - float(slots[slot].at) < days * 1440.0:
		return false
	slots[slot] = {"turn": int(slots[slot].turn) + 1, "at": -1.0}
	keep()
	return true


## Records a defeat and pays for it. Returns false if this one had fallen before.
## `harm` is who did what to it (Fighter.harm_done), for weapon mastery.
func defeat(kind_id: StringName, slot: String, at: Vector3, by: Node3D, harm := {}) -> bool:
	if is_down(slot):
		return false
	var source := source_of(slot)
	var turn := int(slots.get(slot, {}).get("turn", 0))
	slots[slot] = {"turn": turn, "at": Game.minutes}
	keep()
	if by is PlayerController:
		var kind := Bestiary.kind(kind_id)
		var worth := float(kind.xp) * (RETURN_SHARE if turn > 0 else 1.0)
		# pay() takes each source once, ever, so what follows happens once as well.
		if Progress.pay(StringName(source), kind.title, roundi(worth)) > 0 and harm:
			var rules := Progress.rules()
			var discipline := Progress.credit(harm)
			Progress.practise(discipline, roundi(worth * float(rules.kill_share)))
			if harm.get("shield", false):
				Progress.practise(&"shield", roundi(worth * float(rules.shield_share)))
	fell.emit(kind_id, source, at, by)
	return true


## Is anybody after the traveler?
func hunted() -> bool:
	hunters = hunters.filter(func(f: Variant) -> bool: return is_instance_valid(f))
	return not hunters.is_empty()


# --- Keeping it (see Traveler) ---------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"version": VERSION, "slots": slots}


func from_dict(d: Dictionary) -> bool:
	if int(d.get("version", 0)) != VERSION or not d.get("slots") is Dictionary:
		return false
	slots.clear()
	for slot: String in d.slots:
		var s: Variant = d.slots[slot]
		if s is Dictionary:
			slots[slot] = {"turn": maxi(0, int(s.get("turn", 0))), "at": float(s.get("at", -1.0))}
	return true


func forget() -> void:
	slots.clear()
	hunters.clear()


func keep() -> void:
	Traveler.write(FILE, to_dict())


func restore() -> bool:
	forget()
	return from_dict(Traveler.read(FILE))
