## The peaceful giants of the wilds (constructs/homes.json). Constructs in town
## stay near 2.5 m; Honri asked for huge ones in the open lands (22 Dec 2026).
## The hostile ones are in foes/creature_foes.gd.
class_name RegionColossus
extends Node3D

const HOMES := "res://constructs/homes.json"

var giants: Array[WildGiant] = []


func setup(from: GreaterBellhaven) -> void:
	for row: Dictionary in (load(HOMES) as JSON).data:
		CreatureModel.warm(row.kind)
		var g := WildGiant.new()
		g.setup(row, from)
		add_child(g)
		giants.append(g)


func giant(id: String) -> WildGiant:
	for g in giants:
		if g.row.id == id:
			return g
	return null


func _process(delta: float) -> void:
	tend(get_viewport().get_camera_3d(), delta)


func tend(camera: Camera3D, delta: float, at_once := false) -> void:
	for g in giants:
		g.tend(camera, delta, at_once)
