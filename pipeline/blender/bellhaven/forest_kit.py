"""What makes a wood old: the great oak, dead and fallen trees, saplings, ferns as
high as a person, roots across the ground, branches, mossy stones, path stones.

    python3 pipeline/blender/bellhaven/forest_kit.py

Writes game/assets/bellhaven/env004/forest_kit.glb, in the same materials and by
the same means as plant_kit.py. Original work, made in code.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector as V  # noqa: E402
import plant_kit as kit  # noqa: E402
from plant_kit import BARE, BIRCH, FERN, LODS, MAPLE, OAK, TUFT, WILLOW, Plant, upright  # noqa: E402
from shapes import BARK, PALE_OAK, PLASTER, ROCK, TIMBER, TILE  # noqa: E402

OUT = os.path.join(kit.ROOT, "game", "assets", "bellhaven", "env004", "forest_kit.glb")
MOSS = 24
TILE[MOSS] = 1.6
GREEN = (.86, .98, .74)


def ground(a, r):
    return V((math.cos(a) * r, 0, math.sin(a) * r))


def ancient():
    """An oak of five hundred years: a trunk to hide behind, roots like walls, boughs
    as thick as other trees, moss along the tops of them and beards of it below."""
    gold = [(.80, .62, .20), (.70, .64, .22), (.88, .60, .18), (.62, .62, .24), (.76, .52, .16), (.58, .60, .22)]
    for k, (dens, size) in enumerate(LODS):
        p = Plant(f"oak_ancient_LOD{k}", 71)
        R = p.R
        trunk = [(0, -.5, 0), (.12, .9, .06), (-.14, 2.4, .16), (.22, 4.0, -.10), (.05, 5.6, .1), (.3, 7.4, 0), (.2, 9.4, 0)]
        rs = [1.75, 1.32, 1.1, 1.02, .85, .6, .3]
        n = [7, 6, 5][k]
        p.tube(trunk[:n], rs[:n], BARK, BARE, [14, 9, 6][k], grime=.35)
        boughs = []
        for i in range(8):
            a = i * 2.39996 + .4
            y0 = 3.4 + i * .62
            L = 6.2 - i * .38
            d, s = ground(a, 1), ground(a + 1.57, 1)
            pts = [V((0, y0, 0)) + d * .5, V((0, y0 + .5, 0)) + d * L * .3 + s * .35, V((0, y0 + .75, 0)) + d * L * .6 - s * .3, V((0, y0 + 1.7, 0)) + d * L * .85 + s * .25, V((0, y0 + 2.7, 0)) + d * L]
            boughs.append((pts, .52 - i * .035, .1))
        for i, (pts, a, b) in enumerate(boughs[:8 if k == 0 else 5 if k == 1 else 0]):
            r = [a, a * .8, a * .58, a * .36, b]
            p.tube(pts, r, BARK, BARE, 8 if k == 0 else 5, grime=.2)
            if k == 0:  # moss lies along the top of each
                p.tube([q + V((0, r[j] * .34, 0)) for j, q in enumerate(pts[:4])], [r[0] * .82, r[1] * .8, r[2] * .74, .02], MOSS, GREEN, 7)
                fork = pts[2]
                e = (pts[3] - pts[2]).cross(V((0, 1, 0))).normalized() * (1 if i % 2 else -1)
                p.tube([fork, fork + e * .9 + V((0, .7, 0)), fork + e * 1.7 + V((0, 1.6, 0))], [r[2] * .7, r[2] * .45, .05], BARK, BARE, 6)
        if k < 2:
            for i in range(9 if k == 0 else 6):  # buttress roots, high at the trunk, long on the ground
                a = i * math.tau / (9 if k == 0 else 6) + R.uniform(-.2, .2)
                L = R.uniform(2.2, 4.2)
                bend = R.uniform(-.35, .35)
                pts = [ground(a, .7) + V((0, 2.1, 0)), ground(a, 1.35) + V((0, 1.05, 0)), ground(a + bend * .3, 1.4 + L * .35) + V((0, .42, 0)), ground(a + bend * .7, 1.4 + L * .7) + V((0, .12, 0)), ground(a + bend, 1.4 + L) + V((0, -.28, 0))]
                p.tube(pts, [.5, .46, .34, .22, .08], BARK, BARE, 7 if k == 0 else 4, grime=.75)
                if k == 0 and i % 2 == 0:
                    p.tube([q + V((0, .13, 0)) for q in pts[1:4]], [.38, .3, .16], MOSS, GREEN, 6)
        blobs = []
        for i, (pts, *_x) in enumerate(boughs):
            tip = pts[-1]
            blobs.append((tuple(tip + V((0, .5, 0))), (2.6, 1.55, 2.4)))
            if i < 6:
                blobs.append((tuple(pts[2] * .5 + pts[3] * .5 + V((0, 1.7, 0))), (2.0, 1.2, 1.9)))
        blobs += [((.3, 11.6, 0), (3.0, 1.8, 2.8)), ((-1.8, 10.8, 1.2), (2.3, 1.5, 2.1)), ((1.9, 10.7, -1.3), (2.3, 1.5, 2.1))]
        p.crown(blobs, OAK, None, 1.05 * dens, .98 * size, (0, 7.0, 0), gold)
        if k == 0:
            for pts, a, _ in boughs:
                for q in range(2):
                    c = pts[1].lerp(pts[3], .25 + .5 * q) - V((0, a * .4, 0))
                    L = R.uniform(.9, 1.9)
                    s = ground(R.random() * 6.28, .45)
                    p.card(c - V((0, L, 0)), s, (0, L, 0), WILLOW, p.vary((.44, .54, .32), .1), [(0, .6, .5)] * 4, .7, [1, 1, 0, 0], R.random(), root=True)
            for a, h in ((.6, 4.4), (2.6, 5.1), (4.4, 4.0)):  # ferns in the crooks
                with p.at(math.cos(a) * .8, h, math.sin(a) * .8):
                    upright(p, FERN, 5, .8, (.46, .64, .30), .1, .9)
        elif k == 1:
            continue


def dead():
    """A trunk the lightning took, grey and barkless, with a hole for an owl."""
    p = Plant("snag", 72)
    pale = (.62, .58, .52)
    trunk = [(0, -.4, 0), (.1, 1.2, 0), (-.05, 2.8, .1), (.2, 4.4, 0), (.12, 6.0, .06), (.3, 7.2, 0)]
    p.tube(trunk, [.62, .46, .4, .33, .25, .12], TIMBER, pale, 9, grime=.35, grain=True)
    for i in range(6):  # the splintered top
        a = i * 1.05
        p.tube([V(trunk[-1]) + ground(a, .08) - V((0, .4, 0)), V(trunk[-1]) + ground(a, .2) + V((0, .3 + .5 * p.R.random(), 0))], [.09, .01], TIMBER, pale, 4, grain=True)
    for y, a, L in ((2.6, .4, 1.5), (3.5, 2.7, 1.9), (4.3, 4.6, 1.4), (5.2, 1.5, 1.0), (5.7, 3.6, .8)):
        d = ground(a, 1)
        p.tube([V((0, y, 0)), d * L * .5 + V((0, y + .35, 0)), d * L + V((0, y + .3, 0)), d * L * 1.3 + V((0, y + .8, 0))], [.15, .1, .06, .015], TIMBER, pale, 5, grain=True)
    p.lathe([(.0, 0), (.13, .02)], BARK, (.12, .1, .09), 9, (.02, 3.35, .39))
    p.roots(.55, 7, 1.0)
    p.tube([(0, .1, .02), (.1, 1.0, .06), (0, 1.9, .1)], [.6, .47, .3], MOSS, GREEN, 9)
    for i, y in enumerate((1.5, 1.9, 2.25, 4.0)):
        a = i * 1.1
        c = V((math.cos(a) * .4, y, math.sin(a) * .4))
        p.lathe([(.02, -.07), (.2, 0), (.17, .03), (0, .05)], PLASTER, (.86, .66, .40), 8, c, caps=False)


def fallen():
    """A great tree the wind laid down long ago: its root plate still holds the earth."""
    p = Plant("trunk_fallen", 73)
    R = p.R
    line = [(-4.6, .62, 0), (-3, .60, .12), (-1.2, .54, -.06), (.8, .5, .1), (2.8, .44, .3), (4.6, .36, .34)]
    p.tube(line, [.66, .6, .56, .5, .42, .3], BARK, BARE, 11, grime=.7)
    p.tube([V(q) + V((0, .16, 0)) for q in line[:5]], [.56, .52, .48, .42, .3], MOSS, GREEN, 9)
    p.lathe([(0, 0), (.3, .01)], TIMBER, PALE_OAK, 9, (4.6, .36, .34))
    for i in range(13):  # torn roots stand up in a wheel
        a = i * math.tau / 13 + R.uniform(-.15, .15)
        L = R.uniform(1.0, 1.9) * (1 if math.sin(a) > -.3 else .6)
        d = V((0, math.sin(a), math.cos(a)))
        p.tube([V((-4.4, .62, 0)), V((-4.75, .7, 0)) + d * L * .5, V((-4.9 - R.uniform(0, .5), .7, 0)) + d * L], [.26, .16, .03], BARK, BARE, 5, grime=.8)
    p.rock((-4.8, .5, 0), (.42, 1.0, 1.0), BARK, (.5, .4, .32), 9, 5, .18, grime=.9)
    for x, a, L in ((1.4, .7, 1.4), (2.7, 2.2, 1.1), (3.6, .4, .9), (.2, 2.4, .8)):
        d = V((.5, math.sin(a), math.cos(a)))
        b = V((x, .5, .15))
        p.tube([b, b + d * L * .6, b + d * L + V((.3, .1, 0))], [.13, .08, .02], BARK, BARE, 5)
    for x in (-3.4, -1.9, -.4, 1.2, 2.3):
        with p.at(x, 1.05 - .05 * abs(x), R.uniform(-.2, .2)):
            upright(p, FERN, 4, .55, (.46, .66, .28), .08, .9)
    for i in range(9):
        x = -3 + i * .7
        p.lathe([(.02, -.05), (.17, 0), (.14, .03), (0, .05)], PLASTER, (.88, .62, .36), 7, (x, .45 + .15 * math.sin(i * 2.1), .55 - .02 * i), caps=False)


def young():
    for name, cell, tints, h, seed in (("sapling_maple", MAPLE, [(.86, .34, .12), (.92, .46, .16)], 2.9, 74), ("sapling_birch", BIRCH, [(.78, .76, .26), (.66, .70, .26)], 3.3, 75)):
        p = Plant(name, seed)
        pale = cell == BIRCH
        p.tube([(0, -.1, 0), (.05, h * .35, .02), (-.03, h * .7, 0), (.04, h, 0)], [.05, .04, .025, .008], PLASTER if pale else BARK, (.95, .94, .9) if pale else BARE, 5)
        for i in range(5):
            a = i * 2.4
            y = h * (.38 + .12 * i)
            p.tube([(0, y, 0), ground(a, .35) + V((0, y + .3, 0)), ground(a, .6) + V((0, y + .45, 0))], [.02, .014, .005], PLASTER if pale else BARK, BARE, 3)
        p.crown([(tuple(ground(i * 2.4, .42) + V((0, h * (.48 + .11 * i), 0))), (.42, .32, .42)) for i in range(5)] + [((0, h + .05, 0), (.32, .4, .32))], cell, None, 7, .26, (0, h * .6, 0), tints)


def floor():
    p = Plant("fern_great", 76)
    upright(p, FERN, 9, 1.75, None, .1, .7, (.3, .3, 1, 1), tints=[(.42, .64, .28), (.50, .70, .28), (.38, .56, .28)])
    upright(p, FERN, 5, 1.15, (.56, .72, .30), .08, .3, (.3, .3, 1, 1))
    p = Plant("bracken", 77)  # turning with the year
    upright(p, FERN, 7, 1.05, None, .16, 1.0, (.4, .4, .95, .95), tints=[(.72, .48, .20), (.62, .54, .22), (.80, .42, .16)])
    p = Plant("roots", 78)
    for i in range(7):
        a = i * .9 + p.R.uniform(-.3, .3)
        b, L = p.R.uniform(-.7, .7), p.R.uniform(1.1, 2.3)
        q = [ground(a, .15) + V((0, .02, 0))] + [ground(a + b * t, L * t) + V((0, .07 * math.sin(t * 7 + i) + .03, 0)) for t in (.3, .55, .8)] + [ground(a + b, L) + V((0, -.12, 0))]
        p.tube(q, [.16, .13, .1, .07, .02], BARK, BARE, 5, grime=.6)
    p.tube([(-.5, .0, 0), (0, .1, .06), (.5, 0, -.05)], [.1, .22, .1], MOSS, GREEN, 6)
    p = Plant("branches", 79)
    for i in range(6):
        c = V((p.R.uniform(-.8, .8), .05 + .03 * i, p.R.uniform(-.8, .8)))
        a, L = p.R.random() * 3.14, p.R.uniform(.5, 1.3)
        d = ground(a, L)
        p.tube([c - d * .6, c + V((0, .05, 0)), c + d * .5 + ground(a + 1.5, .12)], [.045, .035, .012], BARK, BARE, 4, grime=.5)
        p.tube([c + d * .1, c + d * .3 + ground(a + 1.2, .3) + V((0, .12, 0))], [.02, .006], BARK, BARE, 3)
    p = Plant("stones_moss", 80)
    for x, z, s in ((0, 0, .5), (.62, .22, .3), (-.5, .34, .26), (.16, -.55, .22), (-.42, -.4, .16), (.8, -.3, .13)):
        p.rock((x, .1 * s, z), (s, s * .72, s * .9), ROCK, BARE, 8, 5, .16, grime=.6)
        if s > .2:
            p.rock((x - .02, .2 * s, z), (s * .93, s * .66, s * .85), MOSS, GREEN, 8, 5, .1, smooth=True)
    p = Plant("path_stones", 81)
    for x, z, s in ((0, 0, .46), (.95, .28, .36), (-.88, .22, .40), (.38, -.72, .3), (-.42, .85, .27)):
        p.rock((x, -.03, z), (s, .13, s * .82), ROCK, (.86, .84, .8), 9, 4, .12, grime=.45)


def main():
    kit.plants.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for make in (ancient, dead, fallen, young, floor):
        make()
    mats = [bpy.data.materials.new(n) for n in ("bellhaven_painted", "bellhaven_foliage")]
    for p in kit.plants:
        p.build(mats)
    bpy.ops.export_scene.gltf(filepath=OUT, export_vertex_color="ACTIVE", export_animations=False, export_normals=True, export_tangents=False)
    for p in kit.plants:
        print(f"  {p.name}: {p.triangles()} triangles")
    print(f"wrote {OUT}: {len(kit.plants)} pieces, {os.path.getsize(OUT) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
