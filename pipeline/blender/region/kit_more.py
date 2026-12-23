"""Golden Horizon, second pass: the working and lived-in structures between the
buildings of each new district, and more to find in the wilds.

Every piece carries its own footing below y=0, so sloping ground never shows
daylight under it. None of them has a door that promises a room it lacks.
"""
from kit_wild import *  # noqa: F403

OLD = (.62, .64, .58)
MOSS_ = (.46, .6, .32)


def post(p, x, z, h, w=.2, tint=OLD_OAK, foot=.5):
    p.beam((x, -foot, z), (x, h, z), w, tint=tint, grime=.25)
    p.solid((x, h / 2, z), (w + .06, h, w + .06))


def moss(p, pts, s=.4):
    for q in pts:
        p.rock(q, (s * p.R.uniform(.6, 1.3), s * .35, s * p.R.uniform(.6, 1.3)), GRASS, p.vary(MOSS_, .2), 6, 3, .35)


def rubble(p, r, n):
    for _ in range(n // 3 if p.far else n):
        a, d = p.R.uniform(0, math.tau), r * math.sqrt(p.R.random())
        s = p.R.uniform(.2, .6)
        with p.at(math.sin(a) * d, s * .22, math.cos(a) * d, p.R.uniform(0, 90), p.R.uniform(-20, 20)):
            p.box((0, 0, 0), (s * 1.6, s, s * 1.1), ASHLAR, OLD, jitter=.05, grime=.5)


def crag_column(p, x, z, h, r):
    """One weathered pillar: ledges, a waist, a leaning broken top; moss only where it is flat."""
    seg, m = (7, 6) if p.far else (11, 14)
    f, g = p.R.uniform(0, 6), p.R.uniform(0, 6)

    def pt(i, k):
        a, t = i * math.tau / seg, k / m
        ledge = .12 * (1 if (k + int(f)) % 4 in (0, 1) else -.4)
        q = r * (1.18 - .62 * t ** .8 + ledge * (1 - t * .4)) * (1 + .17 * math.sin(a * 2 + f + t * 2.6) + .09 * math.sin(a * 5 + g + t * 7))
        lean = 1 - .2 * t
        return V((x * lean + math.sin(a) * q, -.6 + (h + .6) * t + (.35 * math.sin(a * 2 + g) if k == m else 0), z * lean + math.cos(a) * q))
    for k in range(m):
        tone = p.vary((.7, .64, .56) if (k + int(f)) % 4 < 2 else (.58, .54, .5), .05)
        for i in range(seg):
            P = [pt(i, k), pt(i + 1, k), pt(i + 1, k + 1), pt(i, k + 1)]
            a = (i + .5) * math.tau / seg
            p.flat(P, ROCK, tone, (math.sin(a), .1, math.cos(a)), grime=.3)
    top_ = [pt(i, m) for i in range(seg)]
    mid = sum(top_, V()) / seg + V((0, .25, 0))
    for i in range(seg):
        p.flat([top_[i], top_[(i + 1) % seg], mid], GRASS if i % 3 else ROCK, MOSS_ if i % 3 else (.66, .62, .56), (0, 1, 0))


def slab(p, w, d, h=.12, layer=FLAG, tint=PLAIN, z=0):
    """A paved base: top at h, sides well down into the ground."""
    p.box((0, h / 2 - .3, z), (w, h + .6, d), layer, tint, along=0, vary=.02, grime=.2)
    p.solid((0, h / 2 - .1, z), (w, h + .2, d))


# --- Golden Waterfront ----------------------------------------------------------------------

def waterfront_more():
    def crane(p):  # treadwheel crane, jib over the water towards +z
        slab(p, 4.2, 5.0, .18)
        for x in (-1.5, 1.5):
            for z in (-1.8, 1.2):
                p.beam((x, 0, z), (x * .55, 5.6, z * .5 - .1), .3, tint=OLD_OAK)
                p.solid((x * .8, 2.4, z * .8), (.5, 4.8, .5))
            p.beam((x, .5, -1.8), (x * .7, 4.0, .6), .18, tint=DARK_OAK)
            p.beam((x, .4, -1.9), (x, .4, 1.3), .26, tint=OLD_OAK)
        p.box((0, 5.65, -.25), (2.2, .3, 2.4), TIMBER, OLD_OAK)
        n = 8 if p.far else 16
        for s in (-.5, .5):  # the wheel a hauler walks in
            p.tube([(s, 2.5 + math.cos(i * math.tau / n) * 1.7, -.4 + math.sin(i * math.tau / n) * 1.7) for i in range(n + 1)], .09, TIMBER, OLD_OAK, 5)
            for i in range(4):
                a = i * math.pi / 4
                p.beam((s, 2.5 - math.cos(a) * 1.7, -.4 - math.sin(a) * 1.7), (s, 2.5 + math.cos(a) * 1.7, -.4 + math.sin(a) * 1.7), .09, tint=OLD_OAK)
        for i in range(0 if p.far else 28):
            a = i * math.tau / 28
            with p.at(0, 2.5 + math.cos(a) * 1.66, -.4 + math.sin(a) * 1.66, 0, math.degrees(a)):
                p.box((0, 0, 0), (1.05, .05, .24), TIMBER, PALE_OAK, along=0)
        p.beam((-1.6, 2.5, -.4), (1.6, 2.5, -.4), .2, tint=IRON, layer=METAL)
        p.solid((0, 1.6, -.4), (1.2, 3.2, 3.4))
        p.beam((0, 5.4, -1.6), (0, 8.6, 5.4), .34, tint=OLD_OAK)
        p.beam((0, 5.7, 1.0), (0, 7.1, 2.0), .2, tint=DARK_OAK)
        for s in (-.3, .3):
            p.beam((s, 5.7, -1.4), (s * .3, 8.5, 5.2), .05, layer=WEAVE)
        p.lathe([(.26, -.08), (.3, 0), (.26, .08)], METAL, BRONZE, 10, (0, 8.45, 5.3))
        p.beam((0, 8.4, 5.4), (0, 3.2, 5.4), .045, layer=WEAVE)
        for i in range(4):  # a net of barrels
            a = i * math.tau / 4
            p.beam((0, 3.2, 5.4), (math.cos(a) * .6, 2.3, 5.4 + math.sin(a) * .6), .035, layer=WEAVE)
        for i in range(1 if p.far else 3):
            barrel(p, -.35 + .35 * i, 5.3 + .3 * (i % 2), .8, 1.65)
        lantern(p, 1.2, 4.6, 1.0, True)
        p.light((1.2, 4.3, 1.0), .9, 8)
        p.spot("work_counter", (2.2, .18, .2), -90)
    pair("harbor_crane", 701, crane)

    def light(p):  # harbor light, stone and white
        p.lathe([(3.3, -.6), (3.3, .5), (3.0, .55), (3.0, .8)], ASHLAR, PLAIN, 12 if p.far else 20, grime=.5)
        s = 10 if p.far else 18
        rows = [(2.35, .8), (2.2, 3.2), (2.0, 5.6), (1.84, 8.0), (1.72, 10.2)]
        for i, (a, b) in enumerate(zip(rows, rows[1:])):
            p.lathe([a, b], STONE if i == 0 else PLASTER, PLAIN if i == 0 else (WHITEWASH if i % 2 else TEAL), s, caps=False, vary=.02, grime=.15)
        p.lathe([(1.72, 10.0), (2.5, 10.5), (2.5, 10.7), (0, 10.71)], ASHLAR, PALE, s)
        for i in range(8 if p.far else 14):
            a = i * math.tau / (8 if p.far else 14)
            p.beam((math.sin(a) * 2.38, 10.7, math.cos(a) * 2.38), (math.sin(a) * 2.38, 11.6, math.cos(a) * 2.38), .06, layer=METAL, tint=IRON)
        p.tube([(math.sin(i * math.tau / s) * 2.38, 11.6, math.cos(i * math.tau / s) * 2.38) for i in range(s + 1)], .05, METAL, IRON, 5)
        p.lathe([(1.25, 10.7), (1.25, 11.3)], ASHLAR, PALE, 8, caps=False)
        p.lathe([(1.15, 11.3), (1.15, 13.0)], GLASS, (.95, .8, .5), 8, kind=LIT, caps=False, smooth=False)
        for i in range(8):
            a = (i + .5) * math.tau / 8 + math.pi / 8
            p.beam((math.sin(a) * 1.17, 11.3, math.cos(a) * 1.17), (math.sin(a) * 1.17, 13.0, math.cos(a) * 1.17), .08, layer=METAL, tint=IRON)
        p.lathe([(1.6, 12.95), (1.5, 13.15), (.9, 13.9), (.2, 14.4), (.1, 14.9), (0, 15.4)], GLAZED, SLATE, 12, caps=False)
        with p.at(0, .8, 0):  # the keeper's room at the foot of the stair
            if not p.far:
                p.cut(-.9, .9, .02, FLOOR + 2.3, .8, 3.2)
            deep_door(p, 1.5, 2.3, 1.5, 2.42, ASHLAR, PALE, RED)
            shell_solids(p, 4.4, 4.4, 3.1, {"f": [(0, 1.5, FLOOR + 2.3)]}, .7)
        for y, a in ((4.2, 0), (7.0, 180), (4.2, 180), (7.0, 0)):
            with p.at(0, 0, 0, a):
                with p.at(0, 0, 2.12 - (y - 4.2) * .1):
                    win(p, 0, y, .6, .9)
        with p.at(0, 0, 4.3):
            stairs(p, 1.9, .81, 1.4, ASHLAR, PLAIN)
        p.light((0, 12.2, 0), 2.6, 26)
        p.solid((0, .1, 0), (5.2, 1.4, 5.8))
        p.solid((0, 7.6, 0), (4.0, 7, 4.0))
    pair("harbor_light", 702, light)
    q = Piece("harbor_light__in", 1202)
    hole = {"f": [(0, 1.5, FLOOR, FLOOR + 2.3, "door")]}
    with q.at(0, .8, 0):
        room(q, 3.0, 3.0, 3.0, hole, wall_layer=STONE, wall_tint=PLAIN)
    SHELLS["harbor_light"] = dict(X=1.5, Z=1.5, h=3.0, holes=hole, at=(0, .8, 0), hearth=None, fine=False)

    def hull_(p):  # a boat being planked on the slip
        for i in range(5):
            z = -3.6 + i * 1.8
            p.box((0, .12, z), (3.4, .7, .34), TIMBER, OLD_OAK, along=0, grime=.4)
            for s in (-1, 1):
                p.beam((s * 1.6, -.3, z), (s * 1.2, 1.5, z), .16, tint=DARK_OAK)
        H = lambda t: 1.35 * math.sin(math.pi * min(1, (t * .92 + .06))) ** .55  # half width along the keel
        S = lambda t, k: (H(t) * math.sin(k * math.pi / 2) ** .8, .55 + 1.5 * (1 - math.cos(k * math.pi / 2)) + .7 * abs(t - .5) ** 2 * 2 * k, -4.4 + 8.8 * t)
        p.beam((0, .5, -4.4), (0, .5, 4.4), .2, .26, tint=OLD_OAK)
        p.beam((0, .5, 4.3), (0, 2.8, 5.0), .2, tint=OLD_OAK)
        p.beam((0, .5, -4.3), (0, 2.6, -4.7), .2, tint=OLD_OAK)
        m, q = (6, 4) if p.far else (14, 7)
        for s in (-1, 1):
            for i in range(m):  # ribs
                t = (i + .5) / m
                pts = [(s * S(t, k / 6)[0], *S(t, k / 6)[1:]) for k in range(7)]
                p.tube(pts, .07, TIMBER, PALE_OAK, 4)
            for j in range(q):  # planks, the upper strakes still missing
                if j > q * .62:
                    continue
                for i in range(m):
                    if j >= q * .45 and i > m * .6:
                        continue
                    a, b, c, d = S(i / m, j / q), S((i + 1) / m, j / q), S((i + 1) / m, (j + .94) / q), S(i / m, (j + .94) / q)
                    P = [(s * v[0] * 1.05, v[1] - .02, v[2]) for v in (a, b, c, d)]
                    p.flat(P, BOARDS, p.vary(PLANK, .12), (s, -.3, 0), grime=.1)
                    p.flat([(x * .97, y, z) for x, y, z in P], BOARDS, p.vary(PLANK, .12), (-s, .3, 0))
        for i in range(0 if p.far else 8):
            p.box((2.6, .1 + .07 * (i // 4), -1 + (i % 4) * .28), (.2, .06, 4.4), TIMBER, PALE_OAK, along=2)
        if not p.far:
            for i in range(26):
                p.box((p.R.uniform(-2.6, 2.6), .03, p.R.uniform(-4, 4)), (.16, .02, .05), TIMBER, PALE_OAK, jitter=.02)
            barrel(p, -2.7, 2.4, .9)
        p.solid((0, 1.0, 0), (2.8, 2.4, 9))
        p.spot("work_hammer", (-2.2, 0, .4), 90)
    pair("slip_hull", 703, hull_)

    def boats_(p):  # upturned skiffs on trestles
        for x, c in ((-1.3, TEAL), (1.3, (.7, .3, .2))):
            for z in (-1.1, 1.1):
                p.box((x, .35, z), (1.8, .12, .14), TIMBER, OLD_OAK, along=0)
                for s in (-.7, .7):
                    p.beam((x + s, -.3, z), (x + s, .36, z), .12, tint=DARK_OAK)
            n = 5 if p.far else 9
            for i in range(n):
                t0, t1 = i / n, (i + 1) / n
                w = lambda t: .78 * math.sin(math.pi * (t * .94 + .03)) ** .6
                for k in range(6):
                    a0, a1 = k * math.pi / 6, (k + 1) * math.pi / 6
                    P = [(x + math.cos(a) * w(t), .42 + math.sin(a) * w(t) * .82, -2.2 + 4.4 * t) for a, t in ((a0, t0), (a1, t0), (a1, t1), (a0, t1))]
                    p.flat(P, BOARDS, c if k in (0, 5) else p.vary(PLANK, .1), (math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2), 0))
            p.box((x, 1.07, 0), (.08, .12, 4.0), TIMBER, OLD_OAK)
            for s in (-.2, .1):
                p.beam((x + s, .1, 2.7), (x + s * 2, .16, -1.0), .07, tint=PALE_OAK)
        p.solid((0, .6, 0), (4.4, 1.3, 4.4))
    pair("skiff_rack", 704, boats_)

    def wash(p):  # public wash house: open on all sides
        slab(p, 8.4, 5.4, .16)
        for x in (-3.8, 0, 3.8):
            for z in (-2.3, 2.3):
                post(p, x, z, 2.9, .24)
                for s in (-1, 1):
                    if abs(x + s) < 4.4:
                        p.beam((x, 2.2, z), (x + s * .7, 2.85, z), .12)
        for z in (-2.3, 2.3):
            p.box((0, 2.95, z), (8.2, .24, .24), TIMBER, OLD_OAK, along=0)
        for x in (-3.8, 0, 3.8):
            p.box((x, 2.95, 0), (.2, .2, 4.8), TIMBER, OLD_OAK)
        with p.at(0, 0, 0, 90):
            pitched(p, 4.8, 8.0, 3.05, 1.7, layer=CLAY, moss=.25)
            gable(p, 4.8, 8.0, 3.05, 1.7, BOARDS, (.5, .6, .56), frame=False)
        for x in (-1.75, 1.75):  # two long basins
            for dx, dz, w, d in ((0, -.75, 3.2, .2), (0, .75, 3.2, .2), (-1.5, 0, .2, 1.5), (1.5, 0, .2, 1.5)):
                p.box((x + dx, .5, dz), (w, .72, d), ASHLAR, PLAIN, along=0, grime=.35)
            p.flat([(x - 1.45, .72, -.68), (x + 1.45, .72, -.68), (x + 1.45, .72, .68), (x - 1.45, .72, .68)], METAL, (.26, .48, .5), (0, 1, 0))
            p.solid((x, .5, 0), (3.2, .9, 1.7))
            for s in (-1, 1):
                p.spot("work_counter", (x, .16, s * 1.35), 90 + 90 * s)
        p.lathe([(.22, .1), (.18, 1.3), (.26, 1.4), (0, 1.6)], CARVED, PALE, 8)
        for k in range(0 if p.far else 9):
            c = p.R.choice([CREAM, TEAL, RED, OCHRE, WHITEWASH])
            x = -3.4 + k * .85
            p.flat([(x - .3, 1.5, -2.2), (x + .3, 1.5, -2.2), (x + .3, 2.5, -2.2), (x - .3, 2.5, -2.2)], CLOTH, c, (0, 0, 1), kind=SWING)
            p.flat([(x - .3, 1.5, -2.21), (x + .3, 1.5, -2.21), (x + .3, 2.5, -2.21), (x - .3, 2.5, -2.21)], CLOTH, c, (0, 0, -1), kind=SWING)
        p.beam((-3.8, 2.52, -2.2), (3.8, 2.52, -2.2), .03, layer=WEAVE)
        lamp_hang(p, 0, 0, 2.9, .4)
    pair("wash_house", 705, wash)


# --- Artisan Quarter ---------------------------------------------------------------------------

def quarter_more():
    def gate(p):  # painted timber gate over the road, 6.4 m clear
        for s in (-1, 1):
            p.box((s * 3.9, .5, 0), (1.3, 2.0, 1.3), STONE, PLAIN, along=0, grime=.5)
            p.box((s * 3.9, 1.55, 0), (1.46, .16, 1.46), ASHLAR, PALE, along=0)
            for z in (-.32, .32):
                p.beam((s * 3.9, 1.6, z), (s * 3.9, 5.2, z), .28, tint=OLD_OAK)
            p.beam((s * 3.9, 3.7, 0), (s * 2.5, 5.0, 0), .2, tint=DARK_OAK)
            p.solid((s * 3.9, 2.6, 0), (1.3, 5.2, 1.3))
            lantern(p, s * 3.0, 4.2, .1, True)
            p.light((s * 3.0, 4.0, .1), 1.0, 9)
            banner_wall(p, s * 3.9, 4.9, .52, .8, 2.4, TEAL if s < 0 else (.5, .2, .24))
        p.box((0, 5.3, 0), (9.6, .36, .9), TIMBER, OLD_OAK, along=0)
        p.box((0, 5.85, 0), (5.6, .8, .16), BOARDS, (.2, .34, .36), along=0)
        for i, x in enumerate((-2.0, -1.0, 0, 1.0, 2.0)):  # the trades: hammer, saw, thread, flask, bell
            p.lathe([(.3, -.05), (.3, .05)], GOLD, PLAIN, 10, (x, 5.85, .1)) if p.far else None
            if not p.far:
                with p.at(x, 5.85, .12, 0, 90):
                    p.lathe([(.34, -.03), (.34, .03)], GOLD, PLAIN, 14)
                p.box((x, 5.85, .17), (.34, .1, .05) if i % 2 else (.1, .4, .05), METAL, IRON)
        with p.at(0, 0, 0, 90):
            pitched(p, 2.0, 9.4, 6.3, .9, layer=GLAZED, tint=(.34, .56, .56), moss=.1, eave=.4)
            p.box((0, 6.3, 0), (1.9, .14, 9.2), TIMBER, OLD_OAK)
    pair("quarter_gate", 711, gate)

    def dye(p):  # dyer's yard: vats and long lines of cloth
        slab(p, 9.0, 6.4, .08, FLAG)
        cs = [(.16, .34, .56), (.7, .2, .16), (.84, .62, .16)]
        for i, c in enumerate(cs):
            x = -3.0 + i * 1.7
            p.lathe([(.7, -.1), (.76, .3), (.7, .95), (.62, .95), (.62, .7)], TIMBER, OLD_OAK, 8 if p.far else 14, (x, .08, 2.0), caps=False)
            p.lathe([(.63, .8), (0, .8)], METAL, c, 12, (x, .08, 2.0), caps=False)
            for y in (.2, .72):
                p.lathe([(.775, y - .03), (.775, y + .03)], METAL, IRON, 14, (x, .08, 2.0), caps=False)
            p.solid((x, .5, 2.0), (1.3, 1.1, 1.3))
            p.beam((x + .3, .5, 2.0), (x + .7, 1.9, 1.6), .05, tint=PALE_OAK)
        p.spot("work_counter", (-1.3, .08, .9), 0)
        for k, z in enumerate((-2.4, -.8)):
            for x in (-4.0, 0, 4.0):
                post(p, x, z, 3.5, .16)
            p.beam((-4.2, 3.42, z), (4.2, 3.42, z), .11)
            for i in range(6):
                c = cs[(i + k) % 3] if (i * 7 + k) % 4 else CREAM
                x, w, n = -3.45 + i * 1.35, 1.15, 1 if p.far else 5
                for j in range(n):
                    y0, y1 = 3.4 - 2.5 * j / n, 3.4 - 2.5 * (j + 1) / n
                    b = lambda y: z + .1 * math.sin(y * 3 + i)
                    t = p.vary(c, .08)
                    for o in (1, -1):
                        p.flat([(x - w / 2, y1, b(y1)), (x + w / 2, y1, b(y1)), (x + w / 2, y0, b(y0)), (x - w / 2, y0, b(y0))], CLOTH, t, (0, 0, o), kind=SWING if j else 0)
        for i in range(0 if p.far else 3):
            sack(p, 3.3 + .4 * (i % 2), 1.7 + i * .5, .08, 40 * i)
        for i, c in enumerate(cs):
            if not p.far:
                p.lathe([(.2, 0), (.26, .2), (.2, .34)], CLAY, PLAIN, 10, (3.4, .08, .3 + i * .5), caps=False)
                p.lathe([(.2, .3), (0, .36)], SOIL, c, 10, (3.4, .08, .3 + i * .5), caps=False)
    pair("dye_yard", 712, dye)

    def kiln(p):  # potter's bottle kiln with drying boards
        s = 10 if p.far else 20
        p.lathe([(2.1, -.6), (2.1, .3), (1.95, .34)], STONE, PLAIN, s, caps=False, grime=.5)
        p.lathe([(1.95, .3), (1.9, 1.6), (1.5, 2.7), (.9, 3.6), (.6, 4.5), (.66, 4.6), (.5, 4.6)], BRICK, PLAIN, s, caps=False, grime=.2)
        for y, r in ((1.0, 1.98), (2.2, 1.76)):
            p.lathe([(r, y - .05), (r, y + .05)], METAL, IRON, s, caps=False)
        with p.at(0, 0, 1.86):
            p.box((0, .85, .06), (1.3, 1.4, .3), BRICK, (.7, .6, .56), along=0)
            p.flat([(-.36, .4, .23), (.36, .4, .23), (.36, 1.2, .23), (-.36, 1.2, .23)], ROCK, (1, .46, .14), (0, 0, 1), kind=FIRE)
        p.light((0, .9, 2.6), 1.5, 7, "fire")
        p.smoke((0, 4.8, 0))
        p.solid((0, 1.6, 0), (3.4, 3.4, 3.4))
        for x in (-3.6,):
            for z in (-1.2, 1.2):
                post(p, x, z, 1.9, .12)
                post(p, x + .7, z, 1.9, .12)
            for y in (.5, 1.1, 1.7):
                p.box((x + .35, y, 0), (.8, .05, 2.8), TIMBER, OLD_OAK)
                for i in range(0 if p.far else 6):
                    k = p.R.uniform(.7, 1.1)
                    p.lathe([(.08 * k, 0), (.17 * k, .12 * k), (.14 * k, .28 * k), (.09 * k, .33 * k), (.12 * k, .38 * k)], CLAY, p.vary(p.R.choice([PLAIN, (.7, .52, .4), (.4, .6, .6)]), .1), 9, (x + .35, y + .03, -1.15 + i * .46), caps=False)
            p.solid((x + .35, 1, 0), (.9, 2, 2.8))
        logs(p, 2.9, .4, 1.6, 4, 90)
        p.spot("work_counter", (-1.4, 0, 2.6), 160)
    pair("bottle_kiln", 713, kiln)

    def lumber(p):  # carpenter's timber store and sawing trestle
        for x in (-2.6, 2.6):
            for z in (-1.0, 1.0):
                post(p, x, z, 2.9 if z > 0 else 2.4, .2)
        with p.at(0, 2.72, 0, 0, -10):
            p.box((0, 0, 0), (6.2, .1, 3.0), BOARDS, (.5, .44, .38), along=0)
        for lv in range(3):
            y = .35 + lv * .75
            for x in (-2.6, 0, 2.6):
                p.beam((x, y - .1, -1.1), (x, y - .1, 1.1), .12)
            for i in range(3 if p.far else 7):
                w = 1.9 / (3 if p.far else 7)
                p.box((p.R.uniform(-.2, .2), y + .06, -.9 + (i + .5) * w), (5.4, .16, w * .9), TIMBER, p.vary(PALE_OAK, .15), along=0)
        p.solid((0, 1.2, 0), (5.6, 2.4, 2.2))
        for x in (-.8, .8):
            for s in (-1, 1):
                p.beam((x, -.2, 2.6 + s * .4), (x, .9, 2.6 - s * .2), .09)
        with p.at(0, 1.0, 2.6, 0, 90, 90):
            p.lathe([(.2, -1.9), (.18, 1.9)], BARK, PLAIN, 9, smooth=False)
        p.solid((0, .6, 2.6), (3.4, 1.2, .7))
        p.spot("work_counter", (0, 0, 3.5), 180)
        for i in range(0 if p.far else 24):
            p.box((p.R.uniform(-1.6, 1.6), .03, 2.6 + p.R.uniform(-.7, .7)), (.15, .02, .05), TIMBER, PALE_OAK, jitter=.02)
    pair("timber_store", 714, lumber)

    def stage(p):  # low round stage for players and speakers
        s = 12 if p.far else 24
        p.lathe([(3.4, -.5), (3.4, .1), (3.1, .1), (3.1, .34), (2.8, .34), (2.8, .56), (0, .57)], FLAG, PLAIN, s, vary=.02, grime=.2)
        p.lathe([(2.82, .5), (2.86, .56), (2.78, .6)], GOLD, PLAIN, s, caps=False)
        for i in range(6):
            a = i * math.tau / 6 + .5
            if abs(math.sin(a / 2)) < .1:
                continue
            x, z = math.sin(a) * 2.5, math.cos(a) * 2.5
            p.beam((x, .5, z), (x, 3.7, z), .16, tint=OLD_OAK)
            p.solid((x, 2, z), (.24, 3, .24))
            if not p.far:
                lantern(p, x * .92, 3.2, z * .92, True)
        hip_roof(p, 2.7, 3.7, 1.7, 6, SHINGLE, (.36, .54, .56), .5)
        p.lathe([(2.6, 3.55), (2.7, 3.75)], TIMBER, OLD_OAK, 6, caps=False)
        for i in range(0 if p.far else 3):
            stool(p, -1 + i, -1.2, .46, .18, OLD_OAK, .57)
        p.light((0, 3.0, 0), 1.3, 9)
        p.solid((0, .1, 0), (6.0, .9, 4.4))
        p.solid((0, .1, 0), (4.4, .9, 6.0))
        for a in range(0, 360, 45):  # easy to step up from every side
            with p.at(0, 0, 0, a):
                p.solid((0, .22, 3.3), (2.4, .12, 1.3), 24)
    pair("round_stage", 715, stage)

    def board(p):  # notices under a little roof
        for x in (-1.1, 1.1):
            post(p, x, 0, 2.5, .18)
        p.box((0, 1.5, 0), (2.1, 1.3, .1), BOARDS, PLANK, along=0)
        for i in range(0 if p.far else 9):
            with p.at(-.8 + (i % 5) * .4, 1.75 - (i // 5) * .55 + p.R.uniform(-.06, .06), .065, 0, 0, p.R.uniform(-8, 8)):
                p.box((0, 0, 0), (.28, .38, .012), CLOTH, p.vary(CREAM, .1))
        with p.at(0, 0, 0, 90):
            pitched(p, .9, 2.8, 2.35, .4, layer=SHINGLE, moss=.4, eave=.2, verge=.1)
        p.solid((0, 1.2, 0), (2.4, 2.4, .3))
        p.spot("look", (0, 0, 1.2), 180)
    pair("notice_board", 716, board)


# --- Upper Bellhaven -----------------------------------------------------------------------------

def upper_more():
    WATER_ = (.24, .5, .54)

    def sphere(p):  # great brass armillary: rings for sun, moon and seasons
        s = 12 if p.far else 24
        p.lathe([(2.5, -.6), (2.5, .2), (2.2, .2), (2.2, .4), (1.8, .4), (1.8, .6), (0, .61)], ASHLAR, PALE, s, vary=.02)
        p.lathe([(.9, .6), (.7, .9), (.46, 1.5), (.6, 1.9), (.86, 2.0), (0, 2.02)], CARVED, IVORY, s)
        n = 20 if p.far else 48
        for r, t, yaw, tilt in ((1.95, .075, 0, 0), (1.86, .06, 90, 0), (1.76, .09, 0, 90), (1.7, .05, 20, 66), (1.55, .045, 0, 48)):
            with p.at(0, 4.0, 0, yaw, tilt):
                p.tube([(math.cos(i * math.tau / n) * r, math.sin(i * math.tau / n) * r, 0) for i in range(n + 1)], t, GOLD, PLAIN, 5)
        with p.at(0, 4.0, 0, 0, 0, 23):
            p.beam((0, -2.15, 0), (0, 2.15, 0), .07, layer=GOLD, tint=PLAIN)
            p.rock((0, 0, 0), (.42, .42, .42), GLAZED, (.36, .56, .74), 14, 9, 0, False, smooth=True)
        for i in range(4):
            a = i * math.pi / 2 + .78
            p.tube([(math.sin(a) * .7, 2.0, math.cos(a) * .7), (math.sin(a) * 1.5, 2.3, math.cos(a) * 1.5), (math.sin(a) * 1.85, 3.1, math.cos(a) * 1.85), (math.sin(a) * 1.78, 4.0, math.cos(a) * 1.78)], .08, GOLD, PLAIN, 6)
        p.solid((0, 1.0, 0), (3.6, 2.2, 3.6))
        p.solid((0, 3.8, 0), (2.8, 4, 2.8))
        p.spot("look", (0, 0, 3.4), 180)
    pair("armillary", 721, sphere)

    def glass(p):  # glasshouse: planted beds either side of a paved aisle
        w, d, h = 9.0, 6.0, 2.8
        gap = {"f": [(0, HOME_W, FLOOR + 2.4)]}
        for k, (x, z, yaw, W) in sides(w, d).items():
            with p.at(x, 0, z, yaw):
                for a, b in spans(W, [(g[0], g[1]) for g in gap.get(k, [])]):
                    p.box(((a + b) / 2, .15, -.12), (b - a, 1.3, .24), ASHLAR, PALE, along=0, vary=.02)
                    p.solid(((a + b) / 2, 1.5, -.12), (b - a, 3.4, .24))
        p.box((0, -.2, 0), (w - .4, .2 + FLOOR * 2, d - .4), FLAG, PALE, along=0)
        p.flat([(-w / 2, FLOOR, -d / 2), (w / 2, FLOOR, -d / 2), (w / 2, FLOOR, d / 2), (-w / 2, FLOOR, d / 2)], FLAG, PALE)
        beds = [(0, -2.05, w - .7, 1.4), (-2.75, 2.05, 3.1, 1.4), (2.75, 2.05, 3.1, 1.4)]
        for x, z, a, b in beds:
            p.box((x, .3, z), (a, .5, b), ASHLAR, IVORY, along=0, vary=.02, skip="t")
            p.flat([(x - a / 2, .5, z - b / 2), (x + a / 2, .5, z - b / 2), (x + a / 2, .5, z + b / 2), (x - a / 2, .5, z + b / 2)], SOIL, PLAIN)
            p.solid((x, .8, z), (a, 1.6, b))
        p.solid((0, FLOOR / 2 - .2, 0), (w, FLOOR + .4, d))
        p.solid((0, FLOOR / 2 - .1, d / 2 + .36), (HOME_W, .2, .74), math.degrees(math.atan2(FLOOR, .7)))
        p.solid((0, 4.2, 0), (w, .4, d * .6))
        iron = dict(layer=METAL, tint=(.62, .72, .68))
        k = 3 if p.far else 9
        arch = lambda t: (d / 2 * math.cos(t), h + 1.9 * math.sin(t))
        for i in range(k + 1):
            x = -w / 2 + w * i / k
            for s in (-1, 1):
                p.beam((x, .8, s * d / 2), (x, h, s * d / 2), .08, **iron)
            m = 5 if p.far else 9
            p.tube([(x, arch(math.pi * j / m)[1], arch(math.pi * j / m)[0]) for j in range(m + 1)], .05, METAL, iron["tint"], 4)
        for t in (0, .25, .5, .75, 1):
            z, y = arch(math.pi * t)
            p.beam((-w / 2, y, z), (w / 2, y, z), .07, **iron)
        for s in (-1, 1):
            p.beam((-w / 2, 1.8, s * d / 2), (w / 2, 1.8, s * d / 2), .05, **iron)
            for j in range(-2, 3):
                p.beam((s * w / 2, .8, j * d / 4.0 * .99), (s * w / 2, arch(math.acos(max(-1, min(1, j / 2))))[1], j * d / 4.0 * .99), .06, **iron)
            p.beam((s * w / 2, h, -d / 2), (s * w / 2, h, d / 2), .08, **iron)
        for i in range(10 if p.far else 46):  # what grows inside
            bx, bz, ba, bb = p.R.choice(beds)
            x, z = bx + p.R.uniform(-.5, .5) * (ba - .3), bz + p.R.uniform(-.5, .5) * (bb - .4)
            g = p.R.uniform(.5, 1.7)
            p.beam((x, .5, z), (x, .5 + g, z), .05, layer=GRASS, tint=(.4, .56, .3))
            for k in range(1 if p.far else 4):  # leaves in tiers up the stem
                p.rock((x + p.R.uniform(-.14, .14), .5 + g * (1 - .22 * k), z + p.R.uniform(-.14, .14)), (.2 + .04 * k, .13, .2 + .04 * k), GRASS, p.vary((.5, .74, .42), .25), 8, 4, .42)
            if i % 2:
                p.rock((x + .2, .7 + g, z + .1), (.12, .1, .12), CLOTH, p.R.choice([(.95, .6, .2), (.9, .4, .5), (.8, .7, .95)]), 6, 3, .1)
        for x in (-2.2, 2.2):
            p.beam((x, 4.6, 0), (x, 3.7, 0), .03, layer=METAL, tint=IRON)
            lantern(p, x, 3.5, 0, True) if not p.far else None
        p.light((0, 2.6, 0), 1.4, 9)
        with p.at(0, 0, d / 2 + .04):
            for s in (-1, 1):
                p.beam((s * .86, 0, -.04), (s * .86, FLOOR + 2.45, -.04), .12, **iron)
            p.beam((-.9, FLOOR + 2.45, -.04), (.9, FLOOR + 2.45, -.04), .12, **iron)
            p.box((0, FLOOR / 2, .35), (2.0, FLOOR, .75), FLAG, PALE, along=0)
            if p.far:
                p.box((0, 1.3, 0), (1.5, 2.4, .06), BOARDS, (.3, .46, .4), along=1)
            else:
                p.way(0, HOME_W, 2.4, (.3, .46, .4), FLOOR)
        p.spot("water_plants", (-3, FLOOR, .75), 0)
        p.info.setdefault("uses", []).append([-3, 1.0, 1.2, "Smell the flowers", "flowers"])
        p.info.setdefault("uses", []).append([3, 1.0, -1.2, "Smell the flowers", "flowers"])
        p.info["glass"] = True
    pair("glasshouse", 722, glass)

    def pool(p):  # long reflecting pool with lilies and two low jets
        for x, z, w, d in ((0, -2.1, 14, .5), (0, 2.1, 14, .5), (-6.75, 0, .5, 3.8), (6.75, 0, .5, 3.8)):
            p.box((x, .1, z), (w, .9, d), ASHLAR, PALE, along=0 if w > d else 2, vary=.02)
            p.solid((x, .2, z), (w, .8, d))
        p.flat([(-6.6, .34, -1.9), (6.6, .34, -1.9), (6.6, .34, 1.9), (-6.6, .34, 1.9)], METAL, WATER_, (0, 1, 0))
        p.solid((0, .1, 0), (13, .5, 3.8))
        for i in range(6 if p.far else 20):
            x, z, r = p.R.uniform(-5.8, 5.8), p.R.uniform(-1.4, 1.4), p.R.uniform(.16, .34)
            p.lathe([(r, 0), (0, .01)], GRASS, p.vary((.36, .58, .34), .2), 8, (x, .355, z), caps=False)
            if i % 3 == 0:
                p.rock((x, .4, z), (.11, .1, .11), CLOTH, p.R.choice([WHITEWASH, (.95, .7, .8)]), 6, 3, .2)
        for x in (-3.4, 3.4):
            p.lathe([(.4, .2), (.3, .6), (.5, .8), (.46, .84), (0, .8)], CARVED, IVORY, 12, (x, 0, 0), caps=False)
            p.info.setdefault("falls", []).append([x, .86, 0, .48, .35, 1.7])
        for x in (-7.0, 7.0):
            for z in (-2.2, 2.2):
                p.lathe([(.3, -.4), (.3, .5), (.42, .62), (.5, 1.0), (.44, 1.0)], ASHLAR, PALE, 10, (x, 0, z), caps=False)
                p.rock((x, 1.25, z), (.52, .5, .52), GRASS, p.vary((.42, .62, .34), .1), 8, 5, .15)
    pair("mirror_pool", 723, pool)

    def walk(p):  # covered walk of five arches along a garden edge
        slab(p, 15.4, 3.4, .16, FLAG, PALE)
        for z in (-1.35, 1.35):
            for i in range(6):
                column(p, -7 + i * 2.8, z, .16, 3.2, .17, PALE)
                p.solid((-7 + i * 2.8, 1.6, z), (.42, 3.2, .42))
            for i in range(5):
                with p.at(-5.6 + i * 2.8, 0, z + .2):
                    arch_wall(p, 2.8, 3.2, 4.7, 2.3, 3.2, 1.05, .4, ASHLAR, IVORY, ring=False)
        cornice(p, 14.6, 3.2, 4.7, .3, .34, PALE, True)
        hipped(p, 14.8, 3.4, 5.0, 1.1, GLAZED, (.36, .56, .58), .3)
        for i in range(0 if p.far else 5):
            lamp_hang(p, -5.6 + i * 2.8, 0, 4.4, .5)
        for x in (-2.8, 2.8):
            bench(p, x, -.95, 1.8, .16, 0, .46)
            p.spot("sit_mid", (x, .62, -.95), 0)
        p.light((0, 3.6, 0), 1.2, 9)
    pair("garden_walk", 724, walk)

    def dial(p):
        p.lathe([(1.5, -.5), (1.5, .12), (1.2, .12), (1.2, .3), (0, .31)], FLAG, PALE, 16)
        p.lathe([(.4, .3), (.24, .5), (.22, 1.0), (.5, 1.14), (.56, 1.22), (0, 1.24)], CARVED, IVORY, 12)
        p.lathe([(.44, 1.24), (0, 1.26)], GOLD, PLAIN, 16, caps=False)
        p.flat([(0, 1.25, -.3), (0, 1.25, .34), (0, 1.66, -.3)], GOLD, PLAIN, (1, 0, 0))
        p.flat([(0, 1.25, -.3), (0, 1.25, .34), (0, 1.66, -.3)], GOLD, PLAIN, (-1, 0, 0))
        p.solid((0, .6, 0), (1.0, 1.3, 1.0))
        p.spot("look", (0, .1, 1.6), 180)
    pair("sundial", 725, dial)

    def arch(p):  # flowering arch over a path
        for s in (-1, 1):
            for z in (-.4, .4):
                p.beam((s * 1.5, -.5, z), (s * 1.5, 2.4, z), .1, tint=PALE_OAK)
            p.solid((s * 1.5, 1.2, 0), (.3, 2.4, .9))
        for i in range(5):
            a = math.pi * i / 4
            p.beam((math.cos(a) * 1.5, 2.4 + math.sin(a) * 1.0, -.45), (math.cos(a) * 1.5, 2.4 + math.sin(a) * 1.0, .45), .07, tint=PALE_OAK)
        for i in range(16 if p.far else 70):
            t = p.R.random()
            if t < .5:
                q = (p.R.choice([-1.5, 1.5]) + p.R.uniform(-.12, .12), p.R.uniform(0, 2.5), p.R.uniform(-.5, .5))
            else:
                a = p.R.uniform(0, math.pi)
                q = (math.cos(a) * 1.55, 2.4 + math.sin(a) * 1.1, p.R.uniform(-.5, .5))
            p.rock(q, (.26, .2, .26), GRASS, p.vary((.46, .66, .36), .2), 5, 3, .35)
            if i % 2:
                p.rock((q[0] + p.R.uniform(-.15, .15), q[1] + .1, q[2] + p.R.uniform(-.2, .2)), (.09, .08, .09), CLOTH, p.R.choice([(.95, .72, .78), WHITEWASH, (.92, .5, .56)]), 5, 3, .2)
    pair("rose_arch", 726, arch)


# --- Farmlands and the roads ----------------------------------------------------------------------

def farms_more():
    def cote(p):  # dovecote on a stone drum
        s = 8 if p.far else 14
        p.lathe([(1.5, -.6), (1.45, 1.2), (1.4, 3.6)], STONE, HONEY, s, caps=False, grime=.3)
        p.lathe([(1.6, 3.5), (1.6, 3.7)], TIMBER, OLD_OAK, s, caps=False)
        for r in range(0 if p.far else 3):
            for i in range(10):
                a = i * math.tau / 10 + r * .3
                with p.at(0, 0, 0, math.degrees(a)):
                    p.box((0, 2.0 + r * .5, 1.42), (.2, .24, .04), TIMBER, (.12, .1, .09))
                    p.box((0, 1.86 + r * .5, 1.5), (.34, .05, .2), TIMBER, OLD_OAK)
        hip_roof(p, 1.5, 3.7, 1.8, 8, SHINGLE, (.7, .5, .4), .4, finial=False)
        for i in range(0 if p.far else 6):
            a = i * 1.1
            p.rock((math.sin(a) * 1.85, 3.82, math.cos(a) * 1.85), (.09, .09, .16), CLOTH, WHITEWASH, 6, 4, .05, False)
        with p.at(0, 0, 1.42):
            p.box((0, .85, .03), (.8, 1.7, .08), BOARDS, PLANK, along=1)
        p.solid((0, 1.8, 0), (2.3, 3.8, 2.3))
    pair("dovecote", 731, cote)

    def shed(p):  # open cart and hay shelter
        for x in (-3.6, 0, 3.6):
            for z, h in ((-2.2, 2.5), (2.2, 3.3)):
                post(p, x, z, h, .26)
                p.box((x, .1, z), (.5, .7, .5), STONE, PLAIN, along=0)
        for x in (-3.6, 0, 3.6):
            p.beam((x, 2.5, -2.2), (x, 3.3, 2.2), .22)
        for z, h in ((-2.2, 2.5), (2.2, 3.3)):
            p.box((0, h, z), (7.8, .24, .24), TIMBER, OLD_OAK, along=0)
        a = math.degrees(math.atan2(.8, 4.4))
        with p.at(0, 3.08, 0, 0, -a):
            p.box((0, 0, 0), (8.6, .3, 5.8), THATCH, PLAIN, along=0, jitter=.04)
        for i in range(4 if p.far else 12):
            p.box((-3.4 + (i % 4) * .85, .12 + .6 * (i // 4), -1.5), (.82, .72 if i < 4 else .6, 1.0), WEAVE, DRY, along=0, vary=.12, jitter=.03)
        p.solid((-2.1, .9, -1.5), (3.6, 1.9, 1.1))
        for i in range(0 if p.far else 7):
            p.beam((3.2 - i * .12, 0, -2.0), (3.3 - i * .14, 1.7, -2.12), .04, tint=PALE_OAK)
        p.solid((0, 1.3, -2.2), (7.4, 2.6, .2))
        for i in range(8):
            p.box((-3.6 + (i + .5) * .9, 1.2, -2.25), (.8, 2.6, .06), BOARDS, p.vary((.6, .48, .36), .1), along=1)
    pair("field_shelter", 732, shed)

    def press(p):  # cider press: a stone runner in a round trough
        s = 12 if p.far else 24
        p.lathe([(2.2, -.5), (2.2, .6), (1.95, .6), (1.9, .36), (1.4, .36), (1.35, .6), (0, .61)], ROCK, PALE, s, grime=.3)
        p.lathe([(.16, .5), (.14, 2.0)], TIMBER, OLD_OAK, 8)
        with p.at(1.65, 1.1, 0, 0, 0, 90):
            p.lathe([(.74, -.16), (.8, 0), (.74, .16)], ROCK, PLAIN, 16)
        p.beam((0, 1.1, 0), (3.6, 1.1, 0), .15, tint=OLD_OAK)
        for i in range(8 if p.far else 34):
            a = p.R.uniform(0, math.tau)
            p.rock((math.cos(a) * 1.66, .42, math.sin(a) * 1.66), (.07, .07, .07), CLOTH, p.R.choice([(.7, .16, .1), (.7, .62, .2)]), 6, 3, .05, False)
        for i in range(3):
            barrel(p, -2.9, -.9 + i * .8, 1.0)
        crate(p, -2.7, 1.8, .7, 0, 15, fill=None if p.far else "apple")
        p.solid((0, .4, 0), (3.8, 1.0, 3.8))
        p.spot("work_counter", (3.4, 0, 1.0), -110)
    pair("cider_press", 733, press)

    def beds(p):  # kitchen garden: raised beds and bean poles
        kinds = [(.44, .66, .34), (.6, .74, .36), (.36, .54, .3), (.62, .4, .5)]
        for i, (x, z) in enumerate(((-2.4, -1.4), (2.4, -1.4), (-2.4, 1.4), (2.4, 1.4))):
            for s in (-1, 1):
                p.box((x, .02, z + s * .85), (4.0, .7, .1), BOARDS, PLANK, along=0)
                p.box((x + s * 1.95, .02, z), (.1, .7, 1.7), BOARDS, PLANK, along=2)
            p.flat([(x - 1.9, .3, z - .8), (x + 1.9, .3, z - .8), (x + 1.9, .3, z + .8), (x - 1.9, .3, z + .8)], SOIL, PLAIN)
            for k in range(6 if p.far else 18):
                q = (x - 1.6 + (k % 6) * .64 + p.R.uniform(-.08, .08), .36, z + ((k // 6) - 1) * .5)
                p.rock(q, (.2, .2, .2), GRASS, p.vary(kinds[i], .15), 6, 3, .35)
            p.solid((x, .1, z), (4, .5, 1.8))
        for i in range(4):
            x = .9 + i
            for s in (-1, 1):
                p.beam((x, .2, -1.4 + s * .5), (x, 2.1, -1.4), .05, tint=PALE_OAK)
            for k in range(0 if p.far else 7):
                p.rock((x + p.R.uniform(-.1, .1), .5 + k * .22, -1.4 + p.R.uniform(-.3, .3)), (.16, .14, .16), GRASS, p.vary((.44, .68, .32), .2), 5, 3, .35)
        p.beam((.8, 2.05, -1.4), (4.1, 2.05, -1.4), .05, tint=PALE_OAK)
        p.spot("water_plants", (0, 0, 0), 90)
    pair("kitchen_garden", 734, beds)

    def coop(p):
        for x in (-.9, .9):
            for z in (-.6, .6):
                post(p, x, z, .7, .12)
        p.box((0, 1.15, 0), (2.2, 1.0, 1.5), BOARDS, (.62, .4, .3), along=1)
        with p.at(0, 0, 0, 90):
            pitched(p, 1.5, 2.2, 1.65, .7, layer=THATCH, eave=.25, verge=.2)
            gable(p, 1.5, 2.2, 1.65, .7, BOARDS, (.62, .4, .3), frame=False)
        p.box((-.4, 1.0, .77), (.4, .6, .03), TIMBER, (.14, .11, .1))
        p.beam((-.4, .72, .8), (-.4, -.05, 2.0), .4, .05, tint=PALE_OAK)
        for x, z, y in ((1.7, 1.0, 40), (.8, 1.9, -30), (-1.6, 1.6, 120)):  # hens, busy with grain
            with p.at(x, 0, z, y):
                p.rock((0, .26, 0), (.13, .13, .2), CLOTH, p.R.choice([(.7, .42, .2), WHITEWASH, (.3, .22, .18)]), 7, 5, .08, False)
                p.rock((0, .42, .17), (.06, .08, .06), CLOTH, (.76, .5, .26), 6, 4, 0, False)
                p.box((0, .5, .17), (.02, .06, .08), CLOTH, RED)
                for s in (-.05, .05):
                    p.beam((s, 0, 0), (s, .16, 0), .02, tint=OCHRE)
        p.solid((0, .9, 0), (2.2, 1.8, 1.5))
    pair("hen_house", 735, coop)

    def rest_(p):  # wayside shelter for travellers
        slab(p, 4.6, 3.2, .14)
        for x in (-2.0, 2.0):
            post(p, x, -1.2, 2.6, .22)
            post(p, x, 1.2, 2.6, .22)
            p.beam((x, 1.9, 1.2), (x * .6, 2.55, 1.2), .12)
        p.box((0, .7, -1.25), (4.0, 1.7, .26), STONE, PLAIN, along=0, grime=.4)
        p.solid((0, 1.0, -1.25), (4.0, 2.0, .3))
        for z in (-1.2, 1.2):
            p.box((0, 2.65, z), (4.5, .2, .2), TIMBER, OLD_OAK, along=0)
        with p.at(0, 0, 0, 90):
            pitched(p, 3.0, 4.4, 2.75, 1.5, layer=SHINGLE, tint=(.6, .56, .46), moss=.6)
            gable(p, 3.0, 4.4, 2.75, 1.5, BOARDS, (.56, .46, .36), frame=False)
        bench(p, 0, -.75, 3.2, .14, 0, .48)
        for x in (-.8, .8):
            p.spot("sit_mid", (x, .62, -.75), 0)
        lantern(p, 0, 2.3, 1.2, True)
        p.light((0, 2.1, 1.1), 1.1, 8)
        for i in range(0 if p.far else 3):
            sack(p, 1.6, -.4 + i * .4, .14, 30 * i, s=.8)
    pair("wayside_rest", 736, rest_)

    def wall_(p):  # 4 m of dry-stone wall, follows the lie of the land
        n = 6 if p.far else 11
        for lv in range(2 if p.far else 4):
            hh = .5 if p.far else .27
            for i in range(n):
                w = 4.1 / n
                p.box((-2.05 + (i + .5 + .3 * (lv % 2)) * w - .15 * w, -.12 + lv * hh, p.R.uniform(-.04, .04)), (w * .98, hh * 1.05, .62 - lv * .06), ROCK, p.vary((.7, .68, .62), .12), along=0, jitter=.04, grime=.35)
        for i in range(n):
            p.box((-2.05 + (i + .5) * 4.1 / n, .98, 0), (.16, .3, .46), ROCK, p.vary((.74, .72, .66), .1), jitter=.04)
        if not p.far:
            moss(p, [(p.R.uniform(-1.8, 1.8), 1.08, 0) for _ in range(3)], .2)
        p.solid((0, .5, 0), (4, 1.2, .6))
    pair("dry_wall", 737, wall_)


# --- Wilds ------------------------------------------------------------------------------------------

def wilds_more():
    BARK_ = (.62, .54, .46)

    def camp(p):  # rangers' camp: canvas tent, fire ring, sitting logs, drying line
        c = (.62, .6, .42)
        for z in (-3.6, -.6):
            for s in (-1, 1):
                p.beam((s * 1.6, -.3, z), (s * -.12, 2.55, z), .1, tint=BARK_)
        p.beam((0, 2.4, -3.8), (0, 2.4, -.4), .1, tint=BARK_)
        n = 1 if p.far else 5
        for s in (-1, 1):
            for i in range(n):
                z0, z1 = -3.7 + 3.2 * i / n, -3.7 + 3.2 * (i + 1) / n
                dip = lambda z: -.12 * math.sin((z + 3.7) * 2.9)
                P = [(s * 1.75, -.05, z0), (s * 1.75, -.05, z1), (0, 2.45 + dip(z1) * .3, z1), (0, 2.45 + dip(z0) * .3, z0)]
                p.flat(P, CLOTH, p.vary(c, .06), (s, .7, 0), grime=.25)
                p.flat([(x * .97, y, z) for x, y, z in P], CLOTH, p.vary((.44, .4, .3), .05), (-s, -.7, 0))
            p.flat([(s * 1.7, 0, -3.6), (0, 0, -3.6), (0, 2.4, -3.6)], CLOTH, c, (0, 0, -1))
            p.flat([(s * 1.7, 0, -3.58), (0, 0, -3.58), (0, 2.4, -3.58)], CLOTH, c, (0, 0, 1))
            p.solid((s * 1.1, .9, -2.1), (.5, 1.9, 3.2))
        p.box((0, .03, -2.2), (1.6, .14, 2.2), CLOTH, (.5, .34, .24))
        p.rock((0, .1, -3.0), (.4, .14, .2), CLOTH, CREAM, 8, 4, .1)
        for i in range(9):  # fire
            a = i * math.tau / 9
            p.rock((math.sin(a) * .75, -.05, 1.8 + math.cos(a) * .75), (.24, .2, .2), ROCK, (.6, .58, .55), 7, 4, .2)
        for i in range(5):
            a = i * 1.26
            p.beam((math.sin(a) * .5, .05, 1.8 + math.cos(a) * .5), (0, .5, 1.8), .11, layer=BARK, tint=DARK_OAK)
        for i in range(3):
            p.lathe([(.18 - .04 * i, .1), (.12, .4 + .1 * i), (0, .75 + .1 * i)], CLOTH, (1, .55 + .1 * i, .16), 6, (.08 * i, 0, 1.8 - .05 * i), kind=FIRE, caps=False)
        p.light((0, .8, 1.8), 2.0, 9, "fire")
        p.smoke((0, 1.0, 1.8))
        for s in (-1, 1):
            p.beam((s * 1.0, -.2, 1.8), (s * .8, 1.6, 1.8), .07, tint=BARK_)
        p.beam((-1, 1.5, 1.8), (1, 1.5, 1.8), .06, tint=BARK_)
        p.lathe([(.12, .86), (.24, .95), (.26, 1.15), (.22, 1.2)], METAL, IRON, 10, (0, 0, 1.8), caps=False)
        p.beam((0, 1.18, 1.8), (0, 1.5, 1.8), .02, layer=METAL, tint=IRON)
        for x, z, yaw in ((-2.3, 1.8, 90), (2.3, 1.8, 90), (0, 4.0, 0)):
            with p.at(x, .2, z, yaw, 0, 90):
                p.lathe([(.26, -1.0), (.24, 1.0)], BARK, PLAIN, 9, smooth=False)
            p.solid((x, .2, z), (.5, .5, 1.9) if yaw else (1.9, .5, .5))
            p.spot("sit_mid", (x, .46, z), 90 if x < 0 else -90 if x > 0 else 180)
        p.solid((0, .3, 1.8), (1.4, .8, 1.4))
        crate(p, 2.4, -1.2, .7, 0, 20)
        sack(p, 2.5, -2.2, 0, 10)
        logs(p, -3.0, -1.6, 1.2, 3, 90)
    pair("ranger_camp", 741, camp)

    def tower(p):  # lookout on four trunks, ladder up the front
        H = 6.4
        for x in (-1.5, 1.5):
            for z in (-1.5, 1.5):
                p.lathe([(.28, -.7), (.2, H + 2.4)], BARK, BARK_, 8, (x, 0, z), smooth=False)
                p.solid((x, H / 2, z), (.5, H, .5))
        for k in range(2):
            y0, y1 = .6 + k * 2.8, 3.2 + k * 2.8
            for s in (-1, 1):
                for a, b in (((-1.5, s * 1.5), (1.5, s * 1.5)), ((s * 1.5, -1.5), (s * 1.5, 1.5))):
                    if s > 0 and a[1] == b[1]:
                        continue
                    p.beam((a[0], y0, a[1]), (b[0], y1, b[1]), .12, tint=BARK_)
                    p.beam((a[0], y1, a[1]), (b[0], y0, b[1]), .12, tint=BARK_)
        n = 4 if p.far else 13
        for i in range(n):
            p.box((0, H, -2.1 + (i + .5) * 4.2 / n), (4.4, .1, 4.1 / n), TIMBER, p.vary(OLD_OAK, .1), along=0, jitter=.02)
        p.solid((0, H, 0), (4.4, .16, 4.2))
        for s in (-1, 1):
            for y in (.5, 1.0):
                p.beam((s * 2.0, H + y, -2.0), (s * 2.0, H + y, 2.0), .09, tint=BARK_)
                p.beam((-2.0, H + y, -2.0), (2.0, H + y, -2.0), .09, tint=BARK_)
            p.beam((s * .32, -.2, 2.6), (s * .32, H + .9, 2.15), .09, tint=BARK_)
        for i in range(8 if p.far else 19):
            y = .2 + i * (H / (7 if p.far else 18))
            p.beam((-.36, y, 2.58 - .45 * y / 7), (.36, y, 2.58 - .45 * y / 7), .06, tint=PALE_OAK)
        with p.at(0, 0, 0):
            hip_roof(p, 2.2, H + 2.4, 1.6, 4, THATCH, (.7, .66, .54), .6, finial=False)
        lantern(p, 0, H + 1.9, 0, True)
        p.light((0, H + 1.6, 0), 1.3, 10)
        for i in range(0 if p.far else 3):
            sack(p, -1.4, -1.4 + i * .5, H + .05, 20 * i, s=.8)
    pair("lookout", 742, tower)

    def stones(p):  # a natural stone arch, 11 m across, that a path can run under
        n = 7 if p.far else 13
        for i in range(n):
            a = math.pi * i / (n - 1)
            x, y = math.cos(a) * 5.4, math.sin(a) * 6.6
            r = 1.5 + .75 * abs(math.cos(a)) ** 2 + .25 * math.sin(i * 2.3)
            p.rock((x, y - .5, .5 * math.sin(i * 1.7)), (r * 1.1, r * .95, r * 1.15), ROCK, p.vary((.68, .64, .58), .08), 8, 6, .2, False)
        for s in (-1, 1):
            p.rock((s * 5.6, -.7, 0), (2.7, 2.4, 2.5), ROCK, (.64, .6, .55), 9, 5, .2, False)
            p.solid((s * 5.6, 1.6, 0), (2.8, 4.4, 2.8))
        p.solid((0, 7.1, 0), (7, 1.6, 2))
        for i in range(3 if p.far else 8):  # turf bedded into the back of the arch
            a = math.pi * (.3 + .4 * i / (2 if p.far else 7))
            p.rock((math.cos(a) * 5.4, math.sin(a) * 6.7 - .5, p.R.uniform(-.6, .6)), (.9, .45, .9), GRASS, p.vary(MOSS_, .15), 8, 5, .25, False)
        for i in range(0 if p.far else 14):
            x = p.R.uniform(-3.4, 3.4)
            y = 5.4 - abs(x) * .4
            p.beam((x, y, p.R.uniform(-.9, .9)), (x, y - p.R.uniform(.6, 1.9), p.R.uniform(-.9, .9)), .05, layer=GRASS, tint=(.44, .6, .32))
    pair("stone_arch", 743, stones)

    def spires(p):  # weathered pillars, leaning together
        for x, z, h, r in ((0, 0, 9, 1.5), (2.6, .8, 6.2, 1.2), (-2.4, 1.3, 5.0, 1.3), (1.0, -2.6, 7.0, 1.2), (-2.0, -2.0, 3.4, 1.1)):
            crag_column(p, x, z, h, r)
            p.solid((x * .95, h * .4, z * .95), (r * 1.5, h * .9, r * 1.5))
        for i in range(3 if p.far else 9):
            a = i * .7
            p.rock((math.sin(a) * 4.0, -.25, math.cos(a) * 4.0), (.6, .55, .5), ROCK, (.62, .58, .54), 7, 4, .2)
    pair("rock_spires", 744, spires)

    def fallen(p):  # a great fallen trunk to walk under, roots in the air
        n = 6 if p.far else 12
        pts = [(-10 + 18 * i / n, 1.15 + 1.9 * (1 - i / n) ** 2 + .1 * math.sin(i * 1.4), .5 * math.sin(i * .5)) for i in range(n + 1)]
        p.tube([(x, y - .35, z) for x, y, z in pts], [1.55 - .95 * i / n for i in range(n + 1)], BARK, BARK_, 7 if p.far else 12, grain=True, grime=.25)
        for i in range(6 if p.far else 15):
            a = i * math.tau / 15 * (2.5 if p.far else 1)
            L_ = 2.0 + .8 * math.sin(i * 2.2)
            c, s = math.cos(a), math.sin(a)
            y = 2.7 + s * L_
            p.tube([(-9.8, 2.7 + s * .8, c * .8), (-10.6, 2.7 + s * L_ * .7, c * L_ * .7), (-10.3 + .4 * c, max(-.3, y), c * L_ * 1.05)], [.42, .2, .06], BARK, BARK_, 5)
        p.rock((-10.2, 1.2, 0), (.9, 2.1, 2.2), SOIL, (.5, .42, .36), 9, 6, .25, False)
        for i, (x, l) in enumerate(((2.5, 2.2), (4.6, 1.9), (6.4, 1.5), (0, 1.6))):
            s = -1 if i % 2 else 1
            p.tube([(x, 1.1, 0), (x + .8, 1.9, s * l * .6), (x + 1.5, 2.2 + .4 * i, s * l)], [.3, .16, .05], BARK, BARK_, 5)
        for i in range(6 if p.far else 20):
            t = p.R.random() * .95
            j = min(int(t * n), n - 1)
            r = 1.55 - .95 * t
            p.rock((pts[j][0], pts[j][1] - .35 + r * .93, pts[j][2] + p.R.uniform(-.3, .3)), (.7, .16, .5), GRASS, p.vary(MOSS_, .2), 7, 3, .35)
        for i in range(0 if p.far else 12):
            x = p.R.uniform(-5, 5)
            j = int((x + 10) / 18 * n)
            r = 1.55 - .95 * j / n
            p.lathe([(.24, 0), (.2, .05), (0, .07)], CLOTH, p.vary((.9, .62, .36), .1), 8, (x, pts[j][1] - .35, pts[j][2] + r * .96))
        p.solid((3.5, .8, 0), (9, 1.8, 1.7))
        p.solid((-4.5, 1.9, 0), (7, 1.9, 2.2))
        p.solid((-10.2, 1.8, 0), (1.6, 4, 4))
    pair("fallen_oak", 745, fallen)

    def hall(p):  # roofless hall: columns, broken steps, a floor the wood is taking back
        slab(p, 13, 9, .22, FLAG, OLD)
        for i, h in enumerate((4.6, 3.2, 5.0, 1.4)):
            for s, k in ((-1, 1.0), (1, .62)):
                x, z, hh = -4.8 + i * 3.2, s * 3.2, h * (k if (i + s) % 2 else 1)
                p.box((x, .4, z), (1.1, .5, 1.1), ASHLAR, OLD, along=0, jitter=.02, grime=.4)
                p.lathe([(.44, .6), (.4, hh * .5), (.37, hh)], ASHLAR, OLD, 8 if p.far else 12, (x, 0, z), grime=.35)
                p.solid((x, hh / 2, z), (.95, hh, .95))
                if hh > 4.4:
                    p.box((x, hh + .2, z), (1.15, .4, 1.15), CARVED, OLD, jitter=.03)
        with p.at(3.4, .55, 1.0, 34, 0, 88):  # a column lying where it fell
            p.lathe([(.42, -2.0), (.38, 2.0)], ASHLAR, OLD, 12, grime=.4)
        p.solid((3.4, .5, 1.0), (4.0, .9, 1.0))
        for i, h in enumerate((3.4, 4.4, 4.0, 2.4, 1.2)):
            p.box((-6.2, h / 2, -3 + i * 1.5), (.7, h, 1.52), ASHLAR, OLD, along=2, jitter=.04, grime=.45)
        p.solid((-6.2, 1.8, 0), (.8, 3.6, 7.6))
        for i in range(3):
            p.box((0, .12 - i * .16, 4.7 + i * .4), (5.0 - .4 * i, .3, .45), FLAG, OLD, along=0, jitter=.03)
        for i in range(5 if p.far else 18):
            p.rock((p.R.uniform(-6, 6), .2, p.R.uniform(-4, 4)), (.5, .1, .4), GRASS, p.vary(MOSS_, .2), 7, 3, .35)
        moss(p, [(-6.2, 4.4, -1.5), (-6.2, 3.4, -3), (-4.8, 4.6, -3.2), (1.6, 5.2, -3.2)], .45)
        with p.at(0, .15, 0):
            rubble(p, 5.4, 14)
        p.spot("look", (0, .22, 3.0), 180)
    pair("ruin_hall", 746, hall)

    def jetty(p):  # fishing stand at the pond
        n = 5 if p.far else 15
        for i in range(n):
            p.box((0, .4, -3.2 + (i + .5) * 6.4 / n), (1.7, .08, 6.2 / n), TIMBER, p.vary(OLD_OAK, .12), along=0, jitter=.02)
        for z in (-2.8, -.2, 2.6):
            for s in (-.75, .75):
                p.beam((s, -2.2, z), (s, .9 if z > 0 else .4, z), .16, layer=BARK, tint=BARK_)
        for s in (-.6, .6):
            p.beam((s, .3, -3.2), (s, .3, 3.2), .14)
        p.solid((0, .3, 0), (1.7, .24, 6.4))
        p.solid((0, .1, -3.5), (1.7, .16, 1.4), -26)
        stool(p, .4, 2.5, .44, .2, OLD_OAK, .44)
        p.beam((.6, .9, 2.6), (1.4, 2.2, 5.0), .035, tint=PALE_OAK)
        if not p.far:
            p.lathe([(.16, 0), (.2, .26)], WEAVE, PLAIN, 9, (-.5, .44, 2.3), caps=False)
            fish(p, (-.5, .64, 2.3), .3)
        lantern(p, -.75, 1.2, 2.6)
        p.spot("look", (-.1, .44, 1.6), 0)
    pair("pond_jetty", 747, jetty, float=True)

    def caps_(p):  # a ring of tall glowing caps, taller than a person
        for i in range(9):
            a, d = i * 2.4, .6 + .42 * i
            h = 3.4 * (1 - i * .08) * p.R.uniform(.8, 1.1)
            x, z = math.sin(a) * d, math.cos(a) * d
            r = h * .38
            b = p.R.uniform(-.25, .25)
            p.tube([(x, -.3, z), (x + b * .4, h * .5, z), (x + b, h, z + b * .3)], [h * .1, h * .065, h * .06], CLOTH, CREAM, 6 if p.far else 9)
            seg = 9 if p.far else 16
            p.lathe([(r * .1, h - .05), (r * .98, h + r * .05), (r, h + r * .14)], CLOTH, (.75, .9, .82), seg, (x + b, 0, z + b * .3), kind=FIRE, caps=False)
            p.lathe([(r, h + r * .14), (r * .84, h + r * .5), (r * .45, h + r * .76), (0, h + r * .84)], CLOTH, p.vary((.32, .52, .6), .1), seg, (x + b, 0, z + b * .3), caps=False)
            for k in range(0 if p.far else 6):
                t, e = p.R.uniform(0, math.tau), p.R.uniform(.3, .8)
                p.rock((x + b + math.sin(t) * r * e, h + r * (.86 - .62 * e * e), z + b * .3 + math.cos(t) * r * e), (r * .1, r * .05, r * .1), CLOTH, CREAM, 6, 3, .1)
            if h > 1.6:
                p.solid((x, h / 2, z), (h * .16, h, h * .16))
        p.light((0, 2.2, 0), 1.6, 11, "glow")
        for i in range(0 if p.far else 9):  # young ones coming up round the edge
            a = i * .7
            x, z, h = math.sin(a) * 4, math.cos(a) * 4, p.R.uniform(.2, .5)
            p.lathe([(h * .16, -.2), (h * .12, h)], CLOTH, CREAM, 6, (x, 0, z), caps=False)
            p.lathe([(h * .5, h * .95), (h * .4, h * 1.25), (0, h * 1.4)], CLOTH, (.4, .6, .66), 8, (x, 0, z), caps=False)
    pair("glow_caps", 748, caps_)

    def burner(p):  # charcoal burner's mound and cut wood
        p.lathe([(2.6, -.4), (2.3, .8), (1.5, 1.9), (.5, 2.4), (.3, 2.3)], SOIL, (.4, .34, .3), 10 if p.far else 20, grime=.3)
        for i in range(8 if p.far else 26):
            a, t = p.R.uniform(0, math.tau), p.R.uniform(.1, .9)
            r = 2.5 - 1.6 * t
            p.rock((math.sin(a) * r, 2.1 * t, math.cos(a) * r), (.34, .12, .34), GRASS, p.vary((.46, .5, .28), .2), 6, 3, .4)
        p.smoke((0, 2.5, 0))
        p.solid((0, .9, 0), (3.6, 2.2, 3.6))
        logs(p, 3.9, 0, 2.0, 5, 90)
        logs(p, -3.8, 1.0, 1.6, 4, 70)
        p.lathe([(.36, -.2), (.34, .5)], BARK, BARK_, 10, (2.6, 0, 2.6))
        p.beam((2.6, .5, 2.6), (2.9, 1.2, 2.9), .05, tint=PALE_OAK)
        p.box((2.62, .56, 2.62), (.2, .16, .05), METAL, IRON)
        p.spot("work_counter", (1.8, 0, 3.4), 140)
    pair("charcoal_mound", 749, burner)


def more():
    waterfront_more()
    quarter_more()
    upper_more()
    farms_more()
    wilds_more()
