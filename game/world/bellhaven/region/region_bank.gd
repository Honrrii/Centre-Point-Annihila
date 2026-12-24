## Everything baked for Greater Bellhaven (written by tools/bake_region.gd from
## pipeline/region/). Heights are metres on a one-metre grid, row by row in z.
class_name RegionBank
extends Resource

@export var area := Rect2i(-704, -832, 1088, 1344)
@export var core := Rect2i(-72, -134, 92, 174)
@export var heights := PackedFloat32Array()
## Half floats: x and z of the land's direction, then 0 exposed to 1 sheltered.
@export var normals: Image
## r cobbles, g trodden soil, b leaf litter, a pebbles.
@export var cover_a: Image
## r pale paving, g ploughed field, b furrow direction (half turns), a crop.
@export var cover_b: Image
## r moisture, g loose stone, b dry upland turf, a mud.
@export var cover_c: Image
## Metres from the edge of fresh water, 0 to 1 from 3 m inside it to 5 m outside.
@export var shore: Image
## fresh, shore, level, forest, road, building: images of one number every 4 m,
## read through GreaterBellhaven.habitat().
@export var habitat: Dictionary = {}
@export var far_heights := PackedFloat32Array()
## Which way the far land faces, twice as fine as its heights; b its hollows and ridges.
@export var far_normals: Image
## x, z of the first corner, metres per step, steps.
@export var far_grid := Vector4.ZERO
## piece, transform, district.
@export var buildings: Array = []
## piece -> cell (Vector2i of 64 m) -> Array of Transform3D
@export var props: Dictionary = {}
## kind -> MultiMesh buffers, one per 32 m cell.
@export var flora: Dictionary = {}
## Rock piece (assets/bellhaven/region/rocks) -> transforms, twelve numbers each.
@export var rocks: Dictionary = {}
## Roads, stream, rivers, tarns, quay, boats, crops, falls, pond: plain numbers from the plan.
@export var plan: Dictionary = {}
## A land's own look: values for the ground shader by name, and `haze`, `sun`, `shade`
## and the like for LandHours. Empty is Bellhaven's.
@export var look: Dictionary = {}
## What each kit piece carries: solids, spots, lights, smoke (region_kit.json).
@export var kit: Dictionary = {}
## Folder of a land's own pieces (kit.json and one mesh each), beside Bellhaven's.
@export var own_kit := ""


func height(x: float, z: float) -> float:
	var w := area.size.x + 1
	var u := clampf(x - area.position.x, 0.0, area.size.x - 0.001)
	var v := clampf(z - area.position.y, 0.0, area.size.y - 0.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var a := j * w + i
	# Same split as the drawn triangles, so feet meet the picture.
	if u + v < 1.0:
		return heights[a] + (heights[a + 1] - heights[a]) * u + (heights[a + w] - heights[a]) * v
	return heights[a + w + 1] + (heights[a + w] - heights[a + w + 1]) * (1.0 - u) + (heights[a + 1] - heights[a + w + 1]) * (1.0 - v)
