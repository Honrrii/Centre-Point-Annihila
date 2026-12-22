## Everything the townspeople are built from: pieces of clothing, hair, faces,
## body builds and clips. Made by tools/import_people_kit.gd from the output of
## pipeline/blender/characters/kit; never edited by hand.
class_name PeopleKit
extends Resource

const PATH := "res://assets/characters/people/"

@export var bones: PackedStringArray
@export var parents: PackedInt32Array
@export var layers: PackedStringArray
## name -> {kind, layer, slot, two, metal, organic, lods: [{n, index, uv, bones,
## weights, color}], shape: [[positions, normals]] for hair}
@export var pieces: Dictionary
@export var eye: Array
## Clips per skeleton family.
@export var clips: Dictionary[String, AnimationLibrary]
## Names of what else is on disk: builds and heads load when first worn.
@export var builds: Dictionary
@export var heads: Dictionary

static var _kit: PeopleKit
static var _shapes := {}
static var _paint: TextureLayered

static func shared() -> PeopleKit:
	if _kit == null:
		_kit = load(PATH + "kit.res")
	return _kit

static func paint() -> TextureLayered:
	if _paint == null:
		_paint = load(PATH + "people_paint.png")
	return _paint

## The shape data of a build or head: {.., pieces: {name: [[positions, normals]]}}
static func shape(kind: String, id: String) -> Dictionary:
	var key := kind + "/" + id
	if not _shapes.has(key):
		_shapes[key] = (load(PATH + key + ".res") as PeopleShape).data
	return _shapes[key]
