"""Golden Horizon region kit: every building, module and prop of Greater Bellhaven.

Axes, corner data and material as in bellhaven/shapes.py. Run from the root:

    python3 pipeline/blender/region/region_kit.py /tmp/region

Writes region_kit.glb into the work folder (tools/bake_region.gd turns it into
compressed meshes the game can stream) with meshes `name`, `name__far`
and, for open buildings, `name__in`; and game/assets/bellhaven/region/region_kit.json: footprint, solid
boxes, seats and work spots, lights and chimney tops of each piece. The rooms of
rooms.py are meshes `room_<address>`, their notes interiors.json beside it.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import kit_wild  # noqa: E402
import kit_more  # noqa: E402
import old_village  # noqa: E402
import rooms  # noqa: E402
from modules import hang_leaves, pieces  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "bellhaven", "region")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    kit_wild.all_()
    kit_more.more()
    old_village.shells()
    rooms.chest()
    rooms.covers()
    homes = rooms.furnish_homes()
    hang_leaves()
    mat = bpy.data.materials.new("bellhaven_painted")
    info, total = {}, 0
    for p in pieces:
        p.build(mat)
        total += p.triangles()
        if p.name.endswith("__far"):
            info[p.base]["far_triangles"] = p.triangles()
            continue
        if p.name.startswith("room_"):  # one address each: noted in interiors.json
            homes[p.name[5:]]["triangles"] = p.triangles()
            continue
        lo = [min(v[i] for v in p.v) for i in range(3)]
        hi = [max(v[i] for v in p.v) for i in range(3)]
        base = p.name.removesuffix("__in")
        if base != p.name:  # rooms hand their notes to the building they are in
            host = info[base]
            host["inside"] = p.triangles()
            for k in ("solids", "spots", "lights"):
                host["in_" + k] = p.info[k]
            continue
        info[p.name] = {"size": [round(b - a, 2) for a, b in zip(lo, hi)], "centre": [round((a + b) / 2, 2) for a, b in zip(lo, hi)],
                        "triangles": p.triangles(), **{k: v for k, v in p.info.items() if v not in ([], False)}}
    os.makedirs(OUT, exist_ok=True)
    glb = os.path.join(sys.argv[1] if len(sys.argv) > 1 else "/tmp/region", "region_kit.glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_vertex_color="ACTIVE", export_animations=False, export_normals=True, export_tangents=False)
    with open(os.path.join(OUT, "region_kit.json"), "w") as f:
        json.dump(info, f, separators=(",", ":"))
    with open(os.path.join(OUT, "interiors.json"), "w") as f:
        json.dump(homes, f, separators=(",", ":"))
    for n, i in info.items():
        print(f"  {n}: {i['triangles']} near, {i.get('far_triangles', 0)} far, {i.get('inside', 0)} inside, {len(i.get('solids', []))} solids")
    print(f"{len(info)} pieces, {len(pieces)} meshes, {total} triangles, {os.path.getsize(glb) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
