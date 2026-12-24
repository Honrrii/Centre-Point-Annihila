"""The pieces only Varkhul has: basalt, ash and the ruins of something that meant
to last (references: Honri's burning giant in its broken ring, lava city and
volcanic wastes paintings).

    python3 pipeline/lands/varkhul_kit.py
"""
import os

from ground import WORK
from pieces import *  # noqa: F403

BASALT, ASH, CINDER = (.36, .34, .37), (.52, .49, .48), (.44, .3, .26)
EMBER = (1.0, .36, .1)
BRASS = (.86, .62, .3)


def polar(a, r, y=0.):
    return (math.cos(a) * r, y, math.sin(a) * r)


def crack(p, points, w):
    """A line of fire in stone, standing just off its face (+z)."""
    for a, b in zip(points, points[1:]):
        a, b = V(a), V(b)
        s = V((-(b - a).y, (b - a).x, 0)).normalized() * w * p.R.uniform(.6, 1.2)
        p.flat([a - s, b - s * .7, b + s * .7, a + s], GLASS, EMBER, (0, 0, 1), kind=FIRE)


def prism(p, x, z, y0, y1, r, tint, turn=0.):
    """One column of cooled lava, six-sided."""
    q = [(x + math.cos(turn + i * math.pi / 3) * r, z + math.sin(turn + i * math.pi / 3) * r) for i in range(6)]
    for i in range(6):
        a, b = q[i], q[(i + 1) % 6]
        n = V((a[0] + b[0] - 2 * x, 0, a[1] + b[1] - 2 * z)).normalized()
        p.flat([(a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1])], ROCK, tint, tuple(n), grime=.4)
    p.flat([(a, y1, b) for a, b in q], ROCK, p.vary(ASH, .1), (0, 1, 0))


def ring():
    """The ring stands on a circle of radius 27: sixteen bays of 10.6 m, face inward (+z)."""
    def bay(p, state):
        W = 10.55
        # The step and the low wall behind the columns.
        p.box((0, .2, -.6), (W + .2, .8, 4.4), ASHLAR, BASALT, along=0, vary=.04, grime=.5)
        top = 3.4 if state != 2 else 2.0
        n = 2 if p.far else 6
        for i in range(n):
            hh = top * (1 if state == 0 else p.R.uniform(.62, 1.05))
            p.box((-W / 2 + (i + .5) * W / n, hh / 2 + .4, -2.0), (W / n + .02, hh, 1.0), ASHLAR, BASALT, along=0, vary=.05, jitter=.03, grime=.4)
        p.solid((0, 2.4, -2.0), (W + .3, 5.6, 1.1))
        p.solid((0, .2, -.6), (W + .3, .8, 4.4))
        with p.at(0, 0, 0):
            H = 10.4
            for x, whole in ((-W / 4, state != 2), (W / 4, state == 0)):
                h = H if whole else p.R.uniform(2.6, 5.6)
                p.box((x, .95, 0), (2.1, .8, 2.1), ASHLAR, BASALT, vary=.03, grime=.5)
                p.lathe([(.88, 1.3), (.8, 1.7), (.74, h - .5), (.7, h)], ASHLAR, BASALT, 7 if p.far else 14, (x, 0, 0), caps=not whole, grime=.35)
                if whole:
                    p.lathe([(.72, h), (1.12, h + .55), (1.16, h + .8)], ASHLAR, ASH, 6 if p.far else 12, (x, 0, 0), caps=False)
                else:
                    broken_top(p, x, h, 0, .74, ASHLAR, BASALT, 1.0)
                if not p.far:
                    y = 1.8
                    with p.at(x, 0, .8):
                        pts = [(p.R.uniform(-.2, .2), y + i * .8, .03) for i in range(int(min(h, 7) / .9) - 1)]
                        crack(p, pts, .05)
                p.solid((x, h / 2, 0), (1.6, h, 1.6))
        if state == 0:
            p.box((0, 11.85, 0), (W + .1, 1.3, 1.9), ASHLAR, BASALT, along=0, vary=.04, grime=.4)
            p.box((0, 12.75, .06), (W + .1, .5, 2.4), ASHLAR, ASH, along=0, vary=.03)
            if not p.far:
                for i in range(7):
                    p.box((-W / 2 + (i + .5) * W / 7, 11.9, .98), (.5, .6, .1), METAL, IRON)
        elif state == 1:
            p.box((-W / 4 - .9, 11.85, 0), (3.4, 1.3, 1.9), ASHLAR, BASALT, along=0, jitter=.08, grime=.4)
        if state:
            stones(p, [(p.R.uniform(-4.6, 4.6), p.R.uniform(2.0, 4.4), p.R.uniform(.5, 1.3)) for _ in range(3 if p.far else 7)], ASHLAR, BASALT)
            if state == 2:
                with p.at(2.0, 1.1, 2.5, 24, 90, 0):
                    p.lathe([(.74, -2.0), (.72, 2.0)], ASHLAR, BASALT, 7 if p.far else 14, grime=.5)
                p.solid((2.0, .8, 2.5), (4.2, 1.7, 1.8), 0)
    for k in range(3):
        both(f"vark_bay_{'abc'[k]}", 1200 + k, lambda p, k=k: bay(p, k))

    def seal(p):
        """Laid in the floor at the middle of the ring: circles of brass in black stone."""
        n = 24 if p.far else 48
        for r, y in ((8.0, .05), (4.6, .06), (1.7, .07)):
            for i in range(n):
                a0, a1 = i * math.tau / n, (i + 1) * math.tau / n
                p.flat([polar(a0, r, y), polar(a1, r, y), polar(a1, r + .26, y), polar(a0, r + .26, y)], METAL, BRASS, (0, 1, 0), grime=.3)
        for i in range(8):
            a = i * math.tau / 8
            s = V(polar(a + math.pi / 2, .12))
            p.flat([V(polar(a, 1.9, .05)) - s, V(polar(a, 8.0, .05)) - s, V(polar(a, 8.0, .05)) + s, V(polar(a, 1.9, .05)) + s], METAL, BRASS, (0, 1, 0), grime=.3)
    both("vark_seal", 1204, seal)


def rocks():
    def cluster(name, seed, n, r, h):
        def draw(p):
            R = p.R
            for i in range(n // 2 if p.far else n):
                a = i * 2.39996
                q = r * math.sqrt((i + .3) / (n // 2 if p.far else n))
                x, z = math.cos(a) * q, math.sin(a) * q
                y = h * (1 - (q / (r * 1.12)) ** 1.6) * R.uniform(.62, 1.08) + .4
                prism(p, x, z, -2.5, y, r / math.sqrt(n) * (1.42 if p.far else 1.02), p.vary(BASALT, .16), .3)
            p.solid((0, h * .3, 0), (r * 1.35, h * .9, r * 1.35))
        both(name, seed, draw)
    cluster("vark_basalt_a", 1210, 34, 4.2, 9.5)
    cluster("vark_basalt_b", 1211, 26, 3.0, 5.0)
    cluster("vark_basalt_c", 1212, 60, 8.5, 22)

    def fang(p):
        """A crag burnt from inside."""
        y, x, z = -4., 0., 0.
        for i in range(8):
            t = i / 8
            e = 6.6 * (1 - t) ** .8 + .7
            p.rock((x, y + 3.2, z), (e, 4.6, e * .82), ROCK, BASALT, 6 if p.far else 9, 4 if p.far else 6, .26, False, grime=.4)
            if not p.far and i in (1, 2, 4):
                with p.at(x, y + 3.0, z, p.R.uniform(0, 360)):
                    crack(p, [(p.R.uniform(-1, 1), -2 + k * .9, e * .9 - abs(k - 2) * .12) for k in range(5)], .13)
            x += p.R.uniform(-.5, 1.3)
            z += p.R.uniform(-.7, .7)
            y += 4.1
        p.solid((0, 10, 0), (8.4, 24, 7.4))
    both("vark_fang", 1213, fang)

    def shards(p):
        for i in range(4 if p.far else 9):
            a, L = i * 2.4, p.R.uniform(1.0, 3.4)
            tip = V(polar(a, L * .5, L))
            foot = V(polar(a, .35, -.4))
            p.tube([foot, foot.lerp(tip, .7), tip], [L * .16, L * .13, .02], METAL, (.16, .13, .2), 4)
        p.solid((0, .8, 0), (1.5, 2.2, 1.5))
    both("vark_obsidian", 1214, shards)

    def vent(p):
        p.lathe([(3.6, -.8), (2.5, .7), (1.5, 1.9), (.95, 2.3), (.7, 2.0)], ROCK, BASALT, 8 if p.far else 14, caps=False, grime=.4)
        p.lathe([(.8, 1.75), (.02, 1.8)], GLASS, EMBER, 8, caps=False, kind=FIRE)
        for i in range(0 if p.far else 5):
            with p.at(0, 0, 0, i * 72 + 10):
                with p.at(0, 0, 0):
                    crack(p, [(p.R.uniform(-.1, .1), .1 + k * .5, 3.05 - k * .36) for k in range(4)], .06)
        p.smoke((0, 2.4, 0))
        p.light((0, 3.0, 0), 1.4, 12)
        p.solid((0, .8, 0), (3.6, 2.6, 3.6))
    both("vark_vent", 1215, vent)

    def dead(p):
        limb(p, [(0, -.5, 0), (.4, 2.4, .1), (.1, 4.6, -.3), (.9, 7.0, 0)], .55, .12, 8, tint=(.3, .27, .27))
        for i in range(3 if p.far else 7):
            a, y = i * 2.2, 2.6 + i * .6
            limb(p, [(.3, y, 0), (.3 + math.cos(a) * 1.3, y + .9, math.sin(a) * 1.3), (.3 + math.cos(a) * 2.5, y + 1.0 + p.R.uniform(-.2, 1.2), math.sin(a) * 2.5)], .2, .03, 5, tint=(.3, .27, .27))
        for i in range(4):
            limb(p, [(0, .5, 0), polar(i * 1.6, .8, .1), polar(i * 1.6 + .2, 1.8, -.4)], .26, .08, 5, tint=(.3, .27, .27))
        p.solid((.1, 1.5, 0), (.8, 3.2, .8))
    both("vark_dead_tree", 1216, dead)


def ruins():
    def gate(p):
        """Where the road leaves the shore. One tower is left, and half an arch."""
        def tower(x, h, whole):
            n = 1 if p.far else 7
            for i in range(n):
                y0, y1 = h * i / n, h * (i + 1) / n
                w = 6.0 - 1.3 * i / n
                p.box((x, (y0 + y1) / 2, 0), (w, y1 - y0 - (.0 if p.far else .06), w), ASHLAR, p.vary(BASALT, .1), along=0, jitter=.02, grime=.4)
            if whole:
                p.box((x, h + .5, 0), (6.4, 1.0, 6.4), ASHLAR, ASH, along=0, vary=.03)
                for sx in (-1, 0, 1):
                    for sz in (-1, 0, 1):
                        if sx or sz:
                            p.box((x + sx * 2.5, h + 1.8, sz * 2.5), (1.2, 1.8, 1.2), ASHLAR, BASALT, jitter=.03)
                for y in (5, 10):
                    for s in (-1, 1):
                        with p.at(x, y, 0, 90 - 90 * s):
                            p.flat([(-.35, 0, 2.86 - y * .06), (.35, 0, 2.86 - y * .06), (.35, 2.2, 2.7 - y * .06), (0, 2.8, 2.68 - y * .06), (-.35, 2.2, 2.7 - y * .06)], GLASS, EMBER, (0, 0, 1), kind=FIRE)
            else:
                for i in range(4 if p.far else 9):
                    p.rock((x + p.R.uniform(-2, 2), h + p.R.uniform(-.3, .8), p.R.uniform(-2, 2)), (1.3, p.R.uniform(.6, 2.2), 1.3), ASHLAR, BASALT, 6, 3, .25)
            p.solid((x, h / 2, 0), (6, h, 6))
        tower(-8.2, 17.0, True)
        tower(8.2, 9.0, False)
        for i in range(6):  # what is left of the arch
            a = math.pi - .12 - i * .17
            with p.at(math.cos(a) * 5.6, 8.6 + math.sin(a) * 5.0, 0, roll=math.degrees(a) - 90):
                p.box((0, 0, 0), (1.15, 1.7, 2.8), ASHLAR, ASH, jitter=.05, grime=.4)
        stones(p, [(3, 3.6, 1.7), (4.6, -4.2, 1.3), (1.6, 5.0, 1.0), (-2.6, 4.4, .8), (6.4, 5.0, 1.5)], ASHLAR, BASALT)
        p.light((-8.2, 3.4, 4.6), 1.3, 12)
    both("vark_gate", 1220, gate)

    def legs(p):
        """A colossus broken off at the knees. Nothing on the plinth says of whom."""
        p.box((0, 1.6, 0), (13, 3.8, 9), ASHLAR, BASALT, along=0, vary=.03, grime=.5)
        p.box((0, 3.7, 0), (13.8, .7, 9.8), ASHLAR, ASH, along=0, vary=.03)
        for s, h in ((-1, 13.5), (1, 9.0)):
            limb(p, [(s * 3.1, 4.0, 0), (s * 3.0, 6.4, -.3), (s * 2.9, 9.4, 0), (s * 2.7, h, .2)], 1.75, 1.45, 14, ASHLAR, ASH, power=.5)
            for i in range(3):
                p.lathe([(2.0 - i * .1, 5.2 + i * 1.5), (2.1 - i * .1, 5.5 + i * 1.5), (1.95 - i * .1, 6.2 + i * 1.5)], METAL, BRASS if i == 1 else IRON, 8 if p.far else 14, (s * 3.0, 0, -.1), caps=False, grime=.5)
            p.box((s * 3.1, 4.7, 1.6), (3.0, 1.5, 5.0), ASHLAR, ASH, along=2, jitter=.05, taper=.8)
            broken_top(p, s * 2.7, h, .2, 1.5, ASHLAR, ASH, 1.7)
        p.solid((0, 2, 0), (13.4, 4.4, 9.4))
        p.solid((-3, 8, 0), (3.4, 10, 3.4))
        p.solid((3, 7, 0), (3.4, 7, 3.4))
    both("vark_colossus_legs", 1221, legs)

    def hand(p):
        """The colossus's hand, palm up in the ash."""
        p.rock((0, .4, 0), (3.0, 1.4, 3.4), ASHLAR, ASH, 9, 5, .1, False, grime=.4)
        for i in range(4):
            x = -2.1 + i * 1.4
            L = (3.6, 4.4, 4.2, 3.2)[i]
            limb(p, [(x, .6, 2.4), (x * 1.08, 1.5, 3.6), (x * 1.1, 2.9, 4.2 + L * .22), (x * 1.06, 2.6 + L * .5, 3.6 + L * .1)], .74, .5, 9, ASHLAR, ASH, k=3)
        limb(p, [(2.4, .5, -1.0), (3.9, 1.3, .1), (4.3, 2.8, 1.2)], .84, .55, 9, ASHLAR, ASH, k=3)
        p.solid((0, .6, 0), (5.4, 2.4, 6.0))
        p.solid((0, 2.2, 4.0), (5.6, 4.4, 1.7))
    both("vark_colossus_hand", 1222, hand)

    def tower(p):
        n = 8 if p.far else 12
        p.lathe([(4.6, -1.5), (4.3, .6), (3.4, 1.0), (3.0, 13.0)], ASHLAR, BASALT, n, caps=False, grime=.4)
        p.lathe([(3.05, 13.0), (3.9, 13.8), (3.9, 14.8), (3.3, 14.9), (3.2, 14.0), (0, 13.9)], ASHLAR, ASH, n, caps=False)
        for i in range(5):
            a = i * .8
            p.box(polar(a, 3.6, 15.5), (1.0, 1.4 - .2 * i, 1.0), ASHLAR, BASALT, jitter=.05)
        for i in range(4):
            with p.at(0, 0, 0, i * 90 + 20):
                y = 3.6 + i * 2.4
                z = 3.44 - .4 * (y - 1) / 12
                p.flat([(-.3, y, z), (.3, y, z), (.3, y + 1.6, z - .05), (-.3, y + 1.6, z - .05)], GLASS, EMBER, (0, 0, 1), kind=FIRE)
        p.lathe([(1.0, 14.0), (1.5, 15.0), (1.3, 15.1)], METAL, IRON, 8, caps=False)
        p.lathe([(1.25, 15.0), (.7, 16.2), (0, 17.4)], GLASS, EMBER, 7, caps=False, kind=FIRE)
        p.solid((0, 7, 0), (6.2, 15, 6.2))
        p.light((0, 16.4, 0), 2.6, 26)
    both("vark_beacon", 1223, tower)

    def hut(p):
        """Quarters at the landing: thick basalt, a turf of ash, an iron door."""
        w, d, h = 6.4, 5.2, 2.7
        for k in "fbrl":
            x, z, yaw, W = sides(w, d)[k]
            with p.at(x, 0, z, yaw):
                n = 2 if p.far else 6
                for r in range(1 if p.far else 4):
                    hh = h if p.far else h / 4
                    for i in range(n):
                        cx = -W / 2 + (i + .5) * W / n + (.15 if r % 2 else -.1)
                        if k == "f" and abs(cx) < .9 and r < 3 and not p.far:
                            continue
                        p.box((cx, hh * (r + .5), -.25), (W / n + .02, hh, .7), ASHLAR, p.vary(BASALT, .12), along=0, jitter=.02, grime=.4)
        with p.at(0, 0, d / 2):
            p.flat([(-.75, 0, -.1), (.75, 0, -.1), (.75, 2.05, -.1), (-.75, 2.05, -.1)], METAL, (.4, .3, .28), (0, 0, 1))
            if not p.far:
                for y in (.5, 1.2, 1.8):
                    p.box((0, y, -.04), (1.4, .1, .08), METAL, IRON)
        for s in (-1, 1):
            p.flat([(s * w * .62, h - .1, -d * .62), (s * w * .62, h - .1, d * .62), (0, h + 1.7, d * .62), (0, h + 1.7, -d * .62)], SLATE_, ASH, (s * .5, 1, 0))
            p.flat([(s * w * .62, h - .1, -d * .62), (s * w * .62, h - .1, d * .62), (0, h + 1.7, d * .62), (0, h + 1.7, -d * .62)], BOARDS, OLD_OAK, (-s * .5, -1, 0))
        for s in (-1, 1):
            p.flat([(-w / 2, h - .1, s * d * .5), (w / 2, h - .1, s * d * .5), (0, h + 1.45, s * d * .5)], ASHLAR, BASALT, (0, 0, s))
        p.box((w * .3, h + 1.5, -d * .2), (.8, 2.2, .8), ASHLAR, BASALT)
        p.smoke((w * .3, h + 2.7, -d * .2))
        p.light((1.4, 2.0, d / 2 + .7), 1.1, 8)
        if not p.far:
            lantern(p, 1.3, 2.1, d / 2 + .3, True)
        p.solid((0, h / 2, 0), (w, h + 1, d))
    both("vark_hut", 1224, hut)

    def brazier(p):
        p.lathe([(.5, 0), (.34, .14), (.13, .3), (.1, 1.0), (.42, 1.25), (.55, 1.55), (.48, 1.55), (.3, 1.3)], METAL, IRON, 6 if p.far else 10, caps=False)
        p.lathe([(.42, 1.45), (.26, 1.9), (0, 2.35)], GLASS, EMBER, 6, caps=False, kind=FIRE)
        p.light((0, 2.2, 0), 1.5, 12)
        p.solid((0, .8, 0), (.7, 1.8, .7))
    both("vark_brazier", 1225, brazier, end=220)

    def bridge(p):
        """Fifteen metres over the fire, along z, walked at y 0."""
        n = 5 if p.far else 12
        for i in range(n):
            z = -7.5 + (i + .5) * 15 / n
            p.box((0, -.3, z), (3.6, .6, 15 / n - .03), ASHLAR, p.vary(BASALT, .1), along=0, jitter=.02, grime=.4)
        for i in range(4 if p.far else 9):
            a = math.pi * (i + .5) / (4 if p.far else 9)
            with p.at(0, -4.4 + math.sin(a) * 3.6, math.cos(a) * 7.0, pitch=math.degrees(a) - 90):
                p.box((0, 0, 0), (3.0, .9, 5.6 if p.far else 2.6), ASHLAR, BASALT, jitter=.03, grime=.6)
        for s in (-1, 1):
            for i in range(3 if p.far else 7):
                if (i + s) % 5 == 0:
                    continue
                p.box((s * 1.7, .4, -6.9 + i * 2.3), (.36, .9, 1.8), ASHLAR, ASH, jitter=.04)
            p.solid((s * 1.75, .6, 0), (.3, 2.0, 15))
        p.solid((0, -.35, 0), (3.6, .7, 15.4))
    both("vark_bridge", 1226, bridge)


SLATE_ = SHINGLE  # noqa: F405


def treaty():
    def court(p):
        """One square foot of mortal ground, and everything built to say whose it is."""
        for r, y in ((6.4, .25), (5.2, .5), (4.0, .75)):
            p.lathe([(r, y - .5), (r, y)], ASHLAR, BASALT, 16 if p.far else 28, caps=False, grime=.3)
            n = 16 if p.far else 28
            p.flat([polar(i * math.tau / n, r, y) for i in range(n)], FLAG, ASH if r < 5 else BASALT, (0, 1, 0))
            p.solid((0, y - .25, 0), (r * 1.8, .5, r * 1.8), 0)
        for i in range(8):
            a = i * math.tau / 8 + .39
            if i in (1,):
                continue
            x, _, z = polar(a, 3.5)
            p.lathe([(.3, .75), (.22, 1.0), (.12, 1.2), (.12, 3.4), (.3, 3.6), (.16, 4.0), (0, 4.6)], METAL, BRASS, 6 if p.far else 10, (x, 0, z), caps=False)
            if not p.far and i not in (0,):
                b = V(polar(a + math.tau / 8, 3.5, 2.7))
                c = V((x, 2.7, z))
                q = [c.lerp(b, k / 6) - V((0, .55 * math.sin(math.pi * k / 6), 0)) for k in range(7)]
                p.tube(q, .05, METAL, BRASS, 4)
        p.box((0, .8, 0), (.305, .12, .305), SOIL, (.7, .6, .42))
        for s in (-1, 1):
            p.box((s * .22, .82, 0), (.05, .16, .5), METAL, BRASS)
            p.box((0, .82, s * .22), (.5, .16, .05), METAL, BRASS)
        p.light((0, 3.2, 0), 1.2, 11)
    both("vark_court", 1230, court)

    def marker(p):
        """A cooled stone that has been trodden on: numbered, and no longer anyone else's."""
        p.rock((0, .1, 0), (1.25, .42, 1.0), ROCK, BASALT, 9, 4, .12, False)
        p.box((0, .5, 0), (.5, .06, .36), METAL, BRASS)
        for a in (.6, 2.2, 3.9, 5.4):
            x, _, z = polar(a, 1.35)
            p.beam((x, -.2, z), (x, .7, z), .06, layer=METAL, tint=BRASS)
        p.solid((0, .1, 0), (1.8, .8, 1.4))
    both("vark_treaty_stone", 1231, marker, end=150)


def far_city():
    def city(p):
        """A furnace city, seen from very far away and never reached."""
        R = p.R
        for i in range(14 if p.far else 26):
            x, z = R.uniform(-46, 46), R.uniform(-14, 14)
            w, h = R.uniform(7, 15), R.uniform(14, 40) * (1 - abs(x) / 90)
            p.box((x, h / 2 - 6, z), (w, h + 12, w * .8), ASHLAR, p.vary(BASALT, .12), taper=.82)
            for k in range(2):
                y = h * (.3 + .3 * k)
                p.flat([(x - w * .25, y, z + w * .42), (x + w * .25, y, z + w * .42), (x + w * .25, y + 1.6, z + w * .41), (x - w * .25, y + 1.6, z + w * .41)], GLASS, EMBER, (0, 0, 1), kind=FIRE)
        for i in range(6):
            x, h = -38 + i * 15 + R.uniform(-4, 4), R.uniform(46, 74)
            p.lathe([(4.6, -8), (3.2, h * .7), (3.6, h)], ASHLAR, BASALT, 8, (x, 0, R.uniform(-8, 8)), caps=False)
            p.lathe([(3.4, h - .5), (0, h + 5)], GLASS, EMBER, 7, (x, 0, 0), caps=False, kind=FIRE)
        p.box((0, 3, 13), (104, 16, 6), ASHLAR, BASALT, along=0)
    both("vark_far_city", 1240, city)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for make in (ring, rocks, ruins, treaty, far_city):
        make()
    export("varkhul", os.path.join(WORK, "varkhul"))
