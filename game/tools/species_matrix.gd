# godot --headless --script tools/species_matrix.gd -- ../docs/species-matrix.md
# What each people can and can't do yet, read from the definitions and the models
# themselves, so that the page can't say more than the game does.
extends SceneTree


func _initialize() -> void:
	await process_frame
	var out := PackedStringArray(["# Species feature matrix", "",
		"Written by `game/tools/species_matrix.gd` from the species files and the models. Don't edit it by hand.", ""])
	var categories: Array = SpeciesLibrary.controls().categories.filter(func(c: Dictionary) -> bool: return not c.id in ["species", "ancestry", "presence", "identity", "voice"])
	out.append("| People | Playable | " + " | ".join(categories.map(func(c: Dictionary) -> String: return c.name)) + " | Ancestries shown | Starting looks | Undead skeleton |")
	out.append("|---|---|" + "---|".repeat(categories.size() + 3))
	for id in SpeciesLibrary.ids():
		var kind := SpeciesLibrary.species(id)
		var counts := {}
		var bones := "no"
		if not kind.models().is_empty():
			for c: Dictionary in kind.controls("kit").values():
				counts[c.category] = counts.get(c.category, 0) + 1
			var head := LookRecipe.from(CharacterLook.of(id)).head
			bones = "human skull" if PeopleKit.shape("heads", head).has("fits") else "its own"
		var shown := Array(kind.ancestries.keys()).filter(func(a: String) -> bool: return not kind.models().is_empty() and kind.shows_ancestry(a, "kit"))
		out.append("| %s | %s | %s | %s | %s | %s |" % [kind.title, ("yes, provisional" if kind.data.status == "provisional" else "yes") if kind.is_playable() else "no", " | ".join(categories.map(func(c: Dictionary) -> String: return str(counts.get(c.id, 0)))),
			", ".join(shown.map(func(a: String) -> String: return kind.ancestries[a].name)) if shown else "none", kind.presets().size(), bones])
	out.append_array(["", "Numbers are working controls. `tests/run.gd -- creator controls` moves every one of them on every people and fails if the body stays the same.", "", "## Not available yet, and why", ""])
	for id in SpeciesLibrary.ids():
		var kind := SpeciesLibrary.species(id)
		for m in kind.missing():
			out.append("- **%s:** %s" % [kind.title, m])
		for a: Dictionary in kind.data.get("ancestries", []):
			if a.get("status", "") != "approved":
				out.append("- **%s, %s ancestry:** a suggestion in the book, hidden until approved." % [kind.title, a.name])
			elif kind.models().is_empty() or not kind.shows_ancestry(a.id, "kit"):
				out.append("- **%s, %s ancestry:** %s" % [kind.title, a.name, a.get("needs", "The model can't show its mark yet (%s)." % a.about.trim_suffix("."))])
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string("\n".join(out) + "\n")
	file.close()
	quit()
