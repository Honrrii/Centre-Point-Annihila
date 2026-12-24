"""The pieces only Aster Quay has: a free port of limestone, lime wash and clay
tile (reference: Honri's tropical_harbor and lighthouse_coast paintings).

    python3 pipeline/lands/aster_quay_kit.py
"""
import os

from ground import WORK
from pieces import *  # noqa: F403

SHUT = [(.2, .5, .58), (.3, .44, .3), (.62, .28, .2), (.24, .36, .6)]


def awning(p, x, y, z, w, d, tint, drop=.5):
    """Striped cloth on two poles."""
    n = 2 if p.far else max(4, int(w / .4))
    for i in range(n):
        a, b = x - w / 2 + w * i / n, x - w / 2 + w * (i + 1) / n
        for o in (1, -1):
            p.flat([(a, y, z), (b, y, z), (b, y - drop, z + d), (a, y - drop, z + d)], CLOTH, tint if i % 2 else CREAM, (0, o, .3 * o))
        if not p.far:
            p.flat([(a, y - drop, z + d), (b, y - drop, z + d), (b, y - drop - .22, z + d), ((a + b) / 2, y - drop - .3, z + d), (a, y - drop - .22, z + d)], CLOTH, tint if i % 2 else CREAM, (0, 0, 1), kind=SWING)
    for s in (-1, 1):
        p.beam((x + s * w * .48, 0, z + d - .05), (x + s * w * .48, y - drop, z + d - .05), .09)


def flat_roof(p, w, d, y, tint, terrace=True):
    p.flat([(-w / 2, y, -d / 2), (w / 2, y, -d / 2), (w / 2, y, d / 2), (-w / 2, y, d / 2)], CLAY, (.86, .62, .46), (0, 1, 0), grime=.3)
    for k in "fbrl":
        x, z, yaw, W = sides(w, d)[k]
        with p.at(x, 0, z, yaw):
            p.box((0, y + .3, -.14), (W, .6, .28), PLASTER, tint, along=0, vary=.02, skip="b")
            p.box((0, y + .64, -.14), (W + .1, .09, .4), ASHLAR, LIME, along=0, vary=.03)


def sun_house(name, seed, w, d, floors, tint, shut, roof, side=None):
    """Lime-washed and square, its door on +z. A side block may step down beside it."""
    def draw(p):
        h = 3.1 * floors
        walls(p, w, d, 0, h, PLASTER, tint)
        if not p.far:
            for k in "fbrl":
                x, z, yaw, W = sides(w, d)[k]
                with p.at(x, 0, z, yaw):
                    p.box((0, .25, .04), (W + .12, .5, .12), STONE, LIME, along=0, grime=.7, skip="kb")
        for k in "fbrl":
            x, z, yaw, W = sides(w, d)[k]
            with p.at(x, 0, z, yaw):
                for f in range(floors):
                    n = max(1, int(W / 2.9))
                    for i in range(n):
                        q = (i - (n - 1) / 2) * W / n
                        if k == "f" and f == 0 and abs(q - W * .18) < 1.3:
                            continue
                        if p.R.random() < (.12 if k == "f" else .4):
                            continue
                        win(p, q, 3.1 * f + 1.05, .85, 1.25, shutters=shut)
        with p.at(w * .18, 0, d / 2):
            if p.far:
                p.flat([(-.6, 0, .03), (.6, 0, .03), (.6, 2.4, .03), (-.6, 2.4, .03)], BOARDS, shut, (0, 0, 1))
            else:
                door(p, 0, 0, 1.15, 2.3, True, shut, True)
        if not p.far:
            p.light((w * .18 + .9, 2.1, d / 2 + .4), .9, 7)
        if roof == "tile":
            hipped(p, w, d, h, 1.5 + w * .07, CLAY, (.9, .56, .38), .45)
        else:
            flat_roof(p, w, d, h, tint)
            if not p.far:  # washing, pots and an awning on the roof
                p.beam((-w * .3, h, -d * .3), (-w * .3, h + 2.1, -d * .3), .09)
                p.beam((w * .3, h, -d * .3), (w * .3, h + 2.1, -d * .3), .09)
                for i in range(5):
                    c = [CREAM, SHUT[0], (.86, .5, .36), CREAM, OCHRE][i]
                    x = -w * .24 + i * w * .12
                    for o in (1, -1):
                        p.flat([(x, h + 2.0, -d * .3), (x + w * .1, h + 2.0, -d * .3), (x + w * .1, h + 1.1, -d * .3), (x, h + 1.1, -d * .3)], CLOTH, c, (0, 0, o), kind=SWING)
            else:
                p.box((0, h + 1.5, -d * .3), (w * .5, .9, .05), CLOTH, CREAM)
        p.solid((0, h / 2, 0), (w, h, d))
        if side:
            sw, sd, sh = side
            with p.at(-(w + sw) / 2 + .02, 0, d / 2 - sd / 2 - .3):
                walls(p, sw, sd, 0, sh, PLASTER, (.95, .88, .74) if tint != WARM else CHALK, "fbl")
                flat_roof(p, sw, sd, sh, tint)
                with p.at(0, 0, sd / 2):
                    arch_window(p, 0, .9, 1.1, 1.6, LIME, False)
                p.solid((0, sh / 2, 0), (sw, sh, sd))
        if not p.far:
            for i in range(3):
                x = -w * .36 + i * .52
                p.lathe([(.12, 0), (.22, .16), (.2, .34), (.13, .42), (.17, .46)], CLAY, (.86, .5, .34), 9, (x, 0, d / 2 + .5))
            p.crown([((-w * .36 + .5, .75, d / 2 + .5), (.62, .34, .3))], HERB, None, 16, .3, (0, 0, d / 2), [(.86, .36, .42), (.5, .62, .28)])
            # A climber over the front.
            p.crown([((-w * .42, h * .42, d / 2 + .08), (.7, h * .34, .16)), ((-w * .24, h * .72, d / 2 + .08), (1.4, .42, .16))], MAPLE, None, 9, .3, (0, h * .5, -4), [(.42, .55, .26), (.9, .3, .5), (.46, .58, .28)])
    both(name, seed, draw)


def houses():
    sun_house("aster_house_a", 901, 8.4, 7.2, 2, CHALK, SHUT[0], "tile", (4.0, 5.2, 3.0))
    sun_house("aster_house_b", 902, 7.0, 7.6, 2, WARM, SHUT[1], "flat")
    sun_house("aster_house_c", 903, 9.6, 7.0, 3, (.95, .84, .7), SHUT[3], "tile")
    sun_house("aster_house_d", 904, 6.4, 6.4, 1, CHALK, SHUT[2], "flat", (3.4, 4.4, 2.6))


def pilots_hall():
    """An open hall: a blue dome on eight piers, walked through from every side."""
    def draw(p):
        R, H = 8.2, 6.4
        for i in range(8):
            with p.at(0, 0, 0, i * 45):
                a = math.radians(22.5)
                W = 2 * R * math.tan(a)
                with p.at(0, 0, R):
                    arch_wall(p, W, .3, H, W - 1.9, 3.3, None, .9, ASHLAR, LIME, ring=True)
                    p.box((0, H + .2, -.35), (W + .5, .4, 1.3), ASHLAR, CHALK, along=0, vary=.02)
                with p.at(0, 0, 0, 22.5):
                    c = R / math.cos(a)
                    p.box((0, .3, c - .45), (1.7, .6, 1.5), ASHLAR, LIME, vary=.03, grime=.6)
                    p.solid((0, H / 2, c - .45), (1.6, H, 1.4))
        p.lathe([(R + 1.5, 0), (R + 1.5, .16), (R + 1.1, .17), (R + 1.1, .32)], FLAG, LIME, 24, caps=False, grime=.4)
        n = 24
        ring = [(math.cos(i * math.tau / n) * (R + 1.1), .32, math.sin(i * math.tau / n) * (R + 1.1)) for i in range(n)]
        p.flat(ring, FLAG, CHALK, (0, 1, 0))
        p.lathe([(R + .3, H + .4), (R - .3, H + 1.6), (R - .5, H + 1.7)], ASHLAR, LIME, 24 if not p.far else 12, caps=False)
        dome(p, (0, H + 1.6, 0), R - .7, 6.6, GLAZED, (.36, .6, .78), 8)
        p.lathe([(R - .8, H + 1.7), (R - 1.2, H + 3.8), (R * .5, H + 6.4), (.2, H + 7.6)], PLASTER, (.6, .74, .84), 20 if not p.far else 10, caps=False)  # the inside, painted
        # The pilots' table: a round sea of blue tile with the known harbors in brass.
        p.lathe([(1.0, .32), (.7, .6), (.7, 1.0), (1.9, 1.12), (1.9, 1.24)], ASHLAR, LIME, 20)
        p.lathe([(1.75, 1.25), (.02, 1.262)], GLAZED, (.3, .56, .7), 20, caps=False)
        for i in range(0 if p.far else 14):
            a, q = i * 2.4, .3 + .1 * i
            p.lathe([(.05, 1.26), (.03, 1.32), (0, 1.36)], GOLD, PLAIN, 6, (math.cos(a) * q, 0, math.sin(a) * q), caps=False)
        p.solid((0, .8, 0), (3.2, 1.0, 3.2))
        p.solid((0, .06, 0), (18.6, .52, 18.6), 0)
        for i in range(4):
            with p.at(0, 0, 0, i * 90):  # an eased edge, so that nobody has to jump the step
                p.solid((0, .02, 9.75), (12, .3, 1.2), 16)
        p.light((0, 4.6, 0), 1.6, 13)
        for i in range(4):
            with p.at(0, 0, 0, 45 + i * 90):
                p.light((0, 3.4, 7.2), .8, 7)
                if not p.far:
                    lantern(p, 0, 3.6, 7.2, True)
    both("aster_hall", 910, draw)


def tuned_light():
    """The harbor light, with the bell a sister port answers hung under its lamp."""
    def draw(p):
        n = 8 if p.far else 16
        p.lathe([(6.4, -2.5), (6.2, .3), (5.6, .4)], ASHLAR, LIME, n, grime=.6)
        p.lathe([(4.6, .4), (4.3, 3.6)], ASHLAR, LIME, n, caps=False, grime=.4)
        p.lathe([(4.7, 3.6), (4.8, 4.0), (4.2, 4.1)], ASHLAR, CHALK, n, caps=False)
        p.lathe([(3.9, 4.1), (3.0, 20.0)], PLASTER, CHALK, n, caps=False)
        for y in (9.2, 14.6):
            r = 3.9 - .9 * (y - 4.1) / 15.9
            p.lathe([(r + .06, y), (r + .02, y + 1.5)], PLASTER, SHUT[0], n, caps=False)
        for i in range(4):
            with p.at(0, 0, 0, i * 90 + 45):
                for y in (7.0, 12.2, 17.4):
                    with p.at(0, 0, 3.92 - .9 * (y - 4.1) / 15.9):
                        win(p, 0, y, .7, 1.2)
        with p.at(0, 0, 4.42):
            if not p.far:
                door(p, 0, .4, 1.3, 2.4, True, SHUT[0], True)
        # The belfry.
        p.lathe([(3.1, 20.0), (4.1, 20.5), (4.2, 20.9), (3.4, 21.0)], ASHLAR, LIME, n)
        for i in range(8):
            with p.at(0, 0, 0, i * 45 + 22.5):
                column(p, 0, 3.0, 21.0, 26.2, .26, LIME, seg=8)
        if not p.far:
            for i in range(8):
                with p.at(0, 0, 0, i * 45):
                    with p.at(0, 21.0, 3.35):
                        balusters(p, 2.5, .95, LIME, False)
        bell(p, 0, 22.3, 0, 7.6, False)
        p.beam((-2.6, 24.9, 0), (2.6, 24.9, 0), .3, tint=OLD_OAK)
        p.lathe([(3.6, 26.2), (3.7, 26.7), (2.4, 26.8)], ASHLAR, LIME, n)
        p.lathe([(1.9, 26.8), (1.9, 29.2)], GLASS, (1, .86, .5), n, caps=False, kind=FIRE)
        for i in range(8):
            a = i * math.pi / 4
            p.beam((math.cos(a) * 1.95, 26.8, math.sin(a) * 1.95), (math.cos(a) * 1.95, 29.2, math.sin(a) * 1.95), .1, layer=METAL, tint=IRON)
        dome(p, (0, 29.2, 0), 2.3, 1.9, GLAZED, (.36, .6, .78), 8)
        p.solid((0, 11, 0), (7.4, 22, 7.4))
        with p.at(0, 0, 0, 45):
            p.solid((0, 11, 0), (7.4, 22, 7.4))
        p.solid((0, -.9, 0), (11.2, 2.6, 11.2))
        p.light((0, 28, 5), 3.0, 30)
        p.light((1.3, 2.7, 5.2), .9, 8)
    both("aster_light", 911, draw)


def arcade():
    """The old arcade above the cliffs. Whole and broken bays, 7 m each."""
    def bay(p, h, whole=True):
        for s in (-1, 1):
            if s > 0 and not whole:
                continue
            p.box((s * 3.5, .5, 0), (1.9, 1.0, 2.2), ASHLAR, LIME, vary=.05, jitter=.03, grime=.7)
            p.solid((s * 3.5, h / 2, 0), (1.5, h, 1.8))
        if whole:
            with p.at(0, 0, .75):
                arch_wall(p, 7.0, 1.0, h, 5.3, 5.2, None, 1.5, ASHLAR, LIME, ring=True, grime=.35)
            p.box((0, h + .2, 0), (7.1, .45, 2.0), ASHLAR, CHALK, along=0, jitter=.02, grime=.5)
        else:
            p.box((-3.5, 3.6, 0), (1.6, 6.4, 1.5), ASHLAR, LIME, jitter=.03, grime=.4)
            for i in range(4):  # the spring of an arch that is gone
                a = math.pi - i * .2
                with p.at(math.cos(a) * 3.0 - .1, 6.0 + math.sin(a) * 3.0, 0, roll=math.degrees(a) - 90):
                    p.box((0, 0, 0), (.62, .8, 1.5), ASHLAR, LIME, jitter=.05, grime=.4)
            broken_top(p, -3.5, 6.9, 0, .8, ASHLAR, LIME, 1.1)
            stones(p, [(-.6, .9, .9), (1.0, -.5, .7), (2.3, 1.2, 1.1), (.4, 2.0, .6), (3.4, -1.0, .8)], ASHLAR, LIME)
        if not p.far:
            p.crown([((-3.5, h * .55, .85), (.5, h * .3, .25)), ((-2.2, h - .5, .85), (1.3, .5, .25))] if whole else [((-3.5, 4.5, .85), (.6, 2.2, .3))], MAPLE, None, 7, .34, (0, h * .5, -4), [(.36, .5, .24), (.44, .56, .26)])
    both("aster_arcade", 912, lambda p: bay(p, 9.6))
    both("aster_arcade_broken", 913, lambda p: bay(p, 9.6, False))

    def lone(p):
        column(p, 0, 0, 0, 7.6, .52, LIME, ASHLAR, 14)
        p.solid((0, 3.8, 0), (1.2, 7.6, 1.2))
    both("aster_column", 914, lone)

    def stump(p):
        p.box((0, .2, 0), (1.6, .5, 1.6), ASHLAR, LIME, grime=.7, vary=.03)
        p.lathe([(.62, .45), (.55, .7), (.52, 2.6)], ASHLAR, LIME, 7 if p.far else 14, caps=True, grime=.4)
        broken_top(p, 0, 2.6, 0, .52, ASHLAR, LIME, .6)
        with p.at(1.9, .45, .6, 64, 90, 0):  # the fallen drum
            p.lathe([(.5, -.9), (.5, .9)], ASHLAR, LIME, 7 if p.far else 14, grime=.6)
        p.solid((0, 1.3, 0), (1.2, 2.8, 1.2))
        p.solid((1.9, .4, .6), (1.7, .9, 1.4))
    both("aster_stump", 915, stump)


def mole():
    """8 m of breakwater, 7 m wide, its top at y 0."""
    def draw(p):
        p.box((0, -3.0, 0), (8, 6.0, 7.0), STONE, LIME, along=0, vary=.02, grime=.9)
        n = 3 if p.far else 8
        for s in (-1, 1):
            for i in range(n):
                p.box((-4 + (i + .5) * 8 / n, -.02, s * 3.3), (8 / n - .04, .42, .9), ASHLAR, LIME, along=0, jitter=.02, grime=.4)
            for i in range(3 if p.far else 9):
                p.rock((-4 + (i + .5) * 8 / (3 if p.far else 9) + p.R.uniform(-.3, .3), -1.9 + p.R.uniform(-.5, .3), s * 4.4), (1.1, .9, 1.0), ROCK, LIME, 7, 4, .24, grime=.8)
        p.flat([(-4, 0, -3), (4, 0, -3), (4, 0, 3), (-4, 0, 3)], FLAG, LIME, (0, 1, 0), grime=.2)
        p.solid((0, -2.0, 0), (8, 4.0, 7.4))
        if not p.far:
            for x in (-2.4, 1.8):
                p.lathe([(.2, .1), (.17, .62), (.28, .72), (.24, .88), (0, .94)], METAL, IRON, 9, (x, 0, -3.2))
    both("aster_mole", 916, draw)


def trader(name, seed, L, wide, masts, tints, band):
    """A sea trader under furled or set sail; bow towards +z, waterline y 0."""
    from harbor_kit import Hull, hull

    def draw(p):
        k = L / 13
        H = Hull(L, wide, 1.6 * k ** .75, 1.0 * k ** .5, .7, 1.2 * k ** .8)
        hull(p, H, (.42, .27, .18), 5 if p.far else 9, 9 if p.far else 21, band=band)
        deck = .95 * k ** .7
        p.box((0, deck, 0), (wide * .74, .14, L * .72), BOARDS, PLANK, along=2)
        p.box((0, deck + 1.1, -L * .36), (wide * .66, 2.3, L * .17), BOARDS, (.5, .3, .2), along=1)
        p.box((0, deck + 2.35, -L * .37), (wide * .8, .16, L * .2), BOARDS, PLANK, along=0)
        for i in range(0 if p.far else 3):
            with p.at((i - 1) * wide * .2, deck + .5, -L * .36 - L * .086, 180):
                win(p, 0, 0, .7, 1.0)
        for m in range(masts):
            z = L * (.27 - m * .5 / max(masts - 1, 1)) if masts > 1 else L * .04
            top = L * (.82 if m == (masts > 2) else .68)
            p.lathe([(.024 * L * .6, .3), (.012 * L * .6, top)], TIMBER, OLD_OAK, 5 if p.far else 9, (0, 0, z))
            w = L * .25
            for j, (y, s) in enumerate(((.44, 1.), (.7, .74))):
                y *= top
                p.beam((-w * s, y + top * .2, z + .2), (w * s, y + top * .2, z + .2), .2, tint=OLD_OAK)
                c = tints[(m + j) % len(tints)]
                q = 3 if p.far else 7
                for i in range(q):  # a filled sail, bellied towards the bow
                    for r in range(1 if p.far else 3):
                        rr = 1 if p.far else 3
                        P = []
                        for a, b in ((i, r), (i + 1, r), (i + 1, r + 1), (i, r + 1)):
                            u, v = a / q * 2 - 1, b / rr
                            P.append((u * w * s * (.94 + .06 * v), y + top * .2 - v * top * .235 * s ** .3, z + .3 + L * .05 * (1 - u * u) * math.sin(math.pi * (.18 + .75 * v))))
                        for o in (1, -1):
                            p.flat(P, CLOTH, c, (0, 0, o), smooth=True)
            if not p.far:
                for s in (-1, 1):
                    for dz in (-L * .06, L * .06):
                        p.beam((s * wide * .44, deck + .6, z + dz), (0, top * .9, z), .05, layer=WEAVE)
        p.beam((0, deck + 1.0, L * .42), (0, deck + L * .13, L * .66), .22, tint=OLD_OAK)
        for o in (1, -1):
            p.flat([(0, deck + L * .12, L * .64), (0, L * .5, L * .29), (0, deck + 1.8, L * .36)], CLOTH, tints[0], (o, 0, 0))
        p.lathe([(0, .5), (.1, .2), (.1, -.1), (0, -.2)], GOLD, PLAIN, 6, (0, L * .8, L * (.27 if masts > 1 else .04)), caps=False)
        if not p.far:
            for s in (-1, 1):
                lantern(p, s * wide * .3, deck + 3.4, -L * .46, True)
        p.light((0, deck + 3.4, -L * .46), 1.4, 12)
        p.solid((0, 1.6, 0), (wide * .9, 4.2, L * .86))
    both(name, seed, draw, float=True)


def ships():
    trader("aster_trader", 920, 31, 8.4, 3, [(.93, .88, .76), (.86, .5, .34)], (.2, .5, .58))
    trader("aster_felucca", 921, 14, 4.0, 1, [(.9, .62, .36), (.93, .88, .76)], OCHRE)


def sea_rocks():
    def arch(p):  # a leg in the sea, a span over it
        q = [(-15, -8, 0), (-14, 2, .5), (-11.5, 9.5, 0), (-4, 14.5, -.6), (4.5, 14.8, 0), (12, 10.5, .7), (15.5, 2, 0), (16, -8, 0)]
        c = bent(q, 2 if p.far else 3)
        for i, a in enumerate(c):
            t = i / (len(c) - 1)
            thick = 4.6 - 1.9 * math.sin(math.pi * t)
            p.rock(a, (thick * 1.1, thick * p.R.uniform(.85, 1.1), thick * 1.15), ROCK, (.96, .9, .78), 7 if p.far else 10, 4 if p.far else 6, .16, False, grime=.3)
        for x in range(-9, 11, 3):
            p.rock((x, 15.8 - abs(x) * .16, 0), (2.4, .8, 3.0), GRASS, (.8, .8, .6), 8, 3, .2)
        p.solid((-14.2, 0, 0), (8, 16, 9))
        p.solid((15, 0, 0), (8, 18, 9))
        if not p.far:
            p.crown([((-4, 16.6, 1), (1.6, .8, 1.3)), ((5, 16.4, -1), (1.9, .9, 1.4))], OAK, None, 3, .6, (0, 14, 0), [(.42, .52, .28)])
    both("aster_sea_arch", 930, arch)

    def stack(p):
        y = -8
        for i in range(6):
            r = 4.6 - i * .5 + p.R.uniform(-.4, .4)
            p.rock((p.R.uniform(-.7, .7), y + 2, p.R.uniform(-.7, .7)), (r, 3.4, r * .95), ROCK, (.96, .9, .78), 7 if p.far else 10, 4 if p.far else 6, .15, False, grime=.3)
            y += 3.7
        p.rock((0, y + .6, 0), (2.3, .8, 2.2), GRASS, (.8, .8, .6), 8, 3, .2)
        p.solid((0, 4, 0), (7, 22, 7))
    both("aster_stack", 931, stack)


def trees():
    dark = [(.24, .38, .24), (.3, .42, .24), (.2, .34, .22)]

    def cypress(p):
        p.tube([(0, -.4, 0), (0, 1.6, 0), (.05, 8, 0)], [.24, .2, .05], BARK, PLAIN, 6)
        blobs = [((0, 2.6, 0), (.85, 1.9, .85)), ((.06, 5.0, 0), (.98, 2.2, .96)), ((0, 7.6, .04), (.72, 2.0, .72)), ((0, 9.6, 0), (.4, 1.5, .4))]
        p.lathe([(.3, 1.0), (.72, 3.4), (.66, 6.6), (.1, 10.4)], GRASS, (.16, .24, .16), 6, caps=False)
        p.crown(blobs, OAK, None, 2.0 if p.far else 7.0, .85 if p.far else .46, (0, 5, 0), dark)
        p.solid((0, 1.5, 0), (.5, 3, .5))
    both("aster_cypress", 940, cypress)

    def stone_pine(p):
        limb(p, [(0, -.5, 0), (.3, 2.4, .1), (-.1, 5.0, 0), (.5, 7.4, .1)], .42, .2, 9, tint=(.92, .66, .52))
        for i in range(3 if p.far else 6):
            a = i * 1.05
            limb(p, [(.3, 6.2 + .2 * (i % 2), 0), (math.cos(a) * 1.9, 7.6, math.sin(a) * 1.9), (math.cos(a) * 3.3, 8.7, math.sin(a) * 3.3)], .17, .05, 6, tint=(.92, .66, .52))
        blobs = [((.4, 9.3, 0), (2.4, .95, 2.4))] + [((math.cos(a) * 2.9 + .3, 8.9 + .25 * math.sin(a * 3), math.sin(a) * 2.9), (1.9, .8, 1.8)) for a in (0, 1.05, 2.1, 3.14, 4.19, 5.24)]
        p.crown(blobs, OAK, None, .9 if p.far else 2.8, 1.3 if p.far else .7, (.3, 7.2, 0), [(.36, .5, .24), (.44, .56, .26), (.3, .44, .24)])
        p.solid((.1, 1.6, 0), (.7, 3.2, .7))
    both("aster_pine", 941, stone_pine)

    def palm(p):
        q = limb(p, [(0, -.4, 0), (.5, 2.6, 0), (.8, 5.4, .1), (.7, 8.0, .1)], .3, .17, 9, tint=(.9, .74, .56))
        if not p.far:
            for i in range(1, len(q) - 1):
                p.lathe([(.26, 0), (.31, .1), (.24, .16)], BARK, (.8, .62, .46), 8, q[i], caps=False)
        fronds(p, (.7, 8.0, .1), 9 if p.far else 20, 3.6, .72, (.46, .62, .26), .85, .7)
        fronds(p, (.7, 7.9, .1), 0 if p.far else 7, 2.8, .6, (.7, .56, .3), 1.5, .1)
        p.solid((.3, 1.6, 0), (.6, 3.2, .6))
    both("aster_palm", 942, palm)

    def olive(p):
        limb(p, [(0, -.4, 0), (.3, .8, .1), (-.2, 1.7, 0), (-.9, 2.8, .2)], .4, .12, 9)
        limb(p, [(.1, .9, 0), (.8, 1.9, -.2), (1.4, 2.9, -.1)], .26, .08, 7)
        blobs = [((-1.0, 3.3, .2), (1.3, .95, 1.2)), ((1.3, 3.4, -.1), (1.2, .9, 1.2)), ((.1, 3.9, .7), (1.2, .85, 1.0)), ((.2, 3.8, -.9), (1.1, .8, 1.0))]
        p.crown(blobs, WILLOW, None, 1.4 if p.far else 5, .9 if p.far else .5, (0, 2.6, 0), [(.56, .62, .46), (.64, .68, .5), (.48, .56, .4)])
        p.solid((0, .9, 0), (.8, 2, .8))
    both("aster_olive", 943, olive)


def market():
    def stall(p, c, goods):
        awning(p, 0, 2.9, -1.0, 3.4, 2.1, c)
        for s in (-1, 1):
            p.beam((s * 1.62, 0, -1.0), (s * 1.62, 2.9, -1.0), .1)
        p.box((0, .45, 0), (3.0, .9, 1.1), BOARDS, (.62, .46, .32), along=0)
        for i in range(0 if p.far else 6):
            heap(p, -1.2 + i * .48, .9, .1 - .3 * (i % 2), .2, goods[i % len(goods)])
        p.solid((0, .6, 0), (3.1, 1.2, 1.2))
    for k, (c, goods) in enumerate((((.2, .5, .58), ["fish", "apple"]), ((.84, .42, .28), ["apple", "bread"]))):
        both(f"aster_stall_{'ab'[k]}", 950 + k, lambda p, c=c, g=goods: stall(p, c, g))

    def wall(p):  # terrace wall, 4 m
        n = 2 if p.far else 6
        for r in range(1 if p.far else 3):
            hh = 1.5 if p.far else .5
            for i in range(n):
                p.box((-2 + (i + .5) * 4 / n + (.1 if r % 2 else -.05), -.35 + hh * (r + .5), 0), (4 / n - .02, hh - .02, .55), ROCK, LIME, jitter=.04, grime=.5)
        p.solid((0, .4, 0), (4, 1.6, .5))
    both("aster_wall", 952, wall, end=260)

    def terrace(k, h):
        """Eight metres of the wall that holds a street up: its foot at y 0, face on +z."""
        def draw(p):
            with p.at(0, 0, -.5):
                p.box((0, h / 2 - .3, 0), (8.1, h + .6, 1.0), STONE, LIME, along=0, vary=.03, grime=.5)
                p.box((0, h + .12, .06), (8.1, .26, 1.3), ASHLAR, CHALK, along=0, vary=.03)
                p.box((0, h + .75, .3), (8.1, .16, .4), ASHLAR, CHALK, along=0)
                for i in range(3 if p.far else 12):
                    p.box((-4 + (i + .5) * 8 / (3 if p.far else 12), h + .45, .3), (.22, .5, .22), PLASTER, CHALK)
                for x in (-4, 0) if k else (0,):
                    p.box((x, h / 2 - .1, .6), (.8, h + .2, .5), ASHLAR, LIME, vary=.03, grime=.6)
                    p.box((x, h + .55, .5), (.6, 1.3, .7), ASHLAR, CHALK)
                if not p.far:
                    if k:
                        arch_window(p, 2, .1, 1.5, 2.6, LIME, True)
                    c = (.92, .3, .52) if k else (.95, .62, .3)
                    x = -1.8 if k else 2.1
                    p.crown([((x, h * .82, .62), (1.5, h * .24, .3)), ((x + .5, h * .52, .6), (.8, h * .26, .22))], MAPLE, None, 11, .3, (x, h * .6, -5), [c, (.42, .56, .26), (.5, .62, .3)])
            p.solid((0, h / 2, -.5), (8.1, h, 1.0))
            p.solid((0, h + .4, -.2), (8.1, .9, .4))
        return draw
    both("aster_terrace_a", 953, terrace(0, 5.1))
    both("aster_terrace_b", 954, terrace(1, 6.4))


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for make in (houses, pilots_hall, tuned_light, arcade, mole, ships, sea_rocks, trees, market):
        make()
    export("aster_quay", os.path.join(WORK, "aster_quay"))
