# xvfb-run godot --fixed-fps 30 --script tests/run.gd -- people <out_dir> <what> [names]
# Studio pictures of the townspeople kit. Needs a renderer; not a pass/fail test.
#   crowd [species] [seed]      twelve varied people
#   trades [species]                   one of each occupation at work
#   portraits <species:preset,..> [turn,turn] [zoom]   the creator's own people side
#                              by side, eyes level: front and three-quarter
#   figures <species:preset,..> [turn,turn] [zoom]   the same, from head to foot
#   heads <id,id>               portraits: front, three-quarter, side, rear
#   face <head or recipe>      one face: open, blinking, talking
#   recipes <id,id>            saved people from npc/recipes
#   village <orren|nell|iva|jo|mina> [frame] [--quality=medium]   in Bellhaven at 11:45
#   alive <head,head>         eight moments of standing about
#   eyes <head,head>          close: plain, a ring in the iris, two colours
#   undead <species|recipe,..>  six stages of DecayProfile
#   shapes <head,head> [all|decay]  every face slider at -1 and +1; with all: faces
#                              where all of them are drawn at random, alive or undead
#   marks <head,head>          freckles, scars, ink, years, each alone
#   wardrobe <build,build> <piece+piece,..> [clip] [t] [hair]   outfits from the
#                              front, the side and behind
#   acts <clip,clip> [species]   activities, four moments of each
extends Node3D

var camera := Camera3D.new()
var out := "/tmp/people"

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(id: String) -> void:
	await frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(id + ".png"))

func studio() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("4a4d50")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("8f8aa8")
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	for l in [[Vector3(-32, 150, 0), Color("fff0d8"), 0.9, true], [Vector3(-12, -40, 0), Color("8fb0e8"), 0.35, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		sun.shadow_enabled = l[3]
		add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	(floor_mesh.mesh as PlaneMesh).size = Vector2(60, 60)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("55585a")
	floor_mesh.material_override = m
	add_child(floor_mesh)
	add_child(camera)
	camera.make_current()

func place(r: VillagerRecipe, at: Vector3, turn := 0.0) -> Villager:
	var v := Villager.new()
	v.recipe = r
	add_child(v)
	v.position = at
	v.rotation_degrees.y = turn
	v.finish()
	return v

func look(from: Vector3, to: Vector3, fov := 24.0) -> void:
	camera.fov = fov
	camera.position = from
	camera.look_at(to)

func pose(v: Villager, clip: String, t: float) -> void:
	v.play(clip)
	v.animate(0.01)
	v.animate(0.4)
	v.animation.seek(t, true)

## One neighbour where they work, with Liora beside them.
func village(who: String) -> void:
	get_window().size = Vector2i(960, 540)
	var market: Node3D = load("res://world/bellhaven/market.tscn").instantiate()
	get_tree().root.add_child(market)
	get_tree().current_scene = market
	market.hud.visible = false
	Game.minutes = 705
	Game.clock_running = false
	await frames(2)
	var neighbors := market.get_node("Neighbors")
	neighbors.caption.visible = false
	market.get_node("GoldenHours").label.visible = false
	var body: Villager = neighbors.people[who.capitalize()] if who in ["jo", "mina"] else neighbors.bodies[who.capitalize()]
	body.finish()
	var at := body.global_position
	var ahead := -body.global_basis.z
	var side := ahead.cross(Vector3.UP)
	market.player.global_position = at + ahead * 1.5 + side * 0.9
	market.player.avatar.look_at(at + Vector3.UP * market.player.avatar.global_position.y)
	market.player.set_physics_process(false)
	camera.reparent(market)
	camera.make_current()
	look(at + ahead * 4.2 - side * 1.6 + Vector3.UP * 1.75, at + ahead * 0.4 + side * 0.3 + Vector3.UP * 1.05, 38)
	await frames(2)
	await shot("village_" + who)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		out = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	var what := args[2] if args.size() > 2 else "crowd"
	var extra := args[3] if args.size() > 3 else ""
	if what == "village":
		add_child(camera)
		await village(extra)
		get_tree().leave()
		return
	studio()
	match what:
		"crowd":
			var kinds := extra.split(",") if extra else PackedStringArray(["human"])
			var first := args[4].to_int() if args.size() > 4 else 1
			var trades := VillagerCasting.TRADES.keys()
			for i in 12:
				var v := place(VillagerCasting.varied(first + i, trades[i % trades.size()], kinds[i % kinds.size()]), Vector3((i % 6 - 2.5) * 1.15, 0, (i / 6) * -1.9 + 1.0), 0)
				pose(v, "idle", i * 0.2)
			look(Vector3(0, 2.2, -11), Vector3(0, 0.95, 0), 20)
			await shot("crowd")
			look(Vector3(0, 2.2, 11), Vector3(0, 0.95, 0), 20)
			await shot("crowd_back")
		"acts":  # <clip,clip> [species]: six per picture, each at four moments
			var clips: PackedStringArray = extra.split(",") if extra else PeopleKit.shared().clips["humanoid"].get_animation_list()
			var kin := args[4] if args.size() > 4 else "human"
			for page in range(0, clips.size(), 6):
				var cast: Array[Villager] = []
				for i in mini(6, clips.size() - page):
					for j in 4:
						var v := place(VillagerCasting.varied(70 + i, ["resident", "farmer", "merchant"][i % 3], kin), Vector3((i % 3 * 4.4 + j - 5.9) * 1.25, 0, i / 3 * 3.2), 28)
						var clip := clips[page + i]
						if VillagerRoutine.SETS.has(clip):
							var id: String = VillagerRoutine.SETS[clip]
							var it := MeshInstance3D.new()
							it.mesh = Villager.prop_mesh(id)
							it.position.z = -float(PeopleKit.shared().pieces["prop_" + id].ahead) * v.stature() / v.scale.x
							v.add_child(it)
						pose(v, clip, v.animation.get_animation(clip).length * (0.08 + j * 0.25))
						v._place_tool() if v._tool.visible else null
						cast.append(v)
				get_window().size = Vector2i(3600, 860)
				look(Vector3(0, 7.5, -20), Vector3(0, 0.55, 1.3), 11.5)
				await shot("acts_%s_%d" % [kin, page / 6])
				for v in cast:
					v.queue_free()
				await frames(1)
		"trades":
			var i := 0
			for id: String in VillagerCasting.TRADES:
				var v := place(VillagerCasting.varied(40 + i, id, extra if extra else "human"), Vector3((i % 5 - 2) * 1.5, 0, (i / 5) * -1.9 + 1.0), 25)
				pose(v, VillagerCasting.activity_for(id), 0.5)
				v._place_tool() if v._tool.visible else null
				i += 1
			look(Vector3(0, 2.2, -11), Vector3(0, 0.95, 0), 20)
			await shot("trades")
		"face":  # <head>: one face large, then blinking, then talking
			var r: VillagerRecipe
			if ResourceLoader.exists("res://npc/recipes/%s.tres" % extra):
				r = load("res://npc/recipes/%s.tres" % extra)
			else:
				r = VillagerCasting.varied(3, "resident", PeopleKit.shared().heads[extra].kin)
				r.head = extra
			var v := place(r, Vector3.ZERO, 20)
			v.play("idle")
			v.animate(0.1)
			var at := v.skeleton.global_transform * v.skeleton.get_bone_global_pose(v._bones.head).origin
			look(at + Vector3(0, 0.05, -3), at + Vector3(0, 0.05, 0), 12)
			await shot("face")
			v._blink = -0.07
			v._small_motions(0.0)
			await shot("face_blink")
			v.skeleton.set_bone_pose_rotation(v._bones.jaw, Quaternion(Vector3.RIGHT, -float(v._head.get("jaw_turn", 0.085))))
			await shot("face_talk")
		"portraits", "figures", "hands":
			var turns: PackedStringArray = args[4].split(",") if args.size() > 4 else PackedStringArray(["0", "35"])
			var zoom := float(args[5]) if args.size() > 5 else 1.0
			var who := extra.split(",")
			var whole := what == "figures"
			get_window().size = Vector2i(who.size() * (440 if whole else 480), 900 if whole else 540)
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL
			camera.size = (2.1 if whole else 0.50) / zoom
			look(Vector3(0, 1 if whole else 0, -5), Vector3(0, 1 if whole else 0, 0))
			var row: Array[Avatar] = []
			for i in who.size():
				var id := who[i].get_slice(":", 0)
				var wear := CharacterLook.of(id)
				for p: Dictionary in SpeciesLibrary.species(id).presets():
					if p.id == who[i].get_slice(":", 1):
						for c: String in p.values:
							wear.set_value(c, p.values[c])
				var a := Avatar.new()
				add_child(a)
				a.wear(wear)
				if a.figure().has_method("finish"):
					a.figure().finish()
				a.position = Vector3((who.size() / 2.0 - 0.5 - i) * (1.027 if whole else 0.445) / zoom, 0.0 if whole else -a.figure_height() * 0.93, 0)
				row.append(a)
			for t in turns:
				for a in row:
					a.rotation_degrees.y = float(t)
				await frames(8)
				if what == "hands":  # one after the other, close to the right hand
					camera.size = 0.34 / zoom
					get_window().size = Vector2i(600, 600)
					for i in row.size():
						var v: Villager = row[i].figure().villager if row[i].figure() is PlayerBody else null
						var skeleton: Skeleton3D = v.skeleton if v else row[i].figure().skeleton
						var at := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("middle_01_r")).origin
						look(at + Vector3(0, 0, -3), at)
						await shot("hand_%s_%d" % [t, i])
					continue
				await shot(what + "_" + t)
		"fallen":  # species,...: beaten, on their backs and on their faces, in long clothes
			var who := extra.split(",")
			get_window().size = Vector2i(1600, 900)
			for clip: String in ["fall_b", "fall_f"]:
				for i in who.size():
					var r := VillagerCasting.varied(30 + i, "traveller", who[i])
					if r.outfit.has("shirt"):
						r.outfit = PackedStringArray([["shirt", "jerkin", "skirt_short", "trousers", "boots", "belt", "cloak", "arms"], ["shirt", "coat", "coat_tail", "trousers", "boots", "shawl", "arms"], ["robe_top", "skirt_long", "sash", "arms", "shoes", "scarf"]][i % 3])
					if r.hair != "":
						r.hair = "long"
					var v := place(r, Vector3((i - who.size() * 0.5 + 0.5) * 1.9, 0, 0), 0)
					v.animation.add_animation_library("fight", load(PeopleKit.PATH + "combat/%s.res" % v._build.family))
					var id := "fight/" + Moves.clip_name("fists", clip, false)
					v.feet.grip = 0.0
					v.animation.play(id)
					v.animation.seek(v.animation.get_animation(id).length - 0.01, true)
					v.animation.pause()
					v._small_motions(0.0)
				look(Vector3(0, 4.2, -6.5), Vector3(0, 0.1, 0.2), 7.0 * who.size())
				await shot(clip)
				for c in get_children():
					if c is Villager:
						c.queue_free()
		"recipes":  # saved people, front and three-quarter: orren,nell,...
			var i := 0
			var names := extra.split(",")
			for id in names:
				var r: VillagerRecipe = load("res://npc/recipes/%s.tres" % id)
				pose(place(r, Vector3((names.size() * 0.5 - 0.5 - i) * 1.15, 0, 0), -18), "idle", 0.5 + i * 0.4)
				i += 1
			look(Vector3(0, 1.5, -9.0), Vector3(0, 0.92, 0), 22)
			await shot("recipes")
			look(Vector3(0, 1.75, -9.0), Vector3(0, 1.60, 0), 7.2)
			get_window().size = Vector2i(1600, 500)
			await shot("recipes_faces")
		"alive":  # <head,head>: standing for twelve seconds, a picture every second and a half
			var heads := extra.split(",")
			get_window().size = Vector2i(320 * heads.size(), 320)
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL
			camera.size = 0.75
			var cast: Array[Villager] = []
			for i in heads.size():
				var v := place(wearer(heads[i]), Vector3(((heads.size() - 1) * 0.5 - i) * 0.75, 0, 0), 15.0)
				v.play("idle")
				v.animate(0.01)
				var at := v.skeleton.global_transform * v.skeleton.get_bone_global_pose(v._bones.head).origin
				v.position.y += 1.6 - at.y
				cast.append(v)
			look(Vector3(0, 1.68, -5.0), Vector3(0, 1.68, 0))
			for k in 8:
				for f in 45:
					for v in cast:
						v.animate(1.0 / 30.0)
				await shot("alive_%d" % k)
		"eyes":  # <head,head>: plain, with a ring round the iris, and two colours
			for id in extra.split(","):
				for k in 3:
					var r := wearer(id)
					if k == 1:
						r.iris_ring = Color("c06a28")
					if k == 2:
						r.eye_right = PackedColorArray([r.colors[VillagerRecipe.Slot.EYES][0], Color("4f7288"), Color("101018")])
					var v := place(r, Vector3((1 - k) * 0.42, 0, 0), 0.0)
					pose(v, "idle", 0.3)
					var at := v.skeleton.global_transform * v.skeleton.get_bone_global_pose(v._bones.head).origin
					v.position += Vector3(v.position.x - at.x, 1.6 - at.y, 0)
				get_window().size = Vector2i(1500, 500)
				camera.projection = Camera3D.PROJECTION_ORTHOGONAL
				camera.size = 0.42
				look(Vector3(0, 1.67, -4.0), Vector3(0, 1.67, 0))
				await shot("eyes_" + id)
				for v in get_children():
					if v is Villager:
						v.queue_free()
				await frames(1)
		"undead":  # <species or recipe,...>: six stages, a row each
			var y := 0
			for id in extra.split(","):
				for k in 6:
					var r: VillagerRecipe
					if VillagerCasting.SPECIES.has(id):
						r = VillagerCasting.varied(7, "resident", id)
					else:
						r = (load("res://npc/recipes/%s.tres" % id) as VillagerRecipe).duplicate()
					r.decay = DecayProfile.STAGES[k].decay
					pose(place(r, Vector3((2.5 - k) * 0.8, 0, y * 8.0), -20), "idle", 0.5)
				var head := (PeopleKit.shape("builds", VillagerCasting.varied(7, "resident", id).build).joints as PackedVector3Array)[PeopleKit.shared().bones.find("head")].y if VillagerCasting.SPECIES.has(id) else 1.5
				look(Vector3(0, head, y * 8.0 - 6.0), Vector3(0, head - 0.02, y * 8.0), 13)
				get_window().size = Vector2i(1800, 560)
				await shot("undead_" + id)
				look(Vector3(0, 1.3, y * 8.0 - 7.0), Vector3(0, 0.95, y * 8.0), 19)
				get_window().size = Vector2i(1800, 900)
				await shot("undead_full_" + id)
				y += 1
		"lineup":  # one of every species: whole bodies in rows, then heads from three sides
			var kinds := VillagerCasting.SPECIES.keys()
			var trades := ["merchant", "smith", "fisher", "resident", "traveller", "farmer"]
			var rows := {}
			for i in kinds.size():
				var r := VillagerCasting.varied(21 + i, trades[i % 6], kinds[i])
				var body_row: int = i / 6
				var head_row: int = 10 + i / 3
				var v := place(r, Vector3((2.5 - i % 6) * 1.3, 0, 0), -18)
				pose(v, "idle", 0.4)
				rows.get_or_add(body_row, []).append(v)
				var top := v.skeleton.get_bone_global_rest(v.skeleton.find_bone("head")).origin.y
				for k in 3:
					var h := place(r, Vector3((1 - i % 3) * 2.4 + (1 - k) * 0.75, 1.7 - top, 0), [0, 45, 90][k])
					h.play("idle")
					rows.get_or_add(head_row, []).append(h)
			await frames(4)
			for row in rows:
				for other in rows:
					for v: Node3D in rows[other]:
						v.visible = other == row
				if row < 10:
					get_window().size = Vector2i(1800, 720)
					look(Vector3(0, 1.4, -11.0), Vector3(0, 1.22, 0), 15.5)
				else:
					get_window().size = Vector2i(1800, 340)
					look(Vector3(0, 1.85, -9.0), Vector3(0, 1.74, 0), 8.6)
				await frames(2)
				await shot("lineup_%02d" % row)
		"body":  # <species,...>: whole body front and back, then arms, hands and legs close up
			get_window().size = Vector2i(1800, 900)
			var y := 0
			for kin in extra.split(","):
				for k in 2:
					var r := VillagerCasting.varied(12 + k * 5, ["smith", "farmer"][k], kin)
					r.outfit = PackedStringArray(["shirt_rolled", "breeches", "shins", "arms"] if k else ["jerkin", "breeches", "shins", "arms", "shirt_rolled"])
					for turn in [0, 180]:
						pose(place(r, Vector3(1.8 - k * 2.4 - (1.2 if turn else 0.0), 0, y * 14.0), -20 + turn), "idle", 0.4)
				var tall: float = 0.5 * PeopleKit.shape("builds", VillagerCasting.varied(12, "smith", kin).build).size
				look(Vector3(0, tall * 2 + 0.2, y * 14.0 - 9.0), Vector3(0, tall * 1.75, y * 14.0), 14)
				await shot("body_" + kin)
				look(Vector3(1.8, tall * 2.4, y * 14.0 - 6.0), Vector3(1.8, tall * 2.35, y * 14.0), 9)
				await shot("body_arm_" + kin)
				y += 1
		"hair":  # <head,head> [scarf]: every hairstyle on each head, from the front, the side and behind
			var styles := ["cropped", "side_part", "swept_back", "long_loose", "bob", "bun", "braid", "twin_braids", "curls", "thin", "topknot", "crest"]
			for head_id in extra.split(","):
				for row in 3:
					var top := 0.0
					for i in styles.size():
						var r := wearer(head_id)
						r.hair = styles[i]
						r.beard = ""
						if args.size() > 4:
							r.outfit.append(args[4])
						var v := place(r, Vector3((5.5 - i) * 0.42, 0, 0), [38, 90, 160][row])
						v.play("idle")
						top = v.skeleton.get_bone_global_rest(v._bones.head).origin.y * v.scale.y
					get_window().size = Vector2i(2400, 300)
					camera.projection = Camera3D.PROJECTION_ORTHOGONAL
					camera.size = 0.64
					look(Vector3(0, top + 0.02, -6), Vector3(0, top + 0.02, 0), 20)
					await shot("hair_%s_%d" % [head_id, row])
					for c in get_children():
						if c is Villager:
							c.free()
		"shapes", "marks":
			var mode := args[4] if args.size() > 4 else ""
			for head_id in extra.split(","):
				var looks := []  # [shapes, marks, decay]
				var ids := PeopleKit.shape_ids(head_id) if what == "shapes" else PeopleKit.mark_ids(head_id)
				if mode == "":
					for id in ids:
						looks.append_array([[{id: -1.0}, {}, 0.0], [{id: 1.0}, {}, 0.0]] if what == "shapes" else [[{}, {id: 1.0}, 0.0]])
				else:
					var rng := RandomNumberGenerator.new()
					rng.seed = hash(head_id)
					for i in 12:
						var all := {}
						for id in ids:
							all[id] = rng.randf_range(-1.0, 1.0)
						looks.append([all, {}, DecayProfile.STAGES[i % 6].decay if mode == "decay" else 0.0])
				for row in range(0, looks.size(), 12):
					var cast: Array[Villager] = []
					for i in mini(12, looks.size() - row):
						var r := wearer(head_id)
						r.shapes.assign(looks[row + i][0])
						r.marks.assign(looks[row + i][1])
						r.decay = looks[row + i][2]
						var v := place(r, Vector3((5.5 - i) * 0.36, 0, 0), 30)
						v.play("idle")
						cast.append(v)
					var top := cast[0].skeleton.get_bone_global_rest(cast[0]._bones.head).origin.y * cast[0].scale.y
					get_window().size = Vector2i(2400, 320)
					camera.projection = Camera3D.PROJECTION_ORTHOGONAL
					camera.size = 0.58
					look(Vector3(0, top + 0.08, -6.0), Vector3(0, top + 0.08, 0))
					await shot("%s_%s%s_%d" % [what, head_id, mode, row / 12])
					for v in cast:
						v.queue_free()
					await frames(1)
				print(head_id, ": ", ", ".join(ids))
		"collars":  # <head,head> <piece+piece,...>: neck and shoulders from three sides
			var outfits := args[4].split(",")
			for head_id in extra.split(","):
				var top := 0.0
				for i in outfits.size() * 3:
					var r := wearer(head_id)
					if not OS.has_environment("HAIR"):
						r.hair = "cropped"
					r.beard = ""
					r.outfit = (outfits[i / 3] + "+arms").split("+")
					var v := place(r, Vector3((outfits.size() * 1.5 - 0.5 - i) * 0.62, 0, 0), [12.0, 38.0, 168.0][i % 3])
					v.play("idle")
					top = v.skeleton.get_bone_global_rest(v._bones.head).origin.y * v.scale.y
				get_window().size = Vector2i(620 * outfits.size() * 3 / 2, 300)
				camera.projection = Camera3D.PROJECTION_ORTHOGONAL
				camera.size = 0.60
				look(Vector3(0, top + 0.2, -6), Vector3(0, top - 0.08, 0), 20)
				await shot("collars_" + head_id)
				for c in get_children():
					if c is Villager:
						c.free()
		"wardrobe":
			var clip := args[5] if args.size() > 5 else "idle"
			var kins := {}
			for c in 400:
				for kin: String in VillagerCasting.SPECIES:
					var r := VillagerCasting.varied(c, "resident", kin)
					if not kins.has(r.build) and extra.split(",").has(r.build):
						kins[r.build] = r
			for build in extra.split(","):
				var outfits := args[4].split(",")
				var cast: Array[Villager] = []
				for i in outfits.size():
					for side in 3:
						var r: VillagerRecipe = kins[build].duplicate()
						r.outfit = outfits[i].split("+")
						r.outfit.append("arms")
						r.hat = ""
						if args.size() > 7:
							r.hair = args[7]
						r.colors[VillagerRecipe.Slot.TOP] = PackedColorArray([Color("c9b893"), Color("a8926a"), Color("8a6a3c")])
						var v := place(r, Vector3((outfits.size() * 1.5 - 0.5 - i * 3 - side) * 1.05, 0, 0), [12.0, 75.0, 170.0][side])
						pose(v, clip, float(args[6]) if args.size() > 6 else 0.4)
						cast.append(v)
				get_window().size = Vector2i(330 * 3 * outfits.size(), 640)
				camera.projection = Camera3D.PROJECTION_ORTHOGONAL
				camera.size = 2.05
				look(Vector3(0, 1.06, -4.0), Vector3(0, 0.98, 0))
				await shot("wardrobe_%s" % build)
				if clip == "idle":  # and the legs from behind, close
					camera.size = 0.72
					get_window().size = Vector2i(1500, 640)
					look(Vector3(cast[2].position.x, 0.4, -4.0), Vector3(cast[2].position.x, 0.36, 0))
					await shot("legs_%s" % build)
				for v in cast:
					v.queue_free()
				await frames(1)
		"feet":  # five kinds of body and Liora on steps and on a slope
			var kin := ["human", "dwarf", "wolf", "deer", "bear"]
			for y in 2:
				var at := Vector3(0, 0, y * 12.0)
				if y == 0:
					for k in 4:
						block(at + Vector3(0, -0.08 + 0.17 * k, 1.0 + 0.32 * k), Vector3(9, 0.17, 2.0))
				else:
					block(at + Vector3(0, -0.1, 0), Vector3(9, 0.2, 6), 22.0)
				for k in 6:
					var x := (2.5 - k) * 1.15
					var body: Node3D
					if k < 5:
						body = place(VillagerCasting.varied(5, "farmer", kin[k]), at + Vector3(x, 0, 0), 65)
						body.hold("")
					else:
						body = Avatar.new()
						add_child(body)
						body.position = at + Vector3(x, 0, 0)
						body.rotation_degrees.y = 65
					body.position.y = 0.175 if y == 0 else 0.02
					body.position.z += 0.16 if y == 0 else 0.0
					feet_people.append(body)
			for f in 40:
				await get_tree().physics_frame
				for body in feet_people:
					if body is Villager:
						body.animate(1.0 / 60.0, 0.0)
					else:
						body.animate(1.0 / 60.0, 0.0, false)
			for y in 2:
				look(Vector3(0.8, 1.2, y * 12.0 - 6.0), Vector3(0, 0.55, y * 12.0), 34)
				get_window().size = Vector2i(1800, 800)
				await shot("feet_%d" % y)
		"heads":
			var ids := extra.split(",")
			var y := 0
			for id in ids:
				var r := VillagerRecipe.new()
				for s in 60:
					for kin: String in VillagerCasting.SPECIES:
						var c := VillagerCasting.varied(s, "resident", kin)
						if c.head == id:
							r = c
				for k in 4:
					place(r, Vector3(-k * 0.52, 0, y * 6.0), [0, 40, 90, 180][k]).play("idle")
				var top := PeopleKit.shape("builds", r.build).joints[PeopleKit.shared().bones.find("head")].y as float
				look(Vector3(-0.78, top + 0.10, y * 6.0 - 4.4), Vector3(-0.78, top + 0.06, y * 6.0), 17)
				await shot("head_" + id)
				y += 1
	get_tree().leave()

## Somebody who could have this head, in plain clothes. HAIR=bun shows ears and nape.
func wearer(head_id: String) -> VillagerRecipe:
	for s in 200:
		for kin: String in VillagerCasting.SPECIES:
			var c := VillagerCasting.varied(s, "resident", kin)
			if c.head == head_id:
				c.outfit = PackedStringArray(["shirt", "trousers", "arms", "boots"])
				c.hat = ""
				if OS.has_environment("HAIR"):
					c.hair = OS.get_environment("HAIR")
				return c
	return VillagerRecipe.new()

var feet_people: Array[Node3D] = []

func block(at: Vector3, size: Vector3, slope := 0.0) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var show := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	show.mesh = mesh
	body.add_child(show)
	add_child(body)
	body.position = at
	body.rotation_degrees.x = -slope
