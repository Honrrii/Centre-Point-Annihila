# godot --headless --path game --script tools/run_tool.gd -- res://tools/bake_maps.gd [land ...]
# Draws the in-game map of each land from its own bank, one pixel to a metre:
# ground, water, woods, roads and roofs, as a surveyor's watercolour. Nothing on
# it is a secret: camps, treasure and finds are never drawn (ui/world_map.gd
# adds what the traveler has learned). Writes world/lands/<id>/map.webp.
extends Node

const HOME_BANK := "res://world/bellhaven/region/baked/region.res"
const PAPER := Color("e6d3a8")
const LOOKS := {  # low ground, high ground, woods, bare rock, sea
	"bellhaven": [Color("b9b878"), Color("d9c48e"), Color("6f8a55"), Color("a99a80"), Color("5e97a0")],
	"aster_quay": [Color("cdbf80"), Color("e0cd98"), Color("7f9258"), Color("c9b893"), Color("4f9fae")],
	"sylvaris": [Color("8fa868"), Color("a9b27a"), Color("53794a"), Color("8d9079"), Color("4b9a94")],
	"varkhul": [Color("7d6a64"), Color("9a7f70"), Color("6b5b58"), Color("5f5357"), Color("3f6c7c")],
}


func _ready() -> void:
	var ids := OS.get_cmdline_user_args().slice(1)
	for id: String in ids if not ids.is_empty() else PackedStringArray(LOOKS.keys()):
		var began := Time.get_ticks_msec()
		var bank: RegionBank = load(HOME_BANK if id == "bellhaven" else "res://world/lands/%s/land.res" % id)
		var picture := draw_land(bank, LOOKS[id])
		var path := "res://world/lands/%s/map.webp" % id
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		picture.save_webp(ProjectSettings.globalize_path(path), true, 0.86)
		print("%s: %d x %d, %d ms" % [path, picture.get_width(), picture.get_height(), Time.get_ticks_msec() - began])
	get_tree().quit()


func draw_land(bank: RegionBank, look: Array) -> Image:
	var w := bank.area.size.x
	var d := bank.area.size.y
	var out := Image.create(w, d, false, Image.FORMAT_RGB8)
	var h := bank.heights
	var row := w + 1
	var level := float(bank.plan.get("water", -0.45))
	var forest: Image = bank.habitat.forest
	var fresh: Image = bank.habitat.fresh
	var shore: Image = bank.habitat.shore
	var a := bank.cover_a.duplicate() as Image
	var b := bank.cover_b.duplicate() as Image
	for map: Image in [a, b]:
		if map.is_compressed():
			map.decompress()
	var grain := FastNoiseLite.new()
	grain.frequency = 0.02
	var fibre := FastNoiseLite.new()
	fibre.frequency = 0.35
	var fire: Array = bank.plan.get("lava", [])
	var village := bank.own_kit == ""
	for z in d:
		for x in w:
			var i := z * row + x
			var y := h[i]
			var gx := h[i + 1] - h[maxi(i - 1, z * row)]
			var gz := h[mini(i + row, h.size() - 1)] - h[maxi(i - row, x)]
			var steep := sqrt(gx * gx + gz * gz) * 0.5
			var wash := grain.get_noise_2d(x, z)
			var at := Vector2i(mini(x / 4, forest.get_width() - 1), mini(z / 4, forest.get_height() - 1))
			var colour: Color
			var far_out := _soft(shore, x / 4.0, z / 4.0)
			if y < level and far_out < 6.0:
				var out_ := maxf(-far_out, 0.0)
				colour = (look[4] as Color).lightened(clampf(0.34 - out_ * 0.012, 0.0, 0.34))
				for ring: float in [5.0, 12.0, 22.0]:  # the lines a map draws round a shore
					colour = colour.darkened(0.16 * maxf(0.0, 1.0 - absf(out_ - ring) * 0.9))
				colour = colour.lerp(PAPER, 0.12 + 0.05 * wash)
			else:
				colour = (look[0] as Color).lerp(look[1], clampf(y / 60.0 + wash * 0.3, 0.0, 1.0))
				colour = colour.lerp(PAPER, 0.24 + wash * 0.16)
				colour = colour.lerp(Color("efdcae"), clampf(1.0 - (y - level) / 2.6, 0.0, 1.0) * 0.7)
				var in_village := village and Rect2i(bank.core).has_point(Vector2i(x, z) + bank.area.position)
				var wood := 0.0 if in_village else _soft(forest, x / 4.0, z / 4.0)
				if wood > 0.25:  # a stipple of crowns
					var tree := Vector2(x, z) + Vector2(fibre.get_noise_2d(x * 0.2, z * 0.2), fibre.get_noise_2d(z * 0.2, x * 0.2)) * 6.0
					var cell := Vector2(fposmod(tree.x + (floorf(tree.y / 8.0) as int % 2) * 4.0, 8.0) - 4.0, fposmod(tree.y, 8.0) - 4.0)
					var crown := cell.length()
					colour = colour.lerp(look[2], 0.42 * clampf(wood * 1.4, 0.0, 1.0))
					if crown < 3.2:
						colour = colour.lerp((look[2] as Color).lightened(0.10) if cell.x + cell.y < -0.5 else (look[2] as Color).darkened(0.16), 0.75)
				colour = colour.lerp(look[3], clampf(steep * 1.5 - 0.75, 0.0, 0.85))
				var ten := fposmod(y, 10.0)
				if minf(ten, 10.0 - ten) < 0.5 * steep + 0.05 and steep < 1.1:
					colour = colour.darkened(0.10)
				var lit := clampf(1.0 - (gx * 0.5 + gz * 0.36) * 0.42, 0.56, 1.26)
				colour = Color(colour.r * lit, colour.g * lit, colour.b * lit)
				var ways := a.get_pixel(mini(x, a.get_width() - 1), mini(z, a.get_height() - 1))
				var paved := b.get_pixel(mini(x, b.get_width() - 1), mini(z, b.get_height() - 1)).r
				var road := maxf(ways.r, paved)
				if ways.g > 0.55:
					colour = colour.lerp(Color("c79a62"), (ways.g - 0.55) * 1.5)
				if road > 0.4:
					colour = colour.lerp(Color("f1e2bd"), clampf((road - 0.4) * 2.2, 0.0, 0.9))
				var wet := fresh.get_pixelv(at).r
				if wet < 8.0:
					wet = _soft(fresh, x / 4.0, z / 4.0)
					if wet < 0.4:
						colour = (look[4] as Color).lightened(0.12)
					elif wet < 1.8:
						colour = colour.darkened(0.28)
			var speck := 1.0 + fibre.get_noise_2d(x, z) * 0.05
			out.set_pixel(x, z, Color(colour.r * speck, colour.g * speck, colour.b * speck))
	for run: Dictionary in fire:
		for pen: Array in [[1.0, Color("7a2a18")], [-0.4, Color("f08a35")]]:
			for i in range(1, run.points.size()):
				var p := Vector2(run.points[i - 1][0], run.points[i - 1][2]) - Vector2(bank.area.position)
				var q := Vector2(run.points[i][0], run.points[i][2]) - Vector2(bank.area.position)
				_stroke(out, p, q, float(run.half) + float(pen[0]), pen[1])
	_roofs(bank, out)
	return out


func _soft(map: Image, u: float, v: float) -> float:
	u = clampf(u, 0.0, map.get_width() - 1.001)
	v = clampf(v, 0.0, map.get_height() - 1.001)
	var i := int(u)
	var j := int(v)
	return lerpf(lerpf(map.get_pixel(i, j).r, map.get_pixel(i + 1, j).r, u - i), lerpf(map.get_pixel(i, j + 1).r, map.get_pixel(i + 1, j + 1).r, u - i), v - j)


func _stroke(out: Image, p: Vector2, q: Vector2, half: float, colour: Color) -> void:
	var all := Rect2i(Vector2i.ZERO, out.get_size())
	var lo := Vector2i((p.min(q) - Vector2.ONE * (half + 1.0)).floor())
	var hi := Vector2i((p.max(q) + Vector2.ONE * (half + 1.0)).ceil())
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if all.has_point(Vector2i(x, z)) and Geometry2D.get_closest_point_to_segment(Vector2(x, z), p, q).distance_to(Vector2(x, z)) < half:
				out.set_pixel(x, z, colour)


func _roofs(bank: RegionBank, out: Image) -> void:
	var kit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bellhaven/region/region_kit.json"))
	if bank.own_kit:
		kit.merge(JSON.parse_string(FileAccess.get_file_as_string(bank.own_kit + "/kit.json")), true)
	var all := Rect2i(Vector2i.ZERO, out.get_size())
	var rows := bank.buildings.duplicate()
	if bank.own_kit == "":  # the old village is built elsewhere; its houses are all of a size
		kit["cottage"] = {"size": [6.6, 6.0, 7.4], "centre": [0, 0, 0]}
		for p: Array in Surroundings.BUILDINGS:
			rows.append(["cottage", Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])), Vector3(p[0], 0, p[2]))])
	for row: Array in rows:
		if row[0] == "aster_sea_arch":
			continue
		var info: Dictionary = kit[row[0]]
		var t: Transform3D = row[1]
		var back := t.affine_inverse()
		var middle := t * Vector3(info.centre[0], 0, info.centre[2])
		var half := Vector2(info.size[0], info.size[2]) * 0.5
		var reach := int(half.length()) + 3
		for z in range(int(middle.z) - reach, int(middle.z) + reach):
			for x in range(int(middle.x) - reach, int(middle.x) + reach):
				var pixel := Vector2i(x, z) - bank.area.position
				if not all.has_point(pixel):
					continue
				var p := back * Vector3(x + 0.5, middle.y, z + 0.5) - Vector3(info.centre[0], 0, info.centre[2])
				var gone := maxf(absf(p.x) - half.x, absf(p.z) - half.y)
				if gone < -0.9:
					out.set_pixel(pixel.x, pixel.y, Color("b5603f") if p.z > 0.0 else Color("93482f"))
				elif gone < 0.4:
					out.set_pixel(pixel.x, pixel.y, Color("4a2a20"))
