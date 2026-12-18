"""Check a Blender asset against the project conventions, and export it for Godot.

One script for every asset, so a new prop, tree or building goes through the
same checks without per-asset code. Conventions: docs/asset-specs.md.
Budgets: game/pipeline/asset_budgets.json (shared with Godot's import policy).

Usage (Blender 4.3+ or the bpy module; tested with bpy 5.3.1):

    blender -b ASSET.blend -P pipeline/blender/cpa_asset.py -- check  [--category hero] [--json REPORT.json]
    blender -b ASSET.blend -P pipeline/blender/cpa_asset.py -- export OUT.glb [--category hero] [--json REPORT.json] [--force]
    python pipeline/blender/cpa_asset.py ASSET.blend check ...            (bpy module)

`check` never changes the file. `export` runs the check first and stops on
errors unless --force is given. The category (from --category, or the scene's
custom property `cpa_category`, or inferred from size) is written into the
glTF node extras, so Godot's import policy picks it up with no extra setup.
Exit code: 0 clean, 1 warnings only, 2 errors.
"""
import json
import math
import os
import re
import sys

import bpy

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUDGETS = os.path.join(REPO, "game", "pipeline", "asset_budgets.json")
COLLISION_SUFFIXES = ("-convcolonly", "-colonly", "-col")
EMPTY_PREFIXES = ("interact_", "socket_", "pivot_")
LOD_NAME = re.compile(r"^(.+?)[_-](impostor|lod(\d+))$", re.IGNORECASE)  # authored LOD sets
NAME_RE = re.compile(r"^[a-z0-9_]+(\.\d{3})?$")
COLOR_INPUTS = {"Base Color", "Emission Color", "Emission"}


def parse_args():
    argv = sys.argv
    if "--" in argv:
        args = argv[argv.index("--") + 1:]
    else:  # python cpa_asset.py FILE.blend check ...
        args = argv[1:]
        if args and args[0].endswith(".blend"):
            bpy.ops.wm.open_mainfile(filepath=os.path.abspath(args.pop(0)))
    if not args or args[0] not in ("check", "export"):
        raise SystemExit(__doc__)
    opts = {"mode": args[0], "out": None, "category": None, "json": None, "force": False}
    rest = args[1:]
    if opts["mode"] == "export":
        if not rest or not rest[0].endswith(".glb"):
            raise SystemExit("export needs an output path ending in .glb")
        opts["out"] = os.path.abspath(rest.pop(0))
    while rest:
        flag = rest.pop(0)
        if flag == "--force":
            opts["force"] = True
        elif flag in ("--category", "--json") and rest:
            opts[flag[2:]] = rest.pop(0)
        else:
            raise SystemExit("unknown argument " + flag)
    return opts


class Report:
    def __init__(self):
        self.errors, self.warnings, self.info = [], [], []
        self.stats = {}

    def error(self, msg):
        self.errors.append(msg)

    def warn(self, msg):
        self.warnings.append(msg)

    def note(self, msg):
        self.info.append(msg)

    def as_dict(self):
        return {"errors": self.errors, "warnings": self.warnings, "info": self.info, "stats": self.stats}


def is_collision(obj):
    return obj.name.endswith(COLLISION_SUFFIXES)


def triangles(obj, depsgraph):
    """Triangles after modifiers, as Godot will receive them."""
    ev = obj.evaluated_get(depsgraph)
    mesh = ev.to_mesh()
    try:
        mesh.calc_loop_triangles()
        return len(mesh.loop_triangles), len(mesh.uv_layers), len(mesh.color_attributes)
    finally:
        ev.to_mesh_clear()


def world_bounds(objs):
    lo = [math.inf] * 3
    hi = [-math.inf] * 3
    for obj in objs:
        for corner in obj.bound_box:
            p = obj.matrix_world @ __import__("mathutils").Vector(corner)
            for i in range(3):
                lo[i] = min(lo[i], p[i])
                hi[i] = max(hi[i], p[i])
    return lo, hi


def linked_inputs(node, seen=None):
    """Names of BSDF inputs this node feeds, following through one level of
    pass-through nodes (mix, gamma, hue, math, normal map)."""
    seen = seen or set()
    out = set()
    for socket in node.outputs:
        for link in socket.links:
            target = link.to_node
            if target in seen:
                continue
            if target.type == "BSDF_PRINCIPLED":
                out.add(link.to_socket.name)
            elif target.type != "OUTPUT_MATERIAL":
                seen.add(target)
                out |= linked_inputs(target, seen)
    return out


def check(category_arg):
    rep = Report()
    scene = bpy.context.scene
    budgets = json.load(open(BUDGETS, encoding="utf-8"))
    depsgraph = bpy.context.evaluated_depsgraph_get()

    us = scene.unit_settings
    if us.system not in ("METRIC", "NONE") or abs(us.scale_length - 1.0) > 1e-6:
        rep.error(f"scene units must be metric with unit scale 1.0 (found {us.system}, {us.scale_length})")

    meshes = [o for o in scene.objects if o.type == "MESH"]
    visual = [o for o in meshes if not is_collision(o) and not o.hide_render]
    collision = [o for o in meshes if is_collision(o)]
    empties = [o for o in scene.objects if o.type == "EMPTY"]

    for obj in scene.objects:
        base = obj.name
        for suffix in COLLISION_SUFFIXES:
            if base.endswith(suffix):
                base = base[: -len(suffix)]
        if not NAME_RE.match(base):
            rep.warn(f"name '{obj.name}': use lowercase letters, digits and underscores")
    for obj in meshes:
        if any(abs(s - 1.0) > 1e-4 for s in obj.scale):
            rep.error(f"'{obj.name}' has unapplied scale {tuple(round(s, 4) for s in obj.scale)}; apply scale before export")
        if any(abs(r) > 1e-4 for r in obj.rotation_euler) and obj.rotation_mode != "QUATERNION":
            rep.warn(f"'{obj.name}' has unapplied rotation; apply it unless the rotation is intended")
        for mod in obj.modifiers:
            if mod.type in ("ARRAY", "MIRROR", "SOLIDIFY", "BEVEL", "SUBSURF", "DECIMATE"):
                rep.note(f"'{obj.name}' modifier {mod.type} is applied on export")
    for obj in empties:
        if not obj.name.startswith(EMPTY_PREFIXES):
            rep.warn(f"empty '{obj.name}' is not named interact_*, socket_* or pivot_*; the game will ignore it")

    tri_total = 0
    per_object = {}
    lod_sets = {}  # base name -> {level: triangles}; -1 is the impostor
    uses_vertex_color = False
    for obj in visual:
        tris, uv_count, color_count = triangles(obj, depsgraph)
        per_object[obj.name] = tris
        m = LOD_NAME.match(obj.name)
        if m:
            level = -1 if m.group(2).lower() == "impostor" else int(m.group(3))
            lod_sets.setdefault(m.group(1).lower(), {})[level] = tris
        if not m or level == 0:
            tri_total += tris  # the budget counts what draws up close: LOD0
        uses_vertex_color |= color_count > 0
        textured = any(
            slot.material and slot.material.node_tree
            and any(n.type == "TEX_IMAGE" and n.image for n in slot.material.node_tree.nodes)
            for slot in obj.material_slots)
        if textured and uv_count == 0:
            rep.error(f"'{obj.name}' uses an image texture but has no UV map")
    for base, levels in sorted(lod_sets.items()):
        authored = sorted(l for l in levels if l >= 0)
        if 0 not in levels:
            rep.error(f"LOD set '{base}' has no {base}_lod0")
        if authored != list(range(len(authored))):
            rep.warn(f"LOD set '{base}' skips a level: {authored}")
        for a, b in zip(authored, authored[1:]):
            if levels[b] >= levels[a]:
                rep.warn(f"LOD set '{base}': lod{b} has {levels[b]} triangles, not fewer than lod{a} ({levels[a]})")
        rep.note(f"LOD set '{base}': " + ", ".join(
            ("impostor" if l < 0 else f"lod{l}") + f" {levels[l]} tris" for l in authored + ([-1] if -1 in levels else [])))
    for obj in collision:
        tris, _, _ = triangles(obj, depsgraph)
        if tris > 200:
            rep.warn(f"collision '{obj.name}' has {tris} triangles; keep collision to a few simple boxes")

    materials = {slot.material for o in visual for slot in o.material_slots if slot.material}
    images = {}
    for mat in materials:
        if not mat.node_tree:
            continue
        for node in mat.node_tree.nodes:
            if node.type != "TEX_IMAGE" or not node.image:
                continue
            img = node.image
            feeds = linked_inputs(node)
            images[img.name] = {"size": list(img.size), "colorspace": img.colorspace_settings.name, "feeds": sorted(feeds)}
            wants_srgb = bool(feeds & COLOR_INPUTS)
            is_srgb = img.colorspace_settings.name.lower().startswith("srgb")
            if feeds and wants_srgb != is_srgb:
                rep.warn(f"image '{img.name}' feeds {sorted(feeds)} but is {img.colorspace_settings.name}; colour maps sRGB, data maps Non-Color")
            w, h = img.size
            if w and (w & (w - 1) or h & (h - 1)):
                rep.warn(f"image '{img.name}' is {w}x{h}; use power-of-two sizes for mipmaps and compression")

    lo, hi = world_bounds(visual) if visual else ([0] * 3, [0] * 3)
    size = [hi[i] - lo[i] for i in range(3)]
    if visual and abs(lo[2]) > 0.05:
        rep.warn(f"lowest point is at z={lo[2]:.3f} m; the origin should sit on the ground at the base centre")

    category = category_arg or scene.get("cpa_category")
    source = "argument" if category_arg else ("scene property cpa_category" if scene.get("cpa_category") else "size")
    if not category:
        extent = max(size) if visual else 0.0
        for rule in budgets["infer_by_size"]:
            if extent <= rule["max_extent_m"]:
                category = rule["category"]
                break
    if category not in budgets["categories"]:
        rep.error(f"unknown category '{category}'; choose one of {sorted(budgets['categories'])}")
        budget = None
    else:
        budget = budgets["categories"][category]
    if budget:
        if tri_total > budget["max_triangles"]:
            rep.error(f"{tri_total} triangles is over the {category} budget of {budget['max_triangles']}")
        elif tri_total > 0.9 * budget["max_triangles"]:
            rep.warn(f"{tri_total} triangles is within 10% of the {category} budget of {budget['max_triangles']}")
        if len(materials) > budget["max_materials"]:
            rep.warn(f"{len(materials)} materials; {category} budget is {budget['max_materials']} (each is a draw call)")
        for name, info in images.items():
            if max(info["size"]) > budget["max_texture_px"]:
                rep.error(f"image '{name}' is {info['size'][0]}x{info['size'][1]}; {category} limit is {budget['max_texture_px']} px")

    if not collision:
        rep.note("no collision meshes; fine for decoration the player walks past, not for anything solid")
    if uses_vertex_color:
        rep.note("uses vertex colour; exported as the active colour attribute")

    rep.stats = {
        "file": bpy.data.filepath,
        "blender": bpy.app.version_string,
        "category": category,
        "category_from": source,
        "triangles": tri_total,
        "triangles_per_object": per_object,
        "lod_sets": lod_sets,
        "materials": sorted(m.name for m in materials),
        "images": images,
        "collision_objects": sorted(o.name for o in collision),
        "points": sorted(o.name for o in empties),
        "size_m": [round(v, 3) for v in size],
        "bounds_min_m": [round(v, 3) for v in lo],
    }
    return rep


def export(path, category):
    # Godot keeps glTF node extras as node metadata but drops scene extras, so the
    # category rides on each top-level object and is removed again afterwards.
    tops = [o for o in bpy.context.scene.objects if o.parent is None]
    for obj in tops:
        obj["cpa_category"] = category
    os.makedirs(os.path.dirname(path), exist_ok=True)
    kwargs = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                  export_extras=True, export_animations=True)
    props = bpy.ops.export_scene.gltf.get_rna_type().properties
    if "export_vertex_color" in props:  # Blender 4.2+
        kwargs["export_vertex_color"] = "ACTIVE"
    try:
        bpy.ops.export_scene.gltf(**kwargs)
    finally:
        for obj in tops:  # leave the open file as it was
            del obj["cpa_category"]


def main():
    opts = parse_args()
    rep = check(opts["category"])
    d = rep.as_dict()
    s = rep.stats
    print(f"\n== {os.path.basename(s['file'])}: {s['category']} (from {s['category_from']}), "
          f"{s['triangles']} triangles, {len(s['materials'])} materials, size {s['size_m']} m")
    for label, items in (("ERROR", rep.errors), ("WARN", rep.warnings), ("info", rep.info)):
        for msg in items:
            print(f"  {label}: {msg}")
    if opts["mode"] == "export":
        if rep.errors and not opts["force"]:
            print("  export stopped: fix the errors or pass --force")
        else:
            export(opts["out"], s["category"])
            d["exported"] = opts["out"]
            print(f"  exported {opts['out']}")
    if opts["json"]:
        with open(opts["json"], "w", encoding="utf-8") as f:
            json.dump(d, f, indent=2)
    code = 2 if rep.errors else (1 if rep.warnings else 0)
    print(f"  result: {['clean', 'warnings', 'errors'][code]}")
    sys.exit(code)


main()
