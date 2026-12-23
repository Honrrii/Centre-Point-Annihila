# godot --headless --script tools/run_tool.gd -- res://tools/armory_catalog.gd
# Writes docs/armory-catalog.md from the item records themselves: every weapon
# and shield with its numbers, its place in the world and where it can be got.
extends Node

const OUT := "../docs/armory-catalog.md"


func _ready() -> void:
	var rows := Arsenal.weapons()
	var t := PackedStringArray()
	t.append("# Armory catalog\n")
	t.append("Written by `game/tools/armory_catalog.gd` from `game/items/*.json`. Don't edit by hand; run the tool again.\n")
	t.append("%d weapons and shields: %d new, whose names, histories and origins are **proposed** until Honri approves them, and the four plain ones a journey starts with.\n" % [rows.size(), rows.filter(func(r: Dictionary) -> bool: return r.status == "proposed").size()])
	t.append("Damage, blows a second and shake are averages of the light chain, unskilled, on a sound weapon. Lasts is blows given or guarded before it breaks. Length and triangles are measured from the model.\n")
	var families: Array = Array(Moves.WEAPONS).slice(1) + ["shield"]
	for family: String in families:
		t.append("## %s\n" % ("Shield" if family == "shield" else Moves.LABELS[family]))
		var of := rows.filter(func(r: Dictionary) -> bool: return r.family == family)
		t.append("| Name | Id | From | Rarity | Asks for | Harm | Damage | Heavy | Blows/s | Reach m | Shake | Guard % | Lasts | Kg | Length m | Triangles | Worth | Mended by | Can be improved |")
		t.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
		for r: Dictionary in of:
			var f := Arsenal.figures(r.id)
			var needs: PackedStringArray = []
			for s: String in r.needs:
				needs.append("%s %d" % [Progress.SKILLS[StringName(s)][0], int(r.needs[s])])
			var mesh := WeaponArt.mesh(r.id)
			var tris: int = (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			var kind: String = "" if family == "shield" else Arsenal.KINDS[r.get("kind", Moves.HANDLING[family].kind)]
			t.append("| " + " | ".join([r.name, "`%s`" % r.id, r.origin, r.rarity, ", ".join(needs) if needs else "nothing", kind, _n(f, "damage", "%.0f"), _n(f, "heavy", "%.0f"), _n(f, "pace", "%.1f"),
				_n(f, "reach", "%.2f") if f.get("reach", 0.0) > 0.0 else "shoots" if f.has("reach") else "", _n(f, "shake", "%.0f"), _n(f, "guard", "%.0f"), str(int(r.wears)), "%.1f" % r.weight, "%.2f" % mesh.get_aabb().size.y, str(tris), str(int(r.value)),
				r.mend, "yes" if not r.has("no_upgrade") else "no"]) + " |")
		t.append("")
		for r: Dictionary in of:
			var gift: String = " " + Arsenal.GIFTS[r.gift] + "." if r.has("gift") else ""
			var why: String = " Not to be improved: %s." % r.no_upgrade if r.has("no_upgrade") else ""
			var got := "; ".join(Arsenal.sources(r.id)) if r.status == "proposed" else "every journey starts with one" + ("; " + "; ".join(Arsenal.sources(r.id)) if Arsenal.sources(r.id) else "")
			t.append("- **%s.** %s *Made of %s.*%s%s Found: %s." % [r.name, r.about, ", ".join(r.materials), gift, why, got])
		t.append("")
	var file := FileAccess.open(ProjectSettings.globalize_path("res://").path_join(OUT), FileAccess.WRITE)
	file.store_string("\n".join(t))
	file.close()
	print("wrote ", OUT)
	get_tree().quit()


func _n(f: Dictionary, key: String, how: String) -> String:
	return how % f[key] if f.has(key) else ""
