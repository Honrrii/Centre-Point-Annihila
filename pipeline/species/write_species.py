#!/usr/bin/env python3
"""Writes the first species files of the character creator.

Run once from game/: python3 ../pipeline/species/write_species.py
The JSON files in game/character/species/ are the source afterwards and may be
edited by hand; run this again only to regenerate all of them from here.
"""
import json
import os

OUT = "character/species/"


def slider(name, category, group, drives, view="full", low="", high="", **more):
    return dict(name=name, category=category, group=group, kind="slider", drives=drives, view=view, low=low, high=high, **more)


def choice(name, category, group, drives, view="full", options=(), **more):
    return dict(name=name, category=category, group=group, kind="choice", drives=drives, view=view, options=list(options), **more)


def color(name, category, group, drives, view="full", swatches=(), **more):
    return dict(name=name, category=category, group=group, kind="color", drives=drives, view=view, swatches=list(swatches), **more)


def o(id, name, **more):
    return dict(id=id, name=name, **more)


CATEGORIES = [
    dict(id="species", name="Species", view="full"),
    dict(id="ancestry", name="Ancestry", view="upper"),
    dict(id="presence", name="Presence", view="full"),
    dict(id="face", name="Face", view="portrait"),
    dict(id="eyes", name="Eyes", view="eyes"),
    dict(id="body", name="Body", view="full"),
    dict(id="hair", name="Hair", view="portrait"),
    dict(id="surface", name="Surface", view="upper"),
    dict(id="undead", name="Undeath", view="upper"),
    dict(id="clothing", name="Clothing", view="full"),
    dict(id="voice", name="Voice", view="portrait"),
    dict(id="identity", name="Identity", view="upper"),
]

CLOTH = ["#b9ab8e", "#d9cdb4", "#a8926a", "#98958a", "#2f6a70", "#33506e", "#3f5238", "#4d5a3a", "#5a3f5e", "#7a2f34", "#8a5a2c", "#b5532f", "#c08a34", "#3f4a52", "#46424e", "#5a4a48"]
C = {}

# --- Body: see character/physique.gd -------------------------------------------------
C["model"] = choice("Figure", "", "", "model", options=[o("kit", "Made by you"), o("liora", "Liora")])
C["frame"] = choice("Frame", "body", "Build", "frame")
C["height"] = slider("Height", "body", "Build", "stature", low="Short", high="Tall")
for id, name, group, view, low, high in [
    ("fat", "Weight", "Build", "full", "Slender", "Heavy"), ("muscle", "Muscle", "Build", "full", "Slight", "Powerful"), ("posture", "Posture", "Build", "full", "Stooped", "Upright"),
    ("shoulders", "Shoulder width", "Torso", "upper", "Narrow", "Wide"), ("chest", "Chest", "Torso", "upper", "Shallow", "Deep"), ("waist", "Waist", "Torso", "upper", "Narrow", "Wide"),
    ("hips", "Hips", "Torso", "lower", "Narrow", "Wide"), ("torso_length", "Torso length", "Torso", "full", "Short", "Long"), ("neck_length", "Neck length", "Torso", "upper", "Short", "Long"),
    ("neck_size", "Neck thickness", "Torso", "upper", "Slim", "Thick"), ("head_size", "Head size", "Torso", "upper", "Small", "Large"),
    ("arm_length", "Arm length", "Arms", "upper", "Short", "Long"), ("arm_size", "Upper arms", "Arms", "upper", "Slim", "Thick"), ("forearm_size", "Forearms", "Arms", "upper", "Slim", "Thick"), ("hand_size", "Hands", "Arms", "upper", "Small", "Large"),
    ("leg_length", "Leg length", "Legs", "lower", "Short", "Long"), ("thigh_size", "Thighs", "Legs", "lower", "Slim", "Thick"), ("calf_size", "Calves", "Legs", "lower", "Slim", "Thick"), ("foot_size", "Feet", "Legs", "lower", "Small", "Large"),
    ("tail_length", "Tail length", "Tail", "back", "Short", "Long"), ("tail_size", "Tail thickness", "Tail", "back", "Slim", "Thick"),
]:
    C[id] = slider(name, "body", group, "physique:" + id, view, low, high)

C["wing_size"] = slider("Wing size", "body", "Wings", "physique:wing_size", "back", "Small", "Large")
C["wing_open"] = slider("Held open", "body", "Wings", "physique:wing_open", "back", "Folded", "Spread", min=0.0, max=1.0, percent=True)

# --- Face. A shape shows only when the model has it: see SpeciesDefinition._shapes ----
C["face"] = choice("Face", "face", "Face", "face", "portrait")
C["complexion"] = choice("Skin", "face", "Face", "paint", "portrait", [o("face_woman", "Smooth"), o("face_man", "Rugged"), o("face_elder", "Weathered")])
for id, name, group, low, high in [
    ("head_width", "Head width", "Head", "Narrow", "Wide"), ("head_length", "Head length", "Head", "Short", "Long"), ("forehead_height", "Forehead", "Head", "Low", "High"),
    ("brow_height", "Brow height", "Head", "Low", "High"), ("brow_depth", "Brow ridge", "Head", "Soft", "Heavy"),
    ("cheekbone_height", "Cheekbone height", "Cheeks", "Low", "High"), ("cheekbone_width", "Cheekbones", "Cheeks", "Narrow", "Wide"), ("cheek_fullness", "Cheeks", "Cheeks", "Hollow", "Full"),
    ("jaw_width", "Jaw width", "Jaw", "Narrow", "Wide"), ("chin_length", "Chin length", "Jaw", "Short", "Long"), ("chin_width", "Chin width", "Jaw", "Narrow", "Wide"), ("chin_forward", "Chin", "Jaw", "Set back", "Forward"),
    ("nose_bridge", "Bridge", "Nose", "Low", "High"), ("nose_width", "Width", "Nose", "Narrow", "Wide"), ("nose_length", "Length", "Nose", "Short", "Long"), ("nose_tip", "Tip", "Nose", "Down", "Up"),
    ("lip_thickness", "Lips", "Mouth", "Thin", "Full"), ("mouth_width", "Mouth width", "Mouth", "Narrow", "Wide"), ("mouth_height", "Mouth height", "Mouth", "Low", "High"),
    ("muzzle_length", "Muzzle length", "Muzzle", "Short", "Long"), ("muzzle_width", "Muzzle width", "Muzzle", "Narrow", "Wide"),
    ("beak_length", "Beak length", "Beak", "Short", "Long"), ("beak_curve", "Beak curve", "Beak", "Straight", "Hooked"),
    ("ear_size", "Ear size", "Ears", "Small", "Large"), ("ear_turn", "Ear angle", "Ears", "Back", "Forward"), ("ear_shape", "Ear tips", "Ears", "Blade", "Leaf"),
    ("horn_length", "Length", "Horns", "Short", "Long"), ("horn_spread", "Spread", "Horns", "Close", "Wide"), ("horn_thickness", "Thickness", "Horns", "Slim", "Thick"),
    ("head_height", "Head height", "Head", "Low", "High"), ("head_shape", "Head shape", "Head", "Round", "Square"), ("forehead_curve", "Forehead curve", "Head", "Flat", "Rounded"), ("temple_width", "Temples", "Head", "Narrow", "Wide"),
    ("jaw_angle", "Jaw angle", "Jaw", "Soft", "Square"), ("underbite", "Bite", "Jaw", "Upper teeth forward", "Lower teeth forward"),
    ("nose_hump", "Hump", "Nose", "Hollow", "Arched"), ("nose_forward", "Reach", "Nose", "Flat", "Forward"), ("nostril_width", "Nostrils", "Nose", "Narrow", "Wide"), ("mouth_corners", "Mouth corners", "Mouth", "Down", "Up"),
    ("muzzle_height", "Muzzle height", "Muzzle", "Shallow", "Deep"), ("nose_size", "Nose", "Muzzle", "Small", "Large"), ("whisker_pads", "Whisker pads", "Muzzle", "Flat", "Full"), ("whisker_length", "Whiskers", "Muzzle", "Short", "Long"),
    ("beak_width", "Beak width", "Beak", "Narrow", "Wide"), ("disc_size", "Facial disc", "Head", "Small", "Large"),
    ("horn_curve", "Curve", "Horns", "Straight", "Curled"), ("antler_branches", "Branches", "Horns", "Few", "Many"), ("lure_length", "Brow lure", "Head", "Short", "Long"),
    ("ruff", "Cheek ruff", "Head", "Close", "Full"), ("crest", "Crest", "Head", "Low", "High"), ("fin_size", "Fins", "Head", "Small", "Large"),
]:
    C[id] = slider(name, "face", group, "shape:" + id, "portrait", low, high)
for id, name, low, high in [("eye_size", "Eye size", "Small", "Large"), ("eye_spacing", "Spacing", "Close", "Wide"), ("eye_height", "Eye height", "Low", "High"), ("eye_depth", "Depth", "Deep", "Forward"), ("eye_tilt", "Tilt", "Down", "Up"), ("eye_open", "Opening", "Narrow", "Wide"), ("eyelid", "Eyelids", "Light", "Heavy"), ("brow_tilt", "Brow tilt", "Down", "Up")]:
    C[id] = slider(name, "eyes", "Shape", "shape:" + id, "eyes", low, high)

# --- Eyes, hair, surface --------------------------------------------------------------
C["eye_color"] = color("Iris", "eyes", "Colour", "color:eye", "eyes")
C["eye_other"] = color("Right eye", "eyes", "Colour", "color:eye_other", "eyes", ["#5a7a4a", "#4a3524", "#4f7288", "#7a6a3a", "#c9a03a", "#8a9aa0"], auto=True, auto_name="Same as the left")
C["iris_ring"] = color("Ring in the iris", "eyes", "Colour", "color:iris_ring", "eyes", ["#d8a840", "#d08a2a", "#dce6ea", "#6fb0a0", "#7a4a8a", "#2a2420"], auto=True, auto_name="None")
C["eye_white"] = color("Around the iris", "eyes", "Colour", "color:eye_white", "eyes", ["#e6dccf", "#d8c8a8", "#c8b8b0", "#8a8088", "#3a343c"])
C["hair"] = choice("Hairstyle", "hair", "Hair", "piece:hair", "portrait")
C["beard"] = choice("Facial hair", "hair", "Facial hair", "piece:beard", "portrait", [o("", "None"), o("moustache", "Moustache"), o("beard_short", "Short beard"), o("beard_full", "Full beard"), o("beard_braided", "Braided beard")])
C["hat"] = choice("On the head", "hair", "Headwear", "piece:hat", "portrait", [o("", "Nothing"), o("cap", "Cap"), o("straw", "Straw hat"), o("bonnet", "Bonnet"), o("headscarf", "Headscarf")])
C["hair_color"] = color("Hair", "hair", "Colour", "color:hair", "portrait")
C["hair_light"] = color("Highlights", "hair", "Colour", "color:hair_light", "portrait", ["#e8e4dc", "#c79a58", "#a86a40", "#7c3322", "#5a3f5e", "#33506e"], auto=True)
C["skin_color"] = color("Skin", "surface", "Colour", "color:skin", "upper")
C["blush"] = color("Lips and cheeks", "surface", "Colour", "color:blush", "portrait", ["#b8544a", "#9a4a48", "#c87868", "#7a3a3e", "#6a3f4a"], auto=True)
C["brow_color"] = color("Eyebrows", "hair", "Colour", "color:brow", "portrait", ["#2b1d1c", "#4a2c20", "#6e4226", "#9a6432", "#c9c4c0", "#e8e4dc"], auto=True)
C["coat_color"] = color("Main colour", "surface", "Colour", "color:coat", "upper")
C["coat_light"] = color("Throat and belly", "surface", "Colour", "color:coat_light", "upper")
C["coat_mark"] = color("Markings", "surface", "Colour", "color:coat_mark", "upper")
C["ear_inner"] = color("Inner ear", "surface", "Colour", "color:ear_inner", "portrait")
C["horn_color"] = color("Horns", "surface", "Horns", "color:horn", "portrait", ["#5a4a3c", "#6a4e38", "#3a3438", "#d8ccb0", "#9a8060", "#2e2628"])
C["horn_tip"] = color("Horn tips", "surface", "Horns", "color:horn_tip", "portrait", ["#c8b894", "#d8c8a4", "#b8a88c", "#4a3e36", "#1c181c"])

# --- Marks painted into the skin or coat: Villager.mark_ids() --------------------------
MARKS = {
    "person": [("freckles", "Freckles", "Marks"), ("moles", "Moles", "Marks"), ("birthmark", "Birthmark", "Marks"), ("age", "Years", "Marks"), ("stubble", "Stubble", "Marks"), ("constellation", "Constellations", "Marks"), ("minerals", "Mineral flecks", "Marks"),
               ("scar_brow", "Scar through the brow", "Scars"), ("scar_cheek", "Scar on the cheek", "Scars"), ("scar_lip", "Scar at the lip", "Scars"),
               ("tattoo_lines", "Lines", "Ink"), ("tattoo_brow", "Brow", "Ink"), ("tattoo_cheek", "Cheek", "Ink"), ("eye_paint", "Eye paint", "Ink")],
    "animal": [("stripes", "Stripes", "Marks"), ("spots", "Spots", "Marks"), ("scar_face", "Scar", "Marks"), ("age", "Years", "Marks")],
    "scales": [("scale_layers", "Layered scales", "Scales"), ("star_specks", "Star speckles", "Scales"), ("scale_edges", "Tinted edges", "Scales")],
}
MARKS["lamia"] = [("face_scales", "Scales on the face", "Scales")]
for id, name, group in MARKS["person"] + MARKS["animal"][:3] + MARKS["scales"] + MARKS["lamia"]:
    C[id] = slider(name, "surface", group, "mark:" + id, "portrait", "None", "Strong", min=0.0, max=1.0, percent=True)
C["ink"] = color("Ink", "surface", "Ink", "ink", "portrait", ["#2a3a48", "#1c1c20", "#5a2a2a", "#2f5a4a", "#5a3f6a", "#8a6a2a"])

# --- Undeath --------------------------------------------------------------------------
C["decay"] = slider("Undeath", "undead", "Undeath", "decay", "upper", "Living", "Bare bone", min=0.0, max=1.0, percent=True)
C["socket_light"] = color("Light in the eyes", "undead", "Undeath", "undead:socket_light", "eyes", ["#40f2d9", "#8fd0ff", "#ffb84a", "#b98aff", "#ff6a5a", "#d8ffe0"])
C["dead_flesh"] = color("Dead flesh", "undead", "Undeath", "undead:flesh_tint", "upper", ["#758580", "#8a8a78", "#6f7a8c", "#8a7078", "#5f6a5a"])
C["bone_color"] = color("Bone", "undead", "Undeath", "undead:bone", "upper", ["#cfc2a2", "#e6dfd0", "#a8916a", "#8a8078", "#5a4a40"])

# --- Clothes: every choice is a list of pieces cut to every build ---------------------
C["wear_top"] = choice("Shirt", "clothing", "Garments", "wear", "upper", [o("shirt", "Shirt", pieces=["shirt"]), o("rolled", "Rolled sleeves", pieces=["shirt_rolled"]), o("robe", "Robe", pieces=["robe_top"])])
C["wear_over"] = choice("Over it", "clothing", "Garments", "wear", "upper", [o("", "Nothing", pieces=[]), o("vest", "Vest", pieces=["vest"]), o("jerkin", "Jerkin", pieces=["jerkin"]), o("coat", "Short coat", pieces=["coat"]), o("long_coat", "Long coat", pieces=["coat", "coat_tail"]), o("apron", "Apron", pieces=["apron"])])
C["wear_legs"] = choice("Legs", "clothing", "Garments", "wear", "lower", [o("trousers", "Trousers", pieces=["trousers"]), o("breeches", "Breeches", pieces=["breeches", "shins"]), o("short_skirt", "Short skirt over trousers", pieces=["skirt_short", "trousers"]), o("long_skirt", "Long skirt", pieces=["skirt_long"])])
C["wear_feet"] = choice("Feet", "clothing", "Garments", "wear", "lower", [o("boots", "Boots", pieces=["boots"]), o("shoes", "Shoes", pieces=["shoes"])])
C["wear_waist"] = choice("Waist", "clothing", "Accessories", "wear", "upper", [o("belt", "Belt", pieces=["belt"]), o("buckle", "Buckled belt", pieces=["belt", "buckle"]), o("pouch", "Belt and pouch", pieces=["belt", "buckle", "pouch"]), o("sash", "Sash", pieces=["sash"]), o("", "Nothing", pieces=[])])
C["wear_drape"] = choice("Shoulders", "clothing", "Accessories", "wear", "upper", [o("", "Nothing", pieces=[]), o("scarf", "Scarf", pieces=["scarf"]), o("shawl", "Shawl", pieces=["shawl"]), o("cloak", "Cloak", pieces=["cloak"]), o("collar", "Collar", pieces=["collar"])])
C["wear_wrists"] = choice("Wrists", "clothing", "Accessories", "wear", "upper", [o("", "Bare", pieces=[]), o("bracers", "Bracers", pieces=["bracers"])])
C["wear_bag"] = choice("Bag", "clothing", "Accessories", "wear", "upper", [o("pack", "Travel pack", pieces=[]), o("satchel", "Satchel", pieces=["strap", "satchel"]), o("", "None", pieces=[])])
for id, name, drives, first in [("cloth_top", "Shirt", "top", 0), ("cloth_over", "Outer layer", "over", 4), ("cloth_legs", "Legs", "legs", 15), ("cloth_wrap", "Scarf, sash and cloak", "wrap", 11)]:
    C[id] = color(name, "clothing", "Colours", "cloth:" + drives, "full", CLOTH, default=CLOTH[first])
C["cloth_trim"] = color("Trim", "clothing", "Colours", "cloth:trim", "full", ["#c9a45a", "#b08a4a", "#d8c8a0", "#a8703c", "#98958a", "#46424e"])
C["leather"] = color("Leather", "clothing", "Colours", "cloth:leather", "full", ["#6a4630", "#4e362c", "#7a5636", "#3e3234", "#8a6a4a"])

BODY = ["frame", "height", "fat", "muscle", "posture", "shoulders", "chest", "waist", "hips", "torso_length", "neck_length", "neck_size", "head_size", "arm_length", "arm_size", "forearm_size", "hand_size", "leg_length", "thigh_size", "calf_size", "foot_size"]
C["tail_end"] = choice("End of the tail", "body", "Tail", "wear", "back", [o("", "Plain", pieces=[]), o("leaf", "Frond", pieces=["tail_leaf"]), o("fan", "Plumed ring", pieces=["tail_fan"]), o("fluke", "Fluke", pieces=["tail_fluke"])])
CLOTHES = [c for c in C if C[c]["category"] == "clothing"]
SETS = {
    "body": BODY,
    "tail": ["tail_length", "tail_size"],
    "person": ["face", "complexion", "eye_color", "eye_other", "iris_ring", "eye_white", "hair", "beard", "hat", "hair_color", "hair_light", "brow_color", "skin_color", "blush", "ink"] + [m[0] for m in MARKS["person"]],
    "animal": ["face", "eye_color", "eye_other", "iris_ring", "eye_white", "coat_color", "coat_light", "coat_mark"] + [m[0] for m in MARKS["animal"]],
    "ears": ["ear_inner"],
    "scales": ["ink"] + [m[0] for m in MARKS["scales"]],
    "horns": ["horn_color", "horn_tip"],
    "serpent": ["tail_length", "tail_size", "tail_end", "coat_color", "coat_light", "coat_mark", "horn_color", "horn_tip", "face_scales"],
    "wings": ["wing_size", "wing_open", "coat_color", "coat_light", "coat_mark", "horn_color", "horn_tip"],
    "clothing": CLOTHES,
    "undead": ["decay", "socket_light", "dead_flesh", "bone_color"],
}

HAIR = {"cropped": "Cropped", "side_part": "Side part", "swept_back": "Swept back", "long_loose": "Long and loose", "bob": "Bob", "bun": "Bun", "braid": "Braid", "twin_braids": "Twin braids", "curls": "Curls", "thin": "Thinning", "topknot": "Topknot", "crest": "Crest", "windswept": "Windswept", "feathers": "Feathered"}
ALL_HAIR = [o("", "Shaved")] + [o(k, v) for k, v in HAIR.items()]


def three(species, masc, fem, andro, **more):
    """The three starting looks. Every one of them can be changed in any way afterwards."""
    return [
        dict(id="feminine", name="Feminine", values=fem),
        dict(id="masculine", name="Masculine", values=masc),
        dict(id="androgynous", name="Androgynous", values=andro),
    ]


def anc(id, name, about, values=None, status="approved", needs=""):
    d = dict(id=id, name=name, about=about, status=status, values=values or {})
    if needs:
        d["needs"] = needs
    return d


def person(name, about, anatomy, frames, faces, skin, hair, eyes, presets, ancestries, defaults=None, models=None, **more):
    controls = {
        "frame": dict(options=frames), "face": dict(options=faces), "hair": dict(options=ALL_HAIR),
        "skin_color": dict(swatches=skin), "hair_color": dict(swatches=hair), "eye_color": dict(swatches=eyes),
    }
    for k, v in (defaults or {}).items():
        controls.setdefault(k, {})["default"] = v
    m = {"kit": dict(sets=["body", "person", "clothing", "undead"])}
    if models:
        m["kit"]["add"] = ["model"]
        m.update(models)
    return dict(name=name, status="approved", about=about, anatomy=anatomy, models=m, controls=controls, presets=presets, ancestries=ancestries, **more)


def animal(name, about, anatomy, frames, faces, coats, inner, eyes, presets, ancestries, sets=(), horn=None, defaults=None, **more):
    controls = {
        "frame": dict(options=frames), "face": dict(options=faces),
        "coat_color": dict(swatches=[c[0] for c in coats]), "coat_light": dict(swatches=[c[1] for c in coats]), "coat_mark": dict(swatches=[c[2] for c in coats]),
        "ear_inner": dict(swatches=[inner, "#c89a88", "#8a5a50", "#5a3a3a"]), "eye_color": dict(swatches=eyes),
    }
    if horn:
        controls["horn_color"] = dict(default=horn[0])
        controls["horn_tip"] = dict(default=horn[1])
    for k, v in (defaults or {}).items():
        controls.setdefault(k, {})["default"] = v
    controls["wear_feet"] = dict(options=[])  # paws, hooves and talons go bare
    return dict(name=name, status="approved", about=about, anatomy=anatomy, models={"kit": dict(sets=["body", "animal", "clothing", "undead"] + list(sets))}, controls=controls, presets=presets, ancestries=ancestries, **more)


H = lambda *c: ["#" + x for x in c]


def coats(*rows):
    return [H(*r) for r in rows]


def looks(face_f, face_m, face_a, frames=("", "", ""), rows=None, shape=({}, {}, {})):
    """Presets for a people whose bodies come in one or two frames."""
    out = []
    for (id, name), face, frame, extra, row in zip([("feminine", "Feminine"), ("masculine", "Masculine"), ("androgynous", "Androgynous")], [face_f, face_m, face_a], frames, shape, rows or [None] * 3):
        v = dict(face=face, **extra)
        if frame:
            v["frame"] = frame
        if row:
            v.update(coat_color=row[0], coat_light=row[1], coat_mark=row[2])
        out.append(dict(id=id, name=name, values=v))
    return out


# LioraBody.shape_ids()
LIORA_SHAPES = """head_width head_length head_height head_shape forehead_height forehead_curve temple_width cheekbone_height cheekbone_width cheek_fullness jaw_width jaw_angle chin_length chin_width chin_forward underbite
    eye_size eye_open eye_spacing eye_height eye_depth eye_tilt eyelid brow_height brow_depth brow_tilt
    nose_bridge nose_hump nose_width nose_length nose_forward nose_tip nostril_width lip_thickness mouth_width mouth_height mouth_corners ear_size ear_turn""".split()
F = dict(hips=0.35, waist=-0.25, shoulders=-0.2, neck_size=-0.2)
M = dict(shoulders=0.35, chest=0.3, neck_size=0.25)
S = {}
S["human"] = person(
    "Human", "Found in every district of Bellhaven, in every trade.",
    ["Hands and feet like most furniture was made for", "The widest spread of hair, beards and builds"],
    [o("woman", "Curved, light"), o("woman_full", "Curved, full"), o("man", "Straight, lean"), o("man_broad", "Straight, broad"), o("man_stout", "Straight, heavy"), o("slender", "Long, curved"), o("slender_man", "Long, straight"), o("elder", "Weathered, lean"), o("elder_woman", "Weathered, small")],
    [o("f_soft", "Soft"), o("f_keen", "Keen"), o("f_calm", "Calm"), o("f_warm", "Warm"), o("f_strong", "Strong"), o("m_open", "Open"), o("m_keen", "Sharp"), o("m_broad", "Broad"), o("m_calm", "Steady"), o("m_round", "Round"), o("f_old", "Lined, gentle"), o("f_old2", "Lined, wry"), o("m_old", "Lined, stern"), o("m_old2", "Lined, kind")],
    H("d9a583", "e8bd9c", "c08a64", "9a6644", "74482f", "563323", "f0cdb2", "3f2519"), H("5a3524", "2b1d1c", "4a2c20", "6e4226", "9a6432", "c79a58", "7c3322", "c9c4c0", "e8e4dc"), H("5a7a4a", "4a3524", "4f7288", "7a6a3a", "3a2a20", "8a9aa0"),
    [
        dict(id="liora", name="Liora", about="The traveler who has walked Bellhaven until now.", values=dict(model="liora")),
        dict(id="feminine", name="Feminine", values=dict(frame="woman", face="f_warm", complexion="face_woman", hair="braid", hair_color="#4a2c20", skin_color="#c08a64")),
        dict(id="masculine", name="Masculine", values=dict(frame="man", face="m_calm", complexion="face_man", hair="swept_back", beard="beard_short", hair_color="#2b1d1c", skin_color="#9a6644")),
        dict(id="androgynous", name="Androgynous", values=dict(frame="woman", face="f_keen", complexion="face_woman", hair="side_part", hair_color="#7c3322", hips=-0.4, shoulders=0.15, chest=-0.5)),
    ],
    [
        anc("coastal", "Coastal", "Salt-white streaks in the hair.", dict(hair_light="#f0ece4")),
        anc("highland", "Highland", "Dense freckles.", dict(freckles=0.9)),
        anc("desert", "Desert", "Gold-flecked irises.", dict(iris_ring="#d8a840")),
        anc("northern", "Northern", "Pale rims to the irises.", dict(iris_ring="#dce6ea")),
    ],
    models={"liora": dict(name="Liora", shapes=LIORA_SHAPES, sets=["undead"], add=["model"] + [b for b in BODY if b != "frame"], remove=["socket_light", "dead_flesh", "bone_color"])},
)
S["elf"] = person(
    "Elf", "Long in limb and feature, and at home in Bellhaven's gardens, workshops and halls.",
    ["Long, upswept ears that move with attention", "Long limbs and a tall skull"],
    [o("slender", "Long, curved"), o("slender_man", "Long, straight"), o("woman", "Curved, light"), o("woman_full", "Curved, full"), o("man", "Straight, lean"), o("man_broad", "Straight, broad")],
    [o("elf_f", "Clear"), o("elf_f2", "Grave"), o("elf_m", "Fine"), o("elf_m2", "Hawkish")],
    H("d8a987", "ecc7a8", "b98560", "8a5a40", "c9b0a8", "5a3a2c", "e8d8d0"), H("8c3a22", "e0cfa6", "3a2430", "c9c4c4", "5a3a24", "1c1719"), H("5f8f56", "b08a3a", "6f86b0", "8a5f8f", "8fb0a8"),
    three("elf", dict(frame="slender_man", face="elf_m", hair="swept_back", hair_color="#e0cfa6"), dict(frame="slender", face="elf_f", hair="long_loose", hair_color="#8c3a22"), dict(frame="slender", face="elf_m2", hair="topknot", hair_color="#3a2430", hips=-0.4, chest=-0.5, shoulders=0.25)),
    [
        anc("high", "High", "Upswept ears.", dict(ear_turn=0.8)), anc("woodland", "Woodland", "Leaf-shaped ear tips.", dict(ear_shape=0.9)),
        anc("dark", "Dark", "Smoky whites to the eyes.", dict(eye_white="#4a444e")), anc("frost", "Frost", "Pale lash tips.", dict(brow_color="#e8eef0")),
        anc("desert", "Desert", "Amber rings round the irises.", dict(iris_ring="#d08a2a")), anc("astral", "Astral", "Freckles like constellations.", dict(constellation=0.9)),
    ],
    defaults=dict(complexion="face_woman"),
)
S["dwarf"] = person(
    "Dwarf", "Broad, grounded and as likely to keep a flower stall as a forge.",
    ["Short, strong limbs on a deep ribcage", "Broad hands and feet", "Beards are worn by anyone who likes one"],
    [o("dwarf_woman", "Curved"), o("dwarf", "Broad")],
    [o("dwarf_f", "Bright"), o("dwarf_f2", "Firm"), o("dwarf_m", "Craggy"), o("dwarf_m2", "Genial")],
    H("c98c66", "e2ae8a", "a06a48", "744a34", "563323"), H("a8481e", "5a3020", "c08a44", "2e2220", "a8a2a0", "e8e4dc"), H("4f7288", "4a3524", "6a7a3a", "7a5a30"),
    three("dwarf", dict(frame="dwarf", face="dwarf_m", complexion="face_man", hair="swept_back", beard="beard_braided"), dict(frame="dwarf_woman", face="dwarf_f", complexion="face_woman", hair="twin_braids"), dict(frame="dwarf_woman", face="dwarf_m2", complexion="face_man", hair="topknot", beard="beard_short", hips=-0.3, shoulders=0.3)),
    [
        anc("deepstone", "Deepstone", "Mineral flecks in the skin.", dict(minerals=0.9)), anc("volcanic", "Volcanic", "Warm undertones.", dict(skin_color="#b8683e")),
        anc("surface", "Surface", "Mottled freckles.", dict(freckles=0.8)), anc("frost", "Frost", "Silver brows.", dict(brow_color="#d8dce0")),
    ],
)
W = "A suggestion in the project book, waiting for approval."
wolf = coats(("66727e", "ddd2ba", "323a46"), ("8a8078", "e4dccc", "3a3230"), ("3a3a42", "8a8684", "18181e"), ("a88a66", "e8dcc4", "4a3628"), ("c4c0ba", "eeeae2", "77757a"))
lynx = coats(("a5805a", "e8dcc4", "3a2820"), ("8a8480", "e0d8ca", "2a2628"), ("b8b2ac", "ece6dc", "4a4648"), ("6e5a4c", "cdbda4", "241c1c"))
otter = coats(("6a4632", "c4b6a4", "3a2620"), ("83604a", "d8c8ac", "46302a"), ("4a3630", "a8988a", "221a1a"), ("7a5a3e", "dccaa8", "3e2a20"))
bear = coats(("6a4630", "b08c62", "35221a"), ("3e302a", "a07a52", "1c1514"), ("96714a", "cfae7c", "543a28"), ("7a6a60", "bfae98", "3a302c"))
deer = coats(("b08258", "eadcc0", "4a3226"), ("8a4a2c", "d8b48c", "3a2018"), ("a39a8c", "ccc4b8", "7a6a60"), ("76604c", "d8c8ac", "32261e"))
cattle = coats(("a0562a", "d0a070", "6a3018"), ("a38a62", "ccc0a0", "8a6440"), ("3a2c28", "7a6454", "1c1514"), ("8a4422", "c08858", "2c1c18"))
strix = coats(("8a6644", "dcc8a4", "3e2a20"), ("a39e94", "ccc8c0", "7a6a5e"), ("6e6a70", "c8c4c0", "2e2a32"), ("a37b4b", "ccbca0", "5a3a24"))
dragon = coats(("3e6480", "a8b4a8", "1e2e46"), ("8a3e2c", "d0a478", "3e1a1a"), ("4e6a48", "b8b488", "26342a"), ("7a6a58", "cdbb94", "3a2e2a"), ("4a4454", "a098a0", "201c28"), ("a8925a", "d8c89a", "4a3a20"), ("a39c8e", "ccc6ba", "6a6058"))
water = coats(("4a7480", "ccd2c0", "20384a"), ("5a7a4e", "d4cea4", "2a4438"), ("8a7a4c", "e0d4a8", "4a3c26"), ("6a5a78", "ccbcc0", "322a46"))
S["lynx"] = animal("Lynx Beastfolk", "Quiet-footed and expressive about the ears.", ["Feline skull, muzzle and whisker pads", "Tall tufted ears and cheek ruffs", "Paws, claws and a short tail"],
    [o("lithe", "Lithe"), o("lean", "Rangy")], [o("lynx", "Even"), o("lynx_b", "Broad"), o("lynx_c", "Fine")], lynx, "#a8504a", H("b8c04a", "8fae4a", "d0a83a", "8fb0a8"),
    looks("lynx_c", "lynx_b", "lynx", ("lithe", "lean", "lithe"), [lynx[0], lynx[1], lynx[2]], (F, M, dict(shoulders=0.2, hips=-0.3))),
    [anc("sunplain", "Sunplain", "Golden rosettes. " + W, status="proposed"), anc("rainwood", "Rainwood", "Dark stripes. " + W, status="proposed"), anc("snowpeak", "Snowpeak", "Pale ear tufts. " + W, status="proposed")], sets=["tail", "ears"])
S["otter"] = animal("Otter Beastfolk", "Often seen by the water, and in every other part of town.", ["Broad muzzle, whisker pads, small round ears", "A long torso and short limbs", "A strong, tapering tail"],
    [o("sleek", "Sleek")], [o("otter", "Even"), o("otter_b", "Broad"), o("otter_c", "Fine")], otter, "#8a5a50", H("3a2418", "4a3020", "2a1c18", "6a5030"),
    looks("otter_c", "otter_b", "otter", rows=[otter[1], otter[0], otter[2]], shape=(F, M, {})), [], sets=["tail", "ears"])
S["wolf"] = animal("Wolf Beastfolk", "Bakers, scholars, travelers. Long in the muzzle, not in the temper.", ["Canine skull and long muzzle", "Upright ears and a heavy neck of fur", "Paws, claws and a full tail"],
    [o("lean", "Rangy"), o("lithe", "Lithe")], [o("wolf", "Even"), o("wolf_b", "Broad"), o("wolf_c", "Fine")], wolf, "#9a6a64", H("c89a3a", "8fae4a", "6f98a8", "8a5a30"),
    looks("wolf_c", "wolf_b", "wolf", ("lithe", "lean", "lean"), [wolf[1], wolf[0], wolf[4]], (F, M, {})),
    [anc("pinewood", "Pinewood", "A dark saddle. " + W, status="proposed"), anc("steppe", "Steppe", "Tawny limbs. " + W, status="proposed"), anc("polar", "Polar", "Pale guard hairs. " + W, status="proposed")], sets=["tail", "ears"])
S["bear"] = animal("Bear Beastfolk", "A great deal of person, and often the gentlest in the room.", ["Broad skull, rounded ears", "Thick limbs under heavy fur", "Large hands"],
    [o("bear", "Great")], [o("bear", "Even"), o("bear_b", "Broad"), o("bear_c", "Fine")], bear, "#7a5a48", H("6a4424", "4a2c18", "2e1e16", "8a6a34"),
    looks("bear_c", "bear_b", "bear", rows=[bear[2], bear[0], bear[1]], shape=(F, M, {})), [], sets=["ears"])
S["deer"] = animal("Red Deer Beastfolk", "Tall by the antlers. Antlers belong to anyone who has them.", ["Cervine skull, large eyes, mobile ears", "Antlers", "Hooves and a short tail"],
    [o("graceful", "Graceful")], [o("deer", "Even"), o("deer_b", "Broad"), o("deer_c", "Fine")], deer, "#c89a88", H("3a2418", "5a3a20", "2e2420", "7a5a34"),
    looks("deer_c", "deer_b", "deer", rows=[deer[0], deer[1], deer[2]], shape=(F, M, {})),
    [anc("glen", "Glen", "A cream throat. " + W, dict(coat_light="#f4ead2"), status="proposed"), anc("heath", "Heath", "A russet mantle. " + W, status="proposed"), anc("snowwood", "Snowwood", "A pale winter coat. " + W, dict(coat_color="#cdbfae"), status="proposed")], sets=["tail", "ears", "horns"], horn=H("6a4e38", "d8c8a4"))
S["highland"] = animal("Highland Cattle Beastfolk", "Warm, unhurried and hard to miss.", ["Broad bovine muzzle under a long fringe", "Wide horns", "Hooves and a tasselled tail"],
    [o("ox", "Great")], [o("highland", "Even"), o("highland_b", "Broad"), o("highland_c", "Fine")], cattle, "#b87868", H("4a3020", "3a2418", "6a4a2a"),
    looks("highland_c", "highland_b", "highland", rows=[cattle[1], cattle[0], cattle[2]], shape=(F, M, {})),
    [anc("moor", "Moor", "A dark fringe. " + W, status="proposed"), anc("island", "Island", "Cream locks. " + W, status="proposed"), anc("fell", "Fell", "Smoky horn tips. " + W, dict(horn_tip="#4a444a"), status="proposed")], sets=["tail", "ears", "horns"], horn=H("d8ccb0", "4a3e36"))
S["strixis"] = animal("Strixis", "Owl-headed and watchful. Their feathers do not carry them through the air.", ["Owl skull, facial discs and a hooked beak", "Feathered limbs and grasping hands", "Talons and tail feathers"],
    [o("plumed", "Plumed")], [o("strixis", "Even"), o("strixis_b", "Broad"), o("strixis_c", "Fine")], strix, "#c8a070", H("d89a2a", "c8b43a", "3a2418", "c8582a"),
    looks("strixis_c", "strixis_b", "strixis", rows=[strix[1], strix[0], strix[2]], shape=(F, M, {})), [], sets=["tail"])
S["dragonborn"] = animal("Dragonborn", "Scaled, horned and entirely ordinary neighbours.", ["Draconic skull and jaw", "Horns, scales and claws", "A long, heavy tail", "No wings and no breath: neither is decided yet"],
    [o("scaled", "Scaled")], [o("dragonborn", "Even"), o("dragonborn_b", "Broad"), o("dragonborn_c", "Fine")], dragon, "#7a4a5a", H("e0a83a", "c8582a", "8fc06a", "8fb0c8"),
    looks("dragonborn_c", "dragonborn_b", "dragonborn", rows=[dragon[2], dragon[1], dragon[0]], shape=(F, M, {})),
    [anc("ancient", "Ancient", "Layered scales.", dict(scale_layers=0.9)), anc("elemental", "Elemental", "Tinted scale edges.", dict(scale_edges=0.9, ink="#c8582a")), anc("celestial", "Celestial", "Speckles like stars.", dict(star_specks=0.9)), anc("abyssal", "Abyssal", "Dark iridescence.", needs="An iridescent scale material.")], sets=["tail", "horns", "scales"], horn=H("3a3438", "b8a88c"))
S["aquatic"] = animal("Aquatic people", "Shore-dwellers of Bellhaven's lake. Their own name for themselves is still to be decided.", ["Fins at head and limb", "Webbed hands and feet", "A finned tail"],
    [o("finned", "Finned")], [o("aquatic", "Even"), o("aquatic_b", "Broad"), o("aquatic_c", "Fine")], water, "#3e6a9a", H("d0b84a", "c8783a", "8fb0a8", "3a3a40"),
    looks("aquatic_c", "aquatic_b", "aquatic", rows=[water[0], water[1], water[2]], shape=(F, M, {})),
    [anc("estuary", "Estuary", "Speckled fins. A provisional name, waiting for approval.", status="proposed")], sets=["tail"])
snake = coats(("3e7a5a", "d8c48c", "1c3c3e"), ("5a8088", "d0cfb4", "2a4450"), ("3e6a4c", "c8a860", "5a2a2a"), ("b0823c", "e4d4a4", "4e3420"), ("b8b0a0", "ece4d2", "7a6a58"), ("44424e", "b0a088", "1c1a22"), ("7a4a6a", "dcc4b4", "3a2238"))
S["lamia"] = person(
    "Lamia", "Human above, serpent below, and never in a hurry to stand up, having never sat down.",
    ["A serpent's body in place of legs, longer than most rooms are wide", "Glides, coils and climbs stairs on her belly", "Slit pupils, and scales at the brow and cheeks"],
    [o("lamia", "Curved"), o("lamia_man", "Straight")],
    [o("lamia_f", "Fine"), o("lamia_f2", "Strong"), o("lamia_f3", "Keen"), o("lamia_m", "Grave"), o("lamia_m2", "Hawkish")],
    H("d9a583", "c08a64", "9a6644", "e8d0c0", "74482f", "a8b0a0", "563323"), H("2b1d1c", "4a2c20", "7c3322", "2a3a3a", "c79a58", "e8e4dc"), H("d8b03a", "b8c04a", "8fb0a8", "d0702a", "7ab07a"),
    [
        dict(id="feminine", name="Feminine", values=dict(frame="lamia", face="lamia_f", hair="braid", skin_color="#c08a64", coat_color=snake[0][0], coat_light=snake[0][1], coat_mark=snake[0][2], tail_end="leaf", horn_color="#2f7a5a", horn_tip="#b8c878")),
        dict(id="masculine", name="Masculine", values=dict(frame="lamia_man", face="lamia_m", complexion="face_man", hair="swept_back", skin_color="#9a6644", coat_color=snake[2][0], coat_light=snake[2][1], coat_mark=snake[2][2], tail_end="fan", horn_color="#7a2f34", horn_tip="#e0b060")),
        dict(id="androgynous", name="Androgynous", values=dict(frame="lamia", face="lamia_f3", hair="long_loose", hair_color="#2a3a3a", skin_color="#e8d0c0", hips=-0.3, shoulders=0.2, chest=-0.5, coat_color=snake[1][0], coat_light=snake[1][1], coat_mark=snake[1][2], tail_end="fluke", horn_color="#3a6070", horn_tip="#c0d8d0")),
    ],
    [],
    defaults=dict(face_scales=0.8),
)
S["lamia"]["models"]["kit"]["sets"].append("serpent")
S["lamia"]["models"]["kit"]["remove"] = ["thigh_size", "calf_size", "foot_size", "minerals"]
S["lamia"]["controls"].update(
    coat_color=dict(name="Scales", swatches=[c[0] for c in snake]), coat_light=dict(name="Belly plates", swatches=[c[1] for c in snake]), coat_mark=dict(name="Pattern", swatches=[c[2] for c in snake]),
    horn_color=dict(name="Fins", group="Tail", view="back", swatches=H("2f7a5a", "7a2f34", "3a6070", "8a5a2c", "5a3f6a", "3a3438")), horn_tip=dict(name="Edge of the fins", group="Tail", view="back", swatches=H("b8c878", "e0b060", "c0d8d0", "e8dcc0", "c87868")),
    ink=dict(name="Ink and face scales", auto=True, auto_name="As the scales"),
    leg_length=dict(name="How high she stands", group="Tail", low="Low", high="High"), hips=dict(view="full"),
    # cut for a body without legs: see SERPENT in game/npc/people/villager.gd
    wear_legs=dict(name="Below the belt", options=[o("tabard", "Tabard", pieces=["tabard"]), o("plates", "Tabard and hip plates", pieces=["tabard", "hip_plates"]), o("short_skirt", "Short skirt", pieces=["skirt_short"]), o("long_skirt", "Long skirt", pieces=["skirt_long"]), o("", "Nothing", pieces=[])]),
    wear_feet=dict(name="On the tail", view="back", options=[o("rings", "Rings", pieces=["tail_rings"]), o("", "Nothing", pieces=[])]),
    cloth_legs=dict(name="Tabard or skirt"),
)

plates = coats(("b4562a", "e6b48c", "6a2a1a"), ("3e4a70", "b0a49c", "22263c"), ("8aa68c", "e6d8b0", "54705e"), ("8a6a44", "d8c09a", "46321f"), ("5a3a46", "c8a8a0", "2e1c26"), ("9a9486", "dcd4c4", "5a564e"))
S["pangolin"] = animal("Pangolin folk", "Wrapped in scales like roof tiles, soft-spoken, and thorough with maps and books.", ["A long narrow snout under a hood of lapped scales", "Scales of horn on arms, legs and back", "A great tail that rests on the ground", "Flat soles and long claws"],
    [o("shingled", "Slim"), o("shingled_man", "Broad")], [o("pangolin", "Even"), o("pangolin_b", "Broad"), o("pangolin_c", "Fine")], plates, "#7a5a48", H("7aa040", "c8862a", "8a6ab0", "5a3a22", "6f98a8"),
    looks("pangolin_c", "pangolin_b", "pangolin", ("shingled", "shingled_man", "shingled"), [plates[0], plates[1], plates[2]], (dict(waist=-0.15), dict(shoulders=0.3), dict(hips=-0.3, shoulders=0.2, chest=-0.4))),
    [], sets=["tail"])
bright = coats(("6a9a34", "e8dcb0", "35561e"), ("8a7a30", "e0cc94", "4c4a1c"), ("2a9a98", "a8dcc4", "27408a"), ("a8702c", "ecd4a0", "5a2c1a"), ("5a7a6a", "d0d4b8", "2a4038"), ("7a4a7a", "dcc4cc", "38204a"))
S["frog"] = animal("Frog folk", "At ease on wet stone and in long silences, with a smile that is mostly the shape of the mouth.", ["A broad flat head with the eyes on top", "Bare wet skin, spotted or striped", "Four fingers with round pads", "Long webbed feet"],
    [o("leaper", "Slim"), o("leaper_man", "Stout")], [o("frog", "Even"), o("frog_b", "Broad"), o("frog_c", "Fine")], bright, "#7a5a48", H("d8a82a", "d0702a", "b8c04a", "c04a2a", "8fb0a8"),
    looks("frog_c", "frog_b", "frog", ("leaper", "leaper_man", "leaper"), [bright[0], bright[1], bright[2]], (dict(waist=-0.15), dict(chest=0.25), dict(hips=-0.3, shoulders=0.15, chest=-0.4))),
    [])
russet = coats(("b4481a", "efe0c6", "221a1a"), ("c07c34", "f2e4c8", "4a2a1a"), ("6c6c78", "e4ded2", "26242c"), ("54403c", "cdb89c", "1a1618"), ("d6cec2", "f2eee6", "8c857c"))
S["fox"] = animal("Fox folk", "Light on their feet, long in the ear, and rarely the last to hear anything.", ["A narrow wedge of a muzzle and tall black-backed ears", "A white throat and cheeks", "Black stockings to the elbow and the knee", "A brush of a tail with a pale tip"],
    [o("lithe", "Lithe"), o("lean", "Rangy")], [o("fox", "Even"), o("fox_b", "Long"), o("fox_c", "Neat")], russet, "#c8aca0", H("7fa03a", "d08a2a", "8f78b8", "8fb0a8", "6a4424"),
    looks("fox_c", "fox_b", "fox", ("lithe", "lean", "lithe"), [russet[0], russet[1], russet[2]], (dict(F, eye_color="#7fa03a"), dict(M, eye_color="#d08a2a"), dict(eye_color="#8f78b8", shoulders=0.15, hips=-0.3))),
    [], sets=["tail", "ears"])
S["fox"]["controls"]["tail_size"] = dict(name="Fullness of the tail")
# Fire-winged people. Wings are how they look: nobody flies, and nothing falls slower.
plumes = coats(("a81e14", "f0962c", "4a0e10"), ("2e2c34", "dc9430", "141218"), ("d6cab8", "2fb8c4", "7c6c5c"), ("7a2a5a", "f0a860", "321028"), ("b8641c", "f4d070", "4a2410"), ("33506e", "a8d8dc", "16222e"))
S["ember"] = person(
    "Fire-winged folk", "Wings the colours of a banked fire, folded with care in doorways. They are worn, not flown.",
    ["A pair of feathered wings that fold along the back", "Feathers behind the ears and down the forearms", "Hair that ends in another colour", "Flecks of gold in the skin"],
    [o("woman", "Curved, light"), o("woman_full", "Curved, full"), o("man", "Straight, lean"), o("man_broad", "Straight, broad"), o("slender", "Long, curved"), o("slender_man", "Long, straight")],
    [o("ember_f", "Bold"), o("ember_f2", "Fine"), o("ember_m", "Square"), o("ember_m2", "Keen")],
    H("9a5c38", "8a5234", "74442a", "b87a4e", "56301f", "c99468", "3f2519"), H("9a2016", "2b2428", "d8ccbc", "5a1c3a", "7a3a16", "2a3a4e"), H("e09a28", "d8702a", "3fb8c0", "b8b03a", "8a5a30"),
    [
        dict(id="feminine", name="Feminine", values=dict(frame="woman", face="ember_f", hair="feathers", skin_color="#8a5234", hair_color="#9a2016", hair_light="#f0962c", brow_color="#3a1814", muscle=0.55, shoulders=0.1, eye_color="#e09a28", coat_color=plumes[0][0], coat_light=plumes[0][1], coat_mark=plumes[0][2])),
        dict(id="masculine", name="Masculine", values=dict(frame="man_broad", face="ember_m", complexion="face_man", hair="windswept", stubble=1.0, skin_color="#9a5c38", hair_color="#2b2428", hair_light="#dc9430", brow_color="#2b1d1c", muscle=0.45, eye_color="#d8702a", coat_color=plumes[1][0], coat_light=plumes[1][1], coat_mark=plumes[1][2])),
        dict(id="androgynous", name="Androgynous", values=dict(frame="woman", face="ember_f2", hair="bob", skin_color="#b87a4e", hair_color="#d8ccbc", hair_light="#2fb8c4", brow_color="#8a7a68", hips=-0.35, shoulders=0.15, chest=-0.5, muscle=0.25, eye_color="#3fb8c0", coat_color=plumes[2][0], coat_light=plumes[2][1], coat_mark=plumes[2][2], horn_color="#e4dccc", horn_tip="#2fb8c4")),
    ],
    [],
    defaults=dict(minerals=0.8),
)
S["ember"]["models"]["kit"]["sets"].append("wings")
# Made on a working assumption, not yet confirmed. rules.play_provisional_species turns them off.
S["fox"]["status"] = S["ember"]["status"] = "provisional"
S["ember"]["controls"].update(
    coat_color=dict(name="Feathers", swatches=[c[0] for c in plumes]), coat_light=dict(name="Tips of the feathers", swatches=[c[1] for c in plumes]), coat_mark=dict(name="Roots of the feathers", swatches=[c[2] for c in plumes]),
    horn_color=dict(name="Feathers at the ears", group="Colour", swatches=H("d8892a", "a81e14", "e4dccc", "2e2c34", "2fb8c4", "7a2a5a")), horn_tip=dict(name="Their tips", group="Colour", swatches=H("f4cc70", "f0962c", "2fb8c4", "dc9430", "a8d8dc")),
    hair_light=dict(name="Ends of the hair", auto=False, swatches=H("f0962c", "dc9430", "2fb8c4", "f4d070", "c8402a", "a8d8dc")),
    minerals=dict(name="Flecks of gold"),
    # The wings need the back: a cloak, a shawl or the pack would hang through them. What a pack holds is no matter of its looks.
    wear_drape=dict(options=[o("", "Nothing", pieces=[]), o("scarf", "Scarf", pieces=["scarf"]), o("collar", "Collar", pieces=["collar"])]),
    wear_bag=dict(options=[o("satchel", "Satchel", pieces=["strap", "satchel"]), o("", "None", pieces=[])]),
)
for k, names in dict(pangolin=("Scales", "Face and belly", "Roots of the scales"), frog=("Skin", "Throat and belly", "Blotches")).items():
    for id, name in zip(("coat_color", "coat_light", "coat_mark"), names):
        S[k]["controls"][id]["name"] = name

# What a new traveler of each people starts in. Clothing only: any of it can be changed.
def outfit(top, over, legs, waist, drape, bag, colours, wrists=""):
    v = dict(wear_top=top, wear_over=over, wear_legs=legs, wear_waist=waist, wear_drape=drape, wear_bag=bag, wear_wrists=wrists)
    v.update({"cloth_" + k: "#" + c for k, c in zip(["top", "over", "legs", "wrap"], colours)})
    return v


OUTFITS = [
    outfit("shirt", "vest", "short_skirt", "buckle", "scarf", "pack", ["d9cdb4", "2f6a70", "5a4a48", "b5532f"]),
    outfit("rolled", "jerkin", "trousers", "belt", "", "pack", ["b9ab8e", "3f5238", "3f4a52", "8a5a2c"], "bracers"),
    outfit("shirt", "coat", "breeches", "buckle", "collar", "satchel", ["d9cdb4", "33506e", "5a4a48", "c08a34"]),
    outfit("rolled", "vest", "breeches", "sash", "scarf", "satchel", ["d9cdb4", "7a2f34", "46424e", "c08a34"], "bracers"),
    outfit("shirt", "long_coat", "trousers", "buckle", "scarf", "pack", ["b9ab8e", "3f4a52", "5a4a48", "7a2f34"]),
    outfit("shirt", "jerkin", "long_skirt", "pouch", "collar", "satchel", ["a8926a", "5a3f5e", "3f4a52", "2f6a70"]),
]
for n, d in enumerate(S.values()):
    kit = [p for p in d["presets"] if "model" not in p["values"]]
    for i, p in enumerate(kit):
        p["values"].update(OUTFITS[(n * 2 + i) % len(OUTFITS)])

# Nothing of theirs is made for legs or feet.
for p, legs in zip(S["lamia"]["presets"], ["plates", "plates", "tabard"]):
    p["values"].update(wear_legs=legs, wear_over="jerkin" if legs == "plates" else "vest", wear_drape="", wear_waist="buckle", wear_wrists="bracers")

# Scales and wet skin are worth seeing: short sleeves, bare shins, open necks.
for k, over in dict(pangolin=["vest", "jerkin", "vest"], frog=["vest", "vest", "jerkin"]).items():
    for p, o_, c in zip(S[k]["presets"], over, ["c08a34", "3f4a52", "7a2f34"] if k == "pangolin" else ["8a5a2c", "7a2f34", "3f5238"]):
        p["values"].update(wear_top="rolled", wear_over=o_, wear_legs="breeches", wear_drape="", wear_waist="buckle" if p["id"] == "androgynous" else "sash", wear_wrists="", cloth_top="#d9cdb4", cloth_over="#" + c, cloth_legs="#2f6a70" if k == "pangolin" else "#33506e")

for p, o_, c, l in zip(S["fox"]["presets"], ["vest", "jerkin", "vest"], ["#2f6a70", "#5a4a48", "#33506e"], ["#5a3f5e", "#46424e", "#3f4a52"]):
    p["values"].update(wear_top="rolled", wear_over=o_, wear_legs="breeches", wear_drape="", wear_waist="sash" if o_ == "vest" else "buckle", wear_wrists="", cloth_top="#d9cdb4", cloth_over=c, cloth_legs=l, cloth_wrap="#2f6a70")
for p, o_, c in zip(S["ember"]["presets"], ["vest", "jerkin", "vest"], ["#33506e", "#46424e", "#5a4a48"]):
    p["values"].update(wear_top="rolled", wear_over=o_, wear_drape="", wear_waist="sash", wear_wrists="", wear_bag="", cloth_top="#d9cdb4", cloth_over=c, cloth_legs="#3f4a52", cloth_wrap="#7a2f34", cloth_trim="#c9a45a")

# How much of a build's own height the slider is worth, where 0.12 would pass
# under a doorway badly or leave nobody to talk to.
for k, amount in [("bear", 0.04), ("highland", 0.05), ("dwarf", 0.08), ("lamia", 0.08)]:
    S[k]["controls"]["height"] = dict(amount=amount)

INDEX = dict(
    species=list(S),
    rules=dict(undead=True, play_provisional_species=True, show_proposed_ancestries=False, about_undead="The living, the dead and every step between. Undeath is how a body looks, not what it can do."),
)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    write = lambda name, d: open(OUT + name + ".json", "w").write(json.dumps(d, indent="\t", ensure_ascii=False) + "\n")
    write("controls", dict(categories=CATEGORIES, sets=SETS, controls=C))
    write("index", INDEX)
    for k, d in S.items():
        write(k, d)
    print(len(C), "controls,", len(S), "species")
