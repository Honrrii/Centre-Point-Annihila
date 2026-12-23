# xvfb-run godot --fixed-fps 60 --script tests/run.gd -- drawcalls <out_dir> [views]
# Needs a renderer (not --headless). Runs on a software renderer (lavapipe).
#
# Breaks down where North Road's draw calls come from at fixed views:
# main (visible) pass and shadow passes separately, North Road's parts one at
# a time, and the optimization options measured as variants. Draw call and
# object counts depend on the scene and the camera, not on the GPU, so they
# can be measured anywhere. Frame times can't: those need Henry's laptop.
#
# Writes drawcalls.csv and prints a table. Changes nothing on disk in the
# project and restores every setting after each variant.
# views: stall (default: the fish stall view only), env003, north_road or all.
extends Node

const VIEWS := {
	"03_fish_stall": [Vector3(-2.2, 0, -33.0), 0.0, -18.0],
	"01_env003_supper_table": [Vector3(-0.6, 0, 5.0), 8.0, -12.0],
	"02_lane": [Vector3(0.6, 0, -14), 8.0, -12.0],
	"06_north_gate": [Vector3(-5.3, 0, -47.0), 0.0, -4.0],
	"08_forest_road": [Vector3(-13.5, 0, -83.0), 8.0, -4.0],
	"09_lookout": [Vector3(-27.5, 0, -98.0), -158.0, -16.0],
}
const VIEW_SETS := {
	"stall": ["03_fish_stall"],
	"env003": ["01_env003_supper_table", "02_lane", "03_fish_stall"],
	"north_road": ["06_north_gate", "08_forest_road", "09_lookout", "03_fish_stall"],
	"all": ["01_env003_supper_table", "02_lane", "03_fish_stall", "06_north_gate", "08_forest_road", "09_lookout"],
}
## North Road's parts, as NorthRoad builds them.
const PARTS := ["Land", "Brook", "Props", "Plants"]
## Pass a fourth argument, a comma list, to run only some variants.
const VARIANTS_ALL := [
	"baseline", "no_outskirts",
	"only_Land", "only_Brook", "only_Props", "only_Plants",
	"outskirts_no_shadows", "plants_no_shadows", "props_no_shadows",
	"plants_range_60", "plants_range_45", "props_range_40",
	"plants_shadow_range_30",
	"occluders_buildings", "occluders_buildings_land",
	"props_merged",
]
## Solid graybox and approved buildings that can hide what is behind them.
## Roofs are left out (they are thin and their boxes overhang).
const OCCLUDER_PREFIXES := ["Cottage", "NorthHouse", "NetStore", "HillCottage", "Mill", "HilltopHall", "Terrace", "tower", "Shell"]

var market: Node3D
var outskirts: Node3D


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "/tmp/drawcalls"
	var view_names: Array = VIEW_SETS.get(args[2] if args.size() > 2 else "stall", VIEW_SETS["stall"])
	var variants: Array = Array(args[3].split(",")) if args.size() > 3 else VARIANTS_ALL
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1920, 1080)
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	market.hud.visible = false
	outskirts = market.get_node("Outskirts")
	await frames(10)
	Game.clock_running = false
	var hours := market.get_node("GoldenHours")
	hours.preview = 1  # Midday, as the census
	hours.apply_time()
	hours.label.visible = false
	_print_inventory()
	var vp := get_viewport()
	var lines := PackedStringArray(["view,variant,draws_total,draws_main,draws_shadow,objects_main,objects_shadow,primitives_total"])
	for view_name: String in view_names:
		var v: Array = VIEWS[view_name]
		for variant: String in variants:
			var undo := _apply(variant)
			await _view(v[0], v[1], v[2])
			await frames(6)
			var total := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var main := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			var shadow := vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			var obj_main := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
			var obj_shadow := vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
			var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			lines.append("%s,%s,%d,%d,%d,%d,%d,%d" % [view_name, variant, total, main, shadow, obj_main, obj_shadow, prims])
			print("%-24s %-24s total %4d  main %4d  shadow %4d  objects %4d/%4d" % [view_name, variant, total, main, shadow, obj_main, obj_shadow])
			if variant in ["baseline", "occluders_buildings_land", "plants_range_60", "plants_range_45", "plants_shadow_range_30", "no_outskirts"]:
				vp.get_texture().get_image().save_png(out.path_join("%s__%s.png" % [view_name, variant]))
			_restore(undo)
	var f := FileAccess.open(out.path_join("drawcalls.csv"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("PASS drawcalls written to ", out)
	get_tree().leave()


func _print_inventory() -> void:
	var sun := market.get_node("Sun") as DirectionalLight3D
	print("Sun shadows %s, mode %d, max distance %.0f m" % [sun.shadow_enabled, sun.directional_shadow_mode, sun.directional_shadow_max_distance])
	for part: String in PARTS:
		var node := outskirts.get_node(part)
		var geo := node.find_children("*", "GeometryInstance3D", true, false)
		if node is GeometryInstance3D:
			geo.append(node)
		var surfaces := 0
		for g in geo:
			var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D else null)
			if mesh:
				surfaces += mesh.get_surface_count()
		print("North Road %-6s %3d instances, %3d mesh surfaces" % [part, geo.size(), surfaces])


func _view(pos: Vector3, yaw_deg: float, pitch_deg: float) -> void:
	var player: Node3D = market.player
	var cam: Node3D = market.camera_rig
	if pos.z < NorthRoad.SEAM_Z:
		pos.y = outskirts.height(pos.x, pos.z) + 0.05
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.avatar.rotation.y = deg_to_rad(yaw_deg)
	cam.yaw = deg_to_rad(yaw_deg)
	cam.pitch = deg_to_rad(pitch_deg)
	cam.global_position = pos + Vector3.UP * cam.pivot_height
	await frames(4)


func _geo(part: String) -> Array:
	var node := outskirts.get_node(part)
	var geo := node.find_children("*", "GeometryInstance3D", true, false)
	if node is GeometryInstance3D:
		geo.append(node)
	return geo


## Each change is recorded as [object, property, old value] so _restore puts it back.
func _apply(variant: String) -> Array:
	var undo := []
	var set_prop := func(o: Object, p: StringName, value) -> void:
		undo.append([o, p, o.get(p)])
		o.set(p, value)
	match variant:
		"no_outskirts":
			set_prop.call(outskirts, &"visible", false)
		"outskirts_no_shadows":
			for part: String in PARTS:
				for g: GeometryInstance3D in _geo(part):
					set_prop.call(g, &"cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		"plants_no_shadows":
			for g: GeometryInstance3D in _geo("Plants"):
				set_prop.call(g, &"cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		"props_no_shadows":
			for g: GeometryInstance3D in _geo("Props"):
				set_prop.call(g, &"cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		"plants_range_60", "plants_range_45":
			# Visibility range per 32 m cell, measured from the cell's centre.
			for g: GeometryInstance3D in _geo("Plants"):
				set_prop.call(g, &"visibility_range_end", 60.0 if variant == "plants_range_60" else 45.0)
		"props_range_40":
			for g: GeometryInstance3D in _geo("Props"):
				set_prop.call(g, &"visibility_range_end", 40.0)
		"plants_shadow_range_30":
			# Cells farther than 30 m still draw, but stop casting shadows:
			# a second, shadow-only copy is not needed; Godot culls shadow
			# casters by the light's max distance, so this lowers it instead.
			var sun := market.get_node("Sun") as DirectionalLight3D
			set_prop.call(sun, &"directional_shadow_max_distance", 30.0)
		"props_merged":
			# All 27 North Road props share one material (the kit's vertex
			# colour shader), so they can be one mesh: same pixels, fewer draws.
			var st := SurfaceTool.new()
			var mat: Material = null
			var props := outskirts.get_node("Props") as Node3D
			for g: MeshInstance3D in props.find_children("*", "MeshInstance3D", true, false):
				if not g.visible:
					continue
				mat = g.material_override
				for si in g.mesh.get_surface_count():
					st.append_from(g.mesh, si, props.global_transform.affine_inverse() * g.global_transform)
				set_prop.call(g, &"visible", false)
			var merged := MeshInstance3D.new()
			merged.name = "ProbePropsMerged"
			merged.mesh = st.commit()
			merged.material_override = mat
			props.add_child(merged)
			undo.append([merged, &"__free", null])
		"occluders_buildings", "occluders_buildings_land":
			# Occlusion culling: no change to what is drawn on screen, only
			# skips what is fully hidden. Needs the project setting
			# rendering/occlusion_culling/use_occlusion_culling at startup.
			set_prop.call(get_viewport(), &"use_occlusion_culling", true)
			var holder := Node3D.new()
			holder.name = "ProbeOccluders"
			market.add_child(holder)
			undo.append([holder, &"__free", null])
			for g: GeometryInstance3D in market.find_children("*", "MeshInstance3D", true, false):
				if g.name.ends_with("Roof"):
					continue
				var hit := false
				for prefix: String in OCCLUDER_PREFIXES:
					if String(g.name).begins_with(prefix):
						hit = true
				if not hit:
					continue
				var box := g.global_transform * g.get_aabb()
				var occ := OccluderInstance3D.new()
				var shape := BoxOccluder3D.new()
				shape.size = box.size * 0.95
				occ.occluder = shape
				holder.add_child(occ)
				occ.global_position = box.get_center()
			if variant == "occluders_buildings_land":
				var land := outskirts.get_node("Land") as MeshInstance3D
				var arrays := land.mesh.surface_get_arrays(0)
				var occ := OccluderInstance3D.new()
				var shape := ArrayOccluder3D.new()
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var idx := PackedInt32Array()
				if arrays[Mesh.ARRAY_INDEX] != null:
					idx = arrays[Mesh.ARRAY_INDEX]
				if idx.is_empty():
					idx.resize(verts.size())
					for i in verts.size():
						idx[i] = i
				# Sink the occluder a little so ground cover on the surface stays drawn.
				for i in verts.size():
					verts[i].y -= 0.3
				shape.set_arrays(verts, idx)
				occ.occluder = shape
				holder.add_child(occ)
				occ.global_transform = land.global_transform
		_:
			if variant.begins_with("only_"):
				var keep := variant.trim_prefix("only_")
				for part: String in PARTS:
					if part != keep:
						set_prop.call(outskirts.get_node(part), &"visible", false)
	return undo


func _restore(undo: Array) -> void:
	undo.reverse()
	for u: Array in undo:
		if u[1] == &"__free":
			u[0].free()
		else:
			u[0].set(u[1], u[2])
