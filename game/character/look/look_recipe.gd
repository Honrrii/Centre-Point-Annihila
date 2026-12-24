## Turns a CharacterLook into the recipe a Villager is built from. The only place
## that knows which choice drives which piece, colour or proportion.
class_name LookRecipe
extends RefCounted

const S := VillagerRecipe.Slot


static func from(look: CharacterLook) -> VillagerRecipe:
	var kind := SpeciesLibrary.species(look.species)
	var r := VillagerRecipe.new()
	r.species = look.species
	r.seed = 11
	r.outfit = PackedStringArray(["arms"])
	var cloth := {}
	var undead := {}
	var paint := {}
	var controls := kind.controls("kit")
	for id: String in controls:
		var c: Dictionary = controls[id]
		var v: Variant = SpeciesDefinition.usable(c, look.value(id))
		if v == null:
			v = SpeciesDefinition.default_of(c)
		var drives: PackedStringArray = (c.drives as String).split(":")
		match drives[0]:
			"model": pass
			"frame": r.build = v
			"face": r.head = v
			"paint": r.face = v
			"stature": r.stature = stature(v, c.get("amount", 0.12))
			"physique": r.physique[drives[1]] = v
			"shape": r.shapes[drives[1]] = v
			"mark": r.marks[drives[1]] = v
			"decay": r.decay = v
			"ink": r.ink = _pick({ink = v}, "ink", Color(paint.get("coat", "#2a3a48") as String).darkened(0.12))
			"piece": r.set(drives[1], v)
			"color": paint[drives[1]] = v
			"cloth": cloth[drives[1]] = Color(v as String)
			"undead": undead[drives[1]] = Color(v as String)
			"wear":
				for o: Dictionary in c.options:
					if o.id == v:
						r.outfit.append_array(PackedStringArray(o.pieces))
			_: push_error("LookRecipe: nothing answers to '%s'" % c.drives)
	_clothes(r, cloth)
	if paint.has("skin"):
		_skin(r, paint)
		if paint.has("coat"):
			_scales(r, paint)
	else:
		_coat(r, paint)
		if PeopleKit.shape("heads", r.head).limbs == "sock":
			_socks(r)
	r.undead = _dead(undead)
	return r


## Only the proportions ("physique") or the face ("shape"), for a body that is
## not a Villager.
static func only(what: String, look: CharacterLook, model: String) -> Dictionary:
	var out := {}
	var controls := SpeciesLibrary.species(look.species).controls(model)
	for id: String in controls:
		if (controls[id].drives as String).begins_with(what + ":"):
			out[(controls[id].drives as String).get_slice(":", 1)] = look.value(id)
	return out


## Height as a share of the build's own.
static func stature(value: float, amount := 0.12) -> float:
	return 1.0 + amount * value


static func _clothes(r: VillagerRecipe, c: Dictionary) -> void:
	var trim: Color = c.trim
	r.colors[S.TOP] = PackedColorArray([c.top, c.top.lerp(trim, 0.45), trim])
	r.colors[S.OVER] = PackedColorArray([c.over, trim, c.top])
	r.colors[S.LEGS] = PackedColorArray([c.legs, c.legs.lerp(trim, 0.35), trim])
	r.colors[S.WRAP] = PackedColorArray([c.wrap, trim, c.top])
	r.colors[S.LEATHER] = PackedColorArray([c.leather, c.leather.lightened(0.15), Color("c9a878")])


static func _pick(from: Dictionary, id: String, otherwise: Color) -> Color:
	var v: Variant = from.get(id, "")
	return Color(v as String) if v is String and v != "" else otherwise


static func _skin(r: VillagerRecipe, p: Dictionary) -> void:
	var skin := Color(p.skin as String)
	var hair := Color(p.hair as String)
	r.colors[S.SKIN] = PackedColorArray([skin, _pick(p, "blush", VillagerCasting.blush(skin)), _pick(p, "brow", hair.darkened(0.25))])
	r.colors[S.HAIR] = PackedColorArray([hair, _pick(p, "hair_light", hair.lightened(0.28).lerp(Color("e8a860"), 0.25)), hair])
	_eyes(r, p)


static func _coat(r: VillagerRecipe, p: Dictionary) -> void:
	var c := PackedColorArray([Color(p.coat as String), Color(p.coat_light as String), Color(p.coat_mark as String)])
	for i in 2:  # room above for the light
		c[i].v = minf(c[i].v, [0.70, 0.84][i])
	r.colors[S.SKIN] = c
	r.colors[S.FUR] = PackedColorArray([c[0], c[0].lerp(c[1], 0.45), c[2]])
	r.colors[S.FUR_LIGHT] = PackedColorArray([c[1], c[1].lightened(0.25), c[0]])
	r.colors[S.EAR] = PackedColorArray([c[0], _pick(p, "ear_inner", c[0].lightened(0.1)), c[2]])
	r.colors[S.HORN] = PackedColorArray([_pick(p, "horn", Color("5a4a3c")), _pick(p, "horn_tip", Color("c8b894")), Color("2e2628")])
	_eyes(r, p)


## Stockings, and the backs of the ears, in the colour of the markings; so are the
## tufts and claws that grow on them.
static func _socks(r: VillagerRecipe) -> void:
	var black: Color = r.colors[S.SKIN][2]
	r.colors[S.HORN] = PackedColorArray([black, black.lightened(0.12), black.darkened(0.6)])
	var ear: PackedColorArray = r.colors[S.EAR]
	r.colors[S.EAR] = PackedColorArray([ear[0].lerp(black, 0.8), ear[1], black])


## Skin above and scales below: back, belly and pattern, then the fins.
static func _scales(r: VillagerRecipe, p: Dictionary) -> void:
	r.colors[S.FUR] = PackedColorArray([Color(p.coat as String), Color(p.coat_light as String), Color(p.coat_mark as String)])
	var fin := _pick(p, "horn", Color(p.coat as String))
	r.colors[S.HORN] = PackedColorArray([fin, _pick(p, "horn_tip", Color(p.coat_light as String)), fin.darkened(0.6)])


static func _eyes(r: VillagerRecipe, p: Dictionary) -> void:
	r.colors[S.EYES] = PackedColorArray([_pick(p, "eye_white", Color("e6dccf")), Color(p.eye as String), Color("101018")])
	if p.get("eye_other", ""):
		r.eye_right = PackedColorArray([r.colors[S.EYES][0], Color(p.eye_other as String), Color("101018")])
	if p.get("iris_ring", ""):
		r.iris_ring = Color(p.iris_ring as String)


static func _dead(c: Dictionary) -> DecayProfile:
	var d := DecayProfile.new()
	d.socket_light = c.get("socket_light", d.socket_light)
	d.flesh_tint = c.get("flesh_tint", d.flesh_tint)
	if c.has("bone"):
		var b: Color = c.bone
		d.bone = PackedColorArray([b, b.darkened(0.32).lerp(Color("94805e"), 0.3), b.darkened(0.78)])
	return d
