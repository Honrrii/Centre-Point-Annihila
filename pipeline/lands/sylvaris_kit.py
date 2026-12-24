"""The pieces only Sylvaris has: trees as tall as cathedrals, homes grown rather
than built, spires of wet rock (references: Honri's ancient_forest, waterfall
and mossy path paintings).

    python3 pipeline/lands/sylvaris_kit.py
"""
import os

from ground import WORK
from pieces import *  # noqa: F403

MOSS, LICHEN = (.5, .62, .34), (.66, .72, .5)
OLDBARK = (.74, .64, .52)
LEAF = [(.3, .5, .2), (.4, .6, .24), (.24, .42, .2), (.5, .64, .26)]
GILT = [(.62, .66, .24), (.72, .66, .26), (.46, .6, .24), (.54, .6, .22)]
GLOW = (1.0, .82, .46)


def polar(a, r, y=0.):
    return (math.cos(a) * r, y, math.sin(a) * r)


def moss_on(p, c, e, tint=MOSS):
    p.rock(c, e, GRASS, tint, 6 if p.far else 9, 3 if p.far else 5, .2, grime=.2)


def canopy(p, blobs, c, looks, big=2.6, dense=.42):
    p.crown(blobs, MAPLE, None, dense * .34 if p.far else dense, big * 1.75 if p.far else big, c, looks)


def lamp(p, x, y, z, drop=.9):
    """A seed that shines, on a thread."""
    p.beam((x, y, z), (x, y - drop, z), .03, layer=WEAVE)
    p.lathe([(0, y - drop - .5), (.17, y - drop - .28), (.14, y - drop - .06), (0, y - drop)], GLASS, GLOW, 5 if p.far else 8, (x, 0, z), kind=FIRE)


def elders():
    def arched(p):
        """Stands on its roots; a road can pass beneath."""
        trunk = [(0, 6.5, 0), (.4, 12, .2), (-.5, 20, .4), (.6, 29, -.2), (.2, 38, 0)]
        limb(p, trunk, 3.9, 1.1, 18, tint=OLDBARK, power=.8)
        n = 7
        for i in range(n):
            a = i * math.tau / n + .22
            w = 1.55 if i % 2 else 1.95
            q = [polar(a, 1.6, 11.5), polar(a, 3.6, 8.4), polar(a + .06, 6.4, 5.2), polar(a + .02, 8.6, 1.4), polar(a - .05, 11.6 + (i % 3), -.9)]
            limb(p, q, w, .55, 11, tint=OLDBARK, power=.7)
            x, _, z = polar(a + .02, 8.4)
            p.solid((x, 2.0, z), (2.1, 5, 2.1))
            if not p.far:
                limb(p, [polar(a + .1, 7.6, 2.6), polar(a + .28, 9.6, .7), polar(a + .34, 12.4, -.5)], .55, .16, 7, tint=OLDBARK)
                moss_on(p, polar(a + .05, 6.6, 5.9), (1.1, .5, 1.1))
                p.crown([((*polar(a + .06, 6.1, 3.6),), (.7, 2.0, .7))], WILLOW, None, 2.2, .75, (0, 4, 0), [(.42, .56, .28)])
        blobs = []
        for i in range(8):
            a, r, y = i * 2.4, 5.5 + 2.6 * (i % 4), 27 + (i * 5) % 13
            tip = polar(a, r * 1.25, y + 3.5)
            limb(p, [polar(a, .8, y - 8), polar(a + .1, r * .5, y - 2.6), tip], .95, .22, 8, tint=OLDBARK)
            blobs.append(((tip[0], tip[1] + 1.6, tip[2]), (6.6 - .3 * i, 3.4, 6.4 - .3 * i)))
        blobs += [((0, 41.5, 0), (6.4, 4.4, 6.4)), ((2, 35, -2), (7.5, 3.4, 7.2)), ((-3, 31, 3), (6.6, 3.0, 6.8))]
        canopy(p, blobs, (0, 26, 0), LEAF)
        for i in range(4):
            a = i * 1.6 + .5
            lamp(p, *polar(a, 3.4, 7.3), 1.0)
        p.solid((0, 16, 0), (6.6, 18, 6.6))
        p.light((0, 5.2, 0), 1.5, 15)
    both("sylva_elder_arch", 1101, arched)

    def housed(p):
        """A stair winds up to a gallery and the home that grew there."""
        limb(p, [(0, -1, 0), (.1, 6, 0), (-.3, 14, .3), (.5, 24, 0), (0, 35, .2)], 4.3, .9, 18, tint=OLDBARK, power=.75)
        for i in range(8):
            a = i * math.tau / 8 + .3
            if 1.0 < a < 1.9:  # the foot of the stair
                continue
            limb(p, [polar(a, 3.0, 3.2), polar(a, 5.0, 1.0), polar(a + .12, 8.2 + i % 3, -.8)], 1.25, .3, 8, tint=OLDBARK)
        R, TOP, n = 6.1, 8.0, 9
        for i in range(n):  # nine short flights, one after another round the trunk
            a = math.pi / 2 + (i + .5) * math.radians(34)
            y = TOP * (i + .5) / n
            x, _, z = polar(a, R)
            yaw = -math.degrees(a)
            with p.at(x, y, z, yaw):
                L, up = 2 * R * math.tan(math.radians(17)) + .5, TOP / n
                slope = math.degrees(math.atan2(up, L - .5))
                with p.at(0, 0, 0, 0, -slope):
                    steps_ = 2 if p.far else 5
                    for j in range(steps_):
                        p.box((0, -.08, (j - (steps_ - 1) / 2) * -L / steps_), (2.5, .16, L / steps_ - .04), BOARDS, PLANK, along=0, vary=.08)
                    p.beam((1.2, .95, -L / 2), (1.2, .95, L / 2), .09, tint=OLD_OAK)
                    for s in (-.4, .4) if not p.far else ():
                        p.beam((1.2, 0, s * L), (1.2, .95, s * L), .08, tint=OLD_OAK)
                p.solid((0, -.12, 0), (2.6, .3, L + .25), -slope)
                if not p.far:
                    p.beam((-1.1, -1.8, 0), (1.0, -.2, 0), .16, tint=OLD_OAK)
        m = 8 if p.far else 16
        start = math.pi / 2 + n * math.radians(34)
        for i in range(m):  # the gallery
            a0, a1 = i * math.tau / m, (i + 1) * math.tau / m
            mid = (a0 + a1) / 2
            gone = (start - mid) % math.tau
            if gone < math.radians(82):  # where the stair comes up through it
                continue
            p.flat([polar(a0, 3.2, TOP), polar(a0, 9.6, TOP), polar(a1, 9.6, TOP), polar(a1, 3.2, TOP)], BOARDS, p.vary(PLANK, .1), (0, 1, 0))
            p.flat([polar(a0, 3.2, TOP - .3), polar(a1, 3.2, TOP - .3), polar(a1, 9.6, TOP - .3), polar(a0, 9.6, TOP - .3)], BOARDS, OLD_OAK, (0, -1, 0))
            p.beam(polar(a0, 9.5, TOP - .15), polar(a1, 9.5, TOP - .15), .36, tint=OLD_OAK)
            p.beam(polar(a0, 9.4, TOP + 1.0), polar(a1, 9.4, TOP + 1.0), .1, tint=OLD_OAK)
            if not p.far:
                p.beam(polar(a0, 9.4, TOP), polar(a0, 9.4, TOP + 1.05), .12, tint=OLD_OAK)
                if i % 2:
                    limb(p, [polar(mid, 3.6, TOP - 4.6), polar(mid, 6.0, TOP - 2.2), polar(mid, 9.0, TOP - .3)], .42, .16, 6, tint=OLDBARK)
        for i in range(12):
            a = (i + .5) * math.tau / 12
            if (start - a) % math.tau < math.radians(76):
                continue
            with p.at(*polar(a, 6.4, TOP - .14), -math.degrees(a)):
                p.solid((0, 0, 0), (6.6, .3, 5.2))
                p.solid((3.1, .7, 0), (.2, 1.2, 5.1))
        with p.at(*polar(-1.2, 5.6, TOP), math.degrees(1.2) + 90 + 180):
            pod(p, 2.0, 2.4, 2.2)
        blobs = []
        for i in range(7):
            a, r, y = i * 2.4 + 1, 6 + 2.4 * (i % 3), 22 + (i * 4) % 11
            tip = polar(a, r * 1.2, y + 3)
            limb(p, [polar(a, .8, y - 7), polar(a + .1, r * .5, y - 2), tip], .85, .2, 8, tint=OLDBARK)
            blobs.append(((tip[0], tip[1] + 1.4, tip[2]), (6.2, 3.2, 6.0)))
        blobs += [((0, 37, 0), (6, 4, 6)), ((-1, 30, 1), (7, 3.4, 7))]
        canopy(p, blobs, (0, 22, 0), GILT)
        for i in range(5):
            lamp(p, *polar(i * 1.25 + .4, 8.6, TOP - .3), .8)
        p.solid((0, 16, 0), (6.0, 34, 6.0))
        with p.at(0, 0, 0, 45):
            p.solid((0, 16, 0), (6.0, 34, 6.0))
        p.light((3.6, TOP + 2.2, 3.4), 1.2, 11)
        p.light((-5, 4.6, -5), 1.2, 12)
    both("sylva_elder_home", 1102, housed)

    def plain(p):
        limb(p, [(0, -1, 0), (.3, 7, .2), (-.4, 15, 0), (.3, 25, .3)], 2.3, .5, 14, tint=OLDBARK, power=.75)
        for i in range(6):
            a = i * math.tau / 6
            limb(p, [polar(a, 1.4, 3.0), polar(a, 2.8, .9), polar(a + .15, 5.4 + i % 2, -.7)], .85, .2, 7, tint=OLDBARK)
        blobs = []
        for i in range(6):
            a, r, y = i * 2.4 + .4, 4 + 1.6 * (i % 3), 15 + (i * 3) % 9
            tip = polar(a, r * 1.2, y + 2)
            limb(p, [polar(a, .5, y - 4), polar(a + .1, r * .5, y - 1), tip], .5, .14, 7, tint=OLDBARK)
            blobs.append(((tip[0], tip[1] + 1.2, tip[2]), (4.6, 2.6, 4.4)))
        blobs += [((0, 27, 0), (4.6, 3.2, 4.6)), ((1, 21, -1), (5.2, 2.6, 5.2))]
        canopy(p, blobs, (0, 15, 0), LEAF, 2.1, .62)
        if not p.far:
            moss_on(p, (.6, 1.8, 1.7), (1.2, .8, .7))
        p.solid((0, 8, 0), (3.6, 18, 3.6))
    both("sylva_elder", 1103, plain)


def pod(p, r, h, roof):
    """A round room of woven living wood under a cap of leaves, its door on +z."""
    n = 9 if p.far else 18
    p.lathe([(r * .86, -.25), (r * 1.0, h * .35), (r * 1.02, h * .7), (r * .84, h)], PLASTER, (.86, .8, .62), n, caps=False, grime=.35)
    k = 5 if p.far else 9
    for i in range(k):  # ribs, as if it had grown
        a = i * math.tau / k + .35
        if abs(math.atan2(math.sin(a - math.pi / 2), math.cos(a - math.pi / 2))) < .34:
            continue
        limb(p, [polar(a, r * 1.12, -.4), polar(a, r * 1.06, h * .4), polar(a + .1, r * 1.0, h * .85), polar(a + .2, r * .5, h + roof * .55)], .2, .09, 6, tint=OLDBARK)
    lap = 2 if p.far else 4
    for j in range(lap):  # leaves laid like tiles
        t0, t1 = j / lap, (j + 1.35) / lap
        r0, r1 = r * 1.5 * (1 - t0) + .1, max(r * 1.5 * (1 - t1), .02)
        y0, y1 = h * .86 + roof * t0, h * .86 + roof * min(t1, 1.06)
        m = 6 if p.far else 11
        for i in range(m):
            a = (i + .5 * (j % 2)) * math.tau / m
            half = math.pi / m * 1.25
            c = p.vary(LEAF[(i + j) % 4], .16)
            q = [polar(a, r0 * 1.12, y0 - .3), polar(a + half, r0, y0 + .05), polar(a + half * .7, r1, y1), polar(a - half * .7, r1, y1), polar(a - half, r0, y0 + .05)]
            mid = V(polar(a, 1, 1.3)).normalized()
            p.flat(q, GRASS, c, tuple(mid), smooth=False)
            p.flat(q[::-1], GRASS, OLD_OAK, tuple(-mid))
    p.lathe([(.16, h + roof * .8), (.1, h + roof * 1.2), (0, h + roof * 1.5)], BARK, OLDBARK, 6)
    with p.at(0, 0, r * .99):
        w = min(1.1, r * .5)
        p.flat([(-w / 2, 0, .06), (w / 2, 0, .06), (w / 2, 1.7, .06), (w * .3, 2.1, .06), (-w * .3, 2.1, .06), (-w / 2, 1.7, .06)], BOARDS, (.44, .56, .4), (0, 0, 1))
        limb(p, [(-w * .62, -.1, .04), (-w * .6, 1.6, .06), (0, 2.35, .1), (w * .6, 1.6, .06), (w * .62, -.1, .04)], .11, .11, 6, tint=OLDBARK)
    for a in (.35, math.pi - .35, -math.pi / 2):
        with p.at(*polar(a, r * 1.01, h * .55), 90 - math.degrees(a)):
            q = [(math.cos(i * math.tau / 9) * .42, math.sin(i * math.tau / 9) * .42, .05) for i in range(9)]
            p.flat(q, GLASS, GLOW, (0, 0, 1), kind=FIRE)
            if not p.far:
                limb(p, [(-.46, -.1, .05), (0, .48, .08), (.46, -.1, .05), (0, -.48, .08), (-.46, -.1, .05)], .06, .06, 5, tint=OLDBARK)


def homes():
    def one(name, seed, r, h, roof, second=False):
        def draw(p):
            pod(p, r, h, roof)
            p.solid((0, h / 2, 0), (r * 1.75, h, r * 1.75))
            if second:
                with p.at(-r * 1.55, 0, -.5, -25):
                    pod(p, r * .62, h * .8, roof * .7)
                    p.solid((0, h * .4, 0), (r * 1.1, h * .8, r * 1.1))
            if not p.far:
                for i in range(6):
                    a = i * 1.05 + .3
                    if abs(a - math.pi / 2) < .5:
                        continue
                    moss_on(p, polar(a, r * 1.12, .05), (.5, .3, .4))
                fronds(p, (r * .95, .0, r * .8), 9, 1.0, .3, (.42, .6, .28), .5, .8)
                lamp(p, r * .46, h * .92, r * 1.3, .3)
            p.light((r * .46, h * .6, r * 1.35), .9, 7)
        both(name, seed, draw)
    one("sylva_home_a", 1110, 2.7, 3.0, 3.0)
    one("sylva_home_b", 1111, 3.3, 3.3, 3.8, True)


def ways():
    def bridge(p):
        """Twelve metres of rope and plank from -z to +z, walked at y 0."""
        n = 6 if p.far else 26
        sag = lambda t: -.55 * math.sin(math.pi * t)  # noqa: E731
        for i in range(n):
            t = (i + .5) / n
            p.box((0, sag(t) - .06, -6 + 12 * t), (1.9, .09, 12 / n - .05), BOARDS, PLANK, along=0, vary=.14, jitter=.02)
        for s in (-1, 1):
            q = [(s * 1.0, sag(t) + 1.0 - .2 * math.sin(math.pi * t), -6 + 12 * t) for t in [i / 8 for i in range(9)]]
            p.tube(q, .05, WEAVE, (.8, .7, .5), 4)
            if not p.far:
                for i in range(1, 12):
                    t = i / 12
                    p.beam((s * 1.0, sag(t) + 1.0 - .2 * math.sin(math.pi * t), -6 + 12 * t), (s * .93, sag(t) - .05, -6 + 12 * t), .035, layer=WEAVE)
        for i in range(4):  # follows the sag
            t0, t1 = i / 4, (i + 1) / 4
            y0, y1 = sag(t0), sag(t1)
            p.solid((0, (y0 + y1) / 2 - .13, -6 + 12 * (t0 + t1) / 2), (2.0, .24, 3.2), -math.degrees(math.atan2(y1 - y0, 3)))
        for s in (-1, 1):
            p.solid((s * 1.05, .3, 0), (.12, 2.0, 12))
    both("sylva_bridge", 1120, bridge)

    def log(p):
        """A fallen giant laid over a river: walked along its flattened top, y 0."""
        n = 9 if p.far else 16
        p.tube([(0, -1.5, -10), (.2, -1.45, -4), (-.1, -1.5, 3), (0, -1.5, 10)], [1.75, 1.62, 1.55, 1.42], BARK, OLDBARK, n)
        for s, r in ((-1, 1.72), (1, 1.4)):
            q = [(math.cos(i * math.tau / 10) * r, -1.5 + math.sin(i * math.tau / 10) * r, s * 10.02) for i in range(10)]
            p.flat(q, BOARDS, (.86, .7, .48), (0, 0, s))
        for i in range(4 if p.far else 12):
            p.box((0, -.02, -10 + (i + .5) * 20 / (4 if p.far else 12)), (1.9, .1, 20 / (4 if p.far else 12) - .1), BOARDS, PLANK, along=0, vary=.12, jitter=.02)
        for i in range(3 if p.far else 8):
            moss_on(p, (p.R.choice((-1, 1)) * 1.25, -.62, p.R.uniform(-9, 9)), (.5, .35, 1.1))
        if not p.far:
            for z in (-7, -1.5, 5.5):
                fronds(p, (1.35, -.7, z), 7, .9, .3, (.42, .6, .28), .5, .8)
            for s in (-1, 1):
                for z in (-9, -3, 3, 9):
                    p.beam((s * .98, -.1, z), (s * .98, .95, z), .1, tint=OLD_OAK)
                p.tube([(s * .98, .9, -9), (s * .98, .72, -6), (s * .98, .9, -3), (s * .98, .72, 0), (s * .98, .9, 3), (s * .98, .72, 6), (s * .98, .9, 9)], .04, WEAVE, (.8, .7, .5), 4)
        p.solid((0, -1.0, 0), (2.4, 2.06, 20))
        for s in (-1, 1):  # the ropes hold whoever leans on them
            p.solid((s * 1.14, .45, 0), (.12, 1.1, 18.4))
    both("sylva_log", 1121, log)

    def arch(p):
        """One root over a road, sixteen metres from foot to foot."""
        q = [(-8.6, -1.2, .4), (-7.4, 3.6, 0), (-3.4, 7.2, -.4), (2.0, 7.8, 0), (6.4, 5.0, .4), (8.6, -1.2, 0)]
        limb(p, q, 1.35, .95, 12, tint=OLDBARK)
        limb(p, [(-9.4, -1, -1.4), (-6.4, 4.6, -.9), (-1, 8.0, .7), (4.6, 6.4, -.6), (9.6, -1, -1.2)], .6, .36, 8, tint=OLDBARK)
        for x, y in ((-4.6, 7.2), (-1, 8.7), (2.6, 8.6), (5.6, 6.8)):
            moss_on(p, (x, y, 0), (1.5, .45, 1.1))
        if not p.far:
            for i in range(9):
                x = -6 + i * 1.5
                p.crown([((x, 5.6 + 1.3 * math.cos(x * .3), .3), (.4, 1.4, .4))], WILLOW, None, 3, .6, (0, 6, 0), [(.42, .56, .28), (.5, .62, .3)])
        lamp(p, -2.2, 6.6, .2, 1.2)
        lamp(p, 1.8, 6.9, -.2, .8)
        p.solid((-8.1, 1.4, .2), (2.2, 5, 2.6))
        p.solid((8.1, 1.4, 0), (2.2, 5, 2.6))
        p.light((0, 4.6, 0), 1.1, 11)
    both("sylva_root_arch", 1122, arch)

    def post(p):
        limb(p, [(0, -.3, 0), (.1, 1.6, 0), (.05, 2.9, 0), (.5, 3.5, 0), (.95, 3.3, 0)], .13, .05, 7, tint=OLDBARK)
        lamp(p, .95, 3.3, 0, .35)
        if not p.far:
            fronds(p, (0, 0, 0), 6, .6, .22, (.42, .6, .28), .5, .8)
        p.light((.95, 2.7, 0), 1.0, 9)
        p.solid((0, 1.2, 0), (.3, 2.6, .3))
    both("sylva_lamp", 1123, post, end=170)


def rocks():
    def spire(name, seed, h, r):
        def draw(p):
            y, x, z = -4., 0., 0.
            n = int(h / 5.2) + 1
            for i in range(n):
                t = i / n
                e = r * (1 - t * .62) * p.R.uniform(.86, 1.1)
                p.rock((x, y + 3.4, z), (e, 4.7, e * p.R.uniform(.84, 1.08)), ROCK, (.74, .78, .7), 7 if p.far else 11, 4 if p.far else 7, .2, False, grime=.55)
                if i % 2 or i == n - 1:
                    moss_on(p, (x + e * .3, y + 6.4, z + e * .2), (e * .66, .9, e * .6))
                x += p.R.uniform(-.8, .8)
                z += p.R.uniform(-.8, .8)
                y += (h + 2) / n
            canopy(p, [((x, y + 4.6, z), (3.0, 1.9, 2.8)), ((x + r * .5, y - h * .25, z + r * .3), (1.9, 1.2, 1.8))], (x, y + 2, z), LEAF, 1.3, .9)
            limb(p, [(x, y + .5, z), (x + .4, y + 3.0, z), (x, y + 4.6, z)], .34, .1, 6, tint=OLDBARK)
            p.solid((0, h * .4, 0), (r * 1.5, h, r * 1.5))
        both(name, seed, draw)
    spire("sylva_spire_a", 1130, 34, 6.2)
    spire("sylva_spire_b", 1131, 21, 4.8)


def undergrowth():
    def fern(p):
        p.lathe([(.3, -.3), (.2, .2), (0, .5)], BARK, OLDBARK, 6)
        fronds(p, (0, 0, 0), 7 if p.far else 15, 2.5, .75, (.4, .58, .26), .75, 1.0)
        fronds(p, (0, .1, 0), 0 if p.far else 6, 1.7, .55, (.52, .68, .3), .3, 1.7)
    both("sylva_fern", 1140, fern, end=110)

    def table(p):
        """What is left of a road that was asked to leave: flags lifted by roots."""
        for i in range(4 if p.far else 13):
            x, z = p.R.uniform(-2.6, 2.6), p.R.uniform(-3.4, 3.4)
            with p.at(x, .04 + p.R.uniform(0, .22), z, p.R.uniform(0, 90), p.R.uniform(-16, 16), p.R.uniform(-16, 16)):
                p.box((0, 0, 0), (p.R.uniform(.8, 1.4), .2, p.R.uniform(.7, 1.2)), FLAG, LICHEN, jitter=.05, grime=.6)
        for i in range(2 if p.far else 5):
            a = i * 1.3
            limb(p, [polar(a, 3.4, -.3), polar(a + .5, 1.8, .34), polar(a + 1.4, 1.5, .2), polar(a + 2.0, 3.2, -.3)], .24, .1, 6, tint=OLDBARK)
    both("sylva_lifted_road", 1141, table, end=150)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for make in (elders, homes, ways, rocks, undergrowth):
        make()
    export("sylvaris", os.path.join(WORK, "sylvaris"))
