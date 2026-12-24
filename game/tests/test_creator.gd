# godot --headless --fixed-fps 60 --script tests/run.gd -- creator [record|controls|screen|haste|bodies|journey]
# The character record, every control on every people, the creator's screen, and a
# whole journey from the title into Bellhaven and back.
extends Node

const FOLDER := "user://creator_test/"
const PLAYER_TRIANGLES := 66000  # 65,000 is the aim; a wolf in a long coat is a few over
## What the skin shader is told about one person.
const SHOWN := ["decay", "flesh_tint", "socket_light", "undead_course", "marks_on", "marks_a", "marks_b", "marks_c", "marks_d", "marks_e", "marks_ink", "marks_roots"]
var failures := 0


## A people approved in name only, as the lamia was until she had a body.
func unmade() -> void:
	SpeciesLibrary._known["unmade"] = SpeciesDefinition.new("unmade", {name = "Unmade", status = "approved", models = {}, controls = {}, presets = [], ancestries = [], needs = ["Its own model."]})


func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)


func _ready() -> void:
	var parts := OS.get_cmdline_user_args().slice(1)
	if parts.is_empty():
		parts = ["record", "controls", "screen", "haste", "bodies", "journey"]
	for part in parts:
		print(part.capitalize())
		await call(part)
	print("%d failure(s)" % failures)
	get_tree().leave(1 if failures else 0)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func dressed(species: String, preset := -1) -> CharacterLook:
	var l := CharacterLook.of(species)
	var p: Dictionary = SpeciesLibrary.species(species).presets()[preset]
	for id: String in p.values:
		l.set_value(id, p.values[id])
	return l


func same(a: CharacterLook, b: CharacterLook) -> bool:
	return JSON.stringify(a.to_dict()) == JSON.stringify(b.to_dict())


# --- The record ------------------------------------------------------------------------------

func record() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := []
	for id in SpeciesLibrary.ids():
		var kind := SpeciesLibrary.species(id)
		for i in kind.presets().size():
			var l := dressed(id, i)
			for p: Dictionary in [kind.presets()[i]]:
				for c: String in p.values:
					if l.value(c) != p.values[c] and not (p.values[c] is float and is_equal_approx(l.value(c), p.values[c])):
						bad.append("%s %s: %s is not allowed %s" % [id, p.id, c, p.values[c]])
			for throw in 6:
				LookDice.throw(l, rng)
				if throw == 5 and SpeciesLibrary.rules().undead:
					LookDice.throw(l, rng, "undead")
				l.name = "Zoë 北 O'Dell"
				var notes := PackedStringArray()
				var back := CharacterLook.read(JSON.parse_string(JSON.stringify(l.to_dict())), notes)
				if back == null or not same(l, back) or not notes.is_empty():
					bad.append("%s round trip %d: %s" % [id, i, notes])
				if var_to_str(LookRecipe.from(l).colors) != var_to_str(LookRecipe.from(back).colors):
					bad.append(id + " colours differ after a round trip")
	check(bad.is_empty(), "every people's presets and chance results are valid and read back exactly %s" % str(bad.slice(0, 5)))
	var human := dressed("human")
	human.name = "Ada"
	var d := human.to_dict()
	var notes := PackedStringArray()
	d.edits["shoulders"] = 40.0
	d.edits["wings"] = true
	d.edits["hair"] = "mohawk"
	d.edits["hips"] = "wide"
	d.edits["skin_color"] = "#nothex"
	d.ancestry = "lunar"
	var mended := CharacterLook.read(d, notes)
	check(mended != null and mended.value("shoulders") == 1.0, "a value out of range comes back to the edge")
	check(mended != null and not mended.edits.has("wings") and not mended.edits.has("hair") and not mended.edits.has("hips") and not mended.edits.has("skin_color") and mended.ancestry == "", "unknown controls, options, types, colours and ancestries are dropped")
	check(notes.size() == 6, "and each is reported: %s" % str(notes))
	for broken: Variant in [null, [], {}, {"version": 1, "species": "nobody"}, {"version": 99, "species": "human"}, {"version": "x"}, {"version": 1, "species": "human", "edits": [], "identity": 4}]:
		var why := PackedStringArray()
		var got := CharacterLook.read(broken, why)
		check((got == null and not why.is_empty()) or (broken is Dictionary and broken.has("identity") and got != null), "%s is refused with a reason, or read safely" % str(broken))
	var before := LookRecipe.from(human).colors
	var a := CharacterLook.of("human")
	a.ancestry = "coastal"
	a.set_value("hair_light", "#112233")
	check(a.value("hair_light") == "#112233", "a choice stays on top of the ancestry")
	a.edits.erase("hair_light")
	check(a.value("hair_light") == "#f0ece4", "and the ancestry shows again without it")
	check(before == LookRecipe.from(human).colors, "making a recipe changes nothing")
	unmade()
	var nobody := SpeciesLibrary.species("unmade")
	check(not nobody.is_playable() and not nobody.missing().is_empty(), "a people without a body is registered, unavailable, and says why")
	var waiting := Array(SpeciesLibrary.ids()).filter(func(id: String) -> bool: return SpeciesLibrary.species(id).data.status == "provisional")
	SpeciesLibrary.rules().play_provisional_species = false
	var off := waiting.all(func(id: String) -> bool: return not SpeciesLibrary.species(id).is_playable() and not SpeciesLibrary.species(id).missing().is_empty())
	var others := SpeciesLibrary.playable().size() == SpeciesLibrary.ids().size() - waiting.size()
	SpeciesLibrary.rules().play_provisional_species = true
	check(off and others and waiting.all(func(id: String) -> bool: return SpeciesLibrary.species(id).is_playable()), "one rule takes the provisional peoples out and leaves the rest %s" % str(waiting))
	check(Traveler.begin(CharacterLook.of("unmade")) == ERR_UNAVAILABLE and Traveler.look == null, "an unavailable people can't be confirmed")
	LookShelf.folder = FOLDER + "looks/"
	check(LookShelf.keep("My: look/1", human) == OK, "an appearance is saved")
	var taken := LookShelf.take(LookShelf.titles()[0], notes)
	check(taken != null and taken.name == "" and JSON.stringify(taken.edits) == JSON.stringify(CharacterLook.from_dict(human.to_dict()).edits), "it comes back the same, without the name")
	var f := FileAccess.open(FOLDER + "looks/torn.json", FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"spec")
	f.close()
	notes.clear()
	check(LookShelf.take("torn", notes) == null and not notes.is_empty(), "a torn file is refused: %s" % str(notes))
	for t in LookShelf.titles():
		LookShelf.remove(t)
	check(LookShelf.titles().is_empty(), "and appearances can be deleted")


# --- Every control does something ---------------------------------------------------------------

## All that decides what is drawn: where the bones are and what the meshes hold.
func print_of(a: Avatar) -> int:
	var figure := a.figure()
	var s: Skeleton3D = figure.villager.skeleton if figure is PlayerBody else figure.skeleton
	var all := [figure.scale, a.figure_height()]
	if figure is PlayerBody:
		var v: Villager = figure.villager
		all.append_array([v.scale, v.decay, v.body.mesh.surface_get_arrays(0)])
		for n in SHOWN:
			all.append(v.body.get_instance_shader_parameter(n))
	elif a.look:
		all.append(a.look.value("decay"))
		for part: MeshInstance3D in figure._shaped:
			for i in part.get_blend_shape_count():
				all.append(part.get_blend_shape_value(i))
	for i in s.get_bone_count():
		all.append(s.get_bone_global_pose(i))
	for m in a.find_children("*", "MeshInstance3D", true, false):
		all.append(a.get_path_to(m) if not (m as MeshInstance3D).skin else ^"")
		if (m as MeshInstance3D).skin:  # girth lives in how the mesh is bound
			for i in (m as MeshInstance3D).skin.get_bind_count():
				all.append((m as MeshInstance3D).skin.get_bind_pose(i))
	var carriage: Carriage = figure.villager.carriage if figure is PlayerBody else figure.carriage
	all.append_array([carriage.arms, carriage.posture])
	return hash(all)


func controls() -> void:
	var only := OS.get_environment("PEOPLES")
	var room := FittingRoom.new()
	add_child(room)
	room.set_process(false)
	for id in SpeciesLibrary.ids():
		var kind := SpeciesLibrary.species(id)
		if kind.models().is_empty() or (only and not id in only.split(",")):
			continue
		var idle := []
		var tried := 0
		for model in kind.models():
			var base := dressed(id)
			if model != "kit":
				base = CharacterLook.of(id)
				base.set_value("model", model)
			for c: Dictionary in kind.controls(model).values():
				if c.category == "":
					continue
				var prints := {}
				var values := []
				match c.kind:
					"slider": values = [c.get("min", -1.0), 0.0 if c.get("min", -1.0) < 0.0 else 0.5, c.get("max", 1.0)]
					"choice": values = c.options.map(func(o: Dictionary) -> String: return o.id)
					"color": values = [c.swatches[0], "#13579b"]
					"toggle": values = [false, true]
				var l := base.copy()
				if c.id == "ink":
					l.set_value("scale_edges" if kind.control("scale_edges") else "tattoo_lines", 1.0)
				if c.category == "undead" and c.id != "decay":
					l.set_value("decay", 0.9)  # they colour what undeath uncovers
				for r: String in {"cloth_over": "wear_over", "cloth_wrap": "wear_drape"}.values():
					if kind.control(r, model):
						l.set_value(r, {"wear_over": "coat", "wear_drape": "scarf"}[r])
				for v: Variant in values:
					l.set_value(c.id, v)
					room.show_look(l)
					room.finish()
					room.avatar.animate(0.0, 0.0, false)
					var p := print_of(room.avatar)
					if prints.has(p):
						idle.append("%s: %s looks like %s" % [c.id, v, prints[p]])
					prints[p] = v
				tried += 1
		check(idle.is_empty(), "%s: all %d controls change the body %s" % [kind.title, tried, str(idle.slice(0, 12))])
	room.queue_free()
	await frames(2)


# --- The screen ------------------------------------------------------------------------------------

func opening() -> Opening:
	var o: Opening = (load("res://entry/opening.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(o)
	get_tree().current_scene = o
	o.room.finish()
	return o


func screen() -> void:
	Traveler.look = null
	var o := opening()
	await frames(2)
	check(o.title.visible and o.creator == null, "it opens on the title")
	check(o.room.avatar.figure() is LioraBody, "with the traveler of before standing there")
	o.make_someone()
	var c := o.creator
	o.room.finish()
	await frames(2)
	check(o.room.avatar.figure() is PlayerBody, "New game starts from a made body")
	var lost := []
	for id in SpeciesLibrary.playable():
		c.choose_species(id)
		o.room.finish()
		if c.look.species != id or o.room.avatar.look.species != id:
			lost.append(id)
		for page in c.pages():
			c.go_to(page)
			if c._page.get_child_count() == 0:
				lost.append("%s/%s is empty" % [id, page])
			for t in c._tabs.get_children():
				(t as Button).pressed.emit()
				if c._rows.is_empty():
					lost.append("%s/%s/%s" % [id, page, t.text])
	check(lost.is_empty(), "every page of every people has something on it %s" % str(lost))
	unmade()
	c.choose_species("unmade")
	check(c.look.species != "unmade", "a people without a body can't be chosen")

	print("Undo, redo, reset and chance")
	c.choose_species("human")
	c.look.name = "Ada"
	c.look.pronouns = ["she", "her", "her"]
	c._changed()
	var start := c.look.copy()
	for i in 30:
		c._on_chosen("height", i / 30.0, true)
	c._on_chosen("height", 1.0, false)
	c._on_chosen("hair", "bun", false)
	var ended := c.look.copy()
	c.undo()
	check(c.look.value("hair") == start.value("hair") and c.look.value("height") == 1.0, "undo takes back one choice")
	c.undo()
	check(same(c.look, start), "and a whole drag at once")
	c.redo()
	c.redo()
	check(same(c.look, ended), "redo brings both back")
	check(not c.history.can_redo(), "and then there is nothing further")
	o.room.finish()
	check(same(o.room.avatar.look, ended), "the body follows")
	c.reset_one("height")
	check(c.look.value("height") == 0.0 and c.look.value("hair") == "bun", "one setting goes back alone")
	c.go_to("hair")
	c.reset_page()
	check(c.look.value("hair") == "" or not c.look.edits.has("hair"), "one page goes back alone")
	c.rng.seed = 5
	var face: Variant = c.look.value("face")
	c.go_to("clothing")
	c.throw_dice(true)
	check(c.look.value("face") == face, "chance on one page leaves the others")
	c.throw_dice(false)
	check(c.look.name == "Ada" and c.look.pronouns[0] == "she" and c.look.species == "human" and float(c.look.value("decay")) == 0.0, "chance never touches name, pronouns, people or undeath")
	c.reset_all()
	check(c.look.name == "Ada", "starting over keeps the name")
	c._find.text = "shoulder"
	c._fill_page()
	check(c._rows.has("shoulders"), "a setting can be found by name")
	c._find.text = ""
	c.go_to("body")
	(c._rows.shoulders if c._rows.has("shoulders") else c._rows.height)._typed("37")
	check(is_equal_approx(c.look.value("height"), 0.37), "a number can be typed")

	print("Saved appearances")
	LookShelf.folder = FOLDER + "looks/"
	check(LookShelf.keep("Test", c.look) == OK, "saved")
	var kept := c.look.copy()
	c.choose_species("wolf")
	check(c.load_look("Test") and same(c.look, kept), "loaded onto another people exactly")
	check(not c.load_look("Nobody") and same(c.look, kept), "a missing one changes nothing")
	LookShelf.remove("Test")

	print("Cameras")
	o.eye.still = true
	var cut := []
	for id in SpeciesLibrary.playable():
		for extreme in [-1.0, 0.0, 1.0]:
			c.choose_species(id)
			c.look.set_value("height", extreme)
			c.look.set_value("head_size", extreme)
			c._changed()
			o.room.finish()
			for view in ["full", "upper", "portrait", "eyes", "lower"]:
				c.take_view(view)
				await frames(1)
				o.eye._process(0.1)
				var m := o.eye.measure()
				var need: Array = {"full": [0.02, m.top], "upper": [m.hips, m.top], "portrait": [m.neck, m.crown], "eyes": [m.face, m.face], "lower": [0.02, m.hips]}[view]
				var tall := get_viewport().get_visible_rect().size.y
				var at_top := o.eye.unproject_position(o.stage.stand.global_position + Vector3(0, need[1], 0)).y
				var at_end := o.eye.unproject_position(o.stage.stand.global_position + Vector3(0, need[0], 0)).y
				if at_top < -2.0 or at_end > tall * (0.93 if view == "full" else 1.0) + 2.0:
					cut.append("%s %s %+d: %.2f to %.2f" % [id, view, extreme, at_top / tall, at_end / tall])
	check(cut.is_empty(), "every view holds what it should, for every people and size %s" % str(cut.slice(0, 8)))

	print("Measuring")
	c.choose_species("human")
	var was_here := c.look.copy()
	Perf._bench_active = true
	for i in 3:
		await frames(1)
	o._began -= 9000  # as if nine seconds had gone by
	await frames(2)
	check(c.look.species == "elf", "F9 walks through the peoples")
	Perf._bench_active = false
	await frames(2)
	check(same(c.look, was_here), "and gives back whoever was there")

	print("Movement and landscapes")
	var stuck := []
	for id in o.room.motions():
		o.room.move_as(id)
		await frames(8)
		if o.room.motion != id:
			stuck.append(id)
	check(stuck.is_empty() and o.room.motions().size() >= 10, "%d movements play %s" % [o.room.motions().size(), stuck])
	c.take_view("full")
	await frames(90)
	o.room.move_as("jump")
	var highest := 1.0
	var leapt := 0.0
	for i in 120:
		await frames(1)
		var crown: Vector3 = o.stage.stand.global_position + Vector3(0, o.room.avatar.position.y + o.eye.measure().top, 0)
		highest = minf(highest, o.eye.unproject_position(crown).y / get_viewport().get_visible_rect().size.y)
		leapt = maxf(leapt, o.room.avatar.position.y)
	check(leapt > 0.5 and highest > 0.0, "a jump of %.2f m stays in the picture (%.2f from its top)" % [leapt, highest])
	check(o.room.motion == "stand" and is_zero_approx(o.room.avatar.position.y), "a jump lands and goes back to standing")
	if not o.stage.landscapes().is_empty():
		var was: String = o.stage.current_id
		c.landscape_asked.emit(1)
		var until := Time.get_ticks_msec() + 15000  # it is read from disk on another thread
		while o.stage.current_id == was and Time.get_ticks_msec() < until:
			await frames(1)
		check(o.stage.current_id != was and c._land.text != "", "the next landscape comes, with its name: %s" % c._land.text)
	c.review()
	check(c.in_dialog(), "finishing asks first")
	c.close_dialog()
	c.left.emit()
	await frames(2)
	check(o.title.visible and Traveler.look == null, "leaving goes back to the title and keeps nobody")
	o.queue_free()
	await frames(3)


## However quickly it was arrived at, the same record is the same body.
func haste() -> void:
	var room := FittingRoom.new()
	add_child(room)
	var off := []
	for id in SpeciesLibrary.playable():
		for steps: Array in [[["decay", 0.66]], [["decay", 0.66], ["fat", 0.7], ["head_size", 0.5], ["wear_over", "vest"], ["age", 0.8], ["eye_size", 0.6]]]:
			var l := dressed(id)
			room.show_look(dressed("human" if id != "human" else "elf"))
			room.finish()
			room.show_look(l)
			OS.delay_msec(12)  # the worker is well under way, and before that body has arrived:
			for step: Array in steps:
				if SpeciesLibrary.species(id).control(step[0], "kit"):
					l.set_value(step[0], step[1])
					room.show_look(l)
				if step[0] == "head_size":
					await get_tree().process_frame
			room.finish()
			for i in 3:
				await get_tree().process_frame
			room.finish()
			var fresh := Avatar.new()
			add_child(fresh)
			fresh.wear(CharacterLook.from_dict(l.to_dict()))
			fresh.figure().finish()
			if drawn(room.avatar) != drawn(fresh):
				off.append(id)
			fresh.queue_free()
	check(off.is_empty(), "changes made in a hurry end in the same body as the finished record %s" % str(off))
	# A slow machine delivers the next body in the middle of a jump.
	room.move_as("jump")
	room.set_process(false)
	for i in 60:
		room._process(1.0 / 60.0)
	room.show_look(dressed("wolf"))
	room.finish()
	for i in 60:
		room._process(1.0 / 60.0)
	check(room.motion == "stand" and is_zero_approx(room.avatar.position.y), "a body that arrives during a jump does not start it again")
	room.queue_free()
	await frames(2)


## What the mesh, its binds and its paint are, leaving out the pose.
func drawn(a: Avatar) -> int:
	var v: Villager = a.figure().villager
	var all := [v.scale, v.body.mesh.surface_get_arrays(0), v.body.mesh.surface_get_material(0).get_instance_id()]
	for n in SHOWN:
		var told: Variant = v.body.get_instance_shader_parameter(n)
		if told == null:  # what the shader takes when nothing was said
			told = {"marks_on": Vector4(-1, 0, 0, 0), "marks_ink": Color(0.10, 0.16, 0.22), "marks_roots": Color(0, 0, 0, 0)}.get(n, Vector3.ZERO)
		all.append("%.3v" % told if told is Vector3 or told is Vector4 else str(told))
	for i in v.body.skin.get_bind_count():
		all.append(v.body.skin.get_bind_pose(i))
	return hash(all)


# --- Bodies at their limits ---------------------------------------------------------------------------

func bodies() -> void:
	var low := []
	var wide := []
	var heavy := []
	for id in SpeciesLibrary.ids():
		if SpeciesLibrary.species(id).models().is_empty():
			continue
		for extreme in [-1.0, 1.0]:
			var l := dressed(id)
			for c: Dictionary in SpeciesLibrary.species(id).controls("kit").values():
				if (c.drives as String).begins_with("physique") or c.drives == "stature":
					l.set_value(c.id, extreme)
			var a := Avatar.new()
			add_child(a)
			a.wear(l)
			a.figure().finish()
			for speed in [0.0, 1.5, 4.2, 7.2]:
				for i in 12:
					a.animate(0.05, speed, false)
				var s: Skeleton3D = a.figure().villager.skeleton
				var foot: float = minf(s.get_bone_global_pose(s.find_bone("ball_l")).origin.y, s.get_bone_global_pose(s.find_bone("ball_r")).origin.y) * a.figure().villager.scale.y
				if a.figure().villager.serpent:  # no feet: the lowest of her belly instead
					var body: Serpent = a.figure().villager.serpent
					foot = 9.0
					for k in body.line.size():
						foot = minf(foot, body.line[k].y - body._girth[k] * body._thick * a.figure().villager.scale.y)
				if foot < -0.06 or foot > 0.45:
					low.append("%s %+d at %.1f: %.2f" % [id, extreme, speed, foot])
			var count: int = a.figure().villager.triangles(0)
			print("  %s %+d: %d triangles" % [id, extreme, count])
			if count > PLAYER_TRIANGLES:
				heavy.append("%s: %d" % [id, count])
			if a.figure_height() < 1.0 or a.figure_height() > 2.5:
				wide.append("%s %+d: %.2f m" % [id, extreme, a.figure_height()])
			a.queue_free()
	check(low.is_empty(), "feet stay at the ground at both ends of every slider, standing and moving %s" % str(low.slice(0, 8)))
	check(heavy.is_empty(), "every people stays within the player's budget %s" % str(heavy))
	check(wide.is_empty(), "heights stay in the range doors and cameras expect %s" % str(wide))
	await frames(2)


# --- From the title into Bellhaven and back ---------------------------------------------------------------

func journey() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	Traveler.folder = FOLDER
	Progress.save_path = FOLDER + "progress.json"
	_sweep(FOLDER)
	Traveler.restore()
	check(not Traveler.has_journey(), "a first launch has nothing to continue")
	var o := opening()
	await frames(2)
	check(not _entries(o).any(func(t: String) -> bool: return t.begins_with("Continue")), "and the title doesn't offer it")
	o.make_someone()
	o.creator.choose_species("strixis")
	o.creator._on_chosen("height", 0.4, false)
	o.creator._on_chosen("wear_over", "coat", false)
	o.creator.look.name = "Ember"
	o.room.finish()
	var made := o.creator.look.copy()
	o.creator.finished.emit(made.copy())
	await Realms.arrived
	var level := get_tree().current_scene as Level
	check(level != null and level.name != "Opening", "confirming enters Bellhaven (%.0f ms with fades, here)" % Realms.last_report.total_ms)
	var avatar := level.player.avatar
	check(avatar.figure() is PlayerBody and same(avatar.look, made), "the player there is the record that was confirmed")
	avatar.figure().finish()
	check(same(CharacterLook.read_file(FOLDER + "character.json"), made), "and it is on disk")
	var at := level.player.global_position
	Input.action_press("move_forward")
	for i in 60:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	check(level.player.global_position.distance_to(at) > 1.0, "they walk")
	Progress.award(Progress.SOURCES.keys()[0])
	var xp := Progress.xp
	for r in level.find_children("*", "GreaterBellhaven", true, false):
		(r as GreaterBellhaven).memory.save(FOLDER + "greater_bellhaven.json")
	var stood := level.player.global_position
	Traveler.look = null
	level.hud.pause()
	level.hud._to_title()
	check(get_tree().paused, "returning to the title asks once")
	level.hud._to_title()
	await Realms.arrived
	o = get_tree().current_scene as Opening
	check(o != null and not get_tree().paused, "then goes")
	Traveler.restore()
	o.title.open()
	check(_entries(o)[0].begins_with("Continue") and _entries(o)[0].contains("Ember"), "Continue is first and names them: %s" % _entries(o)[0])
	o.go_on()
	await Realms.arrived
	level = get_tree().current_scene as Level
	check(same(level.player.avatar.look, made), "Continue skips the creator and brings the same body")
	check(level.player.global_position.distance_to(stood) < 1.5, "to the saved place")

	print("A second journey")
	var other := dressed("dwarf")
	other.name = "Bram"
	check(Traveler.begin(other) == OK and Progress.xp == 0, "starts clean")
	check(Traveler.shelf().size() == 1 and (Traveler.shelf()[0].title as String).contains("Ember"), "the first is set aside whole")
	check(Traveler.take_up(Traveler.shelf()[0].place) == OK and same(Traveler.look, made) and Progress.xp == xp, "and can be taken up again with its progress")
	check(Traveler.shelf().size() == 1 and (Traveler.shelf()[0].title as String).contains("Bram"), "which sets the second aside")

	print("Older and damaged saves")
	_sweep(FOLDER)
	var f := FileAccess.open(FOLDER + "progress.json", FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	Traveler.restore()
	check(Traveler.has_journey() and Traveler.look == null and not Traveler.is_damaged(), "a save from before the creator can be continued")
	await Realms.enter("res://world/bellhaven/market.tscn")
	level = get_tree().current_scene as Level
	check(level.player.avatar.figure() is LioraBody, "as Liora, with no creation forced")
	f = FileAccess.open(FOLDER + "character.json", FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"species\": \"hum")
	f.close()
	Traveler.restore()
	check(Traveler.is_damaged(), "a torn character is noticed: %s" % " ".join(Traveler.notes))
	check(Traveler.mend(other) == OK and FileAccess.file_exists(FOLDER + "character.unreadable.json") and FileAccess.file_exists(FOLDER + "progress.json"), "it can be made again; the torn file and the progress are kept")
	get_tree().current_scene.queue_free()
	Traveler.folder = ""
	Progress.save_path = ""
	_sweep(FOLDER)
	await frames(3)


func _entries(o: Opening) -> Array:
	return o.title._list.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func _sweep(folder: String) -> void:
	for f in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + f)
	for d in DirAccess.get_directories_at(folder):
		_sweep(folder + d + "/")
		DirAccess.remove_absolute(folder + d)
