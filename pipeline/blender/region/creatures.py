"""Livestock and small wildlife of Greater Bellhaven, sculpted from soft shapes.

    python3 pipeline/blender/region/creatures.py

Each animal is a handful of capsules melted together, painted by whichever part
is nearest, meshed and thinned. They stand on y=0 and look toward +z. Legs and
necks move in creature.gdshader, which finds them by height and by z, so every
animal keeps its feet in the same few places. Original work, no source models.
"""
import os
import sys

import bpy
import numpy as np
from skimage.measure import marching_cubes

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "bellhaven", "region", "creatures.glb")

WOOL, FACE, HOOF, PINK = (.86, .81, .70), (.24, .19, .17), (.13, .11, .10), (.72, .48, .42)


def cap(a, b, ra, rb, c, k=.05):
    return (np.array(a, float), np.array(b, float), ra, rb, c, k)


def legs(x, z0, z1, h, r, c, foot=HOOF, k=.04):
    out = []
    for sx in (-1, 1):
        for z in (z0, z1):
            out += [cap((sx * x, h, z), (sx * x, h * .45, z + .01), r * 1.45, r, c, k), cap((sx * x, h * .45, z + .01), (sx * x, .07, z), r, r * .85, c, .01),
                    cap((sx * x, .05, z), (sx * x, .03, z + .03), r * 1.1, r * 1.2, foot, .005)]
    return out


def mirror(p):
    return [p, (p[0] * (-1, 1, 1), p[1] * (-1, 1, 1), *p[2:])]


ANIMALS = {
    "sheep": (.022, 1500, legs(.13, -.24, .24, .42, .035, FACE) + [
        cap((0, .58, -.27), (0, .60, .22), .235, .22, WOOL), cap((0, .72, -.1), (0, .72, .12), .14, .13, WOOL), cap((0, .62, .26), (0, .80, .42), .13, .09, WOOL, .06),
        cap((0, .82, .44), (0, .74, .60), .075, .05, FACE, .015), cap((0, .92, .42), (0, .93, .40), .07, .06, WOOL, .03), cap((0, .56, -.46), (0, .48, -.52), .05, .03, WOOL, .04),
        *mirror(cap((.07, .84, .43), (.15, .80, .42), .025, .018, FACE, .012))]),
    "goat": (.02, 1500, legs(.11, -.22, .22, .46, .028, (.52, .42, .33)) + [
        cap((0, .58, -.24), (0, .60, .22), .16, .17, (.66, .56, .45)), cap((0, .64, .24), (0, .88, .38), .10, .06, (.66, .56, .45), .05), cap((0, .92, .40), (0, .84, .56), .06, .038, (.78, .70, .60), .015),
        cap((0, .79, .52), (0, .69, .51), .022, .008, (.86, .82, .74), .01), cap((0, .68, -.38), (0, .76, -.45), .03, .015, (.86, .82, .74), .02),
        *mirror(cap((.03, .97, .38), (.055, 1.08, .32), .02, .016, (.30, .25, .22), .006)), *mirror(cap((.055, 1.08, .32), (.075, 1.10, .22), .016, .006, (.30, .25, .22), .004)), *mirror(cap((.05, .93, .38), (.14, .90, .36), .022, .012, (.66, .56, .45), .008))]),
    "cow": (.034, 2200, legs(.21, -.52, .48, .74, .062, (.74, .66, .56)) + [
        cap((0, .98, -.52), (0, 1.0, .42), .315, .32, (.52, .27, .16), .1), cap((0, .90, -.15), (0, .88, .2), .31, .30, (.52, .27, .16), .1), cap((0, 1.05, .5), (0, 1.18, .82), .21, .145, (.52, .27, .16), .1),
        cap((0, 1.2, .86), (0, 1.03, 1.12), .135, .095, (.58, .31, .19), .03), cap((0, 1.0, 1.13), (0, .98, 1.17), .09, .08, PINK, .015), cap((0, .72, -.42), (0, .66, -.40), .11, .09, PINK, .03),
        cap((0, 1.18, -.82), (0, .60, -.88), .028, .022, (.52, .27, .16), .02), cap((0, .56, -.88), (0, .46, -.88), .045, .03, (.88, .84, .76), .01),
        *mirror(cap((.09, 1.32, .84), (.24, 1.40, .86), .034, .012, (.86, .80, .66), .01)), *mirror(cap((.12, 1.25, .82), (.27, 1.20, .80), .045, .03, (.52, .27, .16), .015))]),
    "pony": (.034, 2200, legs(.17, -.46, .44, .80, .05, (.70, .60, .48)) + [
        cap((0, 1.02, -.46), (0, 1.03, .40), .27, .26, (.62, .47, .32), .1), cap((0, 1.10, .46), (0, 1.52, .78), .19, .11, (.62, .47, .32), .09), cap((0, 1.56, .80), (0, 1.32, 1.08), .105, .075, (.62, .47, .32), .02),
        cap((0, 1.30, 1.10), (0, 1.27, 1.12), .072, .066, (.44, .34, .28), .02), cap((0, 1.30, .42), (0, 1.68, .72), .05, .05, (.86, .80, .68), .015), cap((0, 1.70, .76), (0, 1.58, .92), .045, .03, (.86, .80, .68), .015),
        cap((0, 1.18, -.72), (0, .84, -.86), .07, .085, (.86, .80, .68), .03), cap((0, .84, -.86), (0, .46, -.84), .085, .03, (.86, .80, .68), .03), *mirror(cap((.05, 1.64, .78), (.065, 1.75, .78), .03, .012, (.62, .47, .32), .01))]),
    "hen": (.0125, 800, [cap((sx * .035, .13, 0), (sx * .035, .02, .01), .010, .009, (.80, .55, .20), .004) for sx in (-1, 1)] + [cap((sx * .035, .012, 0), (sx * .035, .012, .05), .011, .008, (.80, .55, .20), .004) for sx in (-1, 1)] + [
        cap((0, .20, -.05), (0, .21, .05), .085, .082, (.60, .30, .15), .03), cap((0, .25, .08), (0, .34, .11), .052, .034, (.70, .40, .19), .03), cap((0, .37, .115), (0, .37, .125), .032, .030, (.70, .40, .19), .01),
        cap((0, .365, .15), (0, .355, .175), .012, .004, (.86, .62, .22), .003), cap((0, .405, .10), (0, .41, .13), .014, .012, (.78, .10, .08), .006), cap((0, .335, .145), (0, .32, .145), .010, .010, (.78, .10, .08), .004),
        cap((0, .26, -.11), (0, .36, -.17), .05, .028, (.24, .16, .14), .02)]),
    "duck": (.0125, 700, [cap((0, .10, -.08), (0, .10, .08), .075, .08, (.58, .52, .44), .03), cap((0, .13, .09), (0, .23, .12), .042, .030, (.86, .83, .74), .02), cap((0, .26, .125), (0, .26, .14), .040, .036, (.10, .32, .22), .01),
        cap((0, .25, .17), (0, .243, .215), .020, .013, (.86, .62, .20), .005), cap((0, .13, -.14), (0, .17, -.20), .04, .012, (.86, .83, .74), .02), *mirror(cap((.065, .12, .03), (.055, .13, -.11), .032, .018, (.38, .34, .32), .012))]),
    "rabbit": (.011, 700, [cap((0, .10, -.08), (0, .11, .05), .072, .055, (.52, .42, .32), .03), cap((0, .15, .09), (0, .16, .12), .042, .036, (.52, .42, .32), .02), cap((0, .15, .14), (0, .145, .155), .022, .018, (.74, .66, .56), .01),
        cap((0, .10, -.155), (0, .11, -.17), .026, .022, (.92, .90, .84), .008), *mirror(cap((.018, .19, .09), (.03, .30, .065), .014, .011, (.56, .44, .36), .005)), *mirror(cap((.05, .045, -.08), (.055, .02, -.02), .035, .018, (.52, .42, .32), .01)),
        *mirror(cap((.03, .07, .06), (.03, .015, .08), .017, .013, (.52, .42, .32), .008))]),
}
EYES = {"sheep": (.05, .84, .52, .02), "goat": (.048, .90, .46, .02), "cow": (.115, 1.22, .94, .032), "pony": (.088, 1.52, .90, .03), "hen": (.028, .378, .138, .010),
        "duck": (.034, .268, .150, .010), "rabbit": (.034, .172, .130, .012)}


def field(parts, pts):
    d, best, colour = np.full(len(pts), 9., np.float64), np.full(len(pts), 9., np.float64), np.zeros((len(pts), 3))
    for a, b, ra, rb, c, k in parts:
        ab = b - a
        t = np.clip(((pts - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
        e = np.linalg.norm(pts - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)
        h = np.clip(k - np.abs(d - e), 0, None) / k
        d = np.minimum(d, e) - h * h * k * .25
        near = e < best
        colour[near] = c
        best = np.minimum(best, e)
    return d, colour


def build(name, step, want, parts, mat):
    lo = np.min([np.minimum(p[0], p[1]) - max(p[2], p[3]) for p in parts], 0) - step * 2
    hi = np.max([np.maximum(p[0], p[1]) + max(p[2], p[3]) for p in parts], 0) + step * 2
    axes = [np.arange(l, h, step) for l, h in zip(lo, hi)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    d, _ = field(parts, grid.reshape(-1, 3))
    v, f, _, _ = marching_cubes(d.reshape(grid.shape[:3]), 0, spacing=(step,) * 3)
    v = v + lo
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x, -z, y) for x, y, z in v], [], [tuple(int(i) for i in t) for t in f])  # to Blender's z-up
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    thin = ob.modifiers.new("thin", "DECIMATE")
    thin.ratio = min(1, want / len(f))
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.modifier_apply(modifier="thin")
    ob.select_set(False)
    mesh = ob.data
    p = np.array([(q.co.x, q.co.z, -q.co.y) for q in mesh.vertices])
    _, colour = field(parts, p)
    n = np.array([(q.normal.x, q.normal.z, -q.normal.y) for q in mesh.vertices])
    if n[np.argmax(p[:, 1])][1] < 0:
        mesh.flip_normals()
        n = -n
    colour *= (.80 + .24 * np.clip(n[:, 1:2] * .5 + .5, 0, 1)) * (.9 + .16 * np.random.default_rng(3).random((len(p), 1)))
    layer = mesh.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, c in enumerate(colour):
        layer.data[i].color = (*np.clip(c, 0, 1) ** 2.2, 1)
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.materials.append(mat)
    print(f"  {name}: {len(mesh.polygons)} triangles")


def wings(name, mat, span, chord, body, back, tips):
    """A bird on the wing: two quads a side and a slim body; the shader flaps by |x|."""
    v, c, f = [], [], []
    for s in (-1, 1):
        k = len(v)
        for x, w, sweep, col in ((.04, chord, 0, back), (.5 * span, chord * .72, .06, back), (span, chord * .12, -.10, tips)):
            v += [(s * x, .02, w * .5 + sweep), (s * x, .02, -w * .5 + sweep)]
            c += [col, col]
        for j in (0, 2):
            f.append((k + j, k + j + 2, k + j + 3, k + j + 1) if s > 0 else (k + j, k + j + 1, k + j + 3, k + j + 2))
    k = len(v)
    for z, r in ((-chord * 1.3, .02), (-chord * .5, chord * .22), (chord * .5, chord * .24), (chord * 1.1, .015)):
        v += [(-r, 0, z), (0, r, z), (r, 0, z), (0, -r, z)]
        c += [body] * 4
    for r in range(3):
        for i in range(4):
            f.append((k + r * 4 + i, k + r * 4 + (i + 1) % 4, k + r * 4 + 4 + (i + 1) % 4, k + r * 4 + 4 + i))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x, -z, y) for x, y, z in v], [], f)
    layer = mesh.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, q in enumerate(c):
        layer.data[i].color = (*[u ** 2.2 for u in q], 1)
    mesh.materials.append(mat)
    bpy.context.collection.objects.link(bpy.data.objects.new(name, mesh))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = bpy.data.materials.new("creature")
    for name, (step, want, parts) in ANIMALS.items():
        x, y, z, r = EYES[name]
        parts = parts + mirror(cap((x, y, z), (x, y, z + .001), r, r, (.03, .025, .03), .002))
        build(name, step, want, parts, mat)
    wings("gull", mat, .62, .20, (.92, .92, .90), (.66, .70, .74), (.10, .10, .12))
    wings("songbird", mat, .16, .075, (.30, .22, .20), (.24, .19, .20), (.12, .10, .12))
    wings("butterfly", mat, .055, .06, (.12, .09, .08), (.86, .46, .12), (.16, .10, .10))
    bpy.ops.export_scene.gltf(filepath=OUT, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False)
    print(os.path.getsize(OUT) // 1024, "KB")


main()
