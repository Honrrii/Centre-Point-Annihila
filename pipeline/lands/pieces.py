"""What the kits of the lands share: a piece that can also grow leaves, its near
and far shapes from one drawing, great trees, broken columns, and the export.

Built on Bellhaven's own blocks (pipeline/blender/bellhaven/shapes.py, region/
modules.py), so every land takes the same light, weather and quality settings.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "pipeline", "blender", "region"))
import bpy  # noqa: E402
from kit_wild import *  # noqa: E402,F403
from plant_kit import FERN, HERB, MAPLE, OAK, PINE, TUFT, WILLOW, Plant  # noqa: E402,F401
from shapes import *  # noqa: E402,F403
from mathutils import Vector as V  # noqa: E402

LIME, CHALK, WARM = (.9, .87, .78), (.95, .93, .88), (.92, .82, .66)
pieces_ = []


class Grown(Piece, Plant):  # noqa: F405
    """A kit piece with leaves: its second surface is the village's foliage."""

    def __init__(self, name, seed=1, far=False):
        super().__init__(name, seed, far)
        pieces_.append(self)

    def card(self, c, right, up, *a, **kw):
        m = self.stack[-1]
        r = m.to_3x3()
        a = list(a)
        a[2] = [r @ V(n) for n in a[2]]
        super().card(m @ V(c), r @ V(right), r @ V(up), *a, **kw)

    def triangles(self):
        return Plant.triangles(self)


def both(name, seed, fn, **info):
    for far in (False, True):
        p = Grown(name, seed, far)
        fn(p)
        p.info.update(info)


def export(land, work):
    """work/region_kit.glb and kit.json for tools/bake_land.gd."""
    mats = [bpy.data.materials.new(n) for n in ("bellhaven_painted", "bellhaven_foliage")]
    info = {}
    for p in pieces_:
        Plant.build(p, mats)
        if p.name.endswith("__far"):
            info[p.base]["far_triangles"] = p.triangles()
            continue
        every = list(p.v) + [q for c in p.cards for q in c[0]]
        lo, hi = [min(v[i] for v in every) for i in range(3)], [max(v[i] for v in every) for i in range(3)]
        info[p.name] = {"size": [round(b - a, 2) for a, b in zip(lo, hi)], "centre": [round((a + b) / 2, 2) for a, b in zip(lo, hi)],
                        "triangles": p.triangles(), **{k: v for k, v in p.info.items() if v not in ([], False)}}
    os.makedirs(work, exist_ok=True)
    glb = os.path.join(work, "region_kit.glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_vertex_color="ACTIVE", export_animations=False, export_normals=True, export_tangents=False)
    json.dump(info, open(os.path.join(work, "kit.json"), "w"), separators=(",", ":"))
    for n, i in info.items():
        print(f"  {n}: {i['triangles']} near, {i['far_triangles']} far, {len(i.get('solids', []))} solids, {i['size']}")
    print(f"{land}: {len(info)} pieces, {sum(p.triangles() for p in pieces_)} triangles, {os.path.getsize(glb) / 1e6:.1f} MB")


# --- Shared shapes ---------------------------------------------------------------------------

def bent(points, k=6):
    """A smooth line through a few points."""
    pts = [V(p) for p in points]
    out = []
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        p0, p3 = pts[max(i - 1, 0)], pts[min(i + 2, len(pts) - 1)]
        for j in range(k):
            t = j / k
            out.append(.5 * ((2 * a) + (b - p0) * t + (2 * p0 - 5 * a + 4 * b - p3) * t * t + (3 * a - p0 - 3 * b + p3) * t ** 3))
    return out + [pts[-1]]


def limb(p, points, r0, r1, seg=8, layer=BARK, tint=PLAIN, k=4, power=1., **kw):  # noqa: F405
    q = bent(points, 2 if p.far else k)
    n = len(q) - 1
    p.tube(q, [r1 + (r0 - r1) * (1 - i / n) ** power for i in range(n + 1)], layer, tint, max(4, seg // 2) if p.far else seg, **kw)
    return q


def fronds(p, c, n, long, wide, tint, droop=.5, lift=.5, cell=FERN, sway=1.):
    """Arching leaves from a point, as palms and great ferns have them."""
    c = V(c)
    for i in range(n):
        a = i * 2.39996 + p.R.uniform(-.2, .2)
        d = V((math.cos(a), 0, math.sin(a)))
        L = long * p.R.uniform(.82, 1.12)
        up = lift * p.R.uniform(.3, 1.35)
        side = V((-d.z, 0, d.x)) * wide
        col = p.vary(tint, .16)
        a0, a1, a2 = c, c + d * L * .5 + V((0, L * up * .42, 0)), c + d * L + V((0, L * (up * .42 - droop * .62), 0))
        n0 = d * .3 + V((0, 1, 0))
        u0, v0 = cell % 4 / 4, cell // 4 / 2
        e = .004
        for lo, hi, s0, s1, w0, w1 in ((a0, a1, 0, .5, .0, .5), (a1, a2, .5, 1, .5, 1.)):
            pts = [lo - side, lo + side, hi + side, hi - side]
            uv = [(u0 + e, v0 + .5 - e - s0 * .49), (u0 + .25 - e, v0 + .5 - e - s0 * .49), (u0 + .25 - e, v0 + .5 - e - s1 * .49), (u0 + e, v0 + .5 - e - s1 * .49)]
            m = p.stack[-1]
            p.cards.append(([m @ q for q in pts], uv, col, [n0.normalized()] * 4, [.45 + .4 * s0] * 2 + [.45 + .5 * s1] * 2, [w0 * sway] * 2 + [w1 * sway] * 2, p.R.random()))


def broken_top(p, x, y, z, r, layer, tint, h=.9):
    """Ragged stone where a shaft has snapped."""
    for i in range(3 if p.far else 7):
        a = i * 2.4 + p.R.random()
        q = r * p.R.uniform(.1, .62)
        p.rock((x + math.cos(a) * q, y - .1, z + math.sin(a) * q), (r * .42, h * p.R.uniform(.35, 1.1), r * .42), layer, tint, 6, 3, .25, grime=.4)


def stones(p, spots, layer=ROCK, tint=PLAIN, **kw):  # noqa: F405
    """Loose blocks lying about: (x, z, size)."""
    for x, z, s in spots:
        with p.at(x, s * .22, z, p.R.uniform(0, 360), p.R.uniform(-14, 14), p.R.uniform(-14, 14)):
            p.box((0, 0, 0), (s * 1.25, s * .7, s), layer, tint, jitter=s * .05, grime=.6, **kw)
