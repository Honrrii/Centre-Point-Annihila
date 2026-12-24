# godot --headless --script tools/import_people_kit.gd -- <folder with kit.json, kit.bin and layer_NN.png>
# Turns the output of pipeline/blender/characters/kit/pack.py into resources
# under assets/characters/people. Run `--editor --import` afterwards.
extends SceneTree

const OUT := PeopleKit.PATH
const GRID := 8  # layers across the sheet, which Godot imports as a texture array
var _bin: PackedByteArray

func _f(ref: Array) -> PackedFloat32Array:
	return _bin.slice(ref[0], ref[0] + int(ref[1]) * 4).to_float32_array()

func _i(ref: Array) -> PackedInt32Array:
	return _bin.slice(ref[0], ref[0] + int(ref[1]) * 4).to_int32_array()

func _v3(ref: Array) -> PackedVector3Array:
	return _bin.slice(ref[0], ref[0] + int(ref[1]) * 4).to_vector3_array()

func _shapes(lods: Array) -> Array:
	return lods.map(func(l): return [_v3(l[0]), _v3(l[1])])

func _init() -> void:
	var from := OS.get_cmdline_user_args()[0]
	_bin = FileAccess.get_file_as_bytes(from.path_join("kit.bin"))
	var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("kit.json")))
	for d in ["builds", "heads", "shapes"]:
		DirAccess.make_dir_recursive_absolute(OUT + d)
	var kit := PeopleKit.new()
	kit.bones = PackedStringArray(src.bones)
	kit.parents = PackedInt32Array(src.parents)
	kit.layers = PackedStringArray(src.layers)
	kit.eye = _shapes(src.eye)
	for id: String in src.pieces:
		var p: Dictionary = src.pieces[id]
		var q := {}
		for key in p:
			if key == "shape":
				q[key] = _shapes(p[key])
			elif key != "lods":
				q[key] = int(p[key]) if p[key] is float and key in ["layer", "slot", "two", "fine"] else p[key]
		q.lods = []
		for l: Dictionary in p.lods:
			var ao := _f(l.ao)
			var color := PackedColorArray()
			color.resize(int(l.n))
			for i in color.size():
				color[i] = Color(p.organic, p.metal, ao[i], (p.layer + 0.5) / PeopleKit.LAYERS)
			var uv := _bin.slice(l.uv[0], l.uv[0] + int(l.uv[1]) * 4).to_vector2_array()
			q.lods.append({n = int(l.n), index = _i(l.index), uv = uv, bones = _i(l.bones), weights = _f(l.weights), color = color})
		kit.pieces[id] = q
	for id: String in src.builds:
		var b: Dictionary = src.builds[id]
		kit.builds[id] = {family = b.family, height = b.height, head_scale = b.head_scale, size = b.size}
		var figure := {joints = _v3(b.joints), tips = _v3(b.tips), tail = _vec(b.tail),
			family = b.family, height = b.height, head_scale = b.head_scale, size = b.size}
		if b.has("serpent"):
			figure.serpent = {bones = int(b.serpent.bones), step = b.serpent.step, root = _vec(b.serpent.root), girth = PackedFloat32Array(b.serpent.girth)}
		if b.has("wings"):
			figure.wings = _vec(b.wings)
		_save_shape("builds", id, b, figure)
	for id: String in src.heads:
		var h: Dictionary = src.heads[id]
		kit.heads[id] = {kin = h.kin}
		var pivots := {}
		for k in h.pivots:
			pivots[k] = _vec(h.pivots[k])
		var data := {pivots = pivots}
		for k in h:
			if k == "tail_pieces":
				data[k] = {}
				for t in h[k]:
					data[k][t] = _shapes(h[k][t])
			elif k == "under":
				data[k] = {}
				for wrap in h[k]:
					data[k][wrap] = {}
					for t in h[k][wrap]:
						data[k][wrap][t] = _shapes(h[k][wrap][t])
			elif not k in ["pivots", "pieces"]:
				data[k] = h[k]
		_save_shape("heads", id, h, data)
	for kin: String in src.shapes:
		var all := {}
		for id: String in src.shapes[kin]:
			var one: Dictionary = src.shapes[kin][id]
			var pieces := {}
			for k: String in one.pieces:
				pieces[k] = one.pieces[k].map(func(l): return [_i(l[0]), _v3(l[1]), _v3(l[2])])
			all[id] = {pieces = pieces, eye = one.eye}
		var s := PeopleShape.new()
		s.data = all
		_check(ResourceSaver.save(s, OUT + "shapes/" + kin + ".res", ResourceSaver.FLAG_COMPRESS))
	for family: String in src.clips:
		kit.clips[family] = _library(src, family)
	_check(ResourceSaver.save(kit, OUT + "kit.res", ResourceSaver.FLAG_COMPRESS))
	_sheet(from, "layer", src.layers.size(), GRID, "people_paint.png")
	_sheet(from, "skin", 6, 2, "people_skin.webp")
	print("people kit: %d pieces, %d builds, %d heads" % [kit.pieces.size(), kit.builds.size(), kit.heads.size()])
	quit()

func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func _save_shape(kind: String, id: String, from: Dictionary, data: Dictionary) -> void:
	data.pieces = {}
	for k in from.pieces:
		data.pieces[k] = _shapes(from.pieces[k])
	var s := PeopleShape.new()
	s.data = data
	_check(ResourceSaver.save(s, OUT + kind + "/" + id + ".res", ResourceSaver.FLAG_COMPRESS))

## Rotation tracks for every bone that moves, and the hips' travel, relative to rest.
func _library(src: Dictionary, family: String) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var moving: Array = src.moving
	for id: String in src.clips[family]:
		var c: Dictionary = src.clips[family][id]
		var a := Animation.new()
		a.length = c.length
		a.loop_mode = Animation.LOOP_LINEAR if c.loop else Animation.LOOP_NONE
		var rot := _f(c.rot)
		var keys := int(c.keys)
		for j in moving.size():
			var first := Quaternion(rot[j * 4], rot[j * 4 + 1], rot[j * 4 + 2], rot[j * 4 + 3])
			var still := true
			for k in keys:
				var o := (k * moving.size() + j) * 4
				if Quaternion(rot[o], rot[o + 1], rot[o + 2], rot[o + 3]).angle_to(first) > 0.002:
					still = false
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, NodePath("Skeleton:" + src.bones[moving[j]]))
			for k in (1 if still else keys):
				var o := (k * moving.size() + j) * 4
				a.rotation_track_insert_key(t, minf(k * c.step, c.length), Quaternion(rot[o], rot[o + 1], rot[o + 2], rot[o + 3]).normalized())
		# Hips travel in the units of a figure of size 1; Villager scales it.
		var pos := _v3(c.pos)
		var t := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(t, NodePath("Skeleton:hips_travel"))
		for k in keys:
			a.position_track_insert_key(t, minf(k * c.step, c.length), pos[k])
		lib.add_animation(id, a)
	return lib

func _sheet(from: String, what: String, count: int, wide: int, to: String) -> void:
	var sheet: Image
	var side := 0
	for i in count:
		var im := Image.load_from_file(from.path_join("%s_%02d.png" % [what, i]))
		im.convert(Image.FORMAT_RGB8)
		if sheet == null:
			side = im.get_width()
			sheet = Image.create_empty(side * wide, side * int(ceilf(count / float(wide))), false, Image.FORMAT_RGB8)
			sheet.fill(Color(0.5, 0, 0))
		sheet.blit_rect(im, Rect2i(0, 0, side, side), Vector2i(i % wide, i / wide) * side)
	var path := ProjectSettings.globalize_path(OUT + to)
	_check(sheet.save_png(path) if to.ends_with("png") else sheet.save_webp(path, true, 0.93))
	var rows := int(ceilf(count / float(wide)))
	print("paint: ", count, " layers of ", side, " px, sheet rows ", rows)

func _check(err: Error) -> void:
	if err != OK:
		push_error("people kit: could not write (%s)" % error_string(err))
