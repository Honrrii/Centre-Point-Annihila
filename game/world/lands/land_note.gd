## Something in the open worth a closer look: a few lines, read once or as often
## as one likes. Rows come from a land's plan: [id, x, z, prompt, title, lines, reach].
class_name LandNote
extends Interactable

var land: Land
var row: Array


func _init(of: Land, from: Array) -> void:
	land = of
	row = from
	name = String(from[0]).to_pascal_case()
	prompt = from[3]


func _ready() -> void:
	super()
	position = Vector3(row[1], land.height(row[1], row[2]) + 1.0, row[2])
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = float(row[6]) if row.size() > 6 else 2.0
	add_child(shape)
	interacted.connect(_read)


func _read(_by: Node3D) -> void:
	land.level.player.input_enabled = false
	land.level.hud.start_dialogue(row[4], PackedStringArray(row[5]))
	for word: String in World.lands.map(func(l: Dictionary) -> String: return l.name):
		if (row[5] as Array).any(func(l: String) -> bool: return word in l):
			World.hear_of(word)
