## One separately painted piece of a landscape: a cloud bank, a flock, a tower that
## should pass in front. The texture needs real transparency and the same framing as
## the panorama, or set `area` to where it belongs.
class_name HorizonLayer
extends Resource

@export var texture: Texture2D
## Where it lies in the panorama: left, top, width, height (0 to 1).
@export var area := Rect2(0, 0, 1, 1)
## 0 the far distance, 1 right below the cliff: how much it slides as you move.
@export_range(0.0, 1.0) var nearness := 0.5
## Panorama widths a second. It comes round again on the other side.
@export var drift := 0.0
## Rises and sinks by this share of its own height.
@export var bob := 0.0
@export_range(0.0, 1.0) var opacity := 1.0
