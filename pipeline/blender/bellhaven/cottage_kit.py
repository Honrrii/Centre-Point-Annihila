"""ENV-004 cottage kit: the two rooms of Orren's cottage, furnished.

Same axes, corner data and shader as village_kit.py (see shapes.py). Each piece is
authored in room space: origin at the middle of the floor, back wall at -Z. Rooms
are 7.7 m square inside; furniture stays within the collision boxes that
world/bellhaven/song.gd sets up, so change both together.

    python3 pipeline/blender/bellhaven/cottage_kit.py

Writes game/assets/bellhaven/env004/cottage_kit.glb and prints the triangles.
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
OUT = os.path.join(ROOT, "game", "assets", "bellhaven", "env004", "cottage_kit.glb")
W = 3.86          # wall face, from the middle of the room
H = 3.52          # ceiling boards
KNEE, RIDGE = 1.75, 3.5  # loft: wall height at the eaves, flat ceiling height
FLAT = 1.75       # loft: half width of the flat ceiling
DAY = 5           # painted.gdshader: a pane lit by the sky outside
HEMP = (.70, .59, .44)
WAX = (.92, .84, .66)
WALNUT, CHERRY = (.62, .50, .41), (.72, .54, .42)
LINEN, DEEP_TEAL, PLUM = (.84, .78, .66), (.18, .38, .42), (.42, .22, .34)
PARCHMENT, INK = (.86, .74, .52), (.22, .15, .11)
BOTTLES = [(.16, .40, .42), (.22, .40, .20), (.52, .16, .11), (.62, .42, .12), (.24, .26, .46)]
parts = []


def part(name, seed=1):
    p = Part(name, seed)
    parts.append(p)
    return p


# --- Small things ------------------------------------------------------------------

def disc(p, c, r, layer, tint, seg=10, **kw):
    c = V(c)
    p.flat([c + V((r * math.cos(k * math.tau / seg), 0, r * math.sin(k * math.tau / seg))) for k in range(seg)], layer, tint, (0, 1, 0), **kw)


def candle(p, x, y, z, h=.16, dish=True, r=.026):
    if dish:
        p.lathe([(.06, 0), (.075, .012), (.07, .02), (.03, .022)], METAL, BRONZE, 9, (x, y, z))
    p.lathe([(r * 1.25, .0), (r, .02), (r * .95, h), (r * .5, h + .004)], CLOTH, WAX, 8, (x, y + .012, z))
    for k in range(3):  # runs of wax
        a = p.R.random() * math.tau
        q = V((x + math.cos(a) * r, y + h * p.R.uniform(.55, .9), z + math.sin(a) * r))
        p.rock(q, (.008, .035, .008), CLOTH, WAX, 5, 3, 0, False, smooth=True)
    p.rock((x, y + h + .05, z), (.012, .034, .012), CLOTH, (1, .72, .3), 6, 5, 0, False, kind=FIRE, smooth=True)


def bottle(p, x, y, z, s=1.0, tint=None, tall=False):
    t = tint or p.R.choice(BOTTLES)
    prof = [(.045, 0), (.052, .02), (.052, .12), (.02, .165), (.018, .21), (.024, .215), (.024, .228)] if tall else \
           [(.05, 0), (.066, .03), (.066, .09), (.03, .13), (.024, .16), (.031, .165), (.031, .178)]
    p.lathe([(r * s, h * s) for r, h in prof], METAL, t, 9, (x, y, z))
    top = prof[-1][1] * s
    p.lathe([(.018 * s, top), (.02 * s, top + .025 * s)], SOIL, (.72, .56, .38), 6, (x, y, z))


def jar(p, x, y, z, s=1.0, tint=LINEN, lid=CLOTH, fill=None):
    p.lathe([(.05 * s, 0), (.07 * s, .03 * s), (.072 * s, .11 * s), (.052 * s, .145 * s), (.056 * s, .16 * s)], PLASTER, tint, 10, (x, y, z))
    p.lathe([(.066 * s, .15 * s), (.062 * s, .165 * s), (.0, .18 * s)], lid, fill or p.R.choice([RED, TEAL, OCHRE]), 10, (x, y, z), caps=False)
    p.lathe([(.06 * s, .138 * s), (.06 * s, .15 * s)], WEAVE, HEMP, 8, (x, y, z), caps=False)


def pot(p, x, y, z, s=1.0, tint=COPPER, handle=True):
    p.lathe([(.07 * s, 0), (.12 * s, .03 * s), (.14 * s, .1 * s), (.12 * s, .17 * s), (.13 * s, .185 * s)], METAL, tint, 12, (x, y, z), caps=False)
    p.lathe([(.12 * s, .13 * s), (0, .131 * s)], SOIL, (.5, .3, .15), 10, (x, y, z), caps=False)
    if handle:
        p.tube([(x + math.cos(a) * .13 * s, y + .17 * s + math.sin(a) * .16 * s, z) for a in [k * math.pi / 8 for k in range(9)]], .008 * s, METAL, IRON, 4)


def plate(p, x, y, z, r=.13, tint=LINEN, stand=False, rim=DEEP_TEAL):
    """Flat on a table, or stood against the wall behind it (facing +Z)."""
    with p.at(x, y, z, pitch=78 if stand else 0):
        p.lathe([(r * .55, 0), (r, .022), (r * .96, .026), (r * .55, .008)], PLASTER, tint, 14, caps=False)
        disc(p, (0, .008, 0), r * .56, PLASTER, tint)
        p.lathe([(r * .9, .0245), (r * .8, .021)], CLOTH, rim, 14, caps=False)


def book(p, x, y, z, w=.045, h=.24, d=.17, tint=None, yaw=0, roll=0, flat=False):
    t = tint or p.R.choice([RED, DEEP_TEAL, OCHRE, PLUM, (.3, .36, .24), WALNUT])
    with p.at(x, y, z, yaw, 0, 90 if flat else roll):
        p.box((0, h / 2, 0), (w, h, d), CLOTH, t, along=1, vary=.12)
        p.box((0, h / 2, -.006), (w * .74, h * .95, d * .985), CLOTH, PARCHMENT, along=1)
        for k in (.2, .8):
            p.box((0, h * k, d / 2 + .001), (w * 1.06, .012, .006), METAL, BRONZE)


def books(p, x0, x1, y, z, h=.24):
    x = x0
    while x < x1 - .03:
        w = p.R.uniform(.028, .06)
        lean = p.R.random() < .14
        book(p, x + w / 2, y, z, w, h * p.R.uniform(.72, 1), .16, roll=-9 if lean else 0)
        x += w + (.03 if lean else .004)


def scroll(p, x, y, z, yaw=0, L=.4, r=.026):
    with p.at(x, y + r, z, yaw, 0, 90):
        p.lathe([(r, -L / 2), (r, L / 2)], CLOTH, PARCHMENT, 8, (0, 0, 0))
        p.lathe([(r * 1.1, -.012), (r * 1.1, .012)], CLOTH, RED, 8, caps=False)


def chart(p, w, h, kind="lake"):
    """A drawn chart lying in the pen's XY plane, facing +Z."""
    n = 6
    edge = lambda u, v: V(((u - .5) * w, (v - .5) * h, .004 + .012 * math.sin(u * 5 + v * 3) ** 2))
    for i in range(n):
        for j in range(3):
            p.flat([edge(i / n, j / 3), edge((i + 1) / n, j / 3), edge((i + 1) / n, (j + 1) / 3), edge(i / n, (j + 1) / 3)], CLOTH, PARCHMENT, (0, 0, 1), grime=.12)
    up = .02
    line = lambda pts, t=INK, r=.0035: [p.beam(V((a[0] * w, a[1] * h, up)), V((b[0] * w, b[1] * h, up)), r * 2, .002, layer=CLOTH, tint=t, up=(0, 0, 1)) for a, b in zip(pts, pts[1:])]
    if kind == "lake":
        shore = [(-.4, .1), (-.3, .3), (-.08, .36), (.12, .28), (.33, .33), (.4, .1), (.3, -.12), (.36, -.3), (.1, -.38), (-.12, -.27), (-.33, -.34), (-.38, -.1), (-.4, .1)]
        ctr = V((0, 0, up - .002))
        for a, b in zip(shore, shore[1:]):
            p.flat([ctr, V((a[0] * w, a[1] * h, up - .002)), V((b[0] * w, b[1] * h, up - .002))], CLOTH, (.42, .62, .60), (0, 0, 1))
        line(shore)
        line([(-.3, -.05), (-.1, .08), (.08, .02), (.22, .14)], RED)
        for a in range(4):
            line([(.25, -.2), (.25 + .08 * math.cos(a * 1.571 + .78), -.2 + .1 * math.sin(a * 1.571 + .78))], BRONZE, .004)
    elif kind == "tune":  # four lines, three notes and a space
        for k in range(5):
            line([(-.42, .2 - k * .1), (.42, .2 - k * .1)], INK, .002)
        for x, y in ((-.25, .1), (-.05, -.12), (.15, .2)):
            p.rock((x * w, y * h, up), (.016, .013, .004), CLOTH, INK, 7, 3, 0, False)
            line([(x + .02, y), (x + .02, y + .24)], INK, .003)
    else:  # a fish study
        body = [(-.36, .16), (-.22, .0), (-.36, -.16), (-.12, -.07), (.08, -.17), (.27, -.1), (.36, .0), (.27, .1), (.08, .17), (-.12, .07), (-.36, .16)]
        line(body)
        line([(.18, -.12), (.14, 0), (.18, .12)])
        for k in range(4):
            line([(.08 - k * .07, -.1), (.05 - k * .07, 0), (.08 - k * .07, .1)], (.4, .5, .5), .002)
    for s in (-1, 1):
        p.rock((s * w * .46, h * .46, .02), (.011, .011, .009), METAL, BRONZE, 6, 3, 0, False)


def rug(p, x, z, w, d, medallion=True):
    """Woven bands, a wave border and a fish in the middle."""
    y = .012
    bands = [(0, RED), (.1, OCHRE), (.15, DEEP_TEAL), (.42, LINEN), (.47, RED), (.53, DEEP_TEAL)]
    for i, (e, t) in enumerate(bands):
        yy = y + i * .0025
        p.flat([(x - w / 2 + e, yy, z - d / 2 + e), (x + w / 2 - e, yy, z - d / 2 + e), (x + w / 2 - e, yy, z + d / 2 - e), (x - w / 2 + e, yy, z + d / 2 - e)], CLOTH if t in (DEEP_TEAL, LINEN) else WEAVE, t, (0, 1, 0), grime=.05)
    yy = y + .018
    m = .285
    for (ax, az), (bx, bz) in (((-w / 2 + m, -d / 2 + m), (w / 2 - m, -d / 2 + m)), ((w / 2 - m, -d / 2 + m), (w / 2 - m, d / 2 - m)), ((w / 2 - m, d / 2 - m), (-w / 2 + m, d / 2 - m)), ((-w / 2 + m, d / 2 - m), (-w / 2 + m, -d / 2 + m))):
        a, b = V((x + ax, yy, z + az)), V((x + bx, yy, z + bz))
        u = (b - a).normalized()
        q = V((u.z, 0, -u.x))
        n = round((b - a).length / .2)
        for i in range(n):  # waves running round the border
            c = a.lerp(b, (i + .5) / n)
            p.flat([c - u * .085 - q * .05, c + u * .02 + q * .065, c + u * .085 - q * .05, c + u * .015 - q * .0], WEAVE, OCHRE if i % 2 else LINEN, (0, 1, 0))
    if medallion:
        for r, t in ((.56, OCHRE), (.52, RED), (.4, LINEN), (.36, DEEP_TEAL)):
            yy += .002
            p.flat([(x + r * math.cos(k * math.tau / 20), yy, z + r * 1.25 * math.sin(k * math.tau / 20)) for k in range(20)], CLOTH if t in (DEEP_TEAL, LINEN) else WEAVE, t, (0, 1, 0))
        yy += .003
        for s in (-1, 1):  # two fish, nose to tail
            f = [(-.24, .09), (-.14, 0), (-.24, -.09), (-.02, -.06), (.12, -.05), (.2, 0), (.12, .06), (0, .07)]
            pts = [V((x + s * b + s * .13, yy, z + s * a)) for a, b in f]
            c = sum(pts, V()) / len(pts)
            for a, b in zip(pts, pts[1:] + pts[:1]):
                p.flat([c, a, b], WEAVE, OCHRE if s > 0 else LINEN, (0, 1, 0))
        for sx in (-1, 1):
            for sz in (-1, 1):
                c = V((x + sx * (w / 2 - .78), yy, z + sz * (d / 2 - .82)))
                p.flat([c + V((.11, 0, 0)), c + V((0, 0, .16)), c - V((.11, 0, 0)), c - V((0, 0, .16))], WEAVE, RED, (0, 1, 0))
                p.flat([c + V((.06, .002, 0)), c + V((0, .002, .09)), c - V((.06, -.002, 0)), c - V((0, -.002, .09))], WEAVE, OCHRE, (0, 1, 0))
    for s in (-1, 1):  # tassels
        n = int(w / .06)
        for i in range(n):
            a = V((x - w / 2 + (i + .5) * w / n, .01, z + s * d / 2))
            p.beam(a, a + V((p.R.uniform(-.02, .02), -.002, s * p.R.uniform(.06, .1))), .022, .008, layer=WEAVE, tint=LINEN)


def herbs(p, x, y, z, s=1.0, tint=None):
    """A bunch hung head down."""
    t = tint or p.R.choice([(.44, .54, .28), (.54, .52, .28), (.52, .38, .56), (.66, .5, .26)])
    p.tube([(x, y, z), (x, y - .1 * s, z)], .006, WEAVE, HEMP, 4)
    p.lathe([(.02 * s, -.13 * s), (.024 * s, -.09 * s)], WEAVE, HEMP, 6, (x, y, z))
    for i in range(11):
        a, r = i * 2.4, .02 + .009 * i
        b = V((x + math.cos(a) * r * s * .9, y - p.R.uniform(.25, .38) * s, z + math.sin(a) * r * s * .9))
        p.beam((x, y - .11 * s, z), b, .008, layer=BARK, tint=(.6, .56, .4))
        p.rock(b, (.03 * s, .06 * s, .03 * s), GRASS, p.vary(t, .22), 5, 3, .3, False)


def hanging_fish(p, x, y, z, s=1.0, tint=None):
    t = tint or p.R.choice([(.6, .56, .44), (.5, .56, .58), (.66, .44, .28)])
    p.tube([(x, y, z), (x, y - .09, z)], .005, WEAVE, HEMP, 4)
    p.rock((x, y - .25 * s, z), (.024 * s, .15 * s, .055 * s), METAL, t, 8, 6, .03, False, smooth=True)
    p.flat([(x, y - .38 * s, z), (x, y - .47 * s, z - .06 * s), (x, y - .43 * s, z), (x, y - .47 * s, z + .06 * s)], METAL, t, (1, 0, 0))
    p.flat([(x, y - .38 * s, z), (x, y - .47 * s, z - .06 * s), (x, y - .43 * s, z), (x, y - .47 * s, z + .06 * s)], METAL, t, (-1, 0, 0))


def chair(p, x, z, yaw=0, tint=OLD_OAK, cushion=RED, y=0):
    with p.at(x, y, z, yaw):
        p.box((0, .44, 0), (.44, .045, .42), TIMBER, tint, jitter=.004)
        for sx in (-1, 1):
            p.beam((sx * .19, 0, .18), (sx * .17, .44, .16), .045, tint=tint)
            p.beam((sx * .19, 0, -.2), (sx * .18, 1.02, -.23), .045, tint=tint)
            p.beam((sx * .18, .2, -.19), (sx * .18, .2, .17), .028, tint=tint)
        for yy, h in ((.66, .07), (.82, .07), (.98, .11)):
            p.box((0, yy, -.222), (.36, h, .028), TIMBER, tint, along=0)
        if cushion:
            p.rock((0, .485, 0), (.2, .045, .19), CLOTH, cushion, 10, 4, .04, False, smooth=True)


def ship(p, x, y, z, s=1.0, yaw=0, paint=RED):
    """A model of a lake boat on a stand."""
    with p.at(x, y, z, yaw, scale=s):
        for a in (-.12, .12):
            p.box((a, .02, 0), (.03, .05, .12), TIMBER, WALNUT)
        ring = lambda t, g: V(((t - .5) * .5, .05 + .09 * g + .05 * abs(t - .5) ** 2 * 4 * g, .062 * math.sin(math.pi * min(.97, t * .9 + .08)) ** .7 * g ** .6))
        for i in range(8):
            for j in range(3):
                q = [ring(i / 8, j / 3), ring((i + 1) / 8, j / 3), ring((i + 1) / 8, (j + 1) / 3), ring(i / 8, (j + 1) / 3)]
                for sd in (1, -1):
                    p.flat([V((a.x, a.y, a.z * sd)) for a in q], TIMBER, paint if j else DARK_OAK, (0, -.2, sd))
            a, b = ring(i / 8, 1), ring((i + 1) / 8, 1)
            p.flat([a - V((0, .012, 0)), b - V((0, .012, 0)), V((b.x, b.y - .012, -b.z)), V((a.x, a.y - .012, -a.z))], TIMBER, PALE_OAK, (0, 1, 0))
        for mx, h in ((-.06, .5), (.13, .42)):
            p.beam((mx, .1, 0), (mx, h, 0), .011, tint=WALNUT)
            for k in range(2):
                y0 = .2 + k * (h - .22) * .5
                w = .1 - k * .025
                pts = [V((mx + .01 + .03 * math.sin(math.pi * v), y0 + v * (h - .24) * .46, u * w)) for u, v in ((-1, 0), (1, 0), (.85, 1), (-.85, 1))]
                p.flat(pts, CLOTH, LINEN, (1, 0, 0))
                p.flat(pts, CLOTH, LINEN, (-1, 0, 0))
        p.beam((.23, .16, 0), (.36, .24, 0), .01, tint=WALNUT)
        for a, b in (((.36, .24, 0), (.13, .42, 0)), ((-.06, .5, 0), (-.24, .16, 0)), ((-.06, .5, 0), (.13, .42, 0))):
            p.beam(a, b, .004, layer=WEAVE, tint=HEMP)


def room_lantern(p, x, y, z):
    """A ship's lamp on a hook, always lit."""
    p.tube([(x, y, z), (x, y - .24, z)], .009, METAL, IRON, 4)
    p.lathe([(.03, -.24), (.13, -.33), (.14, -.35)], METAL, BRONZE, 10, (x, y, z), caps=False)
    p.lathe([(.085, -.36), (.1, -.46), (.085, -.58)], GLASS, (.9, .85, .7), 10, (x, y, z), kind=LIT, caps=False)
    for k in range(5):
        a = k * math.tau / 5
        p.tube([(x + math.cos(a) * .1, y - .35, z + math.sin(a) * .1), (x + math.cos(a) * .118, y - .47, z + math.sin(a) * .118), (x + math.cos(a) * .1, y - .6, z + math.sin(a) * .1)], .008, METAL, BRONZE, 4)
    p.lathe([(.05, -.66), (.12, -.62), (.12, -.58)], METAL, BRONZE, 10, (x, y, z))


# --- Room shells ----------------------------------------------------------------------

SIDES = {"back": (0, -W, 0), "front": (0, W, 180), "left": (-W, 0, 90), "right": (W, 0, -90)}


def floor(p):
    """Wide old boards, each its own length and shade, with pegs."""
    p.flat([(-W, -.02, -W), (W, -.02, -W), (W, -.02, W), (-W, -.02, W)], TIMBER, (.12, .1, .09), (0, 1, 0))
    x = -W
    while x < W:
        w = min(p.R.uniform(.2, .3), W - x + .01)
        z = -W
        while z < W:
            L = min(p.R.uniform(1.4, 3.0), W - z)
            if W - z - L < .5:
                L = W - z
            t = p.vary((.80, .70, .60), .17)
            p.box((x + w / 2, -.016, z + L / 2), (w - .012, .032, L - .012), TIMBER, t, along=2, vary=.0, skip="b", jitter=.002, grime=.08)
            for zz in (z + .07, z + L - .07):
                for xx in (x + w * .25, x + w * .75):
                    p.box((xx, .0005, zz), (.018, .003, .018), TIMBER, INK, skip="b")
            z += L
        x += w


def daylight(p, x, y, w, h, wood=OLD_OAK, curtains=None, sill=True):
    """A window seen from inside: deep reveal, leaded panes, sky behind."""
    d = .16
    p.face([(x - w / 2, y, -d), (x + w / 2, y, -d), (x + w / 2, y + h, -d), (x - w / 2, y + h, -d)], [(0, h / .75), (w / .75, h / .75), (w / .75, 0), (0, 0)], GLASS, PLAIN, (0, 0, 1), kind=DAY)
    for s in (-1, 1):
        p.flat([(x + s * w / 2, y, -d), (x + s * w / 2, y, .02), (x + s * w / 2, y + h, .02), (x + s * w / 2, y + h, -d)], TIMBER, PALE_OAK, (-s, 0, 0), u=(0, 1, 0))
    p.flat([(x - w / 2, y + h, -d), (x + w / 2, y + h, -d), (x + w / 2, y + h, .02), (x - w / 2, y + h, .02)], TIMBER, wood, (0, -1, 0))
    p.flat([(x - w / 2, y, -d), (x + w / 2, y, -d), (x + w / 2, y, .02), (x - w / 2, y, .02)], TIMBER, PALE_OAK, (0, 1, 0))
    p.box((x, y + h / 2, -d + .02), (.055, h, .05), TIMBER, wood)
    p.box((x, y + h * .62, -d + .02), (w, .045, .045), TIMBER, wood)
    for s in (-1, 1):
        p.box((x + s * (w / 2 + .06), y + h / 2, .03), (.13, h + .1, .11), TIMBER, wood, jitter=.006)
    p.box((x, y + h + .08, .045), (w + .42, .17, .15), TIMBER, wood, jitter=.01)
    if sill:
        p.box((x, y - .045, .09), (w + .36, .09, .3), TIMBER, wood, jitter=.008)
        for s in (-1, 1):
            p.beam((x + s * w * .38, y - .08, .18), (x + s * w * .38, y - .26, .02), .07, tint=wood)
    if curtains:
        yr = y + h + .22
        p.beam((x - w / 2 - .34, yr, .15), (x + w / 2 + .34, yr, .15), .03, layer=METAL, tint=BRONZE)
        for s in (-1, 1):
            p.rock((x + s * (w / 2 + .36), yr, .15), (.035, .035, .035), METAL, BRONZE, 7, 5, 0, False)
            cols, rows = 9, 6
            pt = lambda i, j: V((x + s * (w / 2 + .31 - (i / cols) * (.42 - .22 * math.sin(math.pi * min(1, (j / rows) * 1.35)) ** 1.5)), yr - .02 - j / rows * (h + .3), .15 + .035 * math.sin(i * 2.2 + j * .15)))
            for i in range(cols):
                for j in range(rows):
                    q = [pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)]
                    t = OCHRE if j == rows - 1 else curtains
                    p.flat(q, CLOTH, t, (0, 0, 1), smooth=True)
            c = pt(5, 4)
            p.lathe([(.075, -.02), (.075, .02)], WEAVE, OCHRE, 8, (c.x, c.y, .15), caps=False)


def wall(p, side, top, holes=(), base=.62, plaster=(.74, .64, .50), studs=(), brace=True, wood=WALNUT):
    """Rubble footing, plaster between timbers. holes: [(x, y, w, h)] for windows."""
    x, z, yaw = SIDES[side]
    with p.at(x, 0, z, yaw):
        xs = sorted({-W, W} | {q for hx, _, hw, _ in holes for q in (hx - hw / 2, hx + hw / 2)})
        for a, b in zip(xs, xs[1:]):
            here = [q for q in holes if q[0] - q[2] / 2 <= a + .001 and q[0] + q[2] / 2 >= b - .001]
            spans = [(base, top)] if not here else [(base, here[0][1]), (here[0][1] + here[0][3], top)]
            n = max(1, round((b - a) / 1.3))
            for i in range(n):
                u, v = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
                for y0, y1 in spans:
                    # Smoke and hands darken the plaster low down and up by the ceiling.
                    ym = (y0 + y1) / 2
                    if y1 - y0 > 1.4:
                        p.flat([(u, y0, 0), (v, y0, 0), (v, ym, 0), (u, ym, 0)], PLASTER, plaster, (0, 0, 1), grime=[.5, .5, .08, .08])
                        p.flat([(u, ym, 0), (v, ym, 0), (v, y1, 0), (u, y1, 0)], PLASTER, plaster, (0, 0, 1), grime=[.08, .08, .45, .45])
                    else:
                        p.flat([(u, y0, 0), (v, y0, 0), (v, y1, 0), (u, y1, 0)], PLASTER, plaster, (0, 0, 1), grime=.3)
        p.flat([(-W, 0, .05), (W, 0, .05), (W, base, .05), (-W, base, .05)], STONE, (.72, .68, .64), (0, 0, 1), grime=[.5, .5, .15, .15])
        q = -W + .1
        while q < W - .3:
            L = p.R.uniform(.3, .62)
            if p.R.random() < .55:
                yy = p.R.choice([.13, .36])
                p.box((q + L / 2, yy, .06), (L - .04, p.R.uniform(.2, .26), .09), ROCK, (.7, .66, .62), jitter=.018, grime=.25, skip="k")
            q += L
        p.box((0, base + .03, .06), (W * 2, .1, .16), TIMBER, wood, jitter=.008, grime=.1)
        p.box((0, .05, .1), (W * 2, .1, .07), TIMBER, DARK_OAK)
        p.box((0, top - .11, .07), (W * 2, .22, .18), TIMBER, wood, jitter=.01)
        for s in studs:
            p.box((s, (base + top) / 2, .05), (.17, top - base, .14), TIMBER, wood, jitter=.01)
        for s in (-1, 1):
            p.box((s * (W - .08), top / 2, .08), (.2, top, .2), TIMBER, wood, jitter=.012)
            if brace:
                p.beam((s * (W - .12), top - 1.0, .06), (s * (W - .85), top - .2, .06), .15, .11, tint=wood, up=(0, 0, 1))


def beams(p):
    """Ground-floor ceiling: boards on joists on one great beam."""
    n = 16
    for i in range(n):
        a = -W + 2 * W * i / n
        p.flat([(a, H, -W), (a + 2 * W / n - .012, H, -W), (a + 2 * W / n - .012, H, W), (a, H, W)], TIMBER, p.vary((.62, .52, .44), .16), (0, -1, 0), u=(0, 0, 1))
    p.flat([(-W, H + .01, -W), (W, H + .01, -W), (W, H + .01, W), (-W, H + .01, W)], TIMBER, INK, (0, -1, 0))
    for i in range(7):
        z = -3.2 + i * 1.06
        p.box((0, H - .09, z), (W * 2, .18, .16), TIMBER, WALNUT, along=0, jitter=.012, vary=.14)
    p.box((-.5, H - .3, 0), (.3, .26, W * 2), TIMBER, OLD_OAK, along=2, jitter=.014)
    for s in (-1, 1):
        p.beam((-.5, H - 1.15, s * (W - .06)), (-.5, H - .42, s * (W - .8)), .2, .18, tint=OLD_OAK)


def fireplace(p):
    z0, z1 = -W, -2.66   # chimney breast, front at z1
    ow, oh = .66, 1.02   # half width and spring of the opening
    tint = (.78, .72, .66)
    # Jambs, arch and hood in individual stones.
    for s in (-1, 1):
        y = .1
        while y < oh + .06:
            h = min(p.R.uniform(.19, .3), oh + .1 - y)
            cut = p.R.uniform(.24, .38)
            x0, x1 = ow, 1.27
            for a, b in ((x0, x0 + cut), (x0 + cut, x1)):
                p.box((s * (a + b) / 2, y + h / 2, (z0 + z1) / 2 + p.R.uniform(0, .03)), (b - a - .016, h - .016, z1 - z0), ROCK, p.vary(tint, .13), along=0, jitter=.014, grime=.2, skip="k")
            y += h
        p.box((s * .965, .6, (z0 + z1) / 2 - .03), (.6, 1.1, z1 - z0 - .02), STONE, (.36, .33, .31), skip="k")
    n = 9
    for i in range(n):
        a = math.pi * (i + .5) / n
        c = V((math.cos(a) * (ow + .1), oh + math.sin(a) * .3, 0))
        with p.at(c.x, c.y, z1 - .13, roll=math.degrees(math.atan2(math.sin(a) * 1.4, math.cos(a))) - 90):
            p.box((0, .02, 0), (.235, .32 if i != 4 else .4, .3), ROCK, p.vary(tint, .1), jitter=.012, taper=-.12)
    # Lintel wall above the arch, in courses up to the mantel.
    for i in range(8):
        a, b = -1.27 + i * .3175, -1.27 + (i + 1) * .3175
        m = (a + b) / 2
        lo = oh + .12 + (.3 * math.sqrt(max(0, 1 - (m / (ow + .1)) ** 2)) + .1 if abs(m) < ow + .1 else 0)
        p.box((m, (lo + 1.62) / 2, (z0 + z1) / 2), (.302, max(.05, 1.62 - lo), z1 - z0), ROCK, p.vary(tint, .12), along=0, jitter=.012, skip="k")
    # Firebox.
    soot = (.13, .11, .10)
    p.flat([(-ow, .1, z0 + .04), (ow, .1, z0 + .04), (ow, 1.5, z0 + .04), (-ow, 1.5, z0 + .04)], STONE, soot, (0, 0, 1))
    for s in (-1, 1):
        p.flat([(s * ow, .1, z0), (s * ow, .1, z1), (s * ow, 1.5, z1 - .3), (s * ow, 1.5, z0)], STONE, soot, (-s, 0, 0))
    p.flat([(-ow, 1.42, z0), (ow, 1.42, z0), (ow, 1.42, z1 - .24), (-ow, 1.42, z1 - .24)], STONE, INK, (0, -1, 0))
    # Hearth slab, standing proud of the floor.
    for i in range(5):
        p.box((-1.12 + i * .56, .05, -2.5), (.545, .1, .56), ROCK, p.vary((.66, .62, .58), .12), along=0, jitter=.012, grime=.2)
    p.box((0, .07, -3.2), (1.4, .08, 1.3), ROCK, (.3, .27, .25), along=0)
    # Mantel on carved brackets.
    p.box((0, 1.74, -2.98), (2.95, .2, 1.0), TIMBER, OLD_OAK, along=0, jitter=.012)
    p.box((0, 1.86, -2.96), (3.05, .05, 1.06), TIMBER, WALNUT, along=0)
    for x in (-1.12, 1.12):
        for k in range(3):
            p.box((x, 1.6 - k * .1, -2.58 - k * .05), (.2, .1, .26 - k * .08), TIMBER, WALNUT)
    for i in range(9):  # carved wave along the mantel's edge
        x = -1.2 + i * .3
        p.box((x, 1.74 + .025 * (-1) ** i, -2.475), (.2, .035, .025), TIMBER, OCHRE)
    # Tapering plastered hood with stone corners.
    lo, hi, y0, y1 = 1.15, .72, 1.88, H
    zf0, zf1 = -2.78, -3.2
    p.flat([(-lo, y0, zf0), (lo, y0, zf0), (hi, y1, zf1), (-hi, y1, zf1)], PLASTER, (.72, .62, .48), (0, 0, 1), grime=[.65, .65, .3, .3])
    for s in (-1, 1):
        p.flat([(s * lo, y0, zf0), (s * lo, y0, z0), (s * hi, y1, z0), (s * hi, y1, zf1)], PLASTER, (.66, .56, .44), (s, .2, 0), grime=.4)
        for k in range(6):
            t = (k + .5) / 6
            c = V((s * lo, y0, zf0)).lerp(V((s * hi, y1, zf1)), t)
            p.box((c.x - s * .05, c.y, c.z - .03), ((.3, .2)[k % 2], .25, (.2, .3)[k % 2]), ROCK, p.vary(tint, .12), jitter=.016)


def fire_things(p):
    # Andirons, logs, embers; flames are drawn by the game (flame.gdshader).
    for s in (-1, 1):
        p.beam((s * .3, .15, -2.72), (s * .3, .15, -3.5), .035, layer=METAL, tint=IRON)
        p.beam((s * .3, .1, -2.74), (s * .3, .46, -2.72), .04, layer=METAL, tint=IRON)
        p.rock((s * .3, .5, -2.72), (.045, .045, .045), METAL, BRONZE, 8, 5, 0, False, smooth=True)
    for x, y, z, yaw, r in ((-.02, .25, -3.0, 86, .085), (.04, .25, -3.25, 97, .095), (0, .4, -3.12, 78, .08), (.1, .5, -3.06, 118, .055)):
        with p.at(x, y, z, yaw, pitch=90 + (y - .3) * 20):
            p.lathe([(r, -.42), (r * .94, .42)], BARK, (.34, .27, .24), 8, smooth=False)
            for k in range(3):
                p.box((r * .75 * math.cos(k * 2.1), p.R.uniform(-.2, .2), r * .75 * math.sin(k * 2.1)), (.05, .24, .05), ROCK, (1, .42, .12), kind=FIRE)
    for i in range(34):
        a = V((p.R.uniform(-.42, .42), .13, p.R.uniform(-3.45, -2.85)))
        hot = p.R.random() < .6
        p.rock(a, (.045, .035, .045), ROCK, (1, .36, .08) if hot else (.16, .14, .13), 6, 3, .25, False, kind=FIRE if hot else 0)
    # Crane and pot.
    p.beam((-.58, .3, -3.35), (-.58, 1.2, -3.35), .035, layer=METAL, tint=IRON)
    p.beam((-.58, 1.17, -3.35), (.12, 1.17, -3.05), .03, layer=METAL, tint=IRON)
    p.tube([(.05, 1.16, -3.08), (.05, 1.02, -3.08)], .01, METAL, IRON, 4)
    pot(p, .05, .74, -3.08, 1.15, IRON)
    # Tools, bellows, wood and a kettle on the hearth.
    for i, x in enumerate((-1.42, -1.5, -1.36)):
        p.beam((x, .06, -2.6), (x - .02, .82, -2.74), .02, layer=METAL, tint=IRON)
        p.rock((x - .02, .85, -2.745), (.026, .035, .026), METAL, BRONZE, 6, 4, 0, False)
    p.box((-1.36, .12, -2.59), (.14, .13, .02), METAL, IRON)
    pot(p, .92, .1, -2.42, .95, COPPER)
    p.tube([(1.04, .2, -2.42), (1.13, .27, -2.41), (1.15, .3, -2.41)], [.022, .017, .012], METAL, COPPER, 6)
    with p.at(1.62, 0, -3.42, 0):
        for r in range(4):
            for i in range(4 - (r % 2)):
                with p.at(-.24 + (i + (r % 2) * .5) * .165, .09 + r * .145, 0, pitch=90, roll=p.R.uniform(-4, 4)):
                    rr = p.R.uniform(.07, .085)
                    p.lathe([(rr, -.3), (rr, .32)], BARK, (.72, .66, .6), 8, vary=.15, caps=False)
                    p.flat([(rr * math.cos(k * math.tau / 8), .32, rr * math.sin(k * math.tau / 8)) for k in range(8)], TIMBER, PALE_OAK, (0, 1, 0))
    # On the mantel: candles, a ship, a clock, plates, a brass bell.
    y = 1.885
    for x, h in ((-1.32, .2), (-1.2, .13), (1.3, .17)):
        candle(p, x, y, -2.66, h)
    ship(p, -.62, y, -2.68, .95, 0, RED)
    p.box((.12, y + .17, -2.72), (.26, .34, .16), TIMBER, CHERRY, along=1)
    p.flat([(-.03, y + .34, -2.63), (.27, y + .34, -2.63), (.12, y + .46, -2.63)], TIMBER, CHERRY, (0, 0, 1))
    p.box((.12, y + .015, -2.7), (.32, .03, .22), TIMBER, WALNUT)
    with p.at(.12, y + .2, -2.636, pitch=90):
        p.lathe([(.092, 0), (.092, .012)], METAL, BRONZE, 14)
        disc(p, (0, .014, 0), .078, PLASTER, LINEN, 14)
        p.beam((0, .018, 0), (0, .018, -.06), .009, layer=METAL, tint=IRON)
        p.beam((0, .018, 0), (.04, .018, .015), .009, layer=METAL, tint=IRON)
    plate(p, .52, y + .135, -2.74, .13, stand=True)
    plate(p, .76, y + .11, -2.7, .105, (.42, .62, .62), stand=True, rim=OCHRE)
    bell(p, 1.02, y, -2.68, .62, False)
    jar(p, 1.16, y, -2.72, .9)
    # Old Orren's best catch, mounted on the hood.
    with p.at(0, 2.42, -2.96, pitch=-17):
        p.box((0, 0, 0), (.98, .42, .05), TIMBER, CHERRY, along=0, jitter=.004)
        p.box((0, 0, .02), (.88, .33, .03), TIMBER, WALNUT, along=0)
        p.rock((.04, .0, .1), (.33, .105, .075), METAL, (.42, .54, .5), 12, 8, .02, False, smooth=True)
        p.rock((.05, -.045, .115), (.27, .06, .06), METAL, (.72, .66, .5), 10, 6, .02, False, smooth=True)
        for s in (-1, 1):
            p.flat([(-.26, 0, .1), (-.44, s * .14, .11), (-.38, 0, .1)], METAL, (.52, .4, .22), (0, 0, 1))
        p.flat([(-.12, .09, .1), (.12, .1, .1), (.02, .18, .1), (-.14, .17, .1)], METAL, (.52, .4, .22), (0, 0, 1))
        p.rock((.27, .03, .165), (.017, .017, .012), METAL, INK, 7, 4, 0, False)
        p.box((0, -.185, .045), (.24, .035, .012), METAL, BRONZE)


def stairs(p):
    """Fourteen treads from beside the door up through the ceiling."""
    x0, x1 = 2.42, 3.83
    n, z0, run, rise = 14, .8, .228, .247
    for i in range(n):
        y, z = (i + 1) * rise, z0 - i * run
        if y > H + .1:
            break
        p.box(((x0 + x1) / 2, y - .025, z - run / 2 + .02), (x1 - x0, .05, run + .05), TIMBER, p.vary((.62, .52, .43), .12), along=0, jitter=.004)
        p.box(((x0 + x1) / 2, y - rise / 2, z - .01), (x1 - x0, rise, .03), BOARDS, DEEP_TEAL if i % 2 else TEAL, along=0)
    # Closed string with panelling and a cupboard underneath.
    s0, s1 = V((x0, .0, z0 + .05)), V((x0, n * rise, z0 - n * run))
    p.beam(s0 + V((0, .1, 0)), s1 + V((0, -.02, 0)), .06, .32, tint=WALNUT)
    m = 9
    for i in range(m):
        za, zb = z0 - i * n * run / m, z0 - (i + 1) * n * run / m
        ha, hb = (i + .05) / m * n * rise, (i + 1) / m * n * rise
        p.flat([(x0 + .02, 0, za), (x0 + .02, 0, zb + .012), (x0 + .02, hb, zb + .012), (x0 + .02, ha, za)], BOARDS, p.vary((.56, .43, .33), .13), (-1, 0, 0), u=(0, 1, 0), grime=.12)
    with p.at(x0 + .01, 0, -1.55, -90):
        p.box((0, .74, .03), (.74, 1.36, .045), BOARDS, TEAL, along=1, vary=.05)
        for s in (-1, 1):
            p.box((s * .41, .74, .035), (.09, 1.46, .07), TIMBER, WALNUT)
        p.box((0, 1.47, .035), (.92, .1, .08), TIMBER, WALNUT)
        for y in (.35, 1.15):
            p.box((-.06, y, .062), (.58, .045, .018), METAL, IRON)
        p.lathe([(.0, -.03), (.03, -.015), (.03, .015), (0, .03)], METAL, BRONZE, 8, (.28, .75, .08))
        herbs(p, .5, 1.95, .06, .8)
    # Handrail and turned balusters.
    for i in range(0, n - 1):
        y, z = (i + 1) * rise, z0 - i * run - run / 2
        if y + .82 > H - .05:
            break
        prof = [(.024, 0), (.018, .1), (.034, .25), (.018, .42), (.03, .6), (.018, .82)]
        p.lathe(prof, TIMBER, WALNUT, 7, (x0 + .02, y, z), caps=False)
    a = V((x0 + .02, rise + .84, z0 - run / 2 + .1))
    k = 9.4
    p.beam(a, a + V((0, k * rise, -k * run)), .085, .07, tint=CHERRY)
    p.box((x0 + .02, .6, z0 + .1), (.15, 1.2, .15), TIMBER, CHERRY, along=1, jitter=.004)
    p.box((x0 + .02, 1.22, z0 + .1), (.2, .05, .2), TIMBER, WALNUT)
    bell(p, x0 + .02, 1.25, z0 + .1, .75, False)
    # The opening overhead.
    zt = z0 - 9 * run
    p.flat([(x0, H - .19, zt + .6), (x1, H - .19, zt + .6), (x1, H - .19, -W), (x0, H - .19, -W)], TIMBER, INK, (0, -1, 0))
    p.box(((x0 + x1) / 2, H - .24, zt + .62), (x1 - x0 + .2, .18, .1), TIMBER, OLD_OAK, along=0)
    p.box((x0 - .02, H - .24, (zt + .6 - W) / 2), (.1, .18, W + zt + .6), TIMBER, OLD_OAK, along=2)
    # Pictures climbing the wall, and boots left at the foot.
    for i, (w, h, t) in enumerate(((.34, .28, "fish"), (.3, .36, "lake"), (.34, .26, "tune"))):
        with p.at(W - .04, 1.72 + i * .52, -.1 - i * .62, -90):
            p.box((0, 0, 0), (w + .09, h + .09, .03), TIMBER, [CHERRY, BRONZE, WALNUT][i], along=0)
            with p.at(0, 0, .014):
                chart(p, w, h, t)


def boots(p, x, z, yaw=0, tint=(.36, .26, .2)):
    with p.at(x, 0, z, yaw):
        for s in (-1, 1):
            with p.at(s * .085, 0, s * .03, s * 9):
                p.lathe([(.055, .05), (.05, .15), (.064, .32), (.07, .34)], CLOTH, tint, 9, (0, 0, -.05), caps=False)
                p.lathe([(.055, .3), (0, .29)], CLOTH, INK, 8, (0, 0, -.05), caps=False)
                p.rock((0, .055, .035), (.055, .055, .125), CLOTH, tint, 9, 5, .02, smooth=True)
                p.box((0, .012, .02), (.115, .026, .26), CLOTH, INK, along=2)


# --- Downstairs ---------------------------------------------------------------------

def hearth_room():
    p = part("hearth_room", 91)
    floor(p)
    wall(p, "back", H, [(-2.54, 1.22, .98, 1.22)], studs=(-1.55, 1.75))
    wall(p, "front", H, [(-1.75, 1.25, .8, 1.05)], studs=(-.72, .72, 2.6), brace=True)
    wall(p, "left", H, studs=(-1.3, 1.9))
    wall(p, "right", H, studs=(-2.4, 0, 1.8))
    beams(p)
    fireplace(p)
    stairs(p)
    with p.at(0, 0, -W):
        daylight(p, -2.54, 1.22, .98, 1.22, curtains=DEEP_TEAL)
    with p.at(0, 0, W, 180):
        daylight(p, -1.75, 1.25, .8, 1.05, curtains=RED)
        # The red door, with its brass fish.
        p.box((0, 1.08, .05), (1.14, 2.16, .1), BOARDS, (.56, .20, .15), along=1, vary=.02)
        for s in (-1, 1):
            p.box((s * .66, 1.12, .07), (.18, 2.26, .2), TIMBER, OLD_OAK, jitter=.008)
        p.box((0, 2.32, .08), (1.66, .24, .24), TIMBER, OLD_OAK, jitter=.01)
        for y in (.36, 1.1, 1.84):
            p.box((-.06, y, .115), (.94, .075, .022), METAL, IRON)
            for k in range(5):
                p.rock((-.46 + k * .2, y, .128), (.014, .014, .009), METAL, IRON, 6, 3, 0, False)
        p.tube([(.42, .95, .11), (.42, .98, .17), (.42, 1.1, .17), (.42, 1.13, .11)], .014, METAL, BRONZE, 6)
        f = [(-.2, .09), (-.12, .0), (-.2, -.09), (-.02, -.055), (.12, -.04), (.18, 0), (.12, .05), (0, .065)]
        for a, b in zip(f, f[1:] + f[:1]):
            p.flat([(0, 1.5, .15), (a[0], 1.5 + a[1], .105), (b[0], 1.5 + b[1], .105)], METAL, BRONZE, (0, 0, 1))
        bell(p, .4, 1.98, .24, .55)
        p.box((0, .012, .55), (1.0, .02, .56), WEAVE, (.62, .5, .34), along=0)
        horseshoe = [(math.cos(a) * .09, 2.62 - math.sin(a) * .1, .13) for a in [k * math.pi / 8 - .25 for k in range(11)]]
        p.tube(horseshoe, .016, METAL, IRON, 5)
    rug(p, .35, .55, 2.9, 3.7)
    room_lantern(p, 0, H - .17, .35)


def hearth_things():
    p = part("hearth_things", 92)
    fire_things(p)
    # Dried things hung from the joists by the fire and the window.
    p.beam((-3.6, 3.02, -2.85), (-1.5, 3.02, -2.85), .035, tint=WALNUT)
    for x in (-3.4, -1.7):
        p.tube([(x, H - .15, -2.85), (x, 3.02, -2.85)], .009, WEAVE, HEMP, 4)
    for i in range(9):
        x = -3.45 + i * .23
        herbs(p, x, 3.0, -2.85, p.R.uniform(.72, .95)) if i % 3 != 1 else hanging_fish(p, x, 3.0, -2.85, .85)
    for k in range(5):  # onions and garlic on a cord
        p.rock((1.62 + (k % 2) * .05, 2.3 - k * .1, -W + .13), (.05, .05, .05), CLOTH, (.76, .48, .22) if k % 3 else LINEN, 7, 5, .04, False, smooth=True)
    p.tube([(1.64, 2.55, -W + .12), (1.64, 1.88, -W + .12)], .008, WEAVE, HEMP, 4)
    # Miso's cushion.
    p.lathe([(.3, .0), (.37, .05), (.36, .12), (.28, .17)], CLOTH, DEEP_TEAL, 16, (1.9, 0, -3.03))
    p.lathe([(.29, .165), (.0, .12)], CLOTH, (.70, .30, .20), 16, (1.9, 0, -3.03), caps=False)
    p.tube([(1.9 + math.cos(k * math.tau / 16) * .365, .09, -3.03 + math.sin(k * math.tau / 16) * .365) for k in range(17)], .014, WEAVE, OCHRE, 5)

    # The dresser along the left wall.
    with p.at(-W + .02, 0, -.52, 90):  # local X runs towards the back wall
        L, D = 3.16, .44
        p.box((0, .47, D / 2), (L, .82, D), TIMBER, CHERRY, along=0, skip="k")
        p.box((0, .9, D / 2 + .02), (L + .08, .05, D + .08), TIMBER, OLD_OAK, along=0)
        p.box((0, .04, D / 2 + .01), (L, .08, D), TIMBER, WALNUT, along=0)
        for i in range(5):
            x = -L / 2 + (i + .5) * L / 5
            if i == 2:  # drawers
                for k in range(3):
                    p.box((x, .2 + k * .255, D + .012), (L / 5 - .07, .22, .03), BOARDS, OCHRE, along=0, vary=.08)
                    p.lathe([(0, -.022), (.02, -.01), (.02, .01), (0, .022)], METAL, BRONZE, 7, (x, .2 + k * .255, D + .042))
            else:
                p.box((x, .47, D + .012), (L / 5 - .07, .72, .03), BOARDS, TEAL, along=1, vary=.08)
                p.box((x, .47, D + .03), (L / 5 - .22, .54, .014), BOARDS, DEEP_TEAL, along=1)
                p.lathe([(0, -.022), (.02, -.01), (.02, .01), (0, .022)], METAL, BRONZE, 7, (x + (.2 if i % 2 else -.2), .52, D + .045))
        p.flat([(-L / 2, .92, .02), (L / 2, .92, .02), (L / 2, 2.36, .02), (-L / 2, 2.36, .02)], BOARDS, (.40, .30, .24), (0, 0, 1))
        for y in (1.36, 1.8, 2.22):
            p.box((0, y, .15), (L, .035, .28), TIMBER, OLD_OAK, along=0)
            p.box((0, y + .045, .285), (L, .03, .012), TIMBER, CHERRY, along=0)
        for x in (-L / 2, -L / 6, L / 6, L / 2):
            p.box((x, 1.62, .15), (.045, 1.42, .3), TIMBER, CHERRY, along=1)
        p.box((0, 2.42, .17), (L + .16, .12, .4), TIMBER, CHERRY, along=0)
        for i in range(12):
            x = -L / 2 + (i + .5) * L / 12
            p.flat([(x - .12, 2.36, .372), (x + .12, 2.36, .372), (x, 2.28, .372)], TIMBER, OCHRE if i % 2 else TEAL, (0, 0, 1))
        # Counter.
        bottle(p, -1.4, .925, .2, 1.3, tall=True)
        bottle(p, -1.25, .925, .15, 1.1)
        jar(p, -1.05, .925, .17, 1.5)
        for i in range(4):
            plate(p, -.72, .925 + i * .018, .24, .14)
        pot(p, -.28, .925, .22, 1.05, COPPER, False)
        for i in range(5):
            p.beam((-.28 + (i - 2) * .02, 1.05, .22), (-.28 + (i - 2) * .06, 1.33 - abs(i - 2) * .03, .18), .014, tint=PALE_OAK)
        p.box((.15, .94, .24), (.36, .03, .24), TIMBER, PALE_OAK, along=0)
        p.rock((.13, 1.0, .24), (.13, .06, .08), SOIL, (.80, .52, .26), 10, 6, .05, smooth=True)
        candle(p, .5, .925, .26, .15)
        p.lathe([(.11, 0), (.14, .08), (.13, .1)], WEAVE, HEMP, 12, (.86, .925, .22), caps=False)
        for k in range(7):
            p.rock((.86 + math.cos(k * .9) * .065, 1.0 + (k % 3) * .02, .22 + math.sin(k * .9) * .065), (.04, .036, .04), CLOTH, (.62, .16, .1) if k % 3 else (.56, .6, .22), 7, 5, .03, False, smooth=True)
        jar(p, 1.2, .925, .18, 1.4, (.42, .60, .60))
        bottle(p, 1.42, .925, .2, 1.25, tall=True)
        # Shelves: a bay each of crockery, provisions and books.
        for b in range(3):
            x0 = -L / 2 + b * L / 3 + .1
            for r, y in enumerate((1.378, 1.818)):
                what = (b + r) % 3
                if what == 0:
                    for i in range(3):
                        plate(p, x0 + .13 + i * .3, y + .13, .07, .13, [LINEN, (.46, .64, .64), LINEN][i], stand=True, rim=[DEEP_TEAL, OCHRE, RED][i])
                        mug(p, x0 + .27 + i * .3, y, .2, [LINEN, OLD_OAK, TEAL][i])
                elif what == 1:
                    for i in range(6):
                        x = x0 + .06 + i * .152
                        (jar if (i + r) % 2 else bottle)(p, x, y, .14 + (i % 2) * .05, p.R.uniform(.95, 1.25))
                else:
                    books(p, x0, x0 + .52, y, .13, .29)
                    book(p, x0 + .72, y + .02, .15, .04, .22, .16, flat=True)
                    ship(p, x0 + .72, y + .045, .15, .5, 90, TEAL) if r else jar(p, x0 + .72, y + .045, .15, .9)
            for i in range(6):  # mugs on hooks
                p.tube([(x0 + i * .16, 2.2, .24), (x0 + i * .16, 2.165, .25), (x0 + i * .16, 2.165, .27)], .004, METAL, BRONZE, 4)
        for i, x in enumerate((-1.3, -.95, -.2, .25, .9, 1.3)):
            (p.lathe([(.16, 0), (.2, .16), (.15, .2)], WEAVE, HEMP, 12, (x, 2.48, .17)) if i % 3 == 0 else jar(p, x, 2.48, .17, 1.5, [LINEN, (.5, .36, .26)][i % 2]))

    # The table: a meal, and the chart he was reading over it.
    tx, tz, top = -1.53, -.42, .86
    for i in range(5):
        p.box((tx, top - .035, tz + (i - 2) * .218), (1.92, .07, .21), TIMBER, OLD_OAK, along=0, jitter=.006, vary=.15)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.lathe([(.05, 0), (.04, .06), (.07, .2), (.045, .36), (.065, .6), (.055, .79)], TIMBER, WALNUT, 9, (tx + sx * .8, 0, tz + sz * .42))
        p.box((tx + sx * .8, .13, tz), (.07, .07, .8), TIMBER, WALNUT)
    p.box((tx, .13, tz), (1.56, .07, .07), TIMBER, WALNUT, along=0)
    p.box((tx, .74, tz), (1.7, .1, .92), TIMBER, WALNUT, along=0)
    for s in (-1, 1):  # runner, hanging over both ends
        p.flat([(tx + s * .97, top + .005, tz - .18), (tx + s * .97, top + .005, tz + .18), (tx + s * .985, top - .24, tz + .18), (tx + s * .985, top - .3, tz), (tx + s * .985, top - .24, tz - .18)], CLOTH, RED, (s, 0, 0))
    p.box((tx, top + .003, tz), (1.95, .006, .37), CLOTH, RED, along=0)
    for z in (-.15, .15):
        p.box((tx, top + .008, tz + z), (1.95, .003, .025), CLOTH, OCHRE, along=0)
    p.box((tx - .5, top + .025, tz + .02), (.48, .03, .28), TIMBER, PALE_OAK, along=0)
    for x, z, s in ((-.6, .0, 1), (-.4, .05, .85)):
        p.rock((tx + x, top + .1, tz + z), (.15 * s, .075 * s, .09 * s), SOIL, (.80, .50, .24), 12, 7, .04, smooth=True)
        for k in range(3):
            p.box((tx + x - .06 + k * .06, top + .105 + .07 * s, tz + z), (.012, .008, .08), SOIL, (.92, .78, .56))
    plate(p, tx + .05, top + .01, tz + .28, .15)
    p.lathe([(.05, 0), (.1, .05), (.105, .065)], PLASTER, (.40, .58, .60), 12, (tx + .05, top + .022, tz + .28), caps=False)
    p.lathe([(.092, .052), (0, .053)], SOIL, (.78, .36, .14), 12, (tx + .05, top + .022, tz + .28), caps=False)
    p.beam((tx + .24, top + .015, tz + .22), (tx + .25, top + .02, tz + .4), .018, .006, layer=METAL, tint=(.7, .64, .52))
    mug(p, tx - .2, top + .01, tz + .36, LINEN)
    p.lathe([(.075, 0), (.1, .08), (.06, .2), (.07, .25)], PLASTER, (.36, .50, .52), 11, (tx - .1, top + .01, tz - .32))
    candle(p, tx + .1, top + .01, tz - .05, .17)
    candle(p, tx + .22, top + .01, tz - .1, .1)
    with p.at(tx + .62, top + .012, tz - .02, 14, -90):
        chart(p, .56, .7, "lake")
    p.rock((tx + .42, top + .035, tz - .28), (.035, .025, .03), ROCK, PLAIN, 7, 4, .1)
    p.lathe([(.05, 0), (.05, .018)], METAL, BRONZE, 12, (tx + .76, top + .03, tz + .24))
    disc(p, (tx + .76, top + .0495, tz + .24), .04, PLASTER, LINEN, 12)
    p.beam((tx + .735, top + .053, tz + .22), (tx + .785, top + .053, tz + .26), .008, .003, layer=METAL, tint=RED)
    for i in range(3):
        a = V((tx - .75 + i * .11, top + .03, tz - .33))
        p.rock(a, (.045, .042, .045), CLOTH, (.62, .15, .1), 8, 5, .03, False, smooth=True)
    chair(p, tx - .35, tz - .28, 0, cushion=DEEP_TEAL)
    chair(p, tx + .5, tz + .3, 186, cushion=RED)

    # His workbench by the door: nets, floats, tackle.
    with p.at(-2.76, 0, W - .02, 180):
        p.box((0, .8, .42), (1.92, .07, .78), TIMBER, OLD_OAK, along=0, jitter=.01)
        for sx in (-1, 1):
            for z in (.1, .74):
                p.box((sx * .84, .39, z), (.1, .78, .1), TIMBER, WALNUT, along=1)
        p.box((0, .22, .42), (1.75, .04, .62), TIMBER, OLD_OAK, along=0)
        p.lathe([(.2, 0), (.27, .22), (.22, .3)], WEAVE, HEMP, 14, (-.5, .24, .42), caps=False)
        for k in range(8):
            float_c = p.R.choice([RED, OCHRE, LINEN, TEAL])
            p.rock((-.5 + math.cos(k * .8) * .13, .52 + (k % 2) * .04, .42 + math.sin(k * .8) * .13), (.07, .07, .07), CLOTH, float_c, 9, 6, .02, False, smooth=True)
        rope(p, .15, .42, .24, .19, 4)
        crate(p, .62, .42, .42, .24, h=.3)
        p.lathe([(.14, 0), (.19, .1), (.17, .22), (.11, .3), (.12, .33)], WEAVE, (.74, .60, .40), 14, (-.62, .835, .4))
        p.tube([(-.76, 1.1, .4), (-.62, 1.32, .4), (-.48, 1.1, .4)], .012, WEAVE, HEMP, 5)
        p.box((.05, .9, .3), (.38, .13, .22), BOARDS, TEAL, along=0)
        p.box((.05, .975, .3), (.4, .025, .24), TIMBER, WALNUT, along=0)
        p.box((.05, .93, .415), (.05, .05, .012), METAL, BRONZE)
        for i in range(4):
            p.lathe([(.024, 0), (.024, .06)], WEAVE, [HEMP, RED, TEAL, OCHRE][i], 8, (.36 + (i % 2) * .09, .835, .28 + (i // 2) * .1))
        candle(p, .7, .835, .25, .13)
        p.beam((.42, .845, .55), (.72, .85, .62), .03, .012, tint=PALE_OAK)
        net(p, -.85, .8, 1.35, 2.25, .1, .16, .13, HEMP)
        oar_y = 2.5
        p.beam((-.9, oar_y, .1), (.45, oar_y, .1), .04, tint=PALE_OAK)
        p.beam((.45, oar_y, .1), (.92, oar_y, .1), .15, .022, layer=BOARDS, tint=RED)
    # Beside the stairs' foot: oilskins, rods, a barrel.
    with p.at(W - .02, 0, 2.95, -90):
        p.box((0, 1.98, .05), (1.35, .13, .05), TIMBER, WALNUT, along=0)
        for i in range(4):
            p.beam((-.5 + i * .33, 1.97, .07), (-.5 + i * .33, 2.02, .17), .028, tint=OLD_OAK)
        for x, t, L in ((-.5, OCHRE, 1.0), (.16, DEEP_TEAL, .9)):
            rows = 7
            pt = lambda k, j, x=x, L=L: V((x + math.cos(math.pi * k / 7) * (.1 + .13 * math.sin(min(1, j / 3) * math.pi / 2) + .02 * j / rows), 1.98 - L * j / rows, .09 + math.sin(math.pi * k / 7) * (.07 + .05 * j / rows) + .015 * math.sin(k * 3 + j)))
            for k in range(7):
                for j in range(rows):
                    p.flat([pt(k, j), pt(k + 1, j), pt(k + 1, j + 1), pt(k, j + 1)], CLOTH, t, (math.cos(math.pi * (k + .5) / 7), 0, math.sin(math.pi * (k + .5) / 7) + .1), smooth=True, grime=.15)
        p.lathe([(.26, .0), (.25, .012), (.12, .02), (.11, .1), (.0, .13)], WEAVE, (.82, .66, .38), 14, (.5, 1.95, .17))
        p.lathe([(.118, .03), (.116, .065)], CLOTH, TEAL, 12, (.5, 1.95, .17), caps=False)
    barrel(p, 3.35, 3.35, .92, open_top=True)
    for i in range(5):
        a = i * 1.3
        p.beam((3.35 + math.cos(a) * .12, .5, 3.35 + math.sin(a) * .12), (3.35 + math.cos(a) * .24, 2.3 + (i % 3) * .12, 3.4 + math.sin(a) * .1), .022, tint=[PALE_OAK, CHERRY, WALNUT][i % 3])
    boots(p, 2.75, 3.52, 170)

    # The father's armchair, with a quilt and a book left open.
    with p.at(-3.2, 0, 1.95, 78):
        c = DEEP_TEAL
        p.box((0, .3, 0), (.72, .24, .66), CLOTH, c, along=0, jitter=.01)
        p.rock((0, .46, .04), (.31, .09, .3), CLOTH, RED, 12, 5, .02, False, smooth=True)
        with p.at(0, .42, -.3, pitch=-12):
            p.box((0, .38, 0), (.72, .8, .16), CLOTH, c, along=1, jitter=.01)
            p.rock((0, .4, .1), (.29, .33, .08), CLOTH, p.vary(c, .1), 12, 6, .02, False, smooth=True)
            p.box((0, .8, 0), (.78, .08, .2), TIMBER, CHERRY, along=0)
            for x in (-.24, 0, .24):
                p.box((x, .55, .092), (.23, .44, .03), CLOTH, [OCHRE, LINEN, RED][int(x * 4.2) + 1], along=1)
                p.box((x, .32, .094), (.23, .06, .032), CLOTH, PLUM, along=0)
        for s in (-1, 1):
            p.box((s * .4, .5, .02), (.13, .1, .72), TIMBER, CHERRY, along=2)
            p.box((s * .39, .32, .02), (.1, .3, .62), CLOTH, c, along=2)
            for z in (-.28, .3):
                p.lathe([(.03, 0), (.045, .16), (.05, .2)], TIMBER, WALNUT, 7, (s * .33, 0, z))
        with p.at(.02, .56, .1, 20):
            for s in (-1, 1):
                p.flat([(0, .0, -.12), (s * .15, .025, -.12), (s * .15, .025, .12), (0, 0, .12)], CLOTH, PARCHMENT, (0, 1, 0))
            p.box((0, -.012, 0), (.32, .012, .26), CLOTH, PLUM, along=0)


# --- Upstairs ------------------------------------------------------------------------

def slope_y(x):
    return min(RIDGE, KNEE + (W - abs(x)) * (RIDGE - KNEE) / (W - FLAT))


def gable_wall(p, side, holes, plaster=(.72, .63, .50), wood=WALNUT):
    """An end wall that follows the roof slopes."""
    x, z, yaw = SIDES[side]
    with p.at(x, 0, z, yaw):
        cuts = sorted({-W, -FLAT, 0, FLAT, W} | {q for hx, _, hw, _ in holes for q in (hx - hw / 2, hx + hw / 2)})
        for a, b in zip(cuts, cuts[1:]):
            m = (a + b) / 2
            here = [q for q in holes if q[0] - q[2] / 2 < m < q[0] + q[2] / 2]
            spans = [(0, None)] if not here else [(0, here[0][1]), (here[0][1] + here[0][3], None)]
            for y0, y1 in spans:
                top = [(b, y1 if y1 is not None else slope_y(b), 0), (a, y1 if y1 is not None else slope_y(a), 0)]
                p.flat([(a, y0, 0), (b, y0, 0)] + top, PLASTER, plaster, (0, 0, 1), grime=[.4, .4, .2, .2])
        p.box((0, .07, .06), (W * 2, .16, .1), TIMBER, DARK_OAK, along=0)
        p.box((0, 2.52, .05), (2 * (W - (2.52 - KNEE) * (W - FLAT) / (RIDGE - KNEE)), .17, .14), TIMBER, wood, along=0, jitter=.01)
        for s in (-1, 1):
            p.beam((s * W, KNEE - .1, .07), (s * FLAT, RIDGE - .1, .07), .2, .14, tint=wood, up=(0, 0, 1))
            p.box((s * 1.45, 1.26, .045), (.15, 2.5, .12), TIMBER, wood, along=1, jitter=.01)
        p.box((0, 3.0, .045), (.15, .95, .12), TIMBER, wood, along=1)


def round_window(p, x, y, r):
    seg = 16
    ring = lambda q, z: [V((x + q * math.cos(k * math.tau / seg), y + q * math.sin(k * math.tau / seg), z)) for k in range(seg)]
    c = ring(r, .015)
    p.face(c, [((a.x - x) / .75 + .5, (a.y - y) / .75 + .5) for a in c], GLASS, PLAIN, (0, 0, 1), kind=DAY)
    for k in range(seg):
        j = (k + 1) % seg
        a = (k + .5) * math.tau / seg
        with p.at(x + math.cos(a) * (r + .06), y + math.sin(a) * (r + .06), .06, roll=math.degrees(a) - 90):
            p.box((0, 0, 0), (2 * (r + .1) * math.sin(math.pi / seg) + .02, .15, .13), TIMBER, OLD_OAK if k % 4 else CHERRY, along=0)
    for k in range(4):
        a = k * math.pi / 4
        p.beam((x + math.cos(a) * r, y + math.sin(a) * r, .035), (x - math.cos(a) * r, y - math.sin(a) * r, .035), .03, layer=METAL, tint=IRON, up=(0, 0, 1))
    p.rock((x, y, .04), (.07, .07, .025), METAL, BRONZE, 10, 4, 0, False)


def portrait(p):
    """Orren and his father, first catch of spring: a painted picture in low relief."""
    w, h = 1.02, 1.12
    for s in (-1, 1):
        p.box((s * (w / 2 + .05), 0, .03), (.13, h + .24, .07), METAL, BRONZE, along=1, jitter=.004)
        p.box((0, s * (h / 2 + .05), .032), (w + .2, .13, .07), METAL, BRONZE, along=0, jitter=.004)
        for t in (-1, 1):
            p.rock((s * (w / 2 + .05), t * (h / 2 + .05), .06), (.075, .075, .03), METAL, BRONZE, 8, 4, .05, False, smooth=True)
    quad = lambda x0, y0, x1, y1, t, z=.0, l=CLOTH: p.flat([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], l, t, (0, 0, 1))
    for i, t in enumerate(((.20, .40, .44), (.30, .52, .54), (.50, .64, .58), (.80, .68, .44), (.86, .56, .32), (.60, .48, .52), (.40, .44, .58))):
        quad(-w / 2, -h / 2 + i * h / 7, w / 2, -h / 2 + (i + 1) * h / 7, t)
    for a, b, c, t in ((-.51, -.2, .14, (.34, .40, .50)), (-.32, .06, .2, (.28, .36, .46)), (.0, .51, .16, (.36, .40, .52))):
        p.flat([(a, -.06, .004), (b, -.06, .004), ((a + b) / 2, c, .004)], CLOTH, t, (0, 0, 1))

    def oval(x, y, rx, ry, t, z):
        p.flat([(x + rx * math.cos(k * math.tau / 14), y + ry * math.sin(k * math.tau / 14), z) for k in range(14)], CLOTH, t, (0, 0, 1))
    skin, shade = (.80, .56, .42), (.64, .40, .30)
    # Father: broad, bearded, wide hat.
    p.flat([(-.44, -.56, .008), (.08, -.56, .008), (.03, -.16, .008), (-.08, -.06, .008), (-.28, -.06, .008), (-.4, -.16, .008)], CLOTH, (.20, .32, .40), (0, 0, 1))
    p.flat([(-.24, -.56, .01), (-.12, -.56, .01), (-.13, -.08, .01), (-.23, -.08, .01)], CLOTH, LINEN, (0, 0, 1))
    oval(-.18, .09, .115, .145, skin, .012)
    oval(-.215, .07, .07, .12, shade, .013)
    p.flat([(-.29, .08, .015), (-.07, .08, .015), (-.09, -.08, .015), (-.18, -.17, .015), (-.27, -.08, .015)], CLOTH, (.78, .74, .66), (0, 0, 1))
    p.flat([(-.24, .045, .017), (-.12, .045, .017), (-.15, .02, .017), (-.21, .02, .017)], CLOTH, (.92, .88, .80), (0, 0, 1))
    oval(-.18, .2, .24, .042, (.62, .44, .22), .018)
    p.flat([(-.29, .2, .019), (-.07, .2, .019), (-.1, .33, .019), (-.26, .33, .019)], CLOTH, (.70, .52, .28), (0, 0, 1))
    quad(-.285, .205, -.075, .235, RED, .021)
    # Orren as a boy, holding the fish.
    p.flat([(.06, -.56, .02), (.44, -.56, .02), (.39, -.28, .02), (.31, -.2, .02), (.18, -.2, .02), (.1, -.28, .02)], CLOTH, (.64, .22, .14), (0, 0, 1))
    oval(.245, -.09, .09, .11, skin, .023)
    p.flat([(.15, -.07, .025), (.17, .03, .025), (.25, .06, .025), (.33, .03, .025), (.345, -.07, .025), (.3, -.02, .025), (.22, -.01, .025)], CLOTH, (.56, .30, .14), (0, 0, 1))
    for x in (.21, .28):
        oval(x, -.09, .011, .014, INK, .027)
    for x in (-.215, -.145):
        oval(x, .105, .011, .012, INK, .02)
    p.flat([(.21, -.14, .027), (.28, -.14, .027), (.245, -.165, .027)], CLOTH, (.92, .8, .7), (0, 0, 1))
    f = [(-.16, .06), (-.09, 0), (-.16, -.06), (.02, -.05), (.12, -.03), (.17, .01), (.1, .05), (.0, .055)]
    for a, b in zip(f, f[1:] + f[:1]):
        p.flat([(.24, -.38, .045), (.24 + a[0], -.38 + a[1], .03), (.24 + b[0], -.38 + b[1], .03)], METAL, (.66, .72, .66), (0, 0, 1))
    oval(.35, -.37, .008, .008, INK, .046)
    # A red boat, and someone's scratched bell on the water.
    p.flat([(.3, .02, .008), (.49, .02, .008), (.46, -.03, .008), (.33, -.03, .008)], CLOTH, RED, (0, 0, 1))
    p.flat([(.395, .03, .008), (.395, .16, .008), (.46, .04, .008)], CLOTH, LINEN, (0, 0, 1))
    bl = [(-.03, -.02), (-.02, .02), (0, .04), (.02, .02), (.03, -.02), (-.03, -.02)]
    for a, b in zip(bl, bl[1:]):
        p.beam((-.44 + a[0], -.3 + a[1], .012), (-.44 + b[0], -.3 + b[1], .012), .006, .003, layer=METAL, tint=BRONZE, up=(0, 0, 1))
    p.box((0, -h / 2 - .17, .04), (.4, .07, .02), METAL, BRONZE)


def loft_room():
    p = part("loft_room", 93)
    floor(p)
    wins = [(-2.45, 1.12, .84, 1.02), (2.45, 1.12, .84, 1.02)]
    gable_wall(p, "back", wins)
    gable_wall(p, "front", [])
    for s, side in ((-1, "left"), (1, "right")):
        x, z, yaw = SIDES[side]
        with p.at(x, 0, z, yaw):
            p.flat([(-W, 0, 0), (W, 0, 0), (W, KNEE, 0), (-W, KNEE, 0)], BOARDS, (.60, .52, .42), (0, 0, 1), u=(0, 1, 0), grime=[.4, .4, .1, .1])
            p.box((0, .07, .05), (W * 2, .15, .08), TIMBER, DARK_OAK, along=0)
            p.box((0, KNEE - .04, .08), (W * 2, .2, .2), TIMBER, WALNUT, along=0, jitter=.012)
        # Sarking boards on the slope, then rafters.
        n = V((-s * (RIDGE - KNEE), -(W - FLAT), 0)).normalized()
        a, b = V((s * W, KNEE, 0)), V((s * FLAT, RIDGE, 0))
        m = 9
        for i in range(m):
            q, r = a.lerp(b, i / m), a.lerp(b, (i + .965) / m)
            p.flat([(q.x, q.y, -W), (q.x, q.y, W), (r.x, r.y, W), (r.x, r.y, -W)], TIMBER, p.vary((.72, .62, .52), .15), n, u=(0, 0, 1), grime=.1)
        p.flat([(a.x + s * .02, a.y + .02, -W), (a.x + s * .02, a.y + .02, W), (b.x + s * .02, b.y + .02, W), (b.x + s * .02, b.y + .02, -W)], TIMBER, INK, n)
        for i in range(8):
            z = -3.4 + i * .97
            p.beam(a + n * .07 + V((0, 0, z)), b + n * .07 + V((0, 0, z)), .13, .15, tint=p.vary(WALNUT, .1), up=(0, 0, 1))
    for i in range(8):
        a = -FLAT + i * FLAT / 4
        p.flat([(a, RIDGE, -W), (a + FLAT / 4 - .012, RIDGE, -W), (a + FLAT / 4 - .012, RIDGE, W), (a, RIDGE, W)], TIMBER, p.vary((.66, .56, .47), .14), (0, -1, 0), u=(0, 0, 1))
    p.flat([(-FLAT, RIDGE + .01, -W), (FLAT, RIDGE + .01, -W), (FLAT, RIDGE + .01, W), (-FLAT, RIDGE + .01, W)], TIMBER, INK, (0, -1, 0))
    for i in range(8):  # collar ties
        z = -3.4 + i * .97
        p.box((0, RIDGE - .1, z), (FLAT * 2 + .3, .17, .14), TIMBER, WALNUT, along=0, jitter=.01)
    for s in (-1, 1):
        p.box((s * FLAT, RIDGE - .14, 0), (.17, .2, W * 2), TIMBER, OLD_OAK, along=2, jitter=.012)
    with p.at(0, 0, -W):
        for hx, hy, hw, hh in wins:
            daylight(p, hx, hy, hw, hh, curtains=DEEP_TEAL if hx < 0 else PLUM)
        with p.at(0, 1.72, .06):
            portrait(p)
        for s in (-1, 1):  # picture candles
            p.beam((s * .82, 1.5, .02), (s * .82, 1.5, .17), .025, layer=METAL, tint=BRONZE)
            candle(p, s * .82, 1.5, .17, .13)
    with p.at(0, 0, W, 180):
        p.box((0, 1.04, .05), (1.06, 2.08, .1), BOARDS, TEAL, along=1, vary=.02)
        for s in (-1, 1):
            p.box((s * .62, 1.08, .07), (.17, 2.18, .18), TIMBER, OLD_OAK, jitter=.008)
        p.box((0, 2.24, .08), (1.56, .22, .22), TIMBER, OLD_OAK, jitter=.01)
        for y in (.34, 1.75):
            p.box((-.05, y, .112), (.88, .07, .02), METAL, IRON)
        p.beam((-.42, .42, .108), (.42, 1.66, .108), .11, .025, layer=BOARDS, tint=DEEP_TEAL, up=(0, 0, 1))
        p.tube([(.4 + math.cos(k * math.tau / 10) * .055, 1.02 + math.sin(k * math.tau / 10) * .055, .13) for k in range(11)], .011, METAL, BRONZE, 5)
        round_window(p, 2.35, 1.42, .38)
    rug(p, 0, .35, 2.5, 3.3)
    room_lantern(p, 0, RIDGE - .16, .35)


def loft_things():
    p = part("loft_things", 94)
    # The writing desk under the left window.
    with p.at(-2.76, 0, -3.14):
        top = .8
        p.box((0, top - .03, 0), (2.08, .06, 1.0), TIMBER, CHERRY, along=0, jitter=.004)
        p.box((0, top + .003, .06), (1.1, .008, .62), CLOTH, DEEP_TEAL, along=0)
        for s in (-1, 1):
            p.box((s * .78, .4, 0), (.46, .72, .9), TIMBER, CHERRY, along=1)
            for k in range(3):
                p.box((s * .78, .17 + k * .23, .46), (.38, .19, .03), BOARDS, [TEAL, OCHRE, TEAL][k], along=0, vary=.08)
                p.lathe([(0, -.02), (.018, -.01), (.018, .01), (0, .02)], METAL, BRONZE, 7, (s * .78, .17 + k * .23, .49))
        # The journal, open: three notes and a space.
        with p.at(.13, top + .012, .27, 6):
            p.box((0, .008, 0), (.5, .016, .36), CLOTH, (.40, .20, .12), along=0)
            for s in (-1, 1):
                for k in range(5):
                    u, v = k / 5, (k + 1) / 5
                    hump = lambda t: .02 + .035 * math.sin(math.pi * min(1, t * .85 + .12)) * (1 - t * .5)
                    p.flat([(s * .235 * u, hump(u), -.165), (s * .235 * v, hump(v), -.165), (s * .235 * v, hump(v), .165), (s * .235 * u, hump(u), .165)], CLOTH, (.90, .80, .60), (0, 1, 0), smooth=True)
            for k in range(7):
                p.box((-.115, .056, -.12 + k * .035), (.15 - (k % 3) * .025, .002, .006), CLOTH, INK)
            for k in range(4):
                p.box((.115, .056, -.09 + k * .022), (.17, .002, .003), CLOTH, INK)
            for x, z in ((.06, -.05), (.1, -.075), (.14, -.03)):
                p.rock((x, .058, z), (.009, .003, .007), CLOTH, INK, 6, 3, 0, False)
            p.box((.03, .058, .18), (.018, .003, .16), CLOTH, RED)
        # Quill, ink, candles, letters.
        p.lathe([(.035, 0), (.045, .02), (.04, .05), (.018, .06), (.022, .075)], METAL, (.16, .24, .36), 9, (.52, top, .12))
        p.beam((.52, top + .06, .12), (.6, top + .33, .06), .009, layer=CLOTH, tint=LINEN)
        p.flat([(.54, top + .12, .105), (.6, top + .2, .05), (.625, top + .36, .045), (.57, top + .26, .08)], CLOTH, LINEN, (0, .2, 1))
        candle(p, -.42, top, .1, .18)
        candle(p, -.3, top, .02, .1)
        for i in range(3):
            p.box((.33 + i * .015, top + .006 + i * .006, -.18), (.2, .005, .13), CLOTH, PARCHMENT, along=0, jitter=.003)
        p.rock((.36, top + .028, -.18), (.018, .008, .018), CLOTH, RED, 8, 3, 0, False)
        books(p, -.98, -.62, top, -.28, .27)
        for i in range(3):
            p.box((-.78, top + .025 + i * .048, .18), (.27 - i * .02, .044, .19), CLOTH, [RED, OCHRE, PLUM][i], along=0)
        # A globe of the lakes and an old sextant.
        p.lathe([(.09, 0), (.08, .015), (.02, .03), (.02, .09)], TIMBER, WALNUT, 10, (.8, top, -.12))
        p.rock((.8, top + .21, -.12), (.13, .13, .13), CLOTH, (.34, .54, .54), 14, 9, 0, False, smooth=True)
        for i in range(7):
            a, b = i * 2.4, math.sin(i * 1.7) * .7
            q = V((math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b)))
            p.rock(V((.8, top + .21, -.12)) + q * .112, (.045, .035, .045), CLOTH, (.70, .56, .30), 7, 4, .2, False)
        p.tube([(.8 + math.cos(a) * .145, top + .21 + math.sin(a) * .145, -.12) for a in [k * math.pi / 9 - math.pi / 2 for k in range(10)]], .008, METAL, BRONZE, 5)
        scroll(p, .72, top, .3, 24)
        scroll(p, .8, top, .36, 8, .34)
        chair(p, .1, .3, 188, CHERRY, OCHRE)
    # Charts pinned to the slope's foot and the wall by the desk.
    for i, (z, w, h, t) in enumerate(((-2.95, .66, .5, "lake"), (-2.1, .46, .56, "tune"), (-1.45, .52, .4, "fish"))):
        with p.at(-W + .03, 1.2 + (i % 2) * .05, z, 90, 0, [2, -3, 1.5][i]):
            chart(p, w, h, t)
    # A low bookcase under the left eaves, a ship on top.
    with p.at(-W + .02, 0, .55, 90):
        L = 2.0
        for x in (-L / 2, 0, L / 2):
            p.box((x, .5, .17), (.05, 1.0, .34), TIMBER, CHERRY, along=1)
        p.flat([(-L / 2, 0, .015), (L / 2, 0, .015), (L / 2, 1, .015), (-L / 2, 1, .015)], TIMBER, DARK_OAK, (0, 0, 1))
        for y in (.08, .52, 1.0):
            p.box((0, y, .17), (L + (.08 if y == 1 else 0), .045, .34 + (.05 if y == 1 else 0)), TIMBER, CHERRY, along=0)
        books(p, -L / 2 + .04, -.24, .105, .17, .34)
        books(p, .04, .62, .545, .17, .33)
        books(p, .3, L / 2 - .04, .105, .17, .32)
        for i in range(3):
            jar(p, -.86 + i * .2, .545, .17, 1.25, [LINEN, (.44, .60, .58), (.56, .38, .26)][i])
        rope(p, -.22, .17, .545, .1, 3)
        p.rock((.8, .63, .17), (.09, .08, .1), ROCK, (.92, .84, .74), 9, 6, .1, smooth=True)
        ship(p, -.35, 1.025, .18, 1.5, 0, (.62, .16, .10))
        candle(p, .3, 1.025, .2, .14)
        jar(p, .56, 1.025, .16, 1.3)
        for i in range(3):  # shells
            p.rock((.76 + i * .1, 1.045, .18 + (i % 2) * .06), (.04, .025, .035), PLASTER, [(.9, .74, .64), LINEN, (.7, .62, .66)][i], 8, 4, .08)
    # The bed: carved headboard, patchwork, a folded blanket.
    with p.at(2.73, 0, -1.21):
        w, L = 1.86, 3.2
        zb = -L / 2
        for s in (-1, 1):
            p.box((s * w / 2, .75, zb), (.12, 1.5, .12), TIMBER, CHERRY, along=1)
            p.rock((s * w / 2, 1.55, zb), (.08, .08, .08), TIMBER, WALNUT, 9, 6, 0, False, smooth=True)
            p.box((s * w / 2, .42, L / 2), (.12, .84, .12), TIMBER, CHERRY, along=1)
            p.rock((s * w / 2, .89, L / 2), (.075, .075, .075), TIMBER, WALNUT, 9, 6, 0, False, smooth=True)
            p.box((s * w / 2, .34, 0), (.07, .28, L), TIMBER, CHERRY, along=2)
        p.box((0, .95, zb), (w, .75, .06), BOARDS, TEAL, along=1, vary=.05)
        n = 8
        for i in range(n):  # arched top rail
            a, b = i / n, (i + 1) / n
            f = lambda t: V(((t - .5) * w, 1.34 + .22 * math.sin(math.pi * t), zb))
            p.beam(f(a), f(b), .12, .13, tint=CHERRY, up=(0, 0, 1))
            p.flat([f(a) - V((0, .3, -.032)), f(b) - V((0, .3, -.032)), f(b) + V((0, 0, .032)), f(a) + V((0, 0, .032))], BOARDS, TEAL, (0, 0, 1), u=(0, 1, 0))
        for k in range(3):  # waves carved on the headboard
            for i in range(6):
                x = -.62 + i * .25
                p.beam((x - .1, 1.02 + k * .1, zb + .045), (x, 1.07 + k * .1, zb + .045), .025, .02, tint=OCHRE, up=(0, 0, 1))
                p.beam((x, 1.07 + k * .1, zb + .045), (x + .1, 1.02 + k * .1, zb + .045), .025, .02, tint=OCHRE, up=(0, 0, 1))
        p.box((0, .5, L / 2), (w, .5, .06), BOARDS, TEAL, along=1, vary=.05)
        p.box((0, .78, L / 2), (w, .08, .1), TIMBER, CHERRY, along=0)
        p.box((0, .48, 0), (w - .1, .24, L - .12), CLOTH, LINEN, along=2)
        # Patchwork quilt, draped and slightly rumpled.
        cols, rows = 8, 10
        z0, z1 = -L / 2 + .72, L / 2 - .06
        rnd = [[p.R.uniform(-.014, .02) for _ in range(rows + 1)] for _ in range(cols + 1)]

        def q(i, j):
            u = i / cols * 2 - 1
            over = max(0, abs(u) - .8) / .2
            return V((math.copysign(min(abs(u) / .8, 1), u) * (w / 2 + .01) + math.copysign(.035 * over, u), .635 + .05 * math.sin(math.pi * (u + 1) / 2) + rnd[i][j] - over * .3, z0 + (z1 - z0) * j / rows))
        pal = [DEEP_TEAL, RED, OCHRE, LINEN, TEAL, PLUM, (.36, .42, .28), (.72, .36, .18)]
        for i in range(cols):
            for j in range(rows):
                c = [q(i, j), q(i + 1, j), q(i + 1, j + 1), q(i, j + 1)]
                out = (0, 1, 0) if 0 < i < cols - 1 else (1 if i else -1, .3, 0)
                p.flat(c, CLOTH, p.vary(pal[(i * 3 + j * 5 + (i * j) % 3) % 8], .08), out)
                m = sum(c, V()) / 4 + V((0, .004, 0))
                if (i + j) % 2 and 0 < i < cols - 1:  # a stitched diamond on every other patch
                    p.flat([m.lerp((c[a] + c[(a + 1) % 4]) / 2, .62) + V((0, .004, 0)) for a in range(4)], CLOTH, pal[(i + j * 3) % 8], out)
        p.box((0, .665, z0 - .06), (w + .02, .07, .3), CLOTH, LINEN, along=0, jitter=.01)
        for s in (-1, 1):
            p.rock((s * .43, .73, zb + .36), (.39, .11, .25), CLOTH, LINEN if s > 0 else (.70, .76, .74), 14, 7, .025, False, smooth=True)
        p.rock((.02, .82, zb + .47), (.23, .15, .1), CLOTH, RED, 12, 6, .03, False, smooth=True)
        p.box((0, .73, L / 2 - .42), (w * .96, .09, .46), CLOTH, (.56, .44, .32), along=0, jitter=.012)
        for k in range(4):
            p.box((0, .777, L / 2 - .58 + k * .11), (w * .965, .006, .03), CLOTH, OCHRE if k % 2 else RED, along=0)
    # Bedside: a crate on end, with a candle and his glasses.
    with p.at(1.42, 0, -3.3):
        p.box((0, .28, 0), (.44, .56, .44), BOARDS, OCHRE, along=1)
        p.box((0, .575, 0), (.5, .04, .5), TIMBER, WALNUT, along=0)
        candle(p, -.1, .595, -.05, .15)
        mug(p, .13, .595, -.08, LINEN)
        book(p, .1, .62, .12, .045, .2, .15, RED, flat=True)
    # The sea chest with the musical lock.
    with p.at(2.7, 0, 2.42):
        w, h, d = 1.5, .5, .8
        p.box((0, h / 2 + .06, 0), (w, h, d), BOARDS, (.50, .32, .22), along=0, vary=.05)
        for s in (-1, 1):
            p.box((s * (w / 2 - .02), h / 2 + .06, 0), (.09, h + .03, d + .03), TIMBER, WALNUT, along=1)
        p.box((0, .05, 0), (w + .06, .1, d + .06), TIMBER, WALNUT, along=0)
        seg = 7
        arc = [(math.cos(math.pi * k / seg) * (d / 2 + .01), h + .07 + math.sin(math.pi * k / seg) * .22) for k in range(seg + 1)]
        for (za, ya), (zb_, yb) in zip(arc, arc[1:]):
            p.flat([(-w / 2, ya, za), (w / 2, ya, za), (w / 2, yb, zb_), (-w / 2, yb, zb_)], BOARDS, (.54, .34, .23), (0, (ya + yb) / 2 - h, (za + zb_) / 2), u=(1, 0, 0))
            for x in (-w / 2 + .1, 0, w / 2 - .1):
                a, b = V((x, ya, za)), V((x, yb, zb_))
                p.flat([a + V((-.05, .012, za * .02)), a + V((.05, .012, za * .02)), b + V((.05, .012, zb_ * .02)), b + V((-.05, .012, zb_ * .02))], METAL, BRONZE if x == 0 else IRON, (0, (ya + yb) / 2 - h, (za + zb_) / 2))
        for s in (-1, 1):
            p.flat([(s * w / 2, y, z) for z, y in arc], BOARDS, (.46, .29, .2), (s, 0, 0), u=(0, 0, 1))
            for x in (-w / 2 + .1, w / 2 - .1):
                p.box((x, h / 2 + .06, d / 2 + .012), (.1, h, .02), METAL, IRON)
            p.tube([(s * (w / 2 + .02), .36, -.13), (s * (w / 2 + .08), .3, -.08), (s * (w / 2 + .08), .3, .08), (s * (w / 2 + .02), .36, .13)], .018, WEAVE, HEMP, 6)
        # Brass plate, four grooves: three worn smooth, one still sharp.
        p.box((0, .47, d / 2 + .02), (.36, .3, .035), METAL, BRONZE)
        for i in range(4):
            x = -.12 + i * .08
            p.box((x, .49, d / 2 + .04), (.022, .16, .006), METAL, INK)
            p.rock((x, .49 + [.05, -.05, .07, 0][i], d / 2 + .045), (.019, .015, .008), METAL, (.94, .70, .28) if i < 3 else IRON, 7, 4, 0, False)
        for sx in (-1, 1):
            for sy in (-1, 1):
                p.rock((sx * .15, .47 + sy * .12, d / 2 + .04), (.012, .012, .008), METAL, IRON, 6, 3, 0, False)
        p.box((-.38, h + .33, .05), (.42, .06, .32), CLOTH, DEEP_TEAL, along=0, jitter=.01)
    # By the round window: a telescope, and a stool to stand on.
    with p.at(-2.45, 0, 2.95):
        for k in range(3):
            a = k * math.tau / 3 + .5
            p.beam((math.cos(a) * .36, 0, math.sin(a) * .36), (0, 1.12, 0), .04, tint=WALNUT)
        p.lathe([(.05, 1.08), (.05, 1.18)], METAL, BRONZE, 9)
        d = V((.04, .22, .5)).normalized()
        c = V((0, 1.24, 0))
        p.tube([c - d * .42, c - d * .08], .034, METAL, BRONZE, 10)
        p.tube([c - d * .1, c + d * .3], .046, METAL, (.40, .22, .14), 10)
        p.tube([c + d * .28, c + d * .4], [.05, .058], METAL, BRONZE, 10)
        for t in (-.42, -.08, .3):
            p.tube([c + d * t, c + d * (t + .025)], .052 if t > -.4 else .042, METAL, BRONZE, 10)
        scroll(p, .62, 0, .4, 80)
        scroll(p, .7, 0, .32, 62, .5)
    # A cord of floats, paper boats and bells along the ridge.
    pts = [V((-FLAT + .1 + k * (FLAT * 2 - .2) / 12, 3.22 - .3 * math.sin(math.pi * k / 12), -1.55)) for k in range(13)]
    p.tube(pts, .011, WEAVE, HEMP, 5)
    for k in range(1, 12):
        q = pts[k]
        if k % 3 == 0:
            bell(p, q.x, q.y - .2, q.z, .55, False)
        elif k % 3 == 1:
            p.rock(q - V((0, .08, 0)), (.07, .07, .07), CLOTH, p.R.choice([RED, OCHRE, TEAL]), 9, 6, .02, False, smooth=True)
        else:
            hanging_fish(p, q.x, q.y + .02, q.z, .5, p.R.choice([OCHRE, TEAL, RED]))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hearth_room()
    hearth_things()
    loft_room()
    loft_things()
    mat = bpy.data.materials.new("bellhaven_painted")
    for p in parts:
        p.build(mat)
    bpy.ops.export_scene.gltf(filepath=OUT, export_vertex_color="ACTIVE", export_animations=False, export_normals=True, export_tangents=False)
    for p in parts:
        print(f"  {p.name}: {p.triangles()} triangles")
    print(f"wrote {OUT}: {len(parts)} pieces, {sum(p.triangles() for p in parts)} triangles, {os.path.getsize(OUT) / 1e6:.1f} MB")


main()
