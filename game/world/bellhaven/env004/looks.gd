## Shared ENV-004 materials that need code to set up.
class_name Looks

const COLOUR := preload("res://assets/bellhaven/env004/surfaces_colour.webp")
const RELIEF := preload("res://assets/bellhaven/env004/surfaces_relief.webp")

static var _ground: ShaderMaterial
static var _repaint := {}
static var _brook: ShaderMaterial
static var _lake: ShaderMaterial
static var _basin: ShaderMaterial
static var _indoors: ShaderMaterial


static func ground() -> ShaderMaterial:
	if _ground == null:
		_ground = ShaderMaterial.new()
		_ground.shader = preload("res://world/bellhaven/env004/ground.gdshader")
		_ground.set_shader_parameter("surface_colour", COLOUR)
		_ground.set_shader_parameter("surface_relief", RELIEF)
		_ground.set_shader_parameter("ground_map", preload("res://world/bellhaven/env004/baked/ground_map.png"))
	return _ground


## Grain for older vertex-coloured models. Layers are listed in shapes.py.
static func repaint(layer: int, size := 0.5, strength := 0.75) -> ShaderMaterial:
	var key := "%d %.2f %.2f" % [layer, size, strength]
	if not _repaint.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://world/bellhaven/env004/repaint.gdshader")
		m.set_shader_parameter("surface_colour", COLOUR)
		m.set_shader_parameter("surface_relief", RELIEF)
		m.set_shader_parameter("layer", float(layer))
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("strength", strength)
		_repaint[key] = m
	return _repaint[key]


## The same grain on a plain mesh (graybox boxes) with one colour.
static func tinted(layer: int, colour: Color, size := 0.5) -> ShaderMaterial:
	var key := "%d %s %.2f" % [layer, colour.to_html(), size]
	if not _repaint.has(key):
		var m: ShaderMaterial = repaint(layer, size).duplicate()
		m.set_shader_parameter("paint", colour)
		_repaint[key] = m
	return _repaint[key]


## Running water: the North Road brook and the mill stream.
static func brook() -> ShaderMaterial:
	if _brook == null:
		_brook = ShaderMaterial.new()
		_brook.shader = preload("res://world/bellhaven/outskirts/brook.gdshader")
		_brook.set_shader_parameter("ripples", preload("res://assets/bellhaven/env004/ripples.png"))
	return _brook


## Fountain basins and the pools under falls.
static func basin() -> ShaderMaterial:
	if _basin == null:
		_basin = ShaderMaterial.new()
		_basin.shader = preload("res://world/bellhaven/region/basin.gdshader")
		_basin.set_shader_parameter("ripples", preload("res://assets/bellhaven/env004/ripples.png"))
	return _basin


static func lake() -> ShaderMaterial:
	if _lake == null:
		_lake = ShaderMaterial.new()
		_lake.shader = preload("res://world/bellhaven/env004/lake.gdshader")
		_lake.set_shader_parameter("ripples", preload("res://assets/bellhaven/env004/ripples.png"))
	return _lake


static func painted() -> ShaderMaterial:
	return preload("res://world/bellhaven/env004/painted.tres")


## The painted surface in a lived-in room: no moss, and the lamps always burn.
static func indoors() -> ShaderMaterial:
	if _indoors == null:
		_indoors = painted().duplicate()
		_indoors.set_shader_parameter("moss", 0.0)
		_indoors.set_shader_parameter("glow", 1.0)
	return _indoors


## Everything that changes colour with the time of day (called by hours.gd).
static func set_time(glow: float, daylight: float, rim: Color, top: Color) -> void:
	painted().set_shader_parameter("glow", glow)
	for running: ShaderMaterial in [brook(), basin()]:
		running.set_shader_parameter("daylight", daylight)
		running.set_shader_parameter("sky_rim", Vector3(rim.r, rim.g, rim.b))
	lake().set_shader_parameter("daylight", daylight)
	lake().set_shader_parameter("sky_rim", Vector3(rim.r, rim.g, rim.b))
	lake().set_shader_parameter("sky_top", Vector3(top.r, top.g, top.b))


static func release() -> void:
	_ground = null
	_brook = null
	_lake = null
	_basin = null
	_indoors = null
	_repaint.clear()
