# godot --script tools/measure_tone.gd -- OUT.png     (needs a renderer)
# Sends a grid of colours through the First Horizon's own tone curve and saves what
# comes out. pipeline/horizon/untone.py reads it.
extends SceneTree

const N := 40
const GRID := "
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, fog_disabled;
void vertex() { POSITION = vec4(VERTEX.xy, .5, 1.); }
void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy);
	vec3 t = vec3(ivec3(p.x % 40, p.y % 40, (p.y / 40) * 8 + p.x / 40)) / 39.;
	ALBEDO = (exp2(t * 10.) - 1.) / 1023. * 12.;
}"


func _initialize() -> void:
	_measure.call_deferred()


func _measure() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(N * 8, N * 5)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	view.add_child(camera)
	var scene: Node = load("res://world/first_horizon/first_horizon.tscn").instantiate()
	var world := WorldEnvironment.new()
	world.environment = scene.get_node("WorldEnvironment").environment.duplicate()
	world.environment.ssao_enabled = false
	scene.free()
	view.add_child(world)
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	sheet.mesh = quad
	sheet.extra_cull_margin = 1000.0
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = GRID
	sheet.material_override = m
	view.add_child(sheet)
	for i in 6:
		await process_frame
	var out := view.get_texture().get_image()
	out.convert(Image.FORMAT_RGB8)
	out.save_png(OS.get_cmdline_user_args()[0])
	quit()
