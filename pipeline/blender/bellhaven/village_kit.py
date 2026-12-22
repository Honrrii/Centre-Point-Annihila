"""ENV-004 village kit: Bellhaven's buildings and working props.

Built in code from Honri's reference paintings (Annihila.zip). Every piece is
original geometry with one shared material, so a cottage is one draw call.
Run from the repository root with the bpy module or Blender 4.3+:

    python3 pipeline/blender/bellhaven/village_kit.py
    blender -b -P pipeline/blender/bellhaven/village_kit.py

Writes game/assets/bellhaven/env004/village_kit.glb and prints the triangles.
Fronts face +Z and origins sit on the ground. Placement lives in
game/world/bellhaven/env004/village.gd. The graybox shells these stand in for
set the footprints: walls stay inside the existing collision, roofs overhang it.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector as V  # noqa: E402
from shapes import *  # noqa: E402,F403
from trim import *  # noqa: E402,F403

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "bellhaven", "env004", "village_kit.glb")
parts = []


def part(name, seed=1):
    p = Part(name, seed)
    parts.append(p)
    return p


# --- Homes --------------------------------------------------------------------

def cottage(name, seed, w=4.4, d=5.0, stone_h=1.0, wall_h=2.75, rise=2.5, plaster=PLAIN, shutters=TEAL, roof_tint=PLAIN, wood=OLD_OAK,
            layer=SHINGLE, boards=None, door_stone=False, trim=None, chim=(1, -1), porch=False, brick=False):
    """Stone foot, half-timbered walls, steep gable to the street."""
    p = part(name, seed)
    walls(p, w, d, 0, stone_h, STONE)
    quoins(p, w, d, 0, stone_h)
    walls(p, w - .06, d - .06, stone_h, wall_h, PLASTER, plaster)
    dx = -w * .2
    wx = w * .24
    gaps = {"f": [(dx, 1.35), (wx, 1.0)], "r": [(-d * .24, .9), (d * .22, .9)], "l": [(-d * .2, .9), (d * .24, .9)], "b": [(0, .9)]}
    framing(p, w, d, stone_h, wall_h, gaps=gaps, wood=wood, studs=2)
    with p.at(0, 0, d / 2):
        door(p, dx, w=.95, h=1.95, stone=door_stone, tint=PLANK if seed % 2 else (.36, .5, .5))
        window(p, wx, 1.2, .85, .95, shutters, box=True, wood=wood)
        vine(p, w / 2 - .1, .3, w / 2 - .25, 2.6, n=16)
    for sx, yaw in ((w / 2, 90), (-w / 2, -90)):
        with p.at(sx, 0, 0, yaw):
            for x in ((-d * .24, d * .22) if yaw > 0 else (-d * .2, d * .24)):
                window(p, x, 1.25, .72, .85, shutters, wood=wood)
    with p.at(0, 0, -d / 2, 180):
        window(p, 0, 1.25, .75, .85, None, wood=wood)
    gable(p, w - .06, d - .06, wall_h, rise, BOARDS if boards else PLASTER, plaster, bands=boards, wood=wood)
    with p.at(0, 0, d / 2):
        window(p, 0, wall_h + .5, .6, .7, None, wood=wood)
        bell(p, 0, wall_h + rise - .72, .34, 1.1)
    roof(p, w, d, wall_h, rise, layer=layer, tint=roof_tint, trim=trim, thick=.13 if layer != THATCH else .3)
    chimney(p, chim[0] * w * .2, chim[1] * d * .28, wall_h + rise * .25, wall_h + rise + .75, brick=brick)
    if porch:
        for s in (-1, 1):
            p.box((dx + s * .75, 1.1, d / 2 + .85), (.13, 2.2, .13), TIMBER, wood, along=1, grime=.4)
        with p.at(dx, 0, d / 2 + .45):
            roof(p, 1.5, 1.0, 2.2, .62, eave=.16, verge=.12, sag=.02, cols=3, rows=2, tails=False, tint=roof_tint, layer=layer)
    return p


def cottages():
    # HarborInfrastructure painting: a netmaker's house, boards striped teal and ochre.
    p = cottage("cottage_netmaker", 3, stone_h=1.45, boards=[TEAL, OCHRE, TEAL], shutters=None, trim=OLD_OAK, door_stone=True)
    with p.at(2.2, 0, .0, 90):
        net(p, -1.9, -.5, 1.2, 2.5, .16)
        rope(p, .1, .4)
        lobster_pot(p, .9, .5, yaw=80)
        lobster_pot(p, 1.65, .48, yaw=100)
        lobster_pot(p, 1.3, .5, y=.36, yaw=90)
    barrel(p, 1.75, 2.85)
    cottage("cottage_teal", 4, shutters=TEAL, plaster=CREAM, porch=True, roof_tint=(.92, .74, .5), rise=2.6)
    cottage("cottage_ochre", 6, shutters=OCHRE, plaster=(.86, .8, .7), roof_tint=SLATE, trim=TEAL, rise=2.4, brick=True, door_stone=True)
    cottage("cottage_hill", 7, w=4.0, d=4.4, wall_h=2.6, rise=2.2, shutters=TEAL, roof_tint=(1, .72, .42), chim=(-1, -1))
    cottage("cottage_thatch", 8, w=4.0, d=4.0, wall_h=2.5, rise=2.3, layer=THATCH, shutters=OCHRE, chim=(-1, 1), stone_h=1.3)


# --- Trades ---------------------------------------------------------------------

def tavern():
    """Two storeys, jettied, a railed gallery and a bell over the door."""
    p = part("tavern", 11)
    w, d = 4.5, 6.0
    walls(p, w, d, 0, 2.5, STONE)
    quoins(p, w, d, 0, 2.5)
    W, D = w + .7, d + .5
    for i in range(8):  # jetty joists
        p.box((-W / 2 + .2 + i * (W - .4) / 7, 2.46, 0), (.16, .2, D + .3), TIMBER, DARK_OAK)
    walls(p, W, D, 2.55, 4.85, PLASTER, CREAM)
    gaps = {"f": [(-1.35, 1.1), (1.35, 1.1), (0, 1.0)], "r": [(-1.7, .9), (0, .9), (1.7, .9)], "l": [(-1.7, .9), (0, .9), (1.7, .9)], "b": [(0, 1)]}
    framing(p, W, D, 2.55, 4.85, gaps=gaps, studs=4)
    with p.at(0, 0, d / 2):
        door(p, 0, w=1.15, h=2.0, stone=True, lamp=False)
        for s in (-1, 1):
            window(p, s * 1.45, .95, .95, 1.1, box=True)
            lantern(p, s * .85, 1.95, .05)
    with p.at(0, 0, D / 2):
        for x in (-1.35, 1.35):
            window(p, x, 3.35, .8, 1.0, TEAL)
        p.box((0, 3.6, .04), (.86, 1.9, .06), BOARDS, TEAL, along=1)
        # Gallery over the door.
        p.box((0, 2.62, .5), (3.2, .1, 1.0), TIMBER, OLD_OAK, along=0)
        for s in (-1, 1):
            p.beam((s * 1.4, 1.95, -.2), (s * 1.4, 2.55, .75), .12)
        for i in range(13):
            x = -1.5 + i * .25
            p.box((x, 3.05, .96), (.055 if i % 4 else .1, .8, .055 if i % 4 else .1), TIMBER, TEAL if i % 4 else OLD_OAK)
        for yy in (2.78, 3.44):
            p.box((0, yy, .96), (3.2, .08, .1), TIMBER, OLD_OAK)
    for s, yaw in ((1, 90), (-1, -90)):
        with p.at(s * W / 2, 0, 0, yaw):
            for x in (-1.7, 0, 1.7):
                window(p, x, 3.4, .72, .9, TEAL if x == 0 else None)
        with p.at(s * w / 2, 0, 0, yaw):
            for x in (-1.6, 1.3):
                window(p, x, 1.0, .85, .95)
    gable(p, W, D, 4.85, 3.0, BOARDS, bands=[OCHRE, OCHRE, TEAL])
    with p.at(0, 0, D / 2):
        window(p, 0, 5.3, .8, .9)
    roof(p, W, D, 4.85, 3.0, eave=.5, verge=.5, cols=9, rows=6, sag=.16)
    chimney(p, -.9, -1.6, 5.5, 8.9, .78)
    chimney(p, 1.5, 1.2, 5.2, 7.6, .56)
    with p.at(W / 2 - .3, 3.0, D / 2):
        sign(p, 0, .0, 0, "bell", TEAL, 1.15)
    # Drinkers' corner under the eaves.
    barrel(p, -1.95, d / 2 + .45)
    barrel(p, -1.45, d / 2 + .5, .85)


def smithy():
    """Blacksmith painting: open forge under a lean-to, bells hung to cool."""
    p = part("smithy", 12)
    w, d = 4.4, 5.0
    walls(p, w, d, 0, 1.9, STONE)
    quoins(p, w, d, 0, 1.9)
    walls(p, w - .04, d - .04, 1.9, 3.3, PLASTER, CREAM)
    framing(p, w, d, 1.9, 3.3, wood=(.34, .46, .48), studs=3)
    gable(p, w, d, 3.3, 2.1, BOARDS, bands=[OCHRE, TEAL, OCHRE], wood=(.34, .46, .48))
    roof(p, w, d, 3.3, 2.1, tint=(.7, .7, .74), trim=TEAL)
    with p.at(-w / 2, 0, 0, -90):
        window(p, 0, 1.0, .8, .8)
        door(p, 1.5, lamp=False)
    with p.at(w / 2, 0, 0, 90):
        window(p, 0, 2.15, .7, .7)
    # Lean-to: in front of the +Z wall, over the working floor.
    z0, z1, h0, h1 = d / 2, d / 2 + 2.55, 3.1, 2.35
    for x in (-2.1, 0.55, 2.1):
        p.box((x, h1 / 2, z1 - .1), (.24, h1, .24), TIMBER, OLD_OAK, along=1, grime=.5)
        p.box((x, .14, z1 - .1), (.42, .3, .42), ROCK, PLAIN, jitter=.03, grime=.8)
        for s in (-1, 1):
            if abs(x + s * .6) < 2.2:
                p.beam((x, h1 - .6, z1 - .1), (x + s * .55, h1 - .02, z1 - .1), .12)
    p.box((0, h1, z1 - .1), (4.7, .2, .22), TIMBER, OLD_OAK)
    n = V((0, z1 - z0 + .4, h0 - h1)).normalized()
    a, b = V((-2.5, h0 + .1, z0)), V((2.5, h0 + .1, z0))
    c, e = V((2.5, h1 + .0, z1 + .3)), V((-2.5, h1 + .0, z1 + .3))
    off = n * .13
    for i in range(5):
        for j in range(4):
            q = lambda u, v: (a.lerp(b, u)).lerp(e.lerp(c, u), v)
            P = [q(i / 5, j / 4), q((i + 1) / 5, j / 4), q((i + 1) / 5, (j + 1) / 4), q(i / 5, (j + 1) / 4)]
            L = (e - a).length / 2.6
            p.face([k + off for k in P], [(P[0].x / 2.6, j / 4 * L), (P[1].x / 2.6, j / 4 * L), (P[2].x / 2.6, (j + 1) / 4 * L), (P[3].x / 2.6, (j + 1) / 4 * L)], SHINGLE, (.7, .7, .74), n, grime=.3)
            p.flat(P, TIMBER, DARK_OAK, -n)
    p.beam(e + V((0, .06, 0)), c + V((0, .06, 0)), .09, .2)
    for x in (-2.5, 2.5):
        p.beam(V((x, h0 + .12, z0)), V((x, h1 + .04, z1 + .3)), .09, .22)
    for i in range(7):
        x = -2.2 + i * 4.4 / 6
        p.beam((x, h0 - .02, z0), (x, h1 - .06, z1 + .2), .1, tint=DARK_OAK)
    # Forge against the wall.
    p.box((-.75, .45, z0 + .55), (1.7, .9, 1.05), STONE, PLAIN, along=0, grime=.4, jitter=.02)
    p.box((-.75, 1.62, z0 + .22), (1.5, 1.5, .5), STONE, (.62, .58, .55), along=0, taper=.2)
    p.box((-.75, 2.9, z0 + .1), (.95, 1.5, .62), STONE, (.7, .67, .62), along=0)
    p.flat([(-1.2, .92, z0 + .48), (-.3, .92, z0 + .48), (-.38, 1.45, z0 + .48), (-.75, 1.62, z0 + .48), (-1.12, 1.45, z0 + .48)], METAL, (1, .45, .12), (0, 0, 1), kind=FIRE)
    for k in range(16):
        q = (-.75 + p.R.uniform(-.45, .45), .95, z0 + .75 + p.R.uniform(-.2, .2))
        hot = p.R.random() < .6
        p.rock(q, (.09, .07, .09), ROCK, (1, .4, .1) if hot else (.2, .18, .18), 5, 3, .2, kind=FIRE if hot else 0)
    chimney(p, -.75, z0 - .1, 3.6, 6.3, .8)
    # Anvil on its stump, quench tub, tools.
    p.lathe([(.32, 0), (.27, .1), (.25, .5)], BARK, PLAIN, 9, (1.0, 0, z0 + 1.35))
    p.box((1.0, .56, z0 + 1.35), (.3, .12, .2), METAL, IRON)
    p.box((1.0, .68, z0 + 1.35), (.18, .14, .12), METAL, IRON)
    p.box((1.0, .8, z0 + 1.35), (.52, .12, .18), METAL, IRON)
    p.beam((1.24, .81, z0 + 1.35), (1.5, .83, z0 + 1.35), .08, layer=METAL, tint=IRON)
    barrel(p, 1.75, z0 + 1.9, .8, water=True)
    crate(p, -1.75, z0 + 1.75, .75, fill="coal")
    for i in range(6):
        x = .55 + i * .25
        p.beam((x, 1.95, z0 + .06), (x, 1.35 + .08 * (i % 3), z0 + .06), .03, tint=PALE_OAK)
        p.box((x, 1.34 + .08 * (i % 3), z0 + .07), (.12, .08, .06), METAL, IRON)
    p.box((1.2, 1.96, z0 + .05), (1.8, .1, .06), TIMBER, OLD_OAK)
    for x, s in ((-1.6, 1.3), (-1.05, .8), (1.15, 1.0), (1.55, 1.4)):
        bell(p, x, h1 - .5 * s - .1, z1 - .1, s)
    with p.at(-w / 2 - .4, 0, -1.2, 90):
        logs(p, 0, 0, 1.3, 4)
    with p.at(2.2, 1.95, z1 - .1, 90):
        sign(p, 0, 0, 0, "anvil", OCHRE, .8)


def boathouse():
    p = part("boathouse", 13)
    w, d, wall_h, rise = 4.0, 3.5, 2.7, 1.7
    walls(p, w, d, 0, .5, STONE)
    quoins(p, w, d, 0, .5, False)
    n = 6
    for k in "fbrl":
        x, z, yaw, W = sides(w, d)[k]
        with p.at(x, 0, z, yaw):
            for i in range(n):
                y0, y1 = .5 + (wall_h - .5) * i / n, .5 + (wall_h - .5) * (i + 1) / n
                p.flat([(-W / 2, y0, 0), (W / 2, y0, 0), (W / 2, y1, 0), (-W / 2, y1, 0)], BOARDS, TEAL if i in (0, 1, 3, 4) else OCHRE, (0, 0, 1), grime=.4 if i == 0 else .1)
    framing(p, w, d, .5, wall_h, wood=WHITEWASH, studs=2, gaps={"f": [(0, 2.0)]}, brace=False)
    gable(p, w, d, wall_h, rise, BOARDS, bands=[OCHRE, TEAL], wood=WHITEWASH)
    with p.at(0, 0, d / 2):
        p.box((0, 1.15, .02), (1.9, 2.3, .05), BOARDS, (.3, .26, .22), along=1)
        for s in (-1, 1):
            p.box((s * .48, 1.15, .08), (.92, 2.2, .07), BOARDS, PLANK, along=1)
            for y in (.35, 1.1, 1.95):
                p.box((s * .48, y, .13), (.86, .1, .04), TIMBER, OLD_OAK)
            p.beam((s * .1, .4, .13), (s * .86, 1.9, .13), .09, .035, up=(0, 0, 1))
        p.box((0, 2.42, .08), (2.4, .2, .2), TIMBER, WHITEWASH)
        lantern(p, 1.35, 1.9, .05)
        lantern(p, -1.35, 1.9, .05)
        bell(p, 0, wall_h + rise - .75, .36, 1.3)
    with p.at(w / 2, 0, 0, 90):
        window(p, 0, 1.3, .8, .8, wood=WHITEWASH)
        for i in range(3):
            p.beam((-1.35, 1.0 + i * .28, .12), (1.2, 1.05 + i * .28, .12), .05, tint=PALE_OAK)
            p.box((1.3, 1.06 + i * .28, .12), (.36, .16, .04), TIMBER, PALE_OAK)
    with p.at(-w / 2, 0, 0, -90):
        net(p, -1.3, 1.2, .9, 2.3, .14)
        barrel(p, 1.2, .5)
        rope(p, .4, .45)
    roof(p, w, d, wall_h, rise, tint=(.9, .84, .8), trim=WHITEWASH)
    return p


def warehouse():
    """The long harbor warehouse on piles, with its crane and landing stage."""
    p = part("warehouse", 14)
    w, d = 5.6, 9.5
    deck = .35
    for x in range(-2, 3):
        for z in range(-3, 4):
            if abs(x) == 2 or abs(z) == 3:
                p.lathe([(.17, -3.6), (.15, deck)], TIMBER, DARK_OAK, 7, (x * 1.95, 0, z * 2.05), grime=.7, smooth=True)
    for i in range(34):
        z = -6.6 + i * .4
        p.box((0, deck, z), (8.4 + p.R.uniform(-.1, .1), .09, .38), TIMBER, OLD_OAK, along=0, vary=.16, grime=.25)
    for sx in (-1, 1):
        for sz in (-1, 0, 1):
            p.box((sx * 1.9, -1.5, sz * 3.6), (1.2, 3.6, 1.2), STONE, PLAIN, along=0, taper=.12, grime=1)
    with p.at(0, deck + .04, -.6):
        n = 7
        H = 2.9
        for k in "fbrl":
            x, z, yaw, W = sides(w, d)[k]
            with p.at(x, 0, z, yaw):
                for i in range(n):
                    y0, y1 = H * i / n, H * (i + 1) / n
                    col = TEAL if k in "fr" else OCHRE
                    p.flat([(-W / 2, y0, 0), (W / 2, y0, 0), (W / 2, y1, 0), (-W / 2, y1, 0)], BOARDS, p.vary(col, .12), (0, 0, 1), grime=.3 if i == 0 else .08)
        framing(p, w, d, 0, H, wood=WHITEWASH, studs=4, gaps={"f": [(0, 2.2)], "r": [(-3, .8), (-1, .8), (1, .8), (3, .8)], "l": [(-3, .8), (0, 1.0), (3, .8)]}, brace=True)
        gable(p, w, d, H, 2.3, BOARDS, bands=[OCHRE], wood=WHITEWASH)
        with p.at(0, 0, d / 2):
            p.flat([(-1, 0, .04), (1, 0, .04), (1, 2.3, .04), (-1, 2.3, .04)], BOARDS, (.18, .15, .13), (0, 0, 1))
            for i in range(3):
                crate(p, -.6 + i * .6, .1, .5, y=.02)
            for s in (-1, 1):
                with p.at(s * 1.05, 0, .08, s * 38):
                    p.box((s * .5, 1.12, 0), (1.0, 2.2, .07), BOARDS, PLANK, along=1)
                    for y in (.4, 1.8):
                        p.box((s * .5, y, .05), (.92, .1, .04), TIMBER, OLD_OAK)
            p.box((0, 2.42, .08), (2.6, .22, .2), TIMBER, WHITEWASH)
            p.box((0, 3.5, .05), (.9, .9, .05), BOARDS, (.18, .15, .13), along=1)
            lantern(p, 1.6, 2.0, .05)
            lantern(p, -1.6, 2.0, .05)
            bell(p, -1.95, 1.35, .3, 1.2)
            # The crane beam and its block.
            p.beam((0, H + 2.05, -.6), (0, H + 2.05, 2.1), .22)
            p.beam((0, H + 1.2, .05), (0, H + 1.95, 1.3), .14)
            p.lathe([(.14, -.05), (.14, .05)], TIMBER, DARK_OAK, 8, (0, H + 1.75, 1.85))
            for s in (-1, 1):
                p.beam((s * .1, H + 1.75, 1.85), (s * .1, 1.15, 1.85), .025, layer=WEAVE, kind=0)
            crate(p, 0, 1.85, .8, y=.45, yaw=12)
        for s, yaw in ((1, 90), (-1, -90)):
            with p.at(s * w / 2, 0, 0, yaw):
                for x in (-3, -1, 1, 3):
                    window(p, x, 1.15, .62, .85, wood=WHITEWASH)
        roof(p, w, d, H, 2.3, eave=.55, verge=.5, cols=12, rows=6, sag=.24, trim=WHITEWASH, moss=.6)
        # Cupola with the harbor bell.
        with p.at(0, H + 2.25, -1.5):
            p.box((0, .15, 0), (.75, .5, .75), TIMBER, OLD_OAK)
            for sx in (-1, 1):
                for sz in (-1, 1):
                    p.box((sx * .28, .75, sz * .28), (.08, .8, .08), TIMBER, OLD_OAK, along=1)
            bell(p, 0, .55, 0, 1.3)
            hip_roof(p, .42, 1.12, .55, 4, METAL, BRONZE, .15, finial=False, seg=3)
            p.lathe([(.03, 1.6), (.0, 2.1)], METAL, BRONZE, 5)
    y = deck + .05
    for q in ([(4.1, 6.9), (4.1, -6.5)], [(-4.1, 6.9), (-4.1, 1.5)]):
        with p.at(0, y, 0):
            fence(p, q, .95, 2, 1.9)
    with p.at(0, y, 0):
        for i, (x, z) in enumerate([(3.3, 2.4), (3.35, 1.2), (3.3, -2.0), (3.4, -3.2)]):
            crate(p, x, z, .62, yaw=i * 23, fill=["fish", "potato", None, "apple"][i])
        barrel(p, 3.35, .2)
        barrel(p, 3.4, -4.6)
        barrel(p, -3.3, 5.3)
        for i in range(3):
            lobster_pot(p, -3.4, 2.4 + i * .72, yaw=90)
        lobster_pot(p, -3.4, 2.8, y=.36, yaw=90)
        rope(p, 2.6, 5.7)
        rope(p, -2.2, 6.0)
    for x, z in ((4.1, 6.9), (-4.1, 6.9)):
        with p.at(0, deck, 0):
            post_lamp(p, x, z, 2.7)
    # Ladder to the water.
    for s in (-1, 1):
        p.beam((4.3, 1.0, 4 + s * .22), (4.3, -2.4, 4 + s * .22), .07)
    for i in range(9):
        p.beam((4.3, .7 - i * .33, 3.78), (4.3, .7 - i * .33, 4.22), .05)


def watermill():
    p = part("watermill", 15)
    w, d = 5.6, 5.8
    walls(p, w, d, -.5, 3.0, STONE)
    quoins(p, w, d, -.3, 3.0)
    W, D = w + .5, d + .5
    walls(p, W, D, 3.0, 5.2, PLASTER, CREAM)
    framing(p, W, D, 3.0, 5.2, studs=4, gaps={"f": [(0, 1.9)], "r": [(0, .9)], "l": [(0, .9)]})
    gable(p, W, D, 5.2, 2.7, BOARDS, bands=[TEAL, OCHRE, TEAL])
    roof(p, W, D, 5.2, 2.7, eave=.55, verge=.5, cols=9, rows=6, sag=.18, moss=.6)
    chimney(p, 1.2, -1.6, 6.2, 8.9, .7)
    with p.at(0, 0, d / 2):
        door(p, -.8, w=1.5, h=2.2, stone=True)
        window(p, 1.5, 1.2, .7, .8)
        steps(p, -.8, .5, 2.2, 3)
        sack(p, 1.2, .5)
        sack(p, 1.65, .7, yaw=30)
        barrel(p, 2.3, .6)
    with p.at(0, 0, D / 2):
        window(p, 0, 3.8, 1.7, .9)
        bell(p, 0, 7.0, .4, 1.5)
    for s, yaw in ((1, 90), (-1, -90)):
        with p.at(s * W / 2, 0, 0, yaw):
            window(p, 0, 3.8, .8, .9, TEAL)
    # Flume, carrying the stream to the top of the wheel on +X.
    p.box((4.1, 5.35, -2.2), (1.1, .1, 7.4), TIMBER, OLD_OAK)
    for s in (-1, 1):
        p.box((4.1 + s * .55, 5.55, -2.2), (.09, .45, 7.4), TIMBER, OLD_OAK, grime=.5)
    for z in (-5.4, -3.0):
        for s in (-1, 1):
            p.beam((4.1 + s * .9, -1.2, z), (4.1 + s * .5, 5.3, z), .18, grime=.4)
        p.beam((3.4, 2.0, z), (4.8, 3.6, z), .11)
    p.box((4.9, 1.2, 0), (.6, 4.4, .9), STONE, PLAIN, along=0, taper=.15, grime=.9)

    q = part("mill_rotor", 16)  # turns about X, origin at the axle
    R, half = 2.35, .5
    for s in (-1, 1):
        pts = [(s * half, R * math.cos(a), R * math.sin(a)) for a in [i * math.tau / 16 for i in range(17)]]
        for a, b in zip(pts, pts[1:]):
            q.beam(a, b, .1, .3, tint=DARK_OAK, up=(1, 0, 0), grime=.6)
        for i in range(8):
            a = i * math.tau / 8
            q.beam((s * half, 0, 0), (s * half, R * math.cos(a), R * math.sin(a)), .12, .14, up=(1, 0, 0))
    for i in range(16):
        a = (i + .5) * math.tau / 16
        with q.at(0, R * math.cos(a), R * math.sin(a), pitch=math.degrees(a)):
            q.box((0, .02, .16), (half * 2, .05, .42), TIMBER, OLD_OAK, along=0, grime=.7)
    q.beam((-1.4, 0, 0), (1.0, 0, 0), .26)


def windmill():
    p = part("windmill", 17)
    prof = [(2.9, -.8), (2.75, .6), (2.45, 2.6), (2.2, 4.8), (2.05, 6.4)]
    p.lathe(prof, STONE, PLAIN, 14, smooth=False, caps=False, vary=0)
    for i in range(70):
        a, y = p.R.random() * math.tau, p.R.uniform(0, 6)
        r = 2.88 - y * .13
        with p.at(math.cos(a) * r, y, math.sin(a) * r, 90 - math.degrees(a)):
            p.box((0, 0, 0), (p.R.uniform(.25, .5), p.R.uniform(.18, .32), .16), ROCK, PLAIN, jitter=.03, grime=.7 if y < 1 else .1)
    for i in range(6):
        a = (i + .5) * math.tau / 6
        with p.at(math.cos(a) * 2.7, 0, math.sin(a) * 2.7, 90 - math.degrees(a)):
            p.box((0, .8, .1), (.8, 2.4, .7), STONE, PLAIN, along=0, taper=.35, grime=.8)
    p.lathe([(2.25, 6.3), (2.4, 6.5), (2.4, 7.3), (2.3, 7.4)], BOARDS, OCHRE, 14, smooth=False, vary=0)
    for i in range(14):
        a = i * math.tau / 14
        p.beam((2.42 * math.cos(a), 6.35, 2.42 * math.sin(a)), (2.42 * math.cos(a), 7.35, 2.42 * math.sin(a)), .14, tint=TEAL)
    hip_roof(p, 2.35, 7.35, 2.5, 12, over=.5)
    with p.at(0, 0, 2.82):
        door(p, 0, 0, 1.1, 2.0, stone=True)
        steps(p, 0, .3, 1.8, 3)
    with p.at(0, 0, 2.35, 0):
        window(p, 0, 4.3, .7, .9, TEAL)
    for i, x in enumerate((-1.9, -1.4, -2.3, 1.9)):
        sack(p, x, 3.1 + (i % 2) * .3, yaw=i * 40)
    barrel(p, 2.4, 2.9)
    crate(p, 2.9, 2.2, .7, yaw=20, fill="grain")
    p.beam((0, 7.0, 1.6), (0, 7.15, 3.15), .34)

    s = part("windmill_sails", 18)  # turns about Z, origin at the hub
    s.box((0, 0, 0), (.5, .5, .42), TIMBER, DARK_OAK)
    for k in range(4):
        with s.at(0, 0, 0, roll=k * 90 + 20):
            s.beam((0, 0, 0), (0, 5.4, 0), .16, tint=OLD_OAK)
            for x in (.12, 1.35):
                s.beam((x, 1.0, .02), (x, 5.3, .02), .06, tint=OLD_OAK)
            for i in range(9):
                s.beam((0, 1.05 + i * .53, .02), (1.38, 1.05 + i * .53, .02), .05, tint=OLD_OAK)
            for i in range(4):
                y0, y1 = 1.6 + i * .85, 2.45 + i * .85
                b = .1
                s.flat([(.12, y0, .07), (1.3, y0, .07 + b), (1.3, y1, .07 + b), (.12, y1, .07)], CLOTH, WHITEWASH, (0, 0, 1), grime=.2)
                s.flat([(.12, y0, .06), (1.3, y0, .06 + b), (1.3, y1, .06 + b), (.12, y1, .06)], CLOTH, WHITEWASH, (0, 0, -1), grime=.2)


def farmhouse():
    p = part("farmhouse", 19)
    w, d = 9.0, 4.8
    walls(p, w, d, 0, 2.5, STONE)
    quoins(p, w, d, 0, 2.5)
    with p.at(0, 0, d / 2):
        door(p, 0, h=2.0)
        for x in (-3, -1.6, 1.7):
            window(p, x, 1.0, .75, .85, TEAL)
    with p.at(0, 0, 0, 90):
        gable(p, d, w, 2.5, 2.6, STONE, frame=False)
        roof(p, d, w, 2.5, 2.6, eave=.55, verge=.45, layer=THATCH, thick=.34, cols=9, rows=5, sag=.18, moss=.2)
    chimney(p, -3.2, -.4, 4.0, 6.5, .75)
    # Barn wing, striped boards.
    with p.at(5.6, 0, .6):
        walls(p, 4.4, 6.4, 0, .9, STONE)
        for k in "fbrl":
            x, z, yaw, W = sides(4.4, 6.4)[k]
            with p.at(x, 0, z, yaw):
                for i in range(5):
                    p.flat([(-W / 2, .9 + i * .46, 0), (W / 2, .9 + i * .46, 0), (W / 2, 1.36 + i * .46, 0), (-W / 2, 1.36 + i * .46, 0)], BOARDS, [OCHRE, TEAL][i % 2], (0, 0, 1))
        framing(p, 4.4, 6.4, .9, 3.2, studs=2, gaps={"f": [(0, 2.2)]})
        with p.at(0, 0, 3.2):
            for s in (-1, 1):
                p.box((s * .55, 1.25, .07), (1.06, 2.4, .08), BOARDS, PLANK, along=1)
                p.beam((s * .1, .3, .13), (s * 1.0, 2.2, .13), .1, .04, up=(0, 0, 1))
            bell(p, 1.7, 1.7, .3, 1.2)
        gable(p, 4.4, 6.4, 3.2, 2.9, BOARDS, bands=[OCHRE])
        roof(p, 4.4, 6.4, 3.2, 2.9, eave=.5, verge=.5, layer=THATCH, thick=.36, cols=8, rows=5, sag=.16, moss=.2)
    logs(p, -3.9, d / 2 + .5, 1.2, 3)
    for i, (x, z, y) in enumerate(((2.6, 3.0, 0), (3.2, 3.1, 0), (2.9, 3.05, .42))):
        hay(p, x, z, y, 4 * i)


def hay(p, x, z, y=0, yaw=0):
    with p.at(x, y, z, yaw):
        p.box((0, .22, 0), (.85, .42, .48), THATCH, (.9, .82, .6), along=0, jitter=.02)
        for q in (-.2, .2):
            p.box((q, .22, 0), (.03, .44, .5), WEAVE, OLD_OAK)


def monastery():
    """The hilltop hall as the painting's hillside monastery: pale stone, a bell
    tower, an arcade and the open rotunda. Fits the hall's 12 x 7 footprint."""
    p = part("monastery", 20)
    PALE = (.95, .9, .8)
    warm = (.86, .7, .52)
    # Chapel.
    with p.at(-3.2, 0, 0):
        walls(p, 5.2, 6.6, 0, 4.4, PLASTER, PALE)
        quoins(p, 5.2, 6.6, 0, 4.4)
        gable(p, 5.2, 6.6, 4.4, 2.1, PLASTER, PALE, frame=False)
        roof(p, 5.2, 6.6, 4.4, 2.1, tint=warm, cols=8, rows=5, trim=PALE_OAK)
        with p.at(0, 0, 3.3):
            door(p, 0, w=1.3, h=2.2, stone=True)
            window(p, 0, 3.4, .9, 1.2)
        for s, yaw in ((1, 90), (-1, -90)):
            with p.at(s * 2.6, 0, 0, yaw):
                for x in (-2, 0, 2):
                    window(p, x, 1.9, .6, 1.5)
    # Bell tower.
    with p.at(.9, 0, -1.7):
        walls(p, 2.6, 2.6, 0, 9.4, PLASTER, PALE)
        quoins(p, 2.6, 2.6, 0, 9.4)
        for y in (5.0, 8.2, 11.4):
            p.box((0, y, 0), (3.0, .26, 3.0), ROCK, PALE, jitter=.02)
        for sx in (-1, 1):
            for sz in (-1, 1):
                p.box((sx * 1.05, 9.9, sz * 1.05), (.55, 3.0, .55), PLASTER, PALE, along=1)
        for yaw in (0, 90, 180, 270):
            with p.at(0, 0, 0, yaw):
                for i in range(6):
                    a = math.pi * (i + .5) / 6
                    with p.at(math.cos(a) * .85, 10.6 + math.sin(a) * .6, 1.05, roll=math.degrees(a) - 90):
                        p.box((0, 0, 0), (.46, .4, .5), ROCK, PALE, jitter=.01)
                if yaw != 180:
                    window(p, 0, 5.8, .5, 1.3)
        bell(p, 0, 8.9, 0, 4.2)
        p.lathe([(1.45, 11.5), (1.3, 12.0), (.95, 12.7), (.5, 13.2), (.18, 13.5), (.1, 13.9), (.0, 14.9)], METAL, BRONZE, 12)
    # Rotunda.
    with p.at(4.3, 0, .6):
        for i in range(8):
            a = (i + .5) * math.tau / 8
            p.lathe([(.32, 0), (.26, .3), (.22, 2.6), (.34, 2.9)], ROCK, PALE, 8, (math.cos(a) * 2.3, 0, math.sin(a) * 2.3), grime=.3)
            b = a + math.tau / 8
            q0, q1 = V((math.cos(a) * 2.3, 3.1, math.sin(a) * 2.3)), V((math.cos(b) * 2.3, 3.1, math.sin(b) * 2.3))
            p.beam(q0, q1, .5, .5, tint=PALE, layer=PLASTER)
            m = (q0 + q1) / 2
            for s in (0, 1):
                e = (q0, q1)[s]
                p.beam(e.lerp(m, .12) - V((0, .55, 0)), e.lerp(m, .75) - V((0, .1, 0)), .36, .3, tint=PALE, layer=PLASTER)
            lantern(p, m.x * .96, 2.35, m.z * .96, True)
        p.lathe([(2.8, 0), (2.8, .18)], COBBLE, PALE, 16, smooth=False)
        hip_roof(p, 2.55, 3.35, 1.3, 8, tint=warm, over=.45, finial=False)
        p.lathe([(1.15, 4.3), (1.15, 5.2)], PLASTER, PALE, 8, smooth=False)
        hip_roof(p, 1.2, 5.15, 1.1, 8, tint=warm, over=.35)


def watchtower():
    p = part("watchtower", 21)
    w = 4.4
    for i, (y0, y1, a, b) in enumerate(((-2.5, 2.0, 5.2, 4.8), (2.0, 5.6, 4.8, 4.4))):
        for yaw in (0, 90, 180, 270):
            with p.at(0, 0, 0, yaw):
                p.flat([(-a / 2, y0, a / 2), (a / 2, y0, a / 2), (b / 2, y1, b / 2), (-b / 2, y1, b / 2)], STONE, PLAIN, (0, 0, 1), grime=[1, 1, .2, .2] if i == 0 else .2)
    quoins(p, 4.7, 4.7, 0, 5.4)
    with p.at(0, 0, 2.36):
        door(p, 0, 1.2, 1.0, 1.9, stone=True)
        for i in range(6):
            p.box((.0 + .9 + i * .3, 1.15 - i * .2, .7), (.32, .1, 1.1), TIMBER, OLD_OAK, along=2)
        p.box((0, 1.15, .7), (1.6, .1, 1.2), TIMBER, OLD_OAK)
        for x in (-.7, .7):
            p.box((x, .3, 1.2), (.14, 1.8, .14), TIMBER, OLD_OAK, along=1)
    for yaw in (90, -90, 180):
        with p.at(0, 0, 0, yaw):
            with p.at(0, 0, 2.3):
                window(p, 0, 3.0, .36, 1.0)
    W = 5.6
    for i in range(4):
        with p.at(0, 0, 0, i * 90):
            for x in (-1.8, -.6, .6, 1.8):
                p.box((x, 5.45, 2.5), (.3, .5, .6), ROCK, PLAIN, taper=-.2)
            p.box((0, 5.8, W / 2 - .1), (W, .22, .24), TIMBER, OLD_OAK)
            p.flat([(-W / 2, 5.9, W / 2), (W / 2, 5.9, W / 2), (W / 2, 6.8, W / 2), (-W / 2, 6.8, W / 2)], PLASTER, CREAM, (0, 0, 1))
            p.flat([(-W / 2, 5.9, W / 2 - .12), (W / 2, 5.9, W / 2 - .12), (W / 2, 6.8, W / 2 - .12), (-W / 2, 6.8, W / 2 - .12)], BOARDS, PLANK, (0, 0, -1))
            for x in (-2.7, -1.35, 0, 1.35, 2.7):
                p.box((x, 6.35, W / 2 + .02), (.16, .95, .12), TIMBER, TEAL)
            p.box((0, 6.85, W / 2 - .05), (W + .1, .14, .3), TIMBER, TEAL)
            for s in (-1, 1):
                p.beam((s * 1.6, 7.6, 1.6), (s * .9, 8.6, 1.6), .1)
    p.box((0, 5.85, 0), (W - .1, .16, W - .1), TIMBER, OLD_OAK)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.box((sx * 1.6, 7.3, sz * 1.6), (.2, 2.9, .2), TIMBER, OLD_OAK, along=1)
    bell(p, 0, 7.0, 0, 3.4)
    p.beam((-1.7, 8.45, 0), (1.7, 8.45, 0), .2)
    hip_roof(p, 2.35, 8.65, 1.9, 4, over=.5)
    p.lathe([(.25, 6.9), (.36, 7.15)], METAL, IRON, 8, (-2.3, 0, 2.3))
    p.rock((-2.3, 7.25, 2.3), (.26, .22, .26), ROCK, (1, .45, .1), 6, 3, .3, False, kind=FIRE)
    # The rock it stands on.
    for i in range(15):
        a = i * math.tau / 15
        r = p.R.uniform(2.8, 4.6)
        s = p.R.uniform(1.1, 2.3)
        p.rock((math.cos(a) * r, -1.7 + p.R.uniform(-.4, .5), math.sin(a) * r), (s, s * .85, s), ROCK, PLAIN, 8, 5, .22, grime=.6)


def bridge():
    """Timber and stone dressing over the existing crossing deck (4 x 10, top at .85)."""
    p = part("bridge", 22)
    for i in range(26):
        z = -5 + .2 + i * .385
        p.box((0, .845, z), (3.7 + p.R.uniform(-.06, .06), .06, .365), TIMBER, OLD_OAK, along=0, vary=.18, grime=.25)
    for sx in (-1, 1):
        p.box((sx * 1.9, .72, 0), (.22, .34, 10.1), TIMBER, OLD_OAK, along=2, grime=.4)
        pts = [(sx * 1.92, .5 - 1.3 * abs(t) ** 2.2, t * 4.2) for t in (-1, -.6, -.3, 0, .3, .6, 1)]
        for a, b in zip(pts, pts[1:]):
            p.beam(a, b, .2, .24, tint=DARK_OAK)
        for z in (-4.8, 4.8):
            p.box((sx * 1.95, .1, z), (.8, 1.9, 1.1), STONE, PLAIN, along=0, jitter=.03, taper=.08, grime=.9)
        with p.at(sx * 1.92, .85, 0):
            fence(p, [(0, -4.6), (0, 4.6)], .85, 2, 1.55)
            fence(p, [(0, -4.6), (0, 4.6)], .5, 1, 1.55, ropes=True)
        for z in (-4.75, 4.75):
            with p.at(sx * 1.98, .55, z, 0 if sx > 0 else 180):
                post_lamp(p, 0, 0, 2.9)


def stall():
    """Marketstall painting: striped canvas on heavy posts, dried goods overhead."""
    p = part("market_stall", 23)
    for sx in (-1, 1):
        for z, h in ((-.8, 2.75), (.8, 2.25)):
            p.box((sx * 1.6, h / 2, z), (.16, h, .16), TIMBER, OLD_OAK, along=1, grime=.4)
        p.beam((sx * 1.6, 2.7, -.8), (sx * 1.6, 2.2, .85), .12)
        p.beam((sx * 1.6, 1.7, .8), (sx * 1.1, 2.18, .8), .1)
    p.beam((-1.75, 2.72, -.8), (1.75, 2.72, -.8), .14)
    p.beam((-1.75, 2.24, .82), (1.75, 2.24, .82), .14)
    n = 10
    for i in range(n):
        x0, x1 = -1.95 + 3.9 * i / n, -1.95 + 3.9 * (i + 1) / n
        col = OCHRE if i % 2 else WHITEWASH
        prev = None
        for j in range(5):
            t = j / 4
            y, z = 2.86 - .62 * t - .1 * math.sin(math.pi * t), -1.0 + 2.25 * t
            if prev:
                for s in (1, -1):
                    p.flat([(x0, prev[0] + s * .008, prev[1]), (x1, prev[0] + s * .008, prev[1]), (x1, y + s * .008, z), (x0, y + s * .008, z)], CLOTH, col, (0, s, 0))
            prev = (y, z)
        for s in (1, -1):
            p.flat([(x0, prev[0], prev[1] + s * .006), (x1, prev[0], prev[1] + s * .006), (x1, prev[0] - .2, prev[1] + s * .006 + .02), ((x0 + x1) / 2, prev[0] - .3, prev[1] + s * .006 + .02), (x0, prev[0] - .2, prev[1] + s * .006 + .02)], CLOTH, col, (0, 0, s), kind=SWING)
    p.box((0, .45, .1), (3.1, .9, 1.1), BOARDS, PLANK, along=1, grime=.3)
    p.box((0, .93, .1), (3.35, .08, 1.3), TIMBER, OLD_OAK, jitter=.01)
    p.box((.4, .7, .67), (1.1, .5, .03), CLOTH, TEAL)
    for i, what in enumerate(["apple", "bread", "cabbage", "potato", "pumpkin"]):
        x = -1.25 + i * .62
        with p.at(x, .97, .2, pitch=14):
            p.box((0, .06, 0), (.56, .12, .7), WEAVE, OLD_OAK, along=0, skip="t")
            heap(p, 0, .12, 0, .25, what)
    for i in range(11):
        x = -1.4 + i * .28
        if i % 3 == 2:
            p.rock((x, 1.98, .78), (.05, .16, .05), GRASS, (.7, .75, .5), 5, 4, .25, False, kind=SWING)
        else:
            p.rock((x, 1.95, .78), (.035, .16, .06), CLOTH, (.75, .36, .16) if i % 2 else (.55, .6, .62), 6, 4, .06, False, kind=SWING)
        p.beam((x, 2.2, .78), (x, 2.08, .78), .012, layer=WEAVE, kind=SWING)
    bell(p, -1.6, 1.35, .98, 1.0)
    crate(p, -1.95, 1.15, .55, yaw=10, fill="potato")
    crate(p, 1.95, 1.1, .55, yaw=-14, fill="apple")
    sack(p, 2.2, .3)
    bench(p, 0, 1.25, 1.6)


# --- Dressing kits: one mesh each, so a corner of the village is one draw --------

def dressing():
    p = part("supper_spread", 31)  # on the existing supper table: top at y .9 (origin on the ground)
    for i in range(8):
        x, z = (-.28 if i % 2 else .28), -1.2 + i * .34
        p.lathe([(.12, 0), (.15, .02)], METAL, (.7, .62, .5), 9, (x, .92, z))
        if i % 3:
            p.rock((x, .96, z), (.07, .04, .06), SOIL, (.8, .5, .25), 6, 3, .1, smooth=True)
        mug(p, x * .55, .92, z + .14)
    for z in (-.8, .3, 1.1):
        p.lathe([(.028, 0), (.032, .16)], CLOTH, WHITEWASH, 6, (0, .92, z))
        p.rock((0, 1.11, z), (.014, .035, .014), CLOTH, (1, .6, .2), 5, 3, 0, False, kind=FIRE)
    with p.at(0, .92, -.25):
        p.box((0, .05, 0), (.4, .1, .3), WEAVE, OLD_OAK)
        heap(p, 0, .1, 0, .16, "apple")
    p.lathe([(.1, 0), (.12, .1), (.07, .24), (.08, .28)], METAL, COPPER, 9, (.02, .92, .75))

    p = part("fishing_corner", 32)
    lobster_pot(p, -.9, 0, yaw=20)
    lobster_pot(p, -.2, .1, yaw=-10)
    lobster_pot(p, -.55, .05, y=.36, yaw=5)
    barrel(p, .6, 0)
    rope(p, 1.25, .25)
    crate(p, 1.35, -.45, .6, yaw=15, fill="fish")
    for i in range(3):
        p.beam((.3 + i * .1, 0, -.35), (-.1 + i * .22, 2.1, -.55), .045, tint=PALE_OAK)
    for i in range(5):
        p.rock((.95 + i * .13, .08, .75 + (i % 2) * .12), (.08, .08, .08), CLOTH, [RED, OCHRE, WHITEWASH][i % 3], 7, 5, .02, False, smooth=True)

    p = part("produce_corner", 33)
    crate(p, -.7, 0, .6, yaw=8, fill="cabbage")
    crate(p, 0, .1, .6, yaw=-6, fill="apple")
    crate(p, .66, -.05, .6, yaw=12, fill="pumpkin")
    crate(p, -.35, -.62, .6, yaw=3)
    crate(p, -.33, -.6, .5, y=.52, yaw=24, fill="potato")
    sack(p, .5, -.65)
    sack(p, .95, -.6, yaw=70, s=.9)
    for x, z in ((1.25, .15), (1.4, -.2)):
        p.rock((x, .14, z), (.2, .16, .2), CLOTH, (.85, .42, .1), 9, 5, .04, smooth=True)

    p = part("garden_bed", 34)
    p.box((0, .12, 0), (2.6, .24, 1.1), SOIL, (.6, .5, .42), along=0, grime=.4)
    for z in (-.58, .58):
        p.box((0, .16, z), (2.8, .3, .1), TIMBER, OLD_OAK, grime=.6)
    for x in (-1.36, 1.36):
        p.box((x, .16, 0), (.1, .3, 1.2), TIMBER, OLD_OAK, grime=.6)
    for i in range(7):
        for j in range(2):
            x, z = -1.1 + i * .37, -.26 + j * .52
            if i < 4:
                for k in range(7):
                    a = k * .9
                    s = .13 - k * .008
                    p.rock((x + math.cos(a) * s, .28 + k * .012, z + math.sin(a) * s), (.09, .05, .09), GRASS, p.vary((.62, .85, .5), .15), 5, 3, .15, False)
            else:
                p.rock((x, .34, z), (.13, .11, .13), CLOTH, (.85, .42, .1), 8, 4, .04, smooth=True)
                for k in range(4):
                    p.rock((x + p.R.uniform(-.18, .18), .32, z + p.R.uniform(-.2, .2)), (.12, .04, .1), GRASS, (.55, .7, .35), 5, 2, .2, False)

    p = part("woodpile", 35)
    logs(p, 0, 0, 1.6, 4)
    p.lathe([(.27, 0), (.24, .45)], BARK, PLAIN, 9, (1.35, 0, .2))
    p.flat([(1.35 + .24 * math.cos(k * .698), .452, .2 + .24 * math.sin(k * .698)) for k in range(9)], TIMBER, PALE_OAK, (0, 1, 0))
    p.beam((1.4, .42, .2), (1.75, .95, .1), .045, tint=PALE_OAK)
    p.box((1.38, .5, .2), (.06, .2, .12), METAL, IRON)

    p = part("laundry", 36)
    for x in (-1.7, 1.7):
        p.box((x, 1.05, 0), (.1, 2.1, .1), TIMBER, OLD_OAK, along=1, grime=.4)
        p.beam((x, 1.95, -.3), (x, 1.95, .3), .06)
    p.tube([(-1.7, 1.97, 0), (-.8, 1.9, 0), (0, 1.87, 0), (.8, 1.9, 0), (1.7, 1.97, 0)], .012, WEAVE, PLAIN, 4)
    for x, w, h, c in ((-1.15, .75, 1.0, WHITEWASH), (-.2, .8, .8, TEAL), (.55, .4, .7, OCHRE), (1.15, .6, .9, (.8, .74, .62))):
        m = 5
        for j in range(m):
            for i in range(3):
                q = [(x - w / 2 + w * (i + a) / 3, 1.89 - h * (j + b) / m, .04 * math.sin((i + a) * 2 + (j + b))) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]
                for s in (1, -1):
                    p.flat([(a, b, z + s * .006) for a, b, z in q], CLOTH, c, (0, 0, s), kind=SWING)
    p.lathe([(.22, 0), (.3, .26)], WEAVE, OLD_OAK, 9, (1.0, 0, .55))
    p.rock((1.0, .24, .55), (.24, .1, .24), CLOTH, WHITEWASH, 7, 3, .2)

    p = part("well", 37)
    p.lathe([(.95, 0), (.88, .8)], STONE, PLAIN, 12, smooth=False, grime=.6, caps=False)
    p.lathe([(.62, .8), (.62, .1)], STONE, (.5, .5, .5), 12, smooth=False, caps=False)
    p.flat([(.62 * math.cos(k * .5236), .35, .62 * math.sin(k * .5236)) for k in range(12)], METAL, (.1, .2, .24), (0, 1, 0))
    for i in range(12):
        a = i * math.tau / 12
        with p.at(math.cos(a) * .78, .85, math.sin(a) * .78, 90 - math.degrees(a)):
            p.box((0, 0, 0), (.42, .16, .34), ROCK, PLAIN, jitter=.025, grime=.4)
    for s in (-1, 1):
        p.box((s * .8, 1.45, 0), (.14, 1.5, .14), TIMBER, OLD_OAK, along=1)
    p.beam((-.9, 1.75, 0), (.95, 1.75, 0), .13)
    p.tube([(.1, 1.7, 0), (.1, 1.12, 0)], .016, WEAVE, PLAIN, 4)
    p.lathe([(.11, .95), (.14, 1.15)], TIMBER, OLD_OAK, 8, (.1, 0, 0))
    hip_roof(p, 1.0, 2.15, .95, 8, THATCH, over=.25)

    p = part("handcart", 38)
    p.box((0, .62, 0), (1.5, .08, .85), BOARDS, PLANK)
    for s in (-1, 1):
        p.box((0, .8, s * .42), (1.5, .3, .05), BOARDS, TEAL, along=0)
        p.beam((.7, .62, s * .32), (1.75, .5, s * .28), .06)
        with p.at(-.15, .42, s * .54, pitch=90):
            p.lathe([(.42, -.03), (.42, .03)], TIMBER, DARK_OAK, 14, caps=False, smooth=False)
            p.lathe([(.35, .03), (.35, -.03)], TIMBER, DARK_OAK, 14, caps=False, smooth=False)
            for y in (-.03, .03):
                for k in range(14):
                    a, b = k * math.tau / 14, (k + 1) * math.tau / 14
                    p.flat([(.35 * math.cos(a), y, .35 * math.sin(a)), (.42 * math.cos(a), y, .42 * math.sin(a)), (.42 * math.cos(b), y, .42 * math.sin(b)), (.35 * math.cos(b), y, .35 * math.sin(b))], TIMBER, OLD_OAK, (0, y, 0))
            for k in range(4):
                a = k * math.pi / 4
                p.beam((.38 * math.cos(a), 0, .38 * math.sin(a)), (-.38 * math.cos(a), 0, -.38 * math.sin(a)), .045)
    p.box((-.75, .8, 0), (.05, .3, .85), BOARDS, TEAL, along=2)
    heap(p, -.45, .68, 0, .3, "pumpkin")
    sack(p, .2, .1, y=.66, yaw=20)
    sack(p, .45, -.15, y=.66, yaw=80)

    part_lamp = part("post_lamp", 39)
    post_lamp(part_lamp, 0, 0)

    p = part("fence_run", 40)
    fence(p, [(-1.5, 0), (1.5, 0)], .95, 2, 1.5)

    p = part("stone_wall", 41)  # 3 m of dry stone, capped
    p.box((0, .4, 0), (3.0, .8, .42), STONE, PLAIN, along=0, taper=.0, grime=.7, jitter=.01)
    for i in range(9):
        p.box((-1.34 + i * .335, .86 + p.R.uniform(-.02, .04), 0), (.32, .2, p.R.uniform(.46, .56)), ROCK, PLAIN, jitter=.035, grime=.5)
    for i in range(12):
        p.box((p.R.uniform(-1.35, 1.35), p.R.uniform(.12, .7), p.R.choice((-1, 1)) * .2), (p.R.uniform(.2, .4), p.R.uniform(.14, .24), .12), ROCK, PLAIN, jitter=.02, grime=.8)

    p = part("bench_wood", 42)
    bench(p, 0, 0, 1.5)

    p = part("tavern_table", 43)
    table(p, 0, 0)
    bench(p, 0, .62, 1.3)
    bench(p, 0, -.62, 1.3)
    mug(p, -.3, .79, .1)
    mug(p, .25, .79, -.12)
    mug(p, .42, .79, .18)

    p = part("fish_rack", 44)
    for x in (-1.3, 1.3):
        for s in (-1, 1):
            p.beam((x, 0, s * .4), (x, 1.95, -s * .06), .08, grime=.4)
    for y, z in ((1.85, 0), (1.4, .0)):
        p.beam((-1.5, y, z), (1.5, y, z), .06)
        for i in range(9):
            x = -1.15 + i * .29
            p.rock((x, y - .24, z), (.028, .19, .065), METAL, p.vary((.6, .56, .48), .2), 6, 5, .05, False, kind=SWING)

    p = part("banner", 45)  # hangs from a line or a bracket, origin at the top edge
    p.box((0, 0, 0), (.62, .05, .05), TIMBER, OLD_OAK)
    for j in range(5):
        y0, y1 = -.02 - j * .24, -.02 - (j + 1) * .24
        for s in (1, -1):
            q = [(-.27, y0, s * .006), (.27, y0, s * .006), (.27, y1, s * .006), (-.27, y1, s * .006)]
            if j == 4:
                q = [(-.27, y0, s * .006), (.27, y0, s * .006), (0, y1, s * .006)]
            p.flat(q, CLOTH, OCHRE if j in (1,) else TEAL, (0, 0, s), kind=SWING)
    bell(p, 0, -1.42, 0, .6)

    p = part("landing_steps", 46)
    steps(p, 0, -1.4, 2.2, 5, .16, .3)

    p = part("pigeons", 47)
    for i in range(5):
        x, z = p.R.uniform(-.8, .8), p.R.uniform(-.6, .6)
        t = p.vary((.6, .63, .7), .25)
        p.rock((x, .13, z), (.09, .075, .06), CLOTH, t, 7, 5, .03, False, smooth=True)
        p.rock((x + .085, .22, z), (.04, .042, .036), CLOTH, t, 6, 4, .02, False, smooth=True)
        p.beam((x - .07, .13, z), (x - .19, .11, z), .055, .02, layer=CLOTH, tint=t)
        p.beam((x + .12, .215, z), (x + .15, .21, z), .014, layer=METAL, tint=BRONZE)
        for s in (-1, 1):
            p.beam((x, .07, z + s * .025), (x, 0, z + s * .025), .01, layer=METAL, tint=(.7, .3, .2))


def far_houses():
    """Hamlets on the far hills: silhouettes only, seen from 100 m and more."""
    for k, (w, d, h, r, roof_tint, wall) in enumerate(((6, 7, 3.4, 3.4, (.95, .62, .3), CREAM), (5, 8, 3.0, 3.0, TEAL, CREAM), (7, 6, 5.0, 3.6, (.7, .5, .36), CREAM), (4, 4, 9.0, 4.0, (.8, .5, .3), WHITEWASH))):
        p = part(f"far_house_{'abcd'[k]}", 60 + k)
        walls(p, w, d, -2.5, h * .4, STONE)
        walls(p, w, d, h * .4, h, PLASTER, wall)
        for sg, yaw in ((1, 0), (-1, 180)):
            with p.at(0, 0, sg * d / 2, yaw):
                p.flat([(-w / 2, h, 0), (w / 2, h, 0), (0, h + r, 0)], PLASTER, wall, (0, 0, 1))
                for x in (-w * .25, w * .25):
                    p.face([(x - .5, h * .5, .05), (x + .5, h * .5, .05), (x + .5, h * .5 + 1.2, .05), (x - .5, h * .5 + 1.2, .05)], [(0, 1), (1, 1), (1, 0), (0, 0)], GLASS, PLAIN, (0, 0, 1), kind=LIT)
                p.box((0, h * .42, .05), (w, .3, .1), TIMBER, OLD_OAK)
                for x in (-w / 2, 0, w / 2):
                    p.box((x, h * .7, .05), (.28, h * .6, .12), TIMBER, OLD_OAK)
        for s in (-1, 1):
            n = V((s * r, w / 2, 0))
            e = .6
            y1 = h - r * e / (w / 2)
            L = math.hypot(w / 2 + e, h + r - y1)
            q = [(0, h + r + .15, -d / 2 - .5), (0, h + r + .15, d / 2 + .5), (s * (w / 2 + e), y1 + .15, d / 2 + .5), (s * (w / 2 + e), y1 + .15, -d / 2 - .5)]
            p.face(q, [(0, 0), (d / 2.6, 0), (d / 2.6, L / 2.6), (0, L / 2.6)], SHINGLE, roof_tint, n, grime=.2)
            p.flat(q, TIMBER, DARK_OAK, -n)
        p.box((w * .2, h + r * .8, -d * .2), (.9, r * 1.1, .9), STONE, PLAIN, along=0)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cottages()
    tavern()
    smithy()
    boathouse()
    warehouse()
    watermill()
    windmill()
    farmhouse()
    monastery()
    watchtower()
    bridge()
    stall()
    dressing()
    far_houses()
    mat = bpy.data.materials.new("bellhaven_painted")
    for p in parts:
        p.build(mat)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_vertex_color="ACTIVE", export_animations=False, export_normals=True, export_tangents=False)
    total = 0
    for p in parts:
        total += p.triangles()
        print(f"  {p.name}: {p.triangles()} triangles")
    print(f"wrote {OUT}: {len(parts)} pieces, {total} triangles, {os.path.getsize(OUT) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
