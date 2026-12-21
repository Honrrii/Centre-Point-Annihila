## Bakes a distant impostor for one model: its colour and its normals seen from
## several directions around it, in two atlas images.
##   godot --path game --script tools/bake_impostor.gd -- res://assets/x/model.glb [views] [pixels]
## Needs a renderer (not --headless). Writes res://assets/impostors/<model>_albedo.png
## and <model>_normal.png plus <model>.json (views, centre, card size). On the
## next import the policy adds a <model>_Impostor card that takes over beyond
## the category's last lod_switch_m distance (see RenderPolicy.attach_impostor).
## Nothing changes for an asset until someone runs this for it, and approved
## art marked "apply_ranges": false in the budget file is left alone.
extends SceneTree

const OUT_DIR := RenderPolicy.IMPOSTOR_DIR
const NORMAL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
void fragment() {
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	// The viewport converts to sRGB on output; undo that so the PNG holds n * 0.5 + 0.5.
	ALBEDO = to_linear(n * 0.5 + 0.5);
}
"""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- res://path/model.glb [views=8] [pixels=256]")
		quit(2)
		return
	var path := args[0]
	var views := int(args[1]) if args.size() > 1 else 8
	var px := int(args[2]) if args.size() > 2 else 256
	bake.call_deferred(path, views, px)


func bake(path: String, views: int, px: int) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		printerr("cannot load ", path)
		quit(2)
		return
	var model := packed.instantiate() as Node3D
	var viewport := SubViewport.new()
	viewport.size = Vector2i(px, px)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(model)
	var bounds := RenderPolicy.visual_aabb(model)  # includes hidden levels; close enough for a card
	var center := bounds.get_center()
	var horizontal := Vector2(bounds.size.x, bounds.size.z).length()
	var card := maxf(horizontal, bounds.size.y) * 1.04
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = card
	camera.near = 0.05
	camera.far = card * 4.0
	viewport.add_child(camera)

	var albedo := Image.create(px * views, px, false, Image.FORMAT_RGBA8)
	var normal := Image.create(px * views, px, false, Image.FORMAT_RGBA8)
	var normal_mat := ShaderMaterial.new()
	normal_mat.shader = Shader.new()
	normal_mat.shader.code = NORMAL_SHADER
	var geometry: Array[GeometryInstance3D] = []
	for n in [model] + RenderPolicy._descendants(model):
		if n is GeometryInstance3D:
			var g := n as GeometryInstance3D
			var level := RenderPolicy.lod_level(g.name)
			# Bake the full-detail model only: no earlier card, no coarser levels.
			if level == -1 or level > 0:
				g.visible = false
				continue
			g.visibility_range_begin = 0.0
			g.visibility_range_end = 0.0
			g.lod_bias = RenderPolicy.AUTHORED_LOD_BIAS
			geometry.append(g)
	for k in views:
		var yaw := TAU * k / views
		var back := Vector3(sin(yaw), 0.0, cos(yaw))
		camera.global_position = center + back * card * 2.0
		camera.look_at(center, Vector3.UP)
		viewport.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
		for g in geometry:
			g.material_override = null
		var shot := await _grab(viewport)
		albedo.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i(k * px, 0))
		viewport.debug_draw = Viewport.DEBUG_DRAW_DISABLED
		for g in geometry:
			g.material_override = normal_mat
		var nshot := await _grab(viewport)
		# Keep the colour pass's coverage so both atlases agree on the outline.
		for y in px:
			for x in px:
				var c := nshot.get_pixel(x, y)
				c.a = shot.get_pixel(x, y).a
				nshot.set_pixel(x, y, c)
		normal.blit_rect(nshot, Rect2i(Vector2i.ZERO, nshot.get_size()), Vector2i(k * px, 0))
	_bleed(albedo)
	_bleed(normal)
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var stem := path.get_file().get_basename()
	albedo.save_png("%s/%s_albedo.png" % [OUT_DIR, stem])
	normal.save_png("%s/%s_normal.png" % [OUT_DIR, stem])
	for kind in ["albedo", "normal"]:
		_import_settings("%s/%s_%s.png" % [OUT_DIR, stem, kind])
	var info := {"source": path, "views": views, "pixels": px, "center": [center.x, center.y, center.z],
		"card_size": card, "baked_with": Engine.get_version_info().string}
	var f := FileAccess.open("%s/%s.json" % [OUT_DIR, stem], FileAccess.WRITE)
	f.store_string(JSON.stringify(info, "  ") + "\n")
	f.close()
	print("Baked %d views of %s at %d px into %s (card %.2f m). Reimport the model to attach it (Godot editor: Reimport, or delete its .godot/imported files and run --import)." % [views, stem, px, OUT_DIR, card])
	quit(0)


## Mipmaps keep the card from shimmering at a distance; lossless keeps the
## outline crisp. Godot fills in the rest of the .import file on import.
func _import_settings(png: String) -> void:
	var path := png + ".import"
	if FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="%s"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nmipmaps/preserve_alpha_test_coverage=true\ndetect_3d/compress_to=0\n' % png)
	f.close()


func _grab(viewport: SubViewport) -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := viewport.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Spread edge colours into the transparent background so mipmaps at a
## distance don't pick up a dark or blue fringe.
func _bleed(img: Image) -> void:
	for pass_i in 4:
		var src := img.duplicate() as Image
		for y in img.get_height():
			for x in img.get_width():
				if src.get_pixel(x, y).a > 0.0:
					continue
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
						var c := src.get_pixelv(q)
						if c.a > 0.0:
							img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
							break
