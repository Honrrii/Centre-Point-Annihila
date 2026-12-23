"""Openings, framing, roofs and small props shared by the ENV-004 kits.

Shapes follow Honri's buildingAsset sheets. See shapes.py for the axes and what
each corner carries, and village_kit.py for the pieces built from these.
"""
import math

from mathutils import Vector as V

from shapes import *  # noqa: F403

# --- Openings and trim (pen stands at the wall face, looking out along +Z) ----

def window(p, x, y, w=.8, h=.9, shutters=None, box=False, arch=False, sill=True, wood=OLD_OAK):
    p.face([(x - w / 2, y, .03), (x + w / 2, y, .03), (x + w / 2, y + h, .03), (x - w / 2, y + h, .03)],
           [(0, h / .9), (w / .9, h / .9), (w / .9, 0), (0, 0)], GLASS, (.8, .8, .8), (0, 0, 1), kind=LIT)
    for s in (-1, 1):
        p.box((x + s * (w / 2 + .05), y + h / 2, .06), (.11, h + .08, .14), TIMBER, wood)
    p.box((x, y + h + .06, .07), (w + .36, .14, .18), TIMBER, wood, jitter=.01)
    p.box((x, y + h / 2, .05), (.05, h, .07), TIMBER, wood)
    if w > 1:
        for s in (-.5, .5):
            p.box((x + s * w / 2, y + h / 2, .05), (.045, h, .06), TIMBER, wood)
    p.box((x, y + h * .56, .05), (w, .045, .06), TIMBER, wood)
    if sill:
        p.box((x, y - .05, .1), (w + .34, .1, .26), TIMBER, wood, jitter=.01)
    if shutters:
        for s in (-1, 1):
            cx = x + s * (w / 2 + .12 + w * .24)
            p.box((cx, y + h / 2, .055), (w * .48, h + .02, .05), BOARDS, shutters, along=1)
            for k in (.2, .8):
                p.box((cx, y + h * k, .09), (w * .46, .07, .03), TIMBER, shutters)
    if box:
        flowers(p, x, y - .16, .24, w + .2)


def flowers(p, x, y, z, w):
    p.box((x, y, z), (w, .2, .24), TIMBER, OLD_OAK)
    n = int(w / .13)
    for i in range(n):
        fx = x - w / 2 + (i + .5) * w / n
        p.rock((fx, y + .16, z + p.R.uniform(-.03, .04)), (.09, .1, .1), GRASS, (.7, .85, .5), 5, 3, .25)
        for _ in range(2):
            q = (fx + p.R.uniform(-.06, .06), y + .24 + p.R.uniform(0, .07), z + p.R.uniform(-.06, .1))
            p.rock(q, (.035, .03, .035), CLOTH, p.R.choice([(.8, .2, .16), (.85, .62, .2), (.62, .42, .8), (.9, .86, .78)]), 5, 2, .1, False)


def door(p, x, y=0, w=1.0, h=2.05, arch=True, tint=PLANK, stone=False, lamp=True):
    p.box((x, y + h / 2, .03), (w, h, .07), BOARDS, tint, along=1, vary=.02)
    for k in (.2, .78):
        p.box((x - w * .08, y + h * k, .085), (w * .78, .06, .03), METAL, IRON)
    p.lathe([(.0, -.05), (.05, -.03), (.055, .02), (.0, .05)], METAL, BRONZE, 7, (x + w * .3, y + h * .5, .1))
    if stone:
        for s in (-1, 1):
            yy = y
            while yy < y + h - .1:
                hh = p.R.uniform(.24, .36)
                p.box((x + s * (w / 2 + .1), yy + hh / 2, .05), (p.R.uniform(.22, .32), hh - .02, .2), ROCK, PLAIN, jitter=.015, grime=.7 if yy < .5 else 0)
                yy += hh
        n = 7
        for i in range(n):
            a = math.pi * (i + .5) / n
            with p.at(x + math.cos(a) * (w / 2 + .12), y + h - .06 + math.sin(a) * .34, .06, roll=math.degrees(a) - 90):
                p.box((0, 0, 0), (.24, .27, .2), ROCK, PLAIN, jitter=.015, taper=-.1)
        p.flat([(x + math.cos(math.pi * i / 6) * w / 2, y + h - .06 + math.sin(math.pi * i / 6) * .26, .05) for i in range(7)], BOARDS, tint, (0, 0, 1), u=(0, 1, 0))
    else:
        for s in (-1, 1):
            p.box((x + s * (w / 2 + .08), y + h / 2, .06), (.17, h, .18), TIMBER, OLD_OAK, grime=.3)
        p.box((x, y + h + .09, .07), (w + .5, .2, .22), TIMBER, OLD_OAK, jitter=.015)
    p.box((x, y + .06, .3), (w + .5, .13, .6), ROCK, PLAIN, jitter=.02, grime=.8)
    if lamp:
        lantern(p, x + w / 2 + .42, y + 1.95, .05)


def doorway(p, x, y=0, w=1.25, h=2.2, tint=PLANK, stone=False, lamp=True, double=False, depth=.3, wood=OLD_OAK, step=True):
    """A door that opens: cuts the wall drawn so far, lines the opening back to
    `depth` and notes it in p.ways. The game hangs the leaves (region_interiors.gd);
    old_village.py builds the room behind."""
    sill, a, b = y + .12, x - w / 2, x + w / 2
    top = sill + h
    p.cut(a, b, y - .05, top, -min(.7, max(.4, depth)), .4)
    lay, col = (ROCK, PLAIN) if stone else (TIMBER, wood)
    p.flat([(a, y, 0), (a, y, -depth), (a, top, -depth), (a, top, 0)], lay, col, (1, 0, 0))
    p.flat([(b, y, 0), (b, y, -depth), (b, top, -depth), (b, top, 0)], lay, col, (-1, 0, 0))
    p.flat([(a, top, 0), (b, top, 0), (b, top, -depth), (a, top, -depth)], lay, col, (0, -1, 0))
    p.flat([(a, sill, 0), (b, sill, 0), (b, sill, -depth), (a, sill, -depth)], ROCK, PLAIN, (0, 1, 0))
    if stone:
        for s in (-1, 1):
            yy = y
            while yy < top - .1:
                hh = p.R.uniform(.24, .36)
                p.box((x + s * (w / 2 + .12), yy + hh / 2, .05), (p.R.uniform(.22, .28), hh - .02, .2), ROCK, PLAIN, jitter=.012, grime=.7 if yy < .5 else 0)
                yy += hh
        for i in range(5):
            p.box((x + (i - 2) * (w + .4) / 5, top + .13, .07), ((w + .4) / 5 - .015, .26, .22), ROCK, PLAIN, jitter=.012)
    else:
        for s in (-1, 1):
            p.box((x + s * (w / 2 + .08), y + top / 2 - y / 2, .06), (.17, top - y, .18), TIMBER, wood, grime=.3)
        p.box((x, top + .09, .07), (w + .5, .18, .22), TIMBER, wood, jitter=.012)
    if step:
        p.box((x, y + .06, .3), (w + .5, .12, .6), ROCK, PLAIN, jitter=.012, grime=.8)
    if lamp:
        lantern(p, x + w / 2 + .42, y + 1.95, .05)
    m = p.stack[-1]
    q, f = m @ V((x, sill, 0)), m.to_3x3() @ V((0, 0, 1))
    if not hasattr(p, "ways"):
        p.ways = []
    p.ways.append((round(q.x, 3), round(q.y, 3), round(q.z, 3), round(math.degrees(math.atan2(f.x, f.z)), 1), w, round(h, 2), tint, double))


def lantern(p, x, y, z, hang=False):
    if not hang:
        p.box((x, y + .22, z + .02), (.06, .3, .05), METAL, IRON)
        p.beam((x, y + .3, z), (x, y + .3, z + .3), .035, layer=METAL, tint=IRON)
        z += .28
    p.lathe([(.015, .3), (.015, .22)], METAL, IRON, 5, (x, y, z), caps=False)
    p.lathe([(.1, .13), (.02, .23)], METAL, IRON, 6, (x, y, z), caps=False)
    p.lathe([(.062, -.1), (.075, .13)], GLASS, (.8, .8, .8), 6, (x, y, z), kind=LIT, caps=False)
    p.lathe([(.075, -.14), (.085, -.1)], METAL, IRON, 6, (x, y, z))


def bell(p, x, y, z, s=1.0, swing=True):
    k = SWING if swing else 0
    prof = [(.155, 0), (.14, .035), (.105, .1), (.09, .19), (.065, .25), (.0, .275)]
    p.lathe([(r * s, h * s) for r, h in prof], METAL, BRONZE, 10, (x, y, z), kind=k, caps=False)
    p.lathe([(.12 * s, .03 * s), (.0, .1 * s)], METAL, (.2, .12, .06), 8, (x, y, z), kind=k, caps=False)
    p.rock((x, y - .01 * s, z), (.032 * s, .045 * s, .032 * s), METAL, IRON, 5, 3, 0, False, kind=k)
    p.lathe([(.025 * s, .26 * s), (.025 * s, .34 * s)], METAL, BRONZE, 5, (x, y, z), kind=k, caps=False)


def vine(p, x0, y0, x1, y1, z=.06, n=26):
    for i in range(n):
        t = i / n
        q = (x0 + (x1 - x0) * t + p.R.uniform(-.2, .2), y0 + (y1 - y0) * t + p.R.uniform(-.12, .12), z + p.R.uniform(0, .05))
        s = p.R.uniform(.07, .15)
        p.rock(q, (s, s, .07), GRASS, p.vary((.62, .78, .42), .2), 5, 2, .35, False)


# --- Walls ---------------------------------------------------------------------

def sides(w, d):
    return {"f": (0, d / 2, 0, w), "b": (0, -d / 2, 180, w), "r": (w / 2, 0, 90, d), "l": (-w / 2, 0, -90, d)}


def walls(p, w, d, y0, y1, layer, tint=PLAIN, only="fbrl", grime=None):
    for k in only:
        x, z, yaw, W = sides(w, d)[k]
        with p.at(x, 0, z, yaw):
            lo = grime if grime is not None else (.9 if y0 < .2 else .1)
            ym = min(y1, y0 + .9) if lo > .3 else y1
            p.flat([(-W / 2, y0, 0), (W / 2, y0, 0), (W / 2, ym, 0), (-W / 2, ym, 0)], layer, tint, (0, 0, 1), grime=[lo, lo, .1, .1])
            if ym < y1:
                p.flat([(-W / 2, ym, 0), (W / 2, ym, 0), (W / 2, y1, 0), (-W / 2, y1, 0)], layer, tint, (0, 0, 1), grime=.1)


def quoins(p, w, d, y0, y1, plinth=True):
    """Corner stones and a few proud ones, so stone walls break their outline."""
    for sx in (-1, 1):
        for sz in (-1, 1):
            y, k = y0, 0
            while y < y1 - .1:
                h = min(p.R.uniform(.22, .36), y1 - y)
                a, b = (.52, .3) if k % 2 else (.3, .52)
                p.box((sx * (w / 2 - a / 2 + .05), y + h / 2, sz * (d / 2 - b / 2 + .05)), (a, h - .02, b), ROCK, PLAIN, jitter=.018, grime=.8 if y < .4 else .15, skip="b")
                y += h
                k += 1
    if plinth:
        for k in "fbrl":
            x, z, yaw, W = sides(w, d)[k]
            with p.at(x, 0, z, yaw):
                q = -W / 2 + .4
                while q < W / 2 - .4:
                    L = p.R.uniform(.3, .6)
                    if p.R.random() < .8:
                        p.box((q + L / 2, y0 + .13, .03), (L - .03, p.R.uniform(.24, .4), .16), ROCK, PLAIN, jitter=.025, grime=1, skip="bk")
                    q += L


def framing(p, w, d, y0, y1, only="fbrl", wood=OLD_OAK, gaps=None, studs=3, brace=True, t=.17):
    """Half timbering on each wall. gaps: {side: [(x, width)]} keeps openings clear."""
    gaps = gaps or {}
    for k in only:
        x, z, yaw, W = sides(w, d)[k]
        with p.at(x, 0, z, yaw):
            H = y1 - y0
            for s in (-1, 1):
                p.box((s * (W / 2 - t / 2 + .03), y0 + H / 2, .02), (t, H, t * .75), TIMBER, wood, jitter=.012)
            p.box((0, y0 + .08, .04), (W + .1, .18, .2), TIMBER, wood, jitter=.012, grime=.2)
            p.box((0, y1 - .08, .04), (W + .1, .18, .2), TIMBER, wood, jitter=.012)
            clear = lambda a: all(abs(a - gx) > gw / 2 + .12 for gx, gw in gaps.get(k, []))
            xs = [-W / 2 + W * (i + 1) / (studs + 1) for i in range(studs)]
            for a in xs:
                if clear(a):
                    p.box((a, y0 + H / 2, .01), (t * .8, H, t * .55), TIMBER, wood, jitter=.012)
            for gx, gw in gaps.get(k, []):
                for s in (-1, 1):
                    a = gx + s * (gw / 2 + .06)
                    if abs(a) < W / 2 - .2:
                        p.box((a, y0 + H / 2, .008), (t * .7, H, t * .5), TIMBER, wood, jitter=.01)
            if brace:
                r = min(.75, H * .45, W * .22)
                for s in (-1, 1):
                    e = s * (W / 2 - .12)
                    if clear(e - s * r * .7):
                        p.beam((e, y1 - .14 - r, .015), (e - s * r, y1 - .14, .015), t * .62, t * .5, tint=wood, up=(0, 0, 1))
                        p.beam((e, y0 + .14 + r, .015), (e - s * r, y0 + .14, .015), t * .62, t * .5, tint=wood, up=(0, 0, 1))


def gable(p, w, d, y, h, layer, tint=PLAIN, ends="fb", wood=OLD_OAK, bands=None, frame=True, out=0.0, trim=None):
    """Gable triangles for a ridge along Z."""
    for k in ends:
        s = 1 if k == "f" else -1
        with p.at(0, 0, s * (d / 2 + out), 0 if s > 0 else 180):
            if bands:  # painted boards in stripes, as on the boathouse
                n = 5
                for i in range(n):
                    a, b = i / n, (i + 1) / n
                    q = [(-w / 2 * (1 - a), y + h * a, 0), (w / 2 * (1 - a), y + h * a, 0), (w / 2 * (1 - b), y + h * b, 0), (-w / 2 * (1 - b), y + h * b, 0)]
                    p.flat(q if b < 1 else q[:3], layer, bands[i % len(bands)], (0, 0, 1))
            else:
                p.flat([(-w / 2, y, 0), (w / 2, y, 0), (0, y + h, 0)], layer, tint, (0, 0, 1), grime=.05)
            if frame:
                L = math.hypot(w / 2, h)
                for q in (-1, 1):
                    p.beam((q * w / 2, y + .02, .04), (0, y + h - .02, .04), .17, .15, tint=wood, up=(0, 0, 1))
                    p.beam((q * w * .24, y, .025), (q * w * .1, y + h * .62, .025), .11, .09, tint=wood, up=(0, 0, 1))
                p.box((0, y + h * .5, .03), (.15, h * .96, .11), TIMBER, wood)
                p.box((0, y + h * .42, .04), (w * .56, .13, .12), TIMBER, wood)


# --- Roofs ----------------------------------------------------------------------

def roof(p, span, length, y, h, eave=.45, verge=.4, layer=SHINGLE, tint=PLAIN, sag=.1, ridge=True, trim=None, tails=True, thick=.13, cols=7, rows=5, half=None, moss=.35):
    """Gable roof, ridge along Z, centred. half='l'/'r' keeps one slope."""
    T = TILE[layer]
    run = span / 2 + eave
    drop = h * run / (span / 2)
    slope = math.hypot(run, drop)
    Lz = length + verge * 2
    wob = [[p.R.uniform(-.02, .02) for _ in range(cols + 1)] for _ in range(rows + 1)]

    def pt(s, i, j, lift=0):
        t, u = i / rows, j / cols
        yy = y + h - drop * t + sag * .9 * t * (1 - t) * -1 - sag * math.sin(math.pi * u) * (1 - t * .6) + wob[i][j] + .05 * max(0, t - .8) * 5
        return V((s * run * t, yy + lift, -Lz / 2 + Lz * u))
    for s in (-1, 1):
        if half and s != (1 if half == "r" else -1):
            continue
        n = V((s * drop, run, 0)).normalized()
        off = n * thick
        for i in range(rows):
            for j in range(cols):
                q = [pt(s, i, j), pt(s, i, j + 1), pt(s, i + 1, j + 1), pt(s, i + 1, j)]
                uv = [(a.z / T, k * slope / rows / T) for a, k in zip(q, (i, i, i + 1, i + 1))]
                g = [.15 + moss * k / rows for k in (i, i, i + 1, i + 1)]
                p.face([a + off for a in q], uv, layer, tint, n, grime=g, smooth=False)
                if i >= rows - 2 or j in (0, cols - 1):
                    p.flat(q, TIMBER, DARK_OAK, -n)
        for j in range(cols):  # eave
            a, b = pt(s, rows, j), pt(s, rows, j + 1)
            p.flat([a, b, b + off, a + off], layer if layer == THATCH else TIMBER, DARK_OAK if layer != THATCH else tint, (s, -.2, 0))
            if layer == SHINGLE:
                k = 4
                for m in range(k):
                    if p.R.random() < .75:
                        c = a.lerp(b, (m + .5) / k)
                        with p.at(c.x + s * .03, c.y + thick * .8, c.z, roll=-s * math.degrees(math.atan2(drop, run))):
                            p.box((0, .01, 0), (p.R.uniform(.12, .24), .035, abs(b.z - a.z) / k * .9), SHINGLE, p.vary(tint, .16), along=0, skip="b")
        for u, sg in ((0, -1), (cols, 1)):  # verges, with a painted bargeboard
            for i in range(rows):
                a, b = pt(s, i, u), pt(s, i + 1, u)
                p.flat([a, b, b + off, a + off], TIMBER, DARK_OAK, (0, 0, sg))
                bz = V((0, 0, sg * .035))
                p.beam(a + bz - n * .05, b + bz - n * .05, .06, .2, tint=trim or OLD_OAK)
        if tails:
            m = int(length / .62)
            for i in range(m + 1):
                z = -length / 2 + length * i / m
                a = V((s * (span / 2 - .1), y + h - h * (span / 2 - .1) / (span / 2) - .1, z))
                b = V((s * (run - .06), y + h - drop * (run - .06) / run - .08, z))
                p.beam(a, b, .09, .12, tint=DARK_OAK)
    if ridge and not half:
        pts = [pt(1, 0, j, thick + .03) for j in range(cols + 1)]
        if layer == THATCH:
            for j in range(cols):
                p.beam(pts[j] + V((0, .02, 0)), pts[j + 1] + V((0, .02, 0)), .15, tint=OLD_OAK)
            for j in range(cols * 2):
                q = pts[0].lerp(pts[-1], (j + .5) / (cols * 2)) + V((0, -sag * math.sin(math.pi * (j + .5) / (cols * 2)), 0))
                for s in (-1, 1):
                    p.beam(q + V((-s * .14, .16, 0)), q + V((s * .5, -.42 * h / (span / 2) * 1.0 + .0, 0)), .06, tint=OLD_OAK, layer=BARK)
        else:
            for j in range(cols):
                p.beam(pts[j] - V((0, 0, .02)), pts[j + 1] + V((0, 0, .02)), .26, .15, tint=(.62, .5, .42), grime=.5)
            for z in (pts[0], pts[-1]):
                p.box((z.x, z.y - .06, z.z), (.2, .26, .2), TIMBER, OLD_OAK)


def hip_roof(p, r, y, h, sides_n=8, layer=SHINGLE, tint=PLAIN, over=.4, c=(0, 0), seg=4, finial=True):
    prof = [(r + over, y - over * h / r * .7)]
    for i in range(1, seg + 1):
        t = i / seg
        prof.append(((r + over) * (1 - t) + .02, y + h * (t ** 1.12)))
    with p.at(c[0], 0, c[1], yaw=180 / sides_n):
        T = TILE[layer]
        for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
            for i in range(sides_n):
                a, b = i * math.tau / sides_n, (i + 1) * math.tau / sides_n
                q = [V((r0 * math.cos(a), y0, r0 * math.sin(a))), V((r0 * math.cos(b), y0, r0 * math.sin(b))), V((r1 * math.cos(b), y1, r1 * math.sin(b))), V((r1 * math.cos(a), y1, r1 * math.sin(a)))]
                m = (a + b) / 2
                w0, w1 = (q[1] - q[0]).length / 2, (q[2] - q[3]).length / 2
                p.face(q, [(-w0 / T, -y0 * 1.25 / T), (w0 / T, -y0 * 1.25 / T), (w1 / T, -y1 * 1.25 / T), (-w1 / T, -y1 * 1.25 / T)], layer, tint, (math.cos(m), .8, math.sin(m)), grime=.3)
        r0, y0 = prof[0]
        p.flat([(r0 * math.cos(i * math.tau / sides_n), y0, r0 * math.sin(i * math.tau / sides_n)) for i in range(sides_n)], TIMBER, DARK_OAK, (0, -1, 0))
        for i in range(sides_n):
            a = i * math.tau / sides_n
            for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
                p.beam((r0 * math.cos(a), y0 + .03, r0 * math.sin(a)), (r1 * math.cos(a), y1 + .03, r1 * math.sin(a)), .13, .1, tint=(.62, .5, .42))
        if finial:
            bell(p, 0, y + h - .02, 0, 1.5, False)
            p.lathe([(.03, y + h + .3), (.05, y + h + .42), (.0, y + h + .62)], METAL, BRONZE, 6)


def chimney(p, x, z, y0, y1, w=.62, brick=False, cap=True):
    p.box((x, (y0 + y1) / 2, z), (w, y1 - y0, w), STONE, (.86, .5, .38) if brick else PLAIN, along=0, taper=.08, grime=.15)
    y = y0 + .2
    while y < y1 - .3:
        s = p.R.choice([(1, 0), (-1, 0), (0, 1), (0, -1)])
        p.box((x + s[0] * w * .46, y, z + s[1] * w * .46), (.24, .2, .24), ROCK, PLAIN, jitter=.02)
        y += p.R.uniform(.3, .6)
    p.box((x, y1 + .06, z), (w + .16, .16, w + .16), ROCK, PLAIN, jitter=.02)
    if cap:
        for sx in (-1, 1):
            for sz in (-1, 1):
                p.box((x + sx * w * .32, y1 + .24, z + sz * w * .32), (.06, .24, .06), METAL, BRONZE)
        p.lathe([(w * .68, y1 + .36), (w * .5, y1 + .44), (.09, y1 + .6)], METAL, BRONZE, 8, (x, 0, z), smooth=False)
        bell(p, x, y1 + .58, z, .8, False)


# --- Props ------------------------------------------------------------------------

def barrel(p, x, z, s=1.0, y=0, tint=OLD_OAK, open_top=False, water=False):
    prof = [(.27, 0), (.32, .22), (.34, .42), (.32, .64), (.275, .84)]
    p.lathe([(r * s, h * s) for r, h in prof], TIMBER, tint, 12, (x, y, z), smooth=True, grime=.35)
    for h, r in ((.12, .305), (.3, .34), (.56, .34), (.74, .305)):
        p.lathe([(r * s, (h - .025) * s), (r * s, (h + .025) * s)], METAL, IRON, 12, (x, y, z), caps=False)
    p.lathe([(.235 * s, .8 * s), (.0, .801 * s)], TIMBER if not water else METAL, DARK_OAK if not water else (.12, .2, .22), 10, (x, y, z), caps=False)


def crate(p, x, z, s=.6, y=0, yaw=0, tint=OLD_OAK, fill=None, h=None):
    h = h or s * .85
    with p.at(x, y, z, yaw):
        p.box((0, h / 2, 0), (s, h, s), BOARDS, PLANK, along=0, grime=.3, vary=.12, skip="t" if fill else "")
        for sx in (-1, 1):
            for sz in (-1, 1):
                p.box((sx * s / 2, h / 2, sz * s / 2), (.07, h + .02, .07), TIMBER, tint)
        for yy in (.05, h - .04):
            for sz in (-1, 1):
                p.box((0, yy, sz * (s / 2 + .01)), (s, .07, .04), TIMBER, tint)
                p.box((sz * (s / 2 + .01), yy, 0), (.04, .07, s), TIMBER, tint)
        if fill:
            heap(p, 0, h - .06, 0, s * .42, fill)


def heap(p, x, y, z, r, what):
    looks = {"apple": ((.62, .16, .1), .055, CLOTH), "fish": ((.5, .62, .7), .07, METAL), "coal": ((.12, .12, .14), .06, ROCK), "potato": ((.66, .5, .32), .05, SOIL),
             "cabbage": ((.6, .82, .42), .1, GRASS), "pumpkin": ((.85, .42, .1), .1, CLOTH), "bread": ((.76, .5, .22), .075, SOIL), "grain": ((.85, .7, .4), .05, CLOTH)}
    tint, s, layer = looks[what]
    p.flat([(x - r, y - .01, z - r), (x + r, y - .01, z - r), (x + r, y - .01, z + r), (x - r, y - .01, z + r)], SOIL, (.3, .26, .22), (0, 1, 0))
    n = min(26, int((r / s) ** 2 * 1.3))
    for i in range(n):
        a, q = p.R.random() * math.tau, math.sqrt(p.R.random()) * (r - s * .6)
        e = (s * 1.9, s * .45, s * .6) if what == "fish" else (s, s * (.8 if what in ("pumpkin", "bread") else .95), s * (1.5 if what == "bread" else 1))
        p.rock((x + math.cos(a) * q, y + s * .3 + (r - q) * .22, z + math.sin(a) * q), e, layer, p.vary(tint, .2), 6, 3, .06, False, smooth=True)


def sack(p, x, z, y=0, yaw=0, lying=False, tint=(.74, .62, .44), s=1.0):
    with p.at(x, y, z, yaw, pitch=90 if lying else 0, scale=s):
        p.lathe([(.2, 0), (.27, .1), (.26, .3), (.19, .46), (.07, .52), (.11, .6)], CLOTH, tint, 9, (0, -.0 if not lying else -.26, 0 if not lying else -.2), grime=.3)


def rope(p, x, z, y=0, r=.24, turns=3):
    pts = []
    for i in range(turns * 10 + 1):
        a = i * math.tau / 10
        pts.append((x + math.cos(a) * (r + p.R.uniform(-.015, .015)), y + .035 + .045 * i / 10, z + math.sin(a) * r))
    p.tube(pts, .032, WEAVE, (.86, .74, .55), 5)


def lobster_pot(p, x, z, y=0, yaw=0):
    with p.at(x, y, z, yaw):
        for i in range(5):
            zz = -.36 + i * .18
            p.tube([(.27 * math.cos(math.pi * k / 6), .27 * math.sin(math.pi * k / 6) * 1.15, zz) for k in range(7)], .018, BARK, PLAIN, 4)
        for k in range(1, 6):
            a = math.pi * k / 6
            p.beam((.27 * math.cos(a), .31 * math.sin(a), -.36), (.27 * math.cos(a), .31 * math.sin(a), .36), .02, layer=BARK)
        p.box((0, .02, 0), (.6, .04, .78), TIMBER, OLD_OAK)
        p.rock((0, .1, 0), (.14, .1, .2), CLOTH, (.6, .16, .1), 6, 3, .2)


def logs(p, x, z, w=1.2, rows=3, yaw=0):
    with p.at(x, 0, z, yaw):
        n = int(w / .2)
        for r in range(rows):
            for i in range(n - r):
                c = (-w / 2 + (i + .5 + r * .5) * .2, .1 + r * .17, 0)
                with p.at(*c, pitch=90, roll=p.R.uniform(-3, 3)):
                    rr = p.R.uniform(.08, .105)
                    p.lathe([(rr, -.28), (rr, .28)], BARK, PLAIN, 7, vary=.15, smooth=False, caps=False)
                    for s in (-1, 1):
                        p.flat([(rr * math.cos(k * math.tau / 7), s * .28, rr * math.sin(k * math.tau / 7)) for k in range(7)], TIMBER, PALE_OAK, (0, s, 0))


def bench(p, x, z, w=1.4, y=0, yaw=0, h=.45):
    with p.at(x, y, z, yaw):
        p.box((0, h, 0), (w, .07, .34), TIMBER, OLD_OAK, jitter=.01)
        for s in (-1, 1):
            p.box((s * (w / 2 - .18), h / 2, 0), (.09, h, .28), TIMBER, OLD_OAK, grime=.4)
        p.box((0, h * .45, 0), (w - .4, .07, .06), TIMBER, OLD_OAK)


def table(p, x, z, w=1.3, d=.7, y=0, yaw=0, h=.76):
    with p.at(x, y, z, yaw):
        for i in range(3):
            p.box((0, h, (i - 1) * d / 3), (w, .06, d / 3 - .015), TIMBER, OLD_OAK, jitter=.006)
        for s in (-1, 1):
            for q in (-1, 1):
                p.box((s * (w / 2 - .12), h / 2, q * (d / 2 - .1)), (.09, h, .09), TIMBER, OLD_OAK, grime=.4)


def mug(p, x, y, z, tint=OLD_OAK):
    p.lathe([(.045, 0), (.05, .12)], TIMBER, tint, 7, (x, y, z))


def fence(p, pts, h=.95, rails=2, post=1.5, ropes=False):
    """Split-rail fence along points in the pen's plane."""
    for a, b in zip(pts, pts[1:]):
        a, b = V((a[0], 0, a[1])), V((b[0], 0, b[1]))
        n = max(1, round((b - a).length / post))
        for i in range(n + 1):
            q = a.lerp(b, i / n)
            p.box((q.x, h * .52, q.z), (.12, h * 1.06, .12), TIMBER, OLD_OAK, jitter=.02, grime=.5, along=1)
        for i in range(n):
            s, e = a.lerp(b, i / n), a.lerp(b, (i + 1) / n)
            for r in range(rails):
                yy = h * (.4 + .45 * r / max(1, rails - 1))
                if ropes:
                    m = (s + e) / 2
                    p.tube([(s.x, yy, s.z), (m.x, yy - .12, m.z), (e.x, yy, e.z)], .025, WEAVE, (.86, .74, .55), 5)
                else:
                    p.beam((s.x, yy + p.R.uniform(-.03, .03), s.z), (e.x, yy + p.R.uniform(-.03, .03), e.z), .07, .1, layer=TIMBER)


def net(p, x0, x1, y0, y1, z, sag=.12, step_m=.13, tint=(.62, .52, .38)):
    """A hanging fishing net: cords, not a painted card."""
    n, m = max(3, int((x1 - x0) / step_m)), max(3, int((y1 - y0) / step_m))

    def q(i, j):
        u, v = i / n, j / m
        return V((x0 + (x1 - x0) * u + .03 * math.sin(v * 7), y1 - (y1 - y0) * v * (.9 + .1 * math.sin(u * 9)) - sag * math.sin(math.pi * u) * (1 - v * .4), z + .05 * math.sin(u * 8 + v * 5)))
    for i in range(n + 1):
        for j in range(m):
            a, b = q(i, j), q(min(i + 1, n) if (i + j) % 2 else max(i - 1, 0), j + 1)
            s = V((.009, 0, 0))
            p.face([a - s, a + s, b + s, b - s], [(0, 0), (.02, 0), (.02, .1), (0, .1)], WEAVE, tint, (0, 0, 1), kind=SWING)
    p.tube([q(i, 0) for i in range(0, n + 1, 2)], .02, WEAVE, tint, 4)
    for i in range(0, n + 1, 3):
        p.rock(q(i, 0), (.055, .055, .055), CLOTH, p.R.choice([RED, OCHRE, WHITEWASH]), 6, 4, .02, False, smooth=True)


def sign(p, x, y, z, icon="bell", tint=TEAL, reach=.9):
    """Hanging sign on an iron bracket, out from the wall along +Z."""
    p.box((x, y + .5, z + .02), (.08, .5, .05), METAL, IRON)
    p.beam((x, y + .62, z), (x, y + .62, z + reach), .045, layer=METAL, tint=IRON)
    p.tube([(x, y + .3, z + .03), (x, y + .4, z + reach * .4), (x, y + .6, z + reach * .75)], .018, METAL, IRON, 4)
    c = z + reach * .6
    for s in (-1, 1):
        p.beam((x, y + .6, c + s * .24), (x, y + .38, c + s * .24), .018, layer=METAL, tint=IRON, kind=SWING)
    with p.at(x, y, c, 90):
        p.box((0, .06, 0), (.7, .62, .06), BOARDS, tint, along=0, kind=SWING, vary=0)
        for yy in (-.26, .38):
            p.box((0, yy, 0), (.8, .08, .1), TIMBER, OLD_OAK, kind=SWING)
        for sz in (-1, 1):
            zz = sz * .045
            if icon == "bell":
                pts = [(-.17, -.12), (.17, -.12), (.12, -.04), (.1, .14), (.0, .24), (-.1, .14), (-.12, -.04)]
            elif icon == "anvil":
                pts = [(-.15, -.14), (.15, -.14), (.08, -.02), (.12, .06), (.24, .16), (-.2, .16), (-.12, .04), (-.08, -.02)]
            else:  # fish
                pts = [(-.24, .12), (-.14, .03), (.02, .13), (.2, .06), (.25, .0), (.2, -.06), (.02, -.12), (-.14, -.03), (-.24, -.12)]
            fan = [(a, b + .06, zz) for a, b in pts]
            ctr = (0, .06, zz)
            for a, b in zip(fan, fan[1:] + fan[:1]):
                p.flat([ctr, a, b], METAL, BRONZE if icon != "anvil" else IRON, (0, 0, sz), kind=SWING)


def steps(p, x, z, w=1.2, n=3, rise=.17, run=.28, layer=ROCK, tint=PLAIN):
    for i in range(n):
        h = rise * (n - i)
        p.box((x, h / 2, z + run * (i + .5)), (w, h, run + .02), layer, tint, along=0, jitter=.012, grime=.6)


def post_lamp(p, x, z, h=2.5, bells=True):
    p.box((x, h / 2, z), (.16, h, .16), TIMBER, OLD_OAK, along=1, taper=.12, grime=.4)
    p.rock((x, .08, z), (.24, .22, .24), ROCK, PLAIN, 7, 3)
    p.beam((x, h - .1, z), (x + .55, h - .1, z), .1, tint=OLD_OAK)
    p.beam((x, h - .55, z), (x + .38, h - .14, z), .07, tint=OLD_OAK)
    p.box((x, h * .68, z), (.19, .14, .19), BOARDS, TEAL)
    lantern(p, x + .46, h - .48, z, True)
    if bells:
        p.beam((x - .32, h - .1, z), (x, h - .1, z), .08, tint=OLD_OAK)
        bell(p, x - .26, h - .47, z, .8)
