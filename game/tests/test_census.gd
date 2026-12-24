# xvfb-run godot --fixed-fps 60 --script tests/run.gd -- census <out_dir> [variants] [views]
# Needs a renderer (not --headless); runs on a software renderer too, slowly.
# At five fixed views along the ENV-003 route, with Petra's midday preset,
# counts draw calls and primitives for each vegetation variant and saves a
# screenshot per view and variant. Counts don't depend on the GPU, so they
# can be measured anywhere; timings need Henry's laptop (F7 route benchmark).
# Godot counts one instance per draw for a MultiMesh whose mesh has LODs, so
# primitives undercount the vegetation; draw calls are right.
# With --fixed-fps the frames are repeatable, so the same script run in two
# copies of the project gives screenshots that can be compared pixel by pixel.
# Only compare runs with the same variant list: each extra variant adds frames,
# so wind, water and birds have moved on by the next view.
# variants: comma list of baseline, veg_full_detail, veg_cells, veg_cells_lod,
# no_vegetation, veg_no_shadows, no_outskirts (default: all but no_outskirts).
# no_vegetation and veg_no_shadows include North Road's plants.
# views: env003 (default, the five views above), north_road (six views out
# along North Road, plus the fish stall view), or all.
extends Node

const VIEWS := [
	["01_env003_supper_table", Vector3(-0.6, 0, 5.0), 8.0, -12.0],
	["02_lane", Vector3(0.6, 0, -14), 8.0, -12.0],
	["03_fish_stall", Vector3(-2.2, 0, -33.0), 0.0, -18.0],
	["04_boardwalk", Vector3(8, 0, -36), -90.0, -10.0],
	["05_cottage_and_groves", Vector3(-3, 0, -30), 120.0, -8.0],
]

## [name, position, yaw, pitch]. Yaw 0 looks north (-z).
const NORTH_VIEWS := [
	["06_north_gate", Vector3(-5.3, 0, -47.0), 0.0, -4.0],
	["07_stone_crossing", Vector3(-14.0, 0, -64.5), -127.0, -10.0],
	["08_forest_road", Vector3(-13.5, 0, -83.0), 8.0, -4.0],
	["09_lookout", Vector3(-27.5, 0, -98.0), -158.0, -16.0],
	["10_beach", Vector3(0.5, 0, -80.0), -95.0, -6.0],
	["11_brook_meadow", Vector3(-30.0, 0, -71.0), -80.0, -6.0],
	["03_fish_stall", Vector3(-2.2, 0, -33.0), 0.0, -18.0],
]

var market: Node3D


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "/tmp/census"
	var variants: PackedStringArray = (args[2] if args.size() > 2 else
		"baseline,veg_full_detail,veg_cells,veg_cells_lod,no_vegetation,veg_no_shadows").split(",")
	var view_set := args[3] if args.size() > 3 else "env003"
	var views: Array = {"env003": VIEWS, "north_road": NORTH_VIEWS, "all": VIEWS + NORTH_VIEWS}.get(view_set, VIEWS)
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1920, 1080)
	market = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	market.hud.visible = false
	await frames(10)
	Game.clock_running = false
	var hours := market.get_node("GoldenHours")
	hours.preview = 1  # Midday
	hours.apply_time()
	hours.label.visible = false
	var lines := PackedStringArray(["view,variant,draw_calls,primitives"])
	for v: Array in views:
		for variant in variants:
			var undo := _apply(variant)
			await _view(v[1], v[2], v[3])
			await frames(6)
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			lines.append("%s,%s,%d,%d" % [v[0], variant, draws, prims])
			print("%s %s: %d draw calls, %d primitives" % [v[0], variant, draws, prims])
			get_viewport().get_texture().get_image().save_png(out.path_join("%s__%s.png" % [v[0], variant]))
			_restore(undo)
	var f := FileAccess.open(out.path_join("census.csv"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("PASS census written to ", out)
	get_tree().leave()


func _view(pos: Vector3, yaw_deg: float, pitch_deg: float) -> void:
	var player: Node3D = market.player
	var cam: Node3D = market.camera_rig
	var outskirts := market.get_node_or_null("Outskirts")
	if outskirts and pos.z < NorthRoad.SEAM_Z:
		pos.y = outskirts.height(pos.x, pos.z) + 0.05
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.avatar.rotation.y = deg_to_rad(yaw_deg)
	cam.yaw = deg_to_rad(yaw_deg)
	cam.pitch = deg_to_rad(pitch_deg)
	cam.global_position = pos + Vector3.UP * cam.pivot_height
	await frames(4)


func _apply(variant: String) -> Dictionary:
	var veg := market.get_node("Countryside")
	var outskirts := market.get_node_or_null("Outskirts")
	var undo := {}
	match variant:
		"no_outskirts":
			if outskirts:
				outskirts.visible = false
				undo["outskirts"] = outskirts
		"no_vegetation":
			veg.visible = false
			undo["hide"] = true
			var plants := outskirts.get_node_or_null("Plants") as Node3D if outskirts else null
			if plants:
				plants.visible = false
				undo["plants"] = plants
		"veg_no_shadows":
			var casts := {}
			var batches: Array = veg.get_children()
			if outskirts:
				batches += outskirts.get("plant_batches")
			for c in batches:
				if c is GeometryInstance3D:
					casts[c] = c.cast_shadow
					c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			undo["casts"] = casts
		"veg_full_detail":
			var biases := {}
			for c in veg.get_children():
				if c is GeometryInstance3D:
					biases[c] = c.lod_bias
					c.lod_bias = 100.0
			undo["biases"] = biases
		"veg_cells", "veg_cells_lod":
			var cells: GDScript = load("res://pipeline/scatter_cells.gd")
			cells.split_all(veg, 16.0, 100.0 if variant == "veg_cells" else 1.0)
			undo["cells"] = cells
	return undo


func _restore(undo: Dictionary) -> void:
	var veg := market.get_node("Countryside")
	if undo.has("hide"):
		veg.visible = true
	if undo.has("plants"):
		undo["plants"].visible = true
	if undo.has("outskirts"):
		undo["outskirts"].visible = true
	for c: GeometryInstance3D in undo.get("casts", {}):
		c.cast_shadow = undo["casts"][c]
	for c: GeometryInstance3D in undo.get("biases", {}):
		c.lod_bias = undo["biases"][c]
	if undo.has("cells"):
		undo["cells"].restore(veg)
