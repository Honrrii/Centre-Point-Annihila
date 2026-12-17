## Realm-jump test space (priority 8 feasibility), reached with F10 from the
## market. Not story content: a heavier, deliberately plain scene that measures
## how long a whole region takes to load in the background and swap in.
## F10 or the gate returns to Bellhaven, which stayed in memory.
extends Level

@export var return_gate: Interactable

func _ready() -> void:
	super()
	hud.set_objective("Realm-jump test  ·  F10 or the gate returns to Bellhaven")
	if return_gate:
		return_gate.interacted.connect(func(_by): Realms.back())
