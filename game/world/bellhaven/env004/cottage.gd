## ENV-004: the inside of Orren's cottage. Two rooms, their fire, window light and
## dust. song.gd owns the doors, stairs, collision and story, and tells this node
## when the player is inside; until then nothing here is drawn or lit.
class_name Cottage
extends Node3D

## [room, window centre, direction light falls, pane size, strength]
const WINDOWS := [
	["Hearth", Vector3(-2.54, 1.85, -3.8), Vector3(0.28, -0.62, 1.0), Vector2(0.98, 1.22), 1.0],
	["Hearth", Vector3(1.75, 1.8, 3.8), Vector3(-0.15, -0.8, -1.0), Vector2(0.8, 1.05), 0.55],
	["Loft", Vector3(-2.45, 1.63, -3.8), Vector3(0.3, -0.62, 1.0), Vector2(0.84, 1.02), 1.0],
	["Loft", Vector3(2.45, 1.63, -3.8), Vector3(-0.2, -0.62, 1.0), Vector2(0.84, 1.02), 1.0],
	["Loft", Vector3(-2.35, 1.42, 3.8), Vector3(0.1, -0.7, -1.0), Vector2(0.7, 0.7), 0.5],
]
## Small steady lamps: [room, position, energy, range].
const LAMPS := [
	["Hearth", Vector3(0, 2.75, 0.35), 1.6, 6.5], ["Hearth", Vector3(-1.42, 1.35, -0.45), 0.5, 2.6],
	["Hearth", Vector3(-3.0, 1.5, 0.0), 0.35, 2.4],
	["Loft", Vector3(0, 2.7, 0.35), 1.6, 6.5], ["Loft", Vector3(-3.0, 1.35, -2.8), 0.6, 2.6],
	["Loft", Vector3(1.35, 1.1, -3.1), 0.45, 2.4],
]
const SHAFT_SLICES := 5

var fire: OmniLight3D
var _rooms := {}
var _suns: Array[SpotLight3D] = []
var _shaft := ShaderMaterial.new()


func _ready() -> void:
	name = "Cottage"
	hide()
	var kit := preload("res://assets/bellhaven/env004/cottage_kit.glb").instantiate()
	for room: String in ["Hearth", "Loft"]:
		var holder := Node3D.new()
		holder.name = room
		add_child(holder)
		_rooms[room] = holder
		for piece: String in ["room", "things"]:
			var it := MeshInstance3D.new()
			it.name = piece.capitalize()
			it.mesh = kit.get_node("%s_%s" % [room.to_lower(), piece]).mesh
			it.material_override = Looks.indoors()
			holder.add_child(it)
	kit.free()
	_shaft.shader = preload("res://world/bellhaven/env004/shaft.gdshader")
	for w: Array in WINDOWS:
		_window(_rooms[w[0]], w[1], (w[2] as Vector3).normalized(), w[3], w[4])
	for l: Array in LAMPS:
		_lamp(_rooms[l[0]], l[1], Color("ffb765"), l[2], l[3])
	fire = _lamp(_rooms.Hearth, Vector3(0, 0.75, -2.62), Color("ff7a2a"), 3.0, 6.2)
	fire.shadow_enabled = true
	fire.shadow_blur = 1.6
	fire.omni_attenuation = 1.2
	_flames()
	for room: Node3D in _rooms.values():
		_dust(room)


## Where each room sits; song.gd keeps these far below the village.
func place(hearth: Vector3, loft: Vector3) -> void:
	_rooms.Hearth.position = hearth
	_rooms.Loft.position = loft


## The colour of the sky outside, from hours.gd. Black is a moonless night.
func set_outside(sky: Color) -> void:
	Looks.indoors().set_shader_parameter("outside", Vector3(sky.r, sky.g, sky.b))
	_shaft.set_shader_parameter("light", Vector3(sky.r, sky.g, sky.b) * 0.13)
	for sun in _suns:
		sun.light_color = sky
		sun.light_energy = 11.0 * float(sun.get_meta("strength"))


func _lamp(room: Node3D, at: Vector3, tint: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.omni_range = reach
	room.add_child(lamp)
	return lamp


func _window(room: Node3D, at: Vector3, fall: Vector3, pane: Vector2, strength: float) -> void:
	var sun := SpotLight3D.new()
	room.add_child(sun)
	sun.position = at
	sun.look_at_from_position(room.to_global(at), room.to_global(at + fall))
	sun.spot_range = 6.5
	sun.spot_angle = 44.0
	sun.spot_attenuation = 0.8
	sun.shadow_enabled = strength > 0.9
	sun.shadow_blur = 1.4
	sun.set_meta("strength", strength)
	_suns.append(sun)
	# Upright slices through the beam, sheared along the way the light falls.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SHAFT_SLICES:
		var x := ((i + 0.5) / SHAFT_SLICES - 0.5) * pane.x * 0.9
		var top := at + Vector3(x, pane.y * 0.5, 0)
		var low := at + Vector3(x, -pane.y * 0.5, 0)
		var far := fall * 2.7
		for v: Array in [[top, 0, 0], [low, 0, 1], [low + far, 1, 1], [top, 0, 0], [low + far, 1, 1], [top + far, 1, 0]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
	var shaft := MeshInstance3D.new()
	shaft.name = "Shaft"
	shaft.mesh = st.commit()
	shaft.material_override = _shaft
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(shaft)


func _flames() -> void:
	var card := QuadMesh.new()
	card.center_offset = Vector3(0, 0.5, 0)
	for f: Array in [[Vector3(0, 0.2, -3.12), 0.85, 0.82, 0.0], [Vector3(-0.2, 0.18, -2.98), 0.5, 0.5, 2.7], [Vector3(0.22, 0.18, -3.0), 0.55, 0.58, 5.1]]:
		var flame := MeshInstance3D.new()
		flame.name = "Flame"
		flame.mesh = card
		flame.position = f[0]
		flame.scale = Vector3(f[1], f[2], 1)
		var look := ShaderMaterial.new()
		look.shader = preload("res://world/bellhaven/env004/flame.gdshader")
		look.set_shader_parameter("phase", f[3])
		flame.material_override = look
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rooms.Hearth.add_child(flame)


func _dust(room: Node3D) -> void:
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(3.2, 1.2, 3.2)
	motion.gravity = Vector3(0, -0.004, 0)
	motion.initial_velocity_min = 0.01
	motion.initial_velocity_max = 0.05
	motion.spread = 180.0
	motion.scale_min = 0.5
	motion.scale_max = 1.3
	var speck := StandardMaterial3D.new()
	speck.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speck.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	speck.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	speck.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	speck.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	speck.distance_fade_min_distance = 0.7
	speck.distance_fade_max_distance = 1.6
	speck.albedo_color = Color(1.0, 0.8, 0.5, 0.35)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.006
	quad.material = speck
	var dust := GPUParticles3D.new()
	dust.name = "Dust"
	dust.amount = 60
	dust.lifetime = 14.0
	dust.preprocess = 10.0
	dust.process_material = motion
	dust.draw_pass_1 = quad
	dust.position = Vector3(0, 1.6, 0)
	dust.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 4, 8))
	room.add_child(dust)
