## Baked plant placements: kind -> one MultiMesh buffer per cell
## (16 floats an instance: 3x4 transform, then a colour shift in custom data).
class_name FloraBank
extends Resource

@export var cells: Dictionary = {}
## Far hamlets: village_kit piece -> Array of Transform3D.
@export var houses: Dictionary = {}
