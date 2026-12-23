"""Golden Horizon building modules: walls with real openings, arches, roofs,
domes, balustrades, and the notes each piece carries for the game.

A Piece is a shapes.Part that also remembers what the game needs to know: solid
boxes, seats and work spots, lights and chimney tops. Set `far=True` and the
same building call leaves out everything too small to see beyond 90 metres, so
near and far versions always match.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bellhaven"))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "region"))
import bpy  # noqa: E402,F401  (must load before mathutils)
from mathutils import Vector as V  # noqa: E402
import trim  # noqa: E402
from shapes import *  # noqa: E402,F403
from trim import *  # noqa: E402,F403
from plan import FIT  # noqa: E402

ROOM = 5  # shader kind: sky seen through a window from inside
DOOR_W, DOOR_H = FIT["door_width"], FIT["door_height"]
GRAND_W, GRAND_H = FIT["grand_door_width"], FIT["grand_door_height"]
CEIL = FIT["ceiling"]
FLOOR = .12
IVORY, PALE, HONEY = (.84, .82, .78), (.9, .88, .84), (.86, .78, .62)
ROSE, SAGE, SKY, MOSS = (.76, .44, .36), (.52, .6, .42), (.44, .58, .7), (.4, .52, .3)
HOME_W, HOME_H = 1.6, 2.6  # a private door: one leaf
pieces, notes = [], {}
leaves = {}  # (width, height, tint) -> kit piece that draws one door leaf


class Piece(Part):
    def __init__(self, name, seed=1, far=False):
        super().__init__(name + ("__far" if far else ""), seed)
        self.far, self.base = far, name
        self.info = {"solids": [], "spots": [], "lights": [], "smoke": []}
        pieces.append(self)

    def _world(self, p):
        q = self.stack[-1] @ V(p)
        return [round(q.x, 3), round(q.y, 3), round(q.z, 3)]

    def _yaw(self):
        f = self.stack[-1].to_3x3() @ V((0, 0, 1))
        return round(math.degrees(math.atan2(f.x, f.z)), 1)

    def solid(self, c, s, pitch=0):
        """A box the player and residents cannot walk through."""
        self.info["solids"].append([*self._world(c), *[round(v, 3) for v in s], self._yaw(), pitch])

    def spot(self, what, c, yaw=0):
        """Where someone works, sits, sleeps or stands; yaw is where they face."""
        with self.at(*c, yaw):
            self.info["spots"].append([what, *self._world((0, 0, 0)), self._yaw()])

    def light(self, c, energy=1.0, reach=6.0, kind="lamp"):
        self.info["lights"].append([*self._world(c), energy, reach, kind])

    def way(self, x, w, h, tint, y=0, double=False):
        """A doorway in the pen's wall whose leaves the game hangs and swings
        (region_doors.gd). x, y: middle of the sill; the pen looks outward."""
        k = (round(w / 2 if double else w, 2), round(h, 2), tint)
        leaf = leaves.setdefault(k, f"leaf_{len(leaves)}")
        self.info.setdefault("doors", []).append([*self._world((x, y, 0)), self._yaw(), w, h, leaf, 2 if double else 1])

    def smoke(self, c):
        self.info["smoke"].append(self._world(c))


# --- Walls -----------------------------------------------------------------------

def wall(p, W, y0, y1, layer, tint=PLAIN, holes=(), out=1, z=0, grime=None):
    """A wall in the pen's plane, cut by holes [(x, width, bottom, top)]."""
    xs = sorted({-W / 2, W / 2, *[h[0] - h[1] / 2 for h in holes], *[h[0] + h[1] / 2 for h in holes]})
    xs = [x for x in xs if -W / 2 - 1e-6 <= x <= W / 2 + 1e-6]
    for a, b in zip(xs, xs[1:]):
        m = (a + b) / 2
        if b - a < 1e-4:
            continue
        cuts = sorted((max(y0, h[2]), min(y1, h[3])) for h in holes if abs(m - h[0]) < h[1] / 2 and h[3] > y0 and h[2] < y1)
        y = y0
        spans = []
        for lo, hi in cuts:
            if lo > y + 1e-4:
                spans.append((y, lo))
            y = max(y, hi)
        if y < y1 - 1e-4:
            spans.append((y, y1))
        for lo, hi in spans:
            parts = [(lo, hi)] if hi - lo < 1.3 or lo > .3 or p.far else [(lo, lo + .9), (lo + .9, hi)]
            for c, d in parts:
                g = grime if grime is not None else (.85 if c < .2 else .08)
                g1 = .1 if grime is None else grime
                p.flat([(a, c, z), (b, c, z), (b, d, z), (a, d, z)], layer, tint, (0, 0, out), grime=[g, g, g1, g1])


def reveal(p, x, w, y0, y1, depth, layer=TIMBER, tint=OLD_OAK, floor=False):
    """The thickness of the wall seen in an opening, from z=0 back to -depth."""
    a, b = x - w / 2, x + w / 2
    p.flat([(a, y0, 0), (a, y0, -depth), (a, y1, -depth), (a, y1, 0)], layer, tint, (1, 0, 0))
    p.flat([(b, y0, 0), (b, y0, -depth), (b, y1, -depth), (b, y1, 0)], layer, tint, (-1, 0, 0))
    p.flat([(a, y1, 0), (b, y1, 0), (b, y1, -depth), (a, y1, -depth)], layer, tint, (0, -1, 0))
    if floor:
        p.flat([(a, y0, 0), (b, y0, 0), (b, y0, -depth), (a, y0, -depth)], FLAG, PLAIN, (0, 1, 0))


def win(p, x, y, w=.9, h=1.1, **kw):
    if p.far:
        p.face([(x - w / 2, y, .04), (x + w / 2, y, .04), (x + w / 2, y + h, .04), (x - w / 2, y + h, .04)],
               [(0, h / .9), (w / .9, h / .9), (w / .9, 0), (0, 0)], GLASS, PLAIN, (0, 0, 1), kind=LIT)
        if kw.get("shutters"):
            for s in (-1, 1):
                p.flat([(x + s * (w / 2 + .1), y, .05), (x + s * (w * .98 + .1), y, .05), (x + s * (w * .98 + .1), y + h, .05), (x + s * (w / 2 + .1), y + h, .05)], BOARDS, kw["shutters"], (0, 0, 1))
        return
    window(p, x, y, w, h, **kw)


def frame(p, w, d, y0, y1, **kw):
    if p.far:
        wood = kw.get("wood", OLD_OAK)
        for k in "fbrl":
            x, z, yaw, W = sides(w, d)[k]
            with p.at(x, 0, z, yaw):
                for s in (-1, 0, 1):
                    p.flat([(s * W * .48 - .1, y0, .03), (s * W * .48 + .1, y0, .03), (s * W * .48 + .1, y1, .03), (s * W * .48 - .1, y1, .03)], TIMBER, wood, (0, 0, 1))
                for y in (y0 + .1, y1 - .1):
                    p.flat([(-W / 2, y - .1, .035), (W / 2, y - .1, .035), (W / 2, y + .1, .035), (-W / 2, y + .1, .035)], TIMBER, wood, (0, 0, 1))
        return
    framing(p, w, d, y0, y1, **kw)


def pitched(p, span, length, y, h, **kw):
    if p.far:
        kw = {k: v for k, v in kw.items() if k in ("eave", "verge", "layer", "tint", "thick", "half", "moss", "trim")}
        kw.update(cols=1, rows=1, tails=False, sag=0)
        ridge = kw.pop("ridge", False)
        roof_plain(p, span, length, y, h, **kw)
        return
    roof(p, span, length, y, h, **kw)


def roof_plain(p, span, length, y, h, eave=.45, verge=.4, layer=SHINGLE, tint=PLAIN, thick=.13, moss=.35, half=None, **_):
    run = span / 2 + eave
    drop, L = h * run / (span / 2), length + verge * 2
    T, sl = TILE[layer], math.hypot(run, h * run / (span / 2))
    for s in (-1, 1):
        if half and s != (1 if half == "r" else -1):
            continue
        q = [(0, y + h + thick, -L / 2), (0, y + h + thick, L / 2), (s * run, y + h - drop + thick, L / 2), (s * run, y + h - drop + thick, -L / 2)]
        p.face(q, [(0, 0), (L / T, 0), (L / T, sl / T), (0, sl / T)], layer, tint, (s * drop, run, 0), grime=.3)
        p.flat([(a, b - .1, c) for a, b, c in q], TIMBER, DARK_OAK, (-s * drop, -run, 0))


def corner_stones(p, w, d, y0, y1, plinth=True):
    if not p.far:
        quoins(p, w, d, y0, y1, plinth)


def stack(p, x, z, y0, y1, w=.7, brick=False):
    """A chimney; plain where it is only a silhouette."""
    if p.far:
        p.box((x, (y0 + y1) / 2 + .2, z), (w, y1 - y0 + .5, w), BRICK if brick else STONE, PLAIN, along=0)
    else:
        chimney(p, x, z, y0, y1, w, brick)
    p.smoke((x, y1 + .5, z))


# --- Dressed stone ------------------------------------------------------------------

def arch_points(w, spring, rise, n=10):
    return [(math.cos(math.pi * i / n) * w / 2, spring + math.sin(math.pi * i / n) * rise) for i in range(n + 1)]


def arch_wall(p, W, y0, y1, w, spring, rise=None, depth=.5, layer=ASHLAR, tint=PLAIN, trim_layer=ASHLAR, back=True, ring=True, n=None, x=0, grime=.1):
    """A wall W wide with one arched opening: faces, soffit and a raised ring."""
    rise = w / 2 if rise is None else rise
    n = n or (5 if p.far else 12)
    pts = [(x + a, b) for a, b in arch_points(w, spring, rise, n)]
    for z, o in ((0, 1), (-depth, -1)):
        if o < 0 and not back:
            continue
        for s in (-1, 1):
            a, b = x + s * W / 2, x + s * w / 2
            if abs(a - b) > 1e-3:
                p.flat([(a, y0, z), (b, y0, z), (b, spring, z), (a, spring, z)], layer, tint, (0, 0, o), grime=grime)
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            p.flat([(xa, ya, z), (xb, yb, z), (xb, y1, z), (xa, y1, z)], layer, tint, (0, 0, o), grime=grime)
        for s, q in ((1, pts[0]), (-1, pts[-1])):
            if W > w + 1e-3:
                p.flat([(q[0], spring, z), (x + s * W / 2, spring, z), (x + s * W / 2, y1, z), (q[0], y1, z)], layer, tint, (0, 0, o), grime=grime)
    for s in (-1, 1):
        q = x + s * w / 2
        p.flat([(q, y0, 0), (q, y0, -depth), (q, spring, -depth), (q, spring, 0)], layer, tint, (-s, 0, 0), grime=.3)
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        m = ((xa + xb) / 2 - x, (ya + yb) / 2 - spring + .01)
        p.flat([(xa, ya, 0), (xb, yb, 0), (xb, yb, -depth), (xa, ya, -depth)], layer, tint, (-m[0], -m[1], 0))
    if ring and not p.far:
        k = n + 1 if n % 2 == 0 else n
        for i in range(k):  # voussoirs
            a = math.pi * (i + .5) / k
            r = .06 if i != k // 2 else .1
            c = (x + math.cos(a) * (w / 2 + .16), spring + math.sin(a) * (rise + .16))
            with p.at(c[0], c[1], .03, roll=math.degrees(a) - 90):
                p.box((0, 0, 0), (math.pi * (w / 2 + rise) / 2 / k * .94, .34 + (.12 if i == k // 2 else 0), r * 2), trim_layer, p.vary(tint, .06), along=0, skip="k")


def column(p, x, z, y0, y1, r=.24, tint=PLAIN, cap=GOLD, seg=10, layer=ASHLAR):
    s = 6 if p.far else seg
    p.box((x, y0 + .12, z), (r * 2.9, .24, r * 2.9), layer, tint, along=0, vary=.03)
    p.lathe([(r * 1.25, y0 + .24), (r * 1.05, y0 + .36), (r, y0 + .5), (r * .9, y1 - .5)], layer, tint, s, (x, 0, z), caps=False, vary=.03)
    if not p.far:
        p.lathe([(r * .98, y1 - .52), (r * 1.08, y1 - .46), (r * .98, y1 - .4)], cap, PLAIN, s, (x, 0, z), caps=False)
    p.lathe([(r * .95, y1 - .4), (r * 1.15, y1 - .22), (r * 1.5, y1 - .1)], CARVED, tint, s, (x, 0, z), caps=False, vary=.03)
    p.box((x, y1 - .05, z), (r * 3.1, .12, r * 3.1), layer, tint, along=0, vary=.03)


def cornice(p, w, d, y, out=.3, h=.36, tint=PLAIN, gold=False):
    for k in "fbrl":
        x, z, yaw, W = sides(w, d)[k]
        with p.at(x, 0, z, yaw):
            p.box((0, y + h * .3, out * .25), (W + out, h * .6, out * .5), ASHLAR, tint, along=0, vary=.02, skip="k")
            p.box((0, y + h * .8, out * .5), (W + out * 2, h * .4, out), ASHLAR, tint, along=0, vary=.02, skip="k")
            if not p.far:
                n = int(W / .55)
                for i in range(n):
                    p.box((-W / 2 + (i + .5) * W / n, y + h * .42, out * .55), (.2, h * .34, out * .5), ASHLAR, tint, along=0, vary=.05, skip="kt")
                if gold:
                    p.box((0, y - .04, out * .12), (W + out * .5, .09, out * .3), GOLD, PLAIN, along=0, vary=.02, skip="k")


def frieze(p, w, d, y, h=.7, tint=PLAIN, only="fbrl"):
    for k in only:
        x, z, yaw, W = sides(w, d)[k]
        with p.at(x, 0, z, yaw):
            p.flat([(-W / 2, y, .03), (W / 2, y, .03), (W / 2, y + h, .03), (-W / 2, y + h, .03)], CARVED, tint, (0, 0, 1), grime=.05)


def arch_window(p, x, y, w=1.0, h=1.9, tint=PLAIN, gold=True, balcony=False):
    """Round-headed window with a stone surround, on the pen's wall face."""
    r = w / 2
    n = 4 if p.far else 8
    top = [(x + a, b) for a, b in arch_points(w, y + h - r, r, n)]
    ring = [(x - r, y), (x + r, y)] + top
    p.face([(a, b, .03) for a, b in ring], [((a - x) / .9, -b / .9) for a, b in ring], GLASS, PLAIN, (0, 0, 1), kind=LIT)
    if p.far:
        return
    for s in (-1, 1):
        p.box((x + s * (r + .09), y + (h - r) / 2, .05), (.18, h - r, .16), ASHLAR, tint, along=1, vary=.03, skip="k")
    for i in range(7):
        a = math.pi * (i + .5) / 7
        with p.at(x + math.cos(a) * (r + .09), y + h - r + math.sin(a) * (r + .09), .05, roll=math.degrees(a) - 90):
            p.box((0, 0, 0), ((r + .1) * math.pi / 7, .2, .18), ASHLAR, p.vary(tint, .05), along=0, skip="k")
    p.box((x, y - .07, .12), (w + .5, .14, .3), ASHLAR, tint, along=0, vary=.03)
    p.box((x, y + (h - r) / 2 + .1, .05), (.05, h - .2, .05), GOLD if gold else METAL, PLAIN if gold else IRON, along=1)
    p.box((x, y + h - r, .05), (w, .05, .05), GOLD if gold else METAL, PLAIN if gold else IRON, along=0)
    if balcony:
        p.box((x, y - .2, .6), (w + 1.3, .18, 1.1), ASHLAR, tint, along=0, vary=.03)
        for s in (-1, 1):
            p.box((x + s * w * .5, y - .5, .3), (.2, .45, .5), CARVED, tint, vary=.03)
        with p.at(x, y - .11, 1.08):
            balusters(p, w + 1.2, .8)
        flowers(p, x, y + .02, 1.2, w)


def balusters(p, W, h=1.0, tint=PLAIN, posts=True):
    """A balustrade W wide along the pen's X, standing on y=0."""
    p.box((0, .07, 0), (W, .14, .34), ASHLAR, tint, along=0, vary=.03)
    p.box((0, h - .06, 0), (W, .14, .32), ASHLAR, tint, along=0, vary=.03)
    if posts:
        for s in (-1, 1):
            p.box((s * (W / 2 - .16), h / 2 + .03, 0), (.34, h + .1, .4), ASHLAR, tint, along=1, vary=.03)
    if p.far:
        p.flat([(-W / 2, .1, 0), (W / 2, .1, 0), (W / 2, h - .1, 0), (-W / 2, h - .1, 0)], CARVED, tint, (0, 0, 1))
        return
    n = max(1, int((W - .5) / .34))
    for i in range(n):
        x = (i - (n - 1) / 2) * (W - .5) / n
        k = (h - .26) / .74
        p.lathe([(.06, .14), (.1, .14 + .16 * k), (.105, .14 + .28 * k), (.05, .14 + .5 * k), (.075, .14 + .74 * k)], ASHLAR, tint, 5, (x, 0, 0), caps=False, vary=.05)


def dome(p, c, r, h=None, layer=GLAZED, tint=PLAIN, ribs=8, lantern_=True, seg=None):
    """A ribbed dome with a gilded finial; c is the centre of its base."""
    h = h or r * 1.02
    seg = seg or (10 if p.far else 24)
    prof = []
    for i in range(9 if not p.far else 5):
        a = math.pi / 2 * i / (8 if not p.far else 4)
        prof.append((max(.02, r * math.cos(a) ** .82), h * math.sin(a) ** .95))
    p.lathe(prof, layer, tint, seg, c, caps=False, vary=.02)
    if not p.far:
        for i in range(ribs):
            a = i * math.tau / ribs
            q = [(c[0] + math.cos(a) * (R + .03), c[1] + y, c[2] + math.sin(a) * (R + .03)) for R, y in prof]
            p.tube(q, .055 * max(1, r / 3), GOLD, PLAIN, 4)
    x, y, z = c
    p.lathe([(r * 1.04, -.1), (r * 1.08, .06), (r * 1.0, .16)], GOLD, PLAIN, seg, c, caps=False)
    if lantern_:
        k = max(.6, r / 4)
        p.lathe([(.34 * k, h - .05), (.3 * k, h + .5 * k), (.42 * k, h + .55 * k), (.0, h + 1.05 * k)], GOLD, PLAIN, 8, c, caps=False)
        p.lathe([(.06 * k, h + 1.0 * k), (.12 * k, h + 1.25 * k), (.03 * k, h + 1.45 * k), (0, h + 2.3 * k)], GOLD, PLAIN, 6, c, caps=False)


def hipped(p, w, d, y, h, layer=GLAZED, tint=PLAIN, eave=.5, ridge=None):
    """Hipped roof over w by d, ridge along the longer side, gilded at the ridge."""
    W, D = w / 2 + eave, d / 2 + eave
    long_x = w >= d
    r = (abs(w - d) / 2 if ridge is None else ridge / 2)
    A = V((-r, y + h, 0)) if long_x else V((0, y + h, -r))
    B = -V((A.x, 0, A.z)) + V((0, y + h, 0))
    T = TILE[layer]
    y0 = y - .12
    P = [V((-W, y0, D)), V((W, y0, D)), V((W, y0, -D)), V((-W, y0, -D))]
    if long_x:
        F = [([P[0], P[1], B, A], (0, h, D)), ([P[1], P[2], B], (h, W - r, 0)), ([P[2], P[3], A, B], (0, h, -D)), ([P[3], P[0], A], (-h, W - r, 0))]
    else:
        F = [([P[0], P[1], B], (0, D - r, h)), ([P[1], P[2], A, B], (h, W, 0)), ([P[2], P[3], A], (0, D - r, -h)), ([P[3], P[0], B, A], (-h, W, 0))]
    m = 1 if p.far else 4
    for pts, o in F:
        o = V(o).normalized()
        u = V((0, 1, 0)).cross(o).normalized()
        v = o.cross(u)
        if len(pts) == 4:
            a, b, c, e = pts
        else:
            a, b, c = pts
            e = c
        for i in range(m):  # a gentle sag towards the eaves, like tile on old rafters
            t0, t1 = i / m, (i + 1) / m
            dip = lambda t: V((0, -.16 * math.sin(math.pi * t) * (0 if p.far else 1) * min(1, h / 3), 0))
            q = [a.lerp(e, t0) + dip(t0), b.lerp(c, t0) + dip(t0), b.lerp(c, t1) + dip(t1), a.lerp(e, t1) + dip(t1)]
            if (q[2] - q[3]).length < 1e-4:
                q = q[:3]
            p.face(q, [(k.dot(u) / T, -k.dot(v) / T if v.y > 0 else k.dot(v) / T) for k in q], layer, tint, o, grime=.2)
    p.flat([P[0], P[1], P[2], P[3]], TIMBER, DARK_OAK, (0, -1, 0))
    if not p.far:
        for a, b in ((P[0], A if long_x else B), (P[1], B), (P[2], B if long_x else A), (P[3], A)):
            pts = [a.lerp(b, i / 4) + V((0, .04 - .16 * math.sin(math.pi * i / 4) * min(1, h / 3), 0)) for i in range(5)]
            p.tube(pts, .09, CLAY if layer == CLAY else GLAZED, tint, 5)
        p.beam(A + V((0, .05, 0)), B + V((0, .05, 0)) + V((.01, 0, 0)), .2, .16, layer=GOLD, tint=PLAIN)
        for q in (A, B):
            p.lathe([(.12, 0), (.16, .16), (.05, .3), (0, .8)], GOLD, PLAIN, 6, q, caps=False)
    for k, (a, b) in enumerate(((P[0], P[1]), (P[1], P[2]), (P[2], P[3]), (P[3], P[0]))):
        p.beam(a, b, .12, .2, tint=DARK_OAK)


def stairs(p, w, rise, run, layer=FLAG, tint=PLAIN, sides_=True, step=.17):
    """A straight flight climbing towards -Z from z=0. Solid ramp under it."""
    n = max(2, round(rise / step))
    if p.far:
        n = max(2, n // 6)
    for i in range(n):
        y0, y1, z0, z1 = rise * i / n, rise * (i + 1) / n, -run * i / n, -run * (i + 1) / n
        p.flat([(-w / 2, y0, z0), (w / 2, y0, z0), (w / 2, y1, z0), (-w / 2, y1, z0)], layer, tint, (0, 0, 1), grime=.35)
        p.flat([(-w / 2, y1, z0), (w / 2, y1, z0), (w / 2, y1, z1), (-w / 2, y1, z1)], layer, tint, (0, 1, 0), grime=.1)
    a = math.degrees(math.atan2(rise, run))
    L = math.hypot(rise, run)
    c = V((0, rise / 2, -run / 2)) + V((0, -math.cos(math.radians(a)) * .25, -math.sin(math.radians(a)) * .25))
    p.solid(c, (w, .5, L), a)
    return a


# --- Rooms ----------------------------------------------------------------------------

def room(p, w, d, h, holes, floor=BOARDS, floor_tint=PLANK, wall_layer=PLASTER, wall_tint=CREAM, beams=True, t=.24, dado=None, ceiling=True):
    """The inside of a building: w by d inner size, holes per side as for wall()."""
    y0 = FLOOR
    p.flat([(-w / 2, y0, -d / 2), (w / 2, y0, -d / 2), (w / 2, y0, d / 2), (-w / 2, y0, d / 2)], floor, floor_tint, (0, 1, 0), u=(1, 0, 0), grime=.25)
    if ceiling:
        p.flat([(-w / 2, h, -d / 2), (w / 2, h, -d / 2), (w / 2, h, d / 2), (-w / 2, h, d / 2)], BOARDS, PLANK, (0, -1, 0), u=(0, 0, 1))
    for k in "fbrl":
        x, z, yaw, W = sides(w, d)[k]
        with p.at(x, 0, z, yaw):
            # holes are written looking at the outside face; the same x works here
            wall(p, W, y0, h, wall_layer, wall_tint, [(a, b, c, e) for a, b, c, e, *_ in holes.get(k, [])], out=-1, grime=.12)
            for a, b, c, e, *kind in holes.get(k, []):
                if kind and kind[0] == "door":
                    continue
                p.face([(a - b / 2, c, .12), (a + b / 2, c, .12), (a + b / 2, e, .12), (a - b / 2, e, .12)],
                       [(0, (e - c) / .9), (b / .9, (e - c) / .9), (b / .9, 0), (0, 0)], GLASS, PLAIN, (0, 0, -1), kind=ROOM)
                for s in (-1, 1):
                    p.box((a + s * (b / 2 + .06), (c + e) / 2, -.02), (.12, e - c + .24, .12), TIMBER, OLD_OAK)
                p.box((a, e + .07, -.02), (b + .3, .14, .14), TIMBER, OLD_OAK)
                p.box((a, c - .05, -.08), (b + .3, .1, .3), TIMBER, OLD_OAK)
            if dado:
                for q0, q1 in spans(W, [(a, b) for a, b, c, *_ in holes.get(k, []) if c < 1.0]):
                    p.box(((q0 + q1) / 2, y0 + .5, -.04), (q1 - q0, 1.0, .06), BOARDS, dado, along=1, vary=.03)
                    p.box(((q0 + q1) / 2, y0 + 1.03, -.06), (q1 - q0, .08, .12), TIMBER, OLD_OAK)
            for s in (-1, 1):
                p.box((s * (W / 2 - .08), (h + y0) / 2, -.08), (.2, h - y0, .2), TIMBER, OLD_OAK, along=1)
            p.box((0, h - .12, -.07), (W, .24, .18), TIMBER, OLD_OAK)
    if beams:
        n = max(2, round(d / 1.7))
        for i in range(n):
            z = -d / 2 + (i + .5) * d / n
            p.box((0, h - .14, z), (w, .26, .22), TIMBER, OLD_OAK, along=0, jitter=.012)


def spans(W, gaps):
    """What is left of a wall W wide once gaps [(x, width)] are taken out."""
    out, a = [], -W / 2
    for x, w in sorted(gaps):
        if x - w / 2 > a + .15:
            out.append((a, x - w / 2))
        a = max(a, x + w / 2)
    if W / 2 > a + .15:
        out.append((a, W / 2))
    return out


def shell_solids(p, w, d, h, doors, t=.3):
    """Wall boxes with gaps at the doors, plus floor and ceiling, for a hollow building."""
    for k in "fbrl":
        x, z, yaw, W = sides(w, d)[k]
        with p.at(x, 0, z, yaw):
            for a, b in spans(W, [(g[0], g[1]) for g in doors.get(k, [])]):
                p.solid(((a + b) / 2, h / 2, -t / 2), (b - a, h, t))
            for g in doors.get(k, []):
                if h - g[2] > .1:
                    p.solid((g[0], (h + g[2]) / 2, -t / 2), (g[1], h - g[2], t))
                # A sill too low to see is still a step to a capsule: ease it outside.
                p.solid((g[0], FLOOR / 2 - .1, .36), (g[1], .2, .74), math.degrees(math.atan2(FLOOR, .7)))
    p.solid((0, FLOOR / 2 - .2, 0), (w, FLOOR + .4, d))
    p.solid((0, h + .1, 0), (w, .2, d))


def hang_leaves():
    """One mesh per size and colour of door leaf: hinged at x=0, reaching to +x,
    dressed on both faces so either side can be the outside."""
    for (w, h, tint), name in list(leaves.items()):
        p = Piece(name, 40 + len(name))
        p.box((w / 2, h / 2, 0), (w - .02, h - .02, .07), BOARDS, tint, along=1, vary=.02)
        for s in (-1, 1):
            for k in (.16, .5, .84):
                p.box((w * .47, h * k, s * .045), (w * .9, .07, .025), METAL, IRON)
            p.lathe([(0, -.05), (.05, -.02), (.05, .02), (0, .05)], METAL, BRONZE, 7, (w - .14, 1.05, s * .09))
            p.box((w - .14, .9, s * .042), (.1, .2, .02), METAL, BRONZE)
            for e in (.05, w - .05):
                p.box((e, h / 2, s * .04), (.08, h - .04, .02), TIMBER, OLD_OAK, along=1)
        p.info["float"] = True
