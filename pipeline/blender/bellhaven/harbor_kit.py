"""ENV-004 harbor kit: clinker boats, mooring posts and floats for Bellhaven's lake.

Same axes, corner data and material as village_kit.py (see shapes.py). Origins sit
on the waterline, so a piece placed at the lake's height floats or stands right.
Boats point along +Z. Run from the repository root:

    python3 pipeline/blender/bellhaven/harbor_kit.py

Writes game/assets/bellhaven/env004/harbor_kit.glb and prints the triangles.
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
OUT = os.path.join(ROOT, "game", "assets", "bellhaven", "env004", "harbor_kit.glb")
HEMP = (.70, .59, .44)
DECK = .09  # floorboards sit above the waterline, so the lake never shows inside
WEED = (.34, .44, .22)
parts = []


def part(name, seed=1):
    p = Part(name, seed)
    parts.append(p)
    return p


class Hull:
    """The curves of one boat. t runs 0 at the stern to 1 at the bow."""

    def __init__(self, length, beam, freeboard=.42, draught=.22, stern=.62, rise=.34):
        self.L, self.B, self.F, self.D, self.stern, self.rise = length, beam, freeboard, draught, stern, rise

    def half(self, t):
        aft = self.stern + (1 - self.stern) * math.sin(min(1, t / .45) * math.pi / 2)
        fore = math.cos(max(0, (t - .45) / .55) * math.pi / 2) ** .72
        return self.B / 2 * (aft if t < .45 else fore)

    def sheer(self, t):
        return self.F + self.rise * max(0, (t - .4) / .6) ** 2 + .14 * max(0, (.4 - t) / .4) ** 2

    def keel(self, t):
        return -self.D + (self.F * .75 + self.D) * max(0, (t - .72) / .28) ** 2.4 + .1 * max(0, (.25 - t) / .25) ** 2

    def at(self, t, g, inset=0.0):
        """A point on the planking: g is 0 at the keel and 1 at the gunwale."""
        a = g * math.pi / 2
        x = max(0, self.half(t) * math.sin(a) ** .82 - inset)
        k, s = self.keel(t), self.sheer(t)
        y = k + (s - k) * (1 - math.cos(a)) ** .9 + inset * (1 - g) * .8
        return V((x, y, (t - .5) * self.L))


def hull(p, h, paint, strakes=6, stations=13, inside=PLANK, band=None, rail=OLD_OAK):
    """Overlapping planks outside, bare wood, ribs and floorboards inside."""
    ts = [i / stations for i in range(stations + 1)]
    ts[-1] = .995
    lap = .022
    for s in (-1, 1):
        side = V((s, 1, 1))
        flip = lambda q: V((q.x * s, q.y, q.z))
        for j in range(strakes):
            g0, g1 = j / strakes, (j + 1) / strakes
            tint = p.vary(band if band and j == strakes - 1 else paint, .1)
            run = 0
            for a, b in zip(ts, ts[1:]):
                A0, B0 = flip(h.at(a, g0)), flip(h.at(b, g0))
                A1, B1 = flip(h.at(a, g1)), flip(h.at(b, g1))
                push = V((s * lap, -lap * .5, 0)) if j else V((0, 0, 0))
                step = (B1 - A1).length
                mid = (A0 + B1) / 2
                out = V((s, -.7 * (1 - g0), 0))
                uv = [((run + d) / TILE[BOARDS], j * .19 + e) for d, e in ((0, .14), (step, .14), (step, 0), (0, 0))]
                wet = [.75 if q.y < .06 else .12 for q in (A0, B0, B1, A1)]
                p.face([A0 + push, B0 + push, B1, A1], uv, BOARDS, tint, out, grime=wet, smooth=False)
                if j:  # the shadowed underside of the lap
                    p.flat([A0 + push, B0 + push, B0, A0], TIMBER, DARK_OAK, (s * .3, -1, 0))
                I = [flip(h.at(q, g, .035)) for q, g in ((a, g0), (b, g0), (b, g1), (a, g1))]
                p.face(I, uv, BOARDS, inside, -out, grime=.35 if g0 < .4 else .1)
                run += step
        for a, b in zip(ts, ts[1:]):  # gunwale and rubbing strake
            A, B = flip(h.at(a, 1)), flip(h.at(b, 1))
            p.beam(A + V((-s * .015, .015, 0)), B + V((-s * .015, .015, 0)), .085, .05, tint=rail)
            p.beam(A + V((s * .025, -.07, 0)), B + V((s * .025, -.07, 0)), .035, .045, tint=rail)
        for i in range(1, 9):  # ribs
            t = .06 + i * .095
            pts = [flip(h.at(t, g, .045)) for g in (.12, .4, .7, 1)]
            for a, b in zip(pts, pts[1:]):
                p.beam(a, b, .05, .035, tint=OLD_OAK, up=(0, 0, 1))
    # Transom, stem and keel.
    ring = [h.at(0, g) for g in (0, .25, .5, .75, 1)]
    outline = ring + [V((-q.x, q.y, q.z)) for q in reversed(ring[1:])]
    p.flat(outline, BOARDS, band or paint, (0, 0, -1), u=(1, 0, 0), grime=.4)
    p.flat([q + V((0, 0, .05)) for q in outline], BOARDS, inside, (0, 0, 1), u=(1, 0, 0), grime=.2)
    top = ring[-1]
    p.box((0, top.y + .02, top.z), (top.x * 2 + .08, .06, .1), TIMBER, rail)
    stem = [h.at(t, 0) for t in (.7, .8, .88, .94, .985)] + [V((0, h.sheer(1) + .16, h.L / 2 + .07))]
    for a, b in zip(stem, stem[1:]):
        p.beam(a + V((0, 0, .02)), b + V((0, 0, .02)), .075, .11, tint=rail, up=(1, 0, 0))
    p.beam(h.at(0, 0) + V((0, -.03, 0)), h.at(.7, 0) + V((0, -.03, 0)), .07, .09, tint=DARK_OAK, grime=.9)
    # A tight floor under loose boards.
    def width(t):
        lo, hi = 0.0, 1.0
        for _ in range(12):
            m = (lo + hi) / 2
            lo, hi = (m, hi) if h.at(t, m).y < DECK - .03 else (lo, m)
        return h.at(t, hi).x
    ws = [(width(t), DECK - .03, (t - .5) * h.L) for t in ts if h.keel(t) < DECK - .03]
    for (x0, y, z0), (x1, _, z1) in zip(ws, ws[1:]):
        p.flat([(-x0, y, z0), (x0, y, z0), (x1, y, z1), (-x1, y, z1)], TIMBER, DARK_OAK, (0, 1, 0), u=(0, 0, 1), grime=.3)
    n = 6
    for i in range(n):
        x = (i - (n - 1) / 2) * h.B * .115
        reach = [t for t in ts if h.keel(t) < DECK - .03 and width(t) > abs(x) + .06]
        z0, z1 = (reach[0] - .5) * h.L + .08, (reach[-1] - .5) * h.L - p.R.uniform(.02, .2)
        p.box((x, DECK, (z0 + z1) / 2), (h.B * .108, .03, z1 - z0), TIMBER, OLD_OAK, along=2, vary=.22, grime=.12)


def thwart(p, h, t, w=.24):
    y = h.sheer(t) - .17
    x = h.at(t, .8).x
    z = (t - .5) * h.L
    p.box((0, y, z), (x * 2, .05, w), TIMBER, OLD_OAK, along=0, vary=.14, jitter=.005)
    for s in (-1, 1):
        p.beam((s * (x - .03), y - .02, z), (s * (x - .2), y - .16, z), .05, .1, tint=DARK_OAK)


def oar(p, a, b, tint=TEAL):
    """Loom at a, blade at b."""
    a, b = V(a), V(b)
    d = (b - a).normalized()
    neck = b - d * .55
    p.tube([a, a + d * .16, a + d * .17, neck], [.02, .02, .028, .022], TIMBER, PALE_OAK, 6)
    p.beam(neck, b, .13, .022, tint=tint, layer=BOARDS)
    p.beam(b - d * .08, b + d * .002, .134, .026, tint=OLD_OAK)


def oarlock(p, h, t, s):
    q = h.at(t, 1)
    for dz in (-.06, .06):
        p.lathe([(.013, 0), (.017, .11)], METAL, IRON, 5, (s * (q.x - .02), q.y + .03, q.z + dz))
    p.box((s * (q.x - .02), q.y + .035, q.z), (.09, .035, .2), TIMBER, DARK_OAK)


def fender(p, h, t, s, tint=HEMP):
    q = h.at(t, 1)
    x = s * (q.x + .09)
    p.lathe([(.0, -.34), (.06, -.31), (.075, -.18), (.06, -.06), (.015, -.02)], WEAVE, tint, 7, (x, q.y, q.z), kind=0)
    p.tube([(x, q.y - .03, q.z), (x - s * .08, q.y + .05, q.z), (x - s * .14, q.y + .03, q.z)], .013, WEAVE, HEMP, 4)


def float_ball(p, c, r=.07, tint=RED):
    p.rock(c, (r, r, r), CLOTH, tint, 8, 5, .02, False, smooth=True)


def painter(p, h):
    """The coiled mooring line in the bow."""
    z = h.L * .31
    y = max(DECK, h.keel(.81)) + .03
    rope(p, 0, z, y, .13, 3)
    p.tube([(.13, y + .1, z), (.05, h.sheer(.94) - .05, h.L * .42), (0, h.sheer(1) + .02, h.L * .49)], .02, WEAVE, HEMP, 5)
    p.lathe([(.045, -.012), (.045, .012)], METAL, IRON, 8, (0, h.sheer(1) + .02, h.L * .5 + .06))


def net_heap(p, x, y, z, r=.34, tint=(.52, .5, .36)):
    p.rock((x, y + .06, z), (r, .17, r * .85), WEAVE, tint, 10, 5, .16, smooth=True)
    for i in range(7):  # loops of cord slumped over the pile
        a = i * 1.9
        pts = [(x + math.cos(a + k * .55) * r * (.55 + .09 * k), y + .2 - .035 * k, z + math.sin(a + k * .55) * r * (.5 + .08 * k)) for k in range(5)]
        p.tube(pts, .016, WEAVE, p.vary(HEMP, .15), 4)
    for i in range(6):
        a = i * 1.05
        float_ball(p, (x + math.cos(a) * r * .8, y + .12, z + math.sin(a) * r * .7), .05, [RED, OCHRE, WHITEWASH][i % 3])


def sail(p, foot, top, boom_end, tint, stripes, billow=.2, patches=2):
    """A gaff-less lugsail: foot (tack), top (peak), boom_end (clew). Two-sided."""
    A, T, C = V(foot), V(top), V(boom_end)
    n, m = 8, 6
    side = (T - A).cross(C - A).normalized()

    def q(u, v):  # u up the mast, v out along the boom
        luff = A.lerp(T, u)
        leech = C.lerp(T + (C - A) * .3, u)
        return luff.lerp(leech, v) + side * billow * math.sin(math.pi * min(1, v * .95)) * math.sin(math.pi * (.12 + u * .8))
    for i in range(n):
        for j in range(m):
            pts = [q(i / n, j / m), q(i / n, (j + 1) / m), q((i + 1) / n, (j + 1) / m), q((i + 1) / n, j / m)]
            c = stripes if stripes and i in (2, 5) else tint
            uv = [(a.z / 1.4, -a.y / 1.4) for a in pts]
            for s in (-1, 1):
                p.face([a + side * s * .006 for a in pts], uv, CLOTH, c, side * s, grime=.25 if i == 0 else .08, smooth=True)
    for k in range(patches):  # sewn repairs
        u, v = .28 + .4 * k, .35 + .25 * k
        pts = [q(u + a, v + b) for a, b in ((0, 0), (.02, .2), (.13, .18), (.11, -.02))]
        for s in (-1, 1):
            p.flat([a + side * s * .014 for a in pts], CLOTH, p.vary(OCHRE if k else TEAL, .1), side * s)
    for i in range(1, n):  # lacing to the mast
        a = q(i / n, 0)
        p.tube([a, a + V((.05, .03, -.05)), a + V((-.05, .05, -.05))], .012, WEAVE, HEMP, 4)
    p.tube([q(i / n, 1) for i in range(n + 1)], .014, WEAVE, HEMP, 4)
    return q


# --- Boats ----------------------------------------------------------------------

def rowboat():
    p = part("rowboat", 71)
    h = Hull(3.9, 1.45)
    hull(p, h, TEAL, band=CREAM)
    for t in (.24, .5, .74):
        thwart(p, h, t)
    for s in (-1, 1):
        oarlock(p, h, .42, s)
        oar(p, (s * .22, .33, -.6), (s * .3, .36, 1.35), OCHRE)
    painter(p, h)
    fender(p, h, .35, 1)
    fender(p, h, .62, -1)
    p.lathe([(.1, 0), (.13, .2)], TIMBER, OLD_OAK, 9, (.2, DECK + .015, -1.35), caps=False)
    p.lathe([(.11, .02), (.0, .021)], METAL, (.1, .18, .2), 9, (.2, DECK + .015, -1.35), caps=False)
    lobster_pot(p, -.12, -.95, DECK + .015, 80)
    for i in range(3):  # a repair in new wood
        q = h.at(.55 + i * .035, .72)
        p.box((q.x + .03, q.y, q.z), (.03, .17, .12), TIMBER, PALE_OAK, along=1)


def fisher():
    p = part("fishing_boat", 72)
    h = Hull(5.0, 1.9, .55, .28, .7, .42)
    hull(p, h, (.72, .52, .24), strakes=7, band=TEAL)
    for t in (.2, .72):
        thwart(p, h, t, .3)
    y = DECK + .015
    crate(p, -.34, -.1, .5, y, 6, fill="fish", h=.32)
    crate(p, .3, -.35, .5, y, -12, fill="fish", h=.32)
    net_heap(p, .05, y, .75, .46)
    barrel(p, .35, -1.35, .62, y)
    lobster_pot(p, -.4, -1.05, y, 12)
    lobster_pot(p, -.38, -1.05, y + .34, 30)
    painter(p, h)
    for s in (-1, 1):
        for t in (.28, .5):
            fender(p, h, t, s, HEMP if t < .4 else RED)
    # Short mast with a furled sail, lantern and pennant.
    p.lathe([(.06, y), (.045, 2.7)], TIMBER, OLD_OAK, 8, (0, 0, 1.15))
    p.beam((0, 2.3, 1.15), (0, 1.15, -1.7), .07, tint=OLD_OAK)
    p.tube([V((0, 2.36, 1.0)).lerp(V((0, 1.27, -1.55)), k / 9) + V((p.R.uniform(-.02, .02), 0, 0)) for k in range(10)],
           [.05, .09, .115, .1, .12, .1, .115, .1, .08, .04], CLOTH, (.78, .7, .56), 7, grime=.15)
    for k in range(1, 8):
        q = V((0, 2.36, 1.0)).lerp(V((0, 1.27, -1.55)), k / 8)
        p.lathe([(.118, -.018), (.118, .018)], WEAVE, HEMP, 7, q)
    for s in (-1, 1):
        q = h.at(.6, 1)
        p.tube([(0, 2.55, 1.15), (s * q.x, q.y, q.z)], .011, WEAVE, HEMP, 4)
    p.tube([(0, 2.62, 1.15), (0, h.sheer(1) + .1, h.L / 2)], .011, WEAVE, HEMP, 4)
    lantern(p, 0, 1.75, 1.3, True)
    for s in (-1, 1):
        p.flat([(s * .004, 2.68, 1.12), (s * .004, 2.52, 1.12), (s * .004, 2.6, .62)], CLOTH, RED, (s, 0, 0), kind=SWING)
    bell(p, 0, h.sheer(.93) + .12, h.L * .43, .6)
    p.beam((0, h.sheer(0) + .28, -h.L / 2 + .12), (.12, h.sheer(0) + .34, -h.L / 2 + .8), .05, tint=PALE_OAK)  # tiller
    p.box((0, .15, -h.L / 2 - .07), (.05, .95, .3), BOARDS, TEAL, along=1, grime=.7)


def sailboat(name, seed, paint, band, cloth, stripes):
    p = part(name, seed)
    h = Hull(4.7, 1.7, .5, .26, .55, .46)
    hull(p, h, paint, band=band)
    for t in (.24, .46, .68):
        thwart(p, h, t)
    y = DECK + .015
    p.lathe([(.075, y), (.06, 2.4), (.035, 4.55)], TIMBER, OLD_OAK, 9, (0, 0, .85))
    p.lathe([(.0, 4.66), (.055, 4.61), (.0, 4.54)], METAL, BRONZE, 7, (0, 0, .85))
    p.beam((0, 1.1, .82), (.62, 1.16, -1.75), .075, tint=OLD_OAK)
    sail(p, (0, 1.2, .78), (0, 4.4, .82), (.6, 1.26, -1.65), cloth, stripes)
    for s in (-1, 1):
        q = h.at(.56, 1)
        p.tube([(0, 4.2, .85), (s * q.x, q.y + .02, q.z)], .011, WEAVE, HEMP, 4)
        p.lathe([(.03, 0), (.03, .07)], TIMBER, DARK_OAK, 6, (s * q.x, q.y + .03, q.z))
    p.tube([(0, 4.35, .85), (0, h.sheer(1) + .12, h.L / 2 + .02)], .011, WEAVE, HEMP, 4)
    p.tube([(.58, 1.12, -1.6), (.2, .55, -1.75), (.05, .42, -1.9)], .014, WEAVE, HEMP, 4)
    painter(p, h)
    fender(p, h, .4, 1)
    fender(p, h, .4, -1, RED)
    crate(p, -.2, -.35, .42, y + .02, 10, h=.28)
    sack(p, .22, -.3, y + .02, 40, s=.7)
    rope(p, .2, -1.25, y + .02, .15, 3)
    oar(p, (-.3, .36, -1.4), (-.25, .4, .7), band)
    p.box((0, .12, -h.L / 2 - .07), (.05, .9, .3), BOARDS, band, along=1, grime=.7)
    p.beam((0, h.sheer(0) + .2, -h.L / 2 + .02), (.1, h.sheer(0) + .24, -h.L / 2 + .7), .045, tint=PALE_OAK)
    for s in (-1, 1):  # pennant
        p.flat([(s * .004, 4.55, .8), (s * .004, 4.38, .8), (s * .004, 4.47, .2)], CLOTH, stripes, (s, 0, 0), kind=SWING)


def red_boat():
    """Orren's red boat, the one with a habit of leaving without him."""
    p = part("orren_boat", 75)
    h = Hull(4.5, 1.65, .5, .26, .6, .42)
    hull(p, h, (.68, .17, .11), strakes=7, stations=16, band=CREAM)
    for t in (.2, .44, .68):
        thwart(p, h, t, .26)
    y = DECK + .015
    for s in (-1, 1):
        oarlock(p, h, .36, s)
        oarlock(p, h, .6, s)
    oar(p, (-.28, .46, -1.5), (-.34, .52, .95), TEAL)
    oar(p, (.1, .46, -1.45), (.42, .53, .9), TEAL)
    painter(p, h)
    lobster_pot(p, .2, -.75, y, 95)
    lantern(p, 0, h.sheer(.98) + .22, h.L * .43, True)
    p.beam((0, h.sheer(.96), h.L * .43), (0, h.sheer(.96) + .62, h.L * .43), .04, tint=OLD_OAK)
    # Bait bucket, folded blanket, tackle box, a catch in the creel.
    p.lathe([(.1, 0), (.135, .22)], METAL, COPPER, 10, (-.28, y, .3), caps=False)
    p.lathe([(.12, .15), (0, .151)], METAL, (.1, .2, .22), 10, (-.28, y, .3), caps=False)
    p.tube([(-.41, y + .21, .3), (-.28, y + .36, .3), (-.15, y + .21, .3)], .008, METAL, IRON, 4)
    ty = h.sheer(.2) - .145
    for i, c in enumerate((TEAL, OCHRE, WHITEWASH)):
        p.box((.1, ty + .03 + i * .045, -1.35), (.5 - i * .03, .045, .24), CLOTH, c, along=0, jitter=.008)
    p.box((.28, y + .1, .32), (.34, .2, .22), BOARDS, OCHRE, along=0)
    p.box((.28, y + .21, .32), (.37, .03, .25), TIMBER, DARK_OAK, along=0)
    p.box((.28, y + .16, .44), (.05, .06, .02), METAL, BRONZE)
    net_heap(p, 0, y - .02, 1.15, .3)
    # A brass fish on each bow, and the three marks of his father's tune.
    for s in (-1, 1):
        q = h.at(.8, .9)
        for i in range(3):
            c = h.at(.12 + i * .035, .9)
            p.box((s * (c.x + .035), c.y - .02, c.z), (.012, .05 + .05 * [1, 0, 2][i], .02), METAL, BRONZE)
        n = (h.at(.86, .9) - h.at(.74, .9)).normalized()
        body = [(-.2, .07), (-.12, 0), (-.2, -.07), (-.02, -.045), (.12, -.03), (.17, 0), (.12, .035), (0, .055)]
        pts = [V((s * (q.x + .045 + n.x * a), q.y - .02 + b, q.z + n.z * a)) for a, b in body]
        mid = sum(pts, V()) / len(pts)
        for a, b in zip(pts, pts[1:] + pts[:1]):
            p.flat([mid + V((s * .02, 0, 0)), a, b], METAL, BRONZE, (s, 0, 0))
        fender(p, h, .3, s, HEMP)
        fender(p, h, .55, s, OCHRE)


# --- Posts in the water ----------------------------------------------------------

def pile(p, x, z, top, r=.13, lean=(0, 0), wrap=True, band=False, cap="cut", seg=9):
    """One weathered pile: tarred foot, weed at the waterline, worn head."""
    a = V((x, -2.6, z))
    b = V((x + lean[0], top, z + lean[1]))
    at = lambda y: a.lerp(b, (y - a.y) / (b.y - a.y))
    pts = [at(y) for y in (-2.6, -.25, .2, top * .55, top)]
    p.tube(pts[1:3], [r * 1.12, r * 1.06], TIMBER, p.vary(WEED, .1), seg, grain=True, grime=.8)
    p.tube(pts[:2], r * 1.12, TIMBER, (.24, .24, .2), seg, grain=True, grime=.8)
    # Alternating shades up the shaft read as worn, splitting timber.
    p.tube(pts[2:4], [r * 1.05, r], TIMBER, DARK_OAK, seg, grain=True, grime=.3)
    p.tube(pts[3:], [r, r * .95], TIMBER, OLD_OAK, seg, grain=True, grime=.1)
    c = pts[-1]
    d = (b - a).normalized()
    ring = [c + V((math.cos(i * math.tau / seg) * r * .95, 0, math.sin(i * math.tau / seg) * r * .95)) for i in range(seg)]
    if cap == "cut":
        hi = c + d * r * .35
        for i in range(seg):
            j = (i + 1) % seg
            m = ring[i].lerp(hi, .45) + V((0, r * .1, 0))
            k = ring[j].lerp(hi, .45) + V((0, r * .1, 0))
            p.flat([ring[i], ring[j], k, m], TIMBER, PALE_OAK, (0, 1, 0), grime=.5)
            p.flat([m, k, hi], TIMBER, PALE_OAK, (0, 1, 0), grime=.6)
    elif cap == "iron":
        p.lathe([(r * 1.12, -.1), (r * 1.14, 0), (r * .7, .09), (0, .13)], METAL, IRON, seg, c)
    elif cap == "broken":
        for i in range(seg):
            j = (i + 1) % seg
            q = ring[i].lerp(ring[j], .5) + V((0, p.R.uniform(.05, .34), 0)) * (1 if i % 2 else .4)
            p.flat([ring[i], ring[j], q], TIMBER, PALE_OAK, ring[i] - c)
            p.flat([ring[i], ring[j], q], TIMBER, DARK_OAK, c - ring[i] + V((0, .1, 0)))
    for i in range(5):  # weed and mussels where the water works at it
        q = at(p.R.uniform(-.04, .16))
        e = p.R.random() * math.tau
        o = V((math.cos(e), 0, math.sin(e))) * r * 1.02
        if i < 3:
            p.rock(q + o, (.045, .09, .045), GRASS, (.45, .56, .22), 5, 3, .3, False)
        else:
            p.rock(q + o - V((0, .1, 0)), (.03, .045, .03), ROCK, (.3, .32, .42), 5, 3, .1, False)
    if band:
        for y in (top * .4, top * .82):
            p.lathe([(r * 1.09, -.03), (r * 1.09, .03)], METAL, IRON, seg, at(y))
    if wrap:
        y0 = top * p.R.uniform(.55, .72)
        turns = []
        for i in range(4 * 8 + 1):
            e = i * math.tau / 8
            q = at(y0 + .042 * i / 8)
            turns.append(q + V((math.cos(e), 0, math.sin(e))) * (r * 1.08 + .012))
        p.tube(turns, .023, WEAVE, HEMP, 5)
        q = turns[0]
        p.tube([q, q + V((.03, -.14, .03)), q + V((.01, -.3, .05))], [.02, .02, .026], WEAVE, HEMP, 5)
    return at


def gull(p, q, yaw=0):
    q = V(q)
    with p.at(q.x, q.y, q.z, yaw):
        p.rock((0, .15, 0), (.075, .075, .14), CLOTH, (.92, .91, .88), 8, 5, .02, False, smooth=True)
        p.rock((0, .27, .11), (.045, .05, .055), CLOTH, (.94, .93, .9), 7, 5, .02, False, smooth=True)
        for s in (-1, 1):
            p.rock((s * .06, .165, -.04), (.025, .055, .15), CLOTH, (.52, .57, .62), 6, 4, .03, False, smooth=True)
            p.beam((s * .03, .09, 0), (s * .03, 0, .01), .012, layer=METAL, tint=(.85, .55, .2))
            p.rock((s * .038, .285, .14), (.009, .009, .009), METAL, (.05, .05, .06), 5, 3, 0, False)
        p.beam((0, .262, .15), (0, .25, .225), .02, layer=METAL, tint=(.9, .6, .15))
        p.beam((0, .15, -.12), (0, .14, -.24), .05, .015, layer=CLOTH, tint=(.2, .2, .23))


def sag(p, a, b, drop, r=.022):
    a, b = V(a), V(b)
    p.tube([a.lerp(b, k / 6) - V((0, drop * 4 * (k / 6) * (1 - k / 6), 0)) for k in range(7)], r, WEAVE, HEMP, 5)
    return a.lerp(b, .5) - V((0, drop, 0))


def piling_row(name, seed, nets):
    """Ten mooring posts, 1.4 m apart along X from the origin."""
    p = part(name, seed)
    R = p.R
    tops = []
    for i in range(10):
        caps = ["cut", "iron", "cut", "cut", "broken"]
        cap = caps[(i * 3 + seed) % 5]
        top = R.uniform(1.15, 1.9) if cap != "broken" else R.uniform(.5, .8)
        lean = (R.uniform(-.12, .12), R.uniform(-.14, .14))
        x, z = i * 1.4 + R.uniform(-.1, .1), R.uniform(-.09, .09)
        at = pile(p, x, z, top, R.uniform(.11, .16), lean, wrap=cap != "broken", band=i % 3 == 0, cap=cap)
        tops.append((at, top, cap))
    for i in range(9):
        (a, ta, ca), (b, tb, cb) = tops[i], tops[i + 1]
        if "broken" in (ca, cb):
            continue
        q = sag(p, a(ta * .72), b(tb * .72), .16 + .1 * (i % 2))
        if i in nets:
            A, B = a(ta * .7), b(tb * .7)
            with p.at(A.x, 0, A.z):
                net(p, .12, B.x - A.x - .12, .12, min(A.y, B.y), 0, .14, .12)
        elif i % 3 == 1:
            for k in (-.3, 0, .3):
                float_ball(p, q + V((k, .02 - abs(k) * .05, 0)), .07, [RED, WHITEWASH, OCHRE][int(k * 3.4) + 1])
    # A walkway plank still nailed to two of them, a gull, a lantern.
    (a, ta, ca), (b, tb, cb) = tops[6], tops[7]
    y = .62
    p.beam(a(y) + V((-.3, 0, .16)), b(y) + V((.35, .04, .16)), .2, .05, tint=OLD_OAK, grime=.4)
    k = next(i for i in range(3, 10) if tops[i][2] != "broken")
    gull(p, tops[k][0](tops[k][1]) + V((0, .04, 0)), 40 + seed * 50)
    k = next(i for i in range(0, 10) if tops[i][2] == "iron")
    q = tops[k][0](tops[k][1])
    p.beam(q + V((0, -.12, 0)), q + V((0, -.08, .42)), .05, tint=OLD_OAK)
    lantern(p, q.x, q.y - .42, q.z + .38, True)


def dolphin():
    """Three piles lashed together: where the bigger boats tie up."""
    p = part("dolphin", 83)
    for i in range(3):
        a = i * math.tau / 3 + .4
        pile(p, math.cos(a) * .42, math.sin(a) * .42, 1.75 + i * .16, .16, (-math.cos(a) * .24, -math.sin(a) * .24), wrap=False, band=False, cap=["iron", "cut", "cut"][i])
    for y, r in ((1.0, .43), (1.12, .425), (1.22, .42), (1.32, .41)):
        p.tube([(math.cos(k * math.tau / 14) * r, y + .02 * math.sin(k), math.sin(k * math.tau / 14) * r) for k in range(15)], .035, WEAVE, HEMP, 5)
    p.tube([(.42, 1.0, .05), (.5, .6, .1), (.46, .3, .16), (.5, -.1, .2)], .03, WEAVE, HEMP, 5)
    lantern(p, 0, 1.75, .5, True)
    p.beam((0, 2.0, .05), (0, 2.02, .56), .05, tint=OLD_OAK)
    gull(p, (math.cos(.4 + math.tau * 2 / 3) * .2, 2.1, math.sin(.4 + math.tau * 2 / 3) * .2), 200)


def pier_piles():
    """Dressing for the boardwalk's seven pairs of piles (3 m apart along X)."""
    p = part("pier_piles", 84)
    for i in range(7):
        for s in (-1, 1):
            x, z = i * 3.0, s * 1.4
            r = .235
            for y0, y1, t, g in ((-.6, .02, (.22, .24, .19), 1), (.02, .1, WEED, 1)):
                p.lathe([(r + .012, y0), (r + .006, y1)], TIMBER, t, 10, (x, 0, z), caps=False, grime=g)
            for k in range(9):
                e = p.R.random() * math.tau
                q = V((x + math.cos(e) * r, p.R.uniform(-.06, .12), z + math.sin(e) * r))
                if k % 3:
                    p.rock(q, (.05, .1, .05), GRASS, (.42, .54, .2), 5, 3, .3, False)
                else:
                    p.rock(q, (.035, .05, .035), ROCK, (.3, .32, .42), 5, 3, .1, False)
            if (i + (s > 0)) % 2:
                turns = [(x + math.cos(k * math.tau / 8) * (r + .025), .2 + .045 * k / 8, z + math.sin(k * math.tau / 8) * (r + .025)) for k in range(25)]
                p.tube(turns, .024, WEAVE, HEMP, 5)
            # Diagonal bracing between pairs, under the deck.
            if i < 6 and i % 2 == (s > 0):
                p.beam((x, .3, z), (x + 3.0, -.25, z), .1, .07, tint=DARK_OAK, grime=.9)
        p.beam((i * 3.0, .22, -1.55), (i * 3.0, .22, 1.55), .14, .16, tint=DARK_OAK, grime=.6)
    # Lines looped from pile to pile on the open side, with floats and a net.
    for i in range(6):
        q = sag(p, (i * 3 + .2, .38, 1.64), (i * 3 + 2.8, .38, 1.64), .22 + .05 * (i % 3), .02)
        if i in (1, 4):
            for k in (-.5, -.2, .15, .45):
                float_ball(p, q + V((k, .01 + k * k * .3, 0)), .075, p.R.choice([RED, OCHRE, WHITEWASH, TEAL]))
        if i in (2, 5):
            with p.at(i * 3, 0, 1.66):
                net(p, .4, 2.5, -.12, .28, 0, .12, .13)
    for i in (1, 3, 5):  # old cart tyres of rope for the boats to rub on
        with p.at(i * 3.0 - 1.5, .14, -1.68, pitch=90):
            pts = [(math.cos(k * math.tau / 12) * .2, 0, math.sin(k * math.tau / 12) * .2) for k in range(13)]
            p.tube(pts, .06, WEAVE, (.7, .58, .42), 6)
    # Ladder at the far end.
    for s in (-1, 1):
        p.beam((16.5 + s * .2, .75, -1.68), (16.5 + s * .2, -1.6, -1.74), .06, tint=OLD_OAK, grime=.5)
    for k in range(7):
        p.beam((16.28, .45 - k * .28, -1.7), (16.72, .45 - k * .28, -1.7), .045, tint=OLD_OAK, grime=.6)


def floats():
    for name, seed, a, b in (("buoy_red", 85, RED, WHITEWASH), ("buoy_ochre", 86, OCHRE, TEAL)):
        p = part(name, seed)
        p.lathe([(.0, -.26), (.17, -.2), (.25, -.05), (.265, .05)], BOARDS, a, 11, grime=.8, caps=False)
        p.lathe([(.265, .05), (.255, .13)], BOARDS, b, 11, grime=.3, caps=False)
        p.lathe([(.255, .13), (.2, .23), (.09, .3), (.05, .31)], BOARDS, a, 11, grime=.1, caps=False)
        p.lathe([(.032, .28), (.026, .82)], TIMBER, OLD_OAK, 6)
        p.lathe([(.275, .0), (.275, .035)], WEAVE, HEMP, 11, caps=False)
        for s in (-1, 1):
            p.flat([(.0, .8, s * .004), (.0, .62, s * .004), (.3, .7, s * .004)], CLOTH, b, (0, 0, s), kind=SWING)
        p.tube([(.05, .3, 0), (.22, .25, .05), (.29, .05, .08), (.33, -.3, .1)], .018, WEAVE, HEMP, 5)


def driftwood():
    p = part("driftwood", 87)
    p.tube([(-1.5, .0, .1), (-.6, .16, 0), (.4, .14, .15), (1.5, .34, -.1)], [.2, .19, .15, .07], BARK, (.9, .88, .84), 8, grime=.3)
    p.tube([(-.1, .16, .05), (.2, .5, .4), (.25, .8, .55)], [.09, .06, .02], BARK, (.9, .88, .84), 6)
    p.tube([(.7, .2, .05), (1.0, .4, -.4), (1.4, .5, -.6)], [.07, .05, .02], BARK, (.9, .88, .84), 6)
    for x, z, s in ((-1.0, .8, .36), (-.4, 1.05, .22), (1.2, .7, .3), (.6, -.8, .42), (.0, -.95, .2)):
        p.rock((x, .02, z), (s, s * .7, s * .85), ROCK, PLAIN, 8, 4, .16, grime=.7)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rowboat()
    fisher()
    sailboat("sailboat_teal", 73, (.36, .26, .2), TEAL, (.84, .78, .64), (.24, .46, .5))
    sailboat("sailboat_red", 74, CREAM, RED, (.66, .24, .15), OCHRE)
    red_boat()
    piling_row("piling_row_a", 81, (3, 7))
    piling_row("piling_row_b", 82, (1, 5))
    dolphin()
    pier_piles()
    floats()
    driftwood()
    mat = bpy.data.materials.new("bellhaven_painted")
    for p in parts:
        p.build(mat)
    bpy.ops.export_scene.gltf(filepath=OUT, export_vertex_color="ACTIVE", export_animations=False, export_normals=True, export_tangents=False)
    for p in parts:
        print(f"  {p.name}: {p.triangles()} triangles")
    print(f"wrote {OUT}: {len(parts)} pieces, {sum(p.triangles() for p in parts)} triangles, {os.path.getsize(OUT) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
