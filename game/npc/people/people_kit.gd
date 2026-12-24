## Everything the townspeople are built from: pieces of clothing, hair, faces,
## body builds and clips. Made by tools/import_people_kit.gd from the output of
## pipeline/blender/characters/kit; never edited by hand.
class_name PeopleKit
extends Resource

const PATH := "res://assets/characters/people/"
## A vertex names its painted layer in the alpha of its colour, as (layer + 0.5) / LAYERS.
## The same number stands in people.gdshaderinc.
const LAYERS := 128.0
## Faces painted on the human head.
const PEOPLE := ["human", "elf", "dwarf", "orc", "goblin", "lamia", "ember"]
## Heads named for women and men are both human.
const KIN := {"f": "human", "m": "human"}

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
static var _skin: TextureLayered

static func shared() -> PeopleKit:
	if _kit == null:
		_kit = load(PATH + "kit.res")
	return _kit

static func paint() -> TextureLayered:
	if _paint == null:
		_paint = load(PATH + "people_paint.png")
	return _paint

## What the people's materials share: every painted layer, and the painted skin of
## those who have bare faces (see skins.py: two pictures for each of three faces).
static func dress(m: ShaderMaterial) -> void:
	if _skin == null:
		_skin = load(PATH + "people_skin.webp")
	var layers := shared().layers
	m.set_shader_parameter("paint", paint())
	m.set_shader_parameter("skin", _skin)
	m.set_shader_parameter("skin_first", layers.find("face_woman"))
	m.set_shader_parameter("limbs_layer", layers.find("limbs"))
	m.set_shader_parameter("hair_layer", layers.find("hair"))
	m.set_shader_parameter("wet", Vector4(layers.find("head_frog"), layers.find("limbs_wet"), layers.find("folk"), 0.7))
	m.set_shader_parameter("flame", Vector4(layers.find("plume"), layers.find("hair_flame"), 0.5, 0.22))

## The shape data of a build or head: {.., pieces: {name: [[positions, normals]]}}
static func shape(kind: String, id: String) -> Dictionary:
	var key := kind + "/" + id
	if not _shapes.has(key):
		_shapes[key] = (load(PATH + key + ".res") as PeopleShape).data
	return _shapes[key]

## What a head's sliders do: {shape: {pieces: {name: [[points, offsets, tilt]]}, eye}}
static func face_shapes(head: String) -> Dictionary:
	return shape("shapes", KIN.get(shared().heads[head].kin, shared().heads[head].kin))

static func shape_ids(head: String) -> PackedStringArray:
	return PackedStringArray(face_shapes(head).keys())

## What can be laid over a head's paint, 0 to 1: [first layer, layers, names in
## the order of the masks]. Empty for heads that carry none.
static func marks(head: String) -> Array:
	var kin: String = KIN.get(shared().heads[head].kin, shared().heads[head].kin)
	var beast := shared().layers.find("marks_" + kin)
	if beast >= 0:
		var names := ["stripes", "spots", "scar_face"]
		if shared().layers.has("marks_%s_more" % kin):
			return [beast, 2, names + ["star_specks", "scale_layers", "scale_edges"]]
		return [beast, 1, names]
	if not shared().pieces.has("human_head") or not kin in PEOPLE:
		return []
	var scaled := kin == "lamia"  # scales on the brow and cheeks in place of a dwarf's minerals
	return [shared().layers.find("marks_spots"), 6 if scaled else 5.25 if kin == "ember" else 5, ["freckles", "moles", "birthmark", "scar_brow", "scar_cheek", "scar_lip",
		"tattoo_lines", "tattoo_brow", "tattoo_cheek", "age", "eye_paint", "stubble", "constellation", "face_scales" if scaled else "minerals"]]

static func mark_ids(head: String) -> PackedStringArray:
	var m := marks(head)
	if m.is_empty():
		return []
	var out := PackedStringArray(m[2])
	if m[1] < 3:
		out.append("age")
	return out
