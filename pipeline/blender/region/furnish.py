"""Furniture and trade goods for Golden Horizon rooms.

Every room follows plan.FIT: aisles a construct or a pair of wide horns can use,
counters with a low end, seats in three sizes, stools and benches open at the
back for tails. Pieces note where people work, sit and sleep for the residents.
"""
from modules import *  # noqa: F403

A = FIT["indoor_aisle"]


def counter(p, x, z, w=2.6, yaw=0, tint=OLD_OAK, low=True, goods=None, panel=TEAL):
    """Serving counter; the last third drops to small customers' height."""
    hi, lo = FIT["counter_high"], FIT["counter_low"]
    with p.at(x, FLOOR, z, yaw):
        parts = [(-w / 2, w / 2 - w / 3, hi), (w / 2 - w / 3, w / 2, lo)] if low else [(-w / 2, w / 2, hi)]
        for a, b, h in parts:
            c = (a + b) / 2
            p.box((c, h / 2, 0), (b - a, h, .56), BOARDS, panel, along=1, vary=.04, grime=.2)
            p.box((c, h + .03, 0), (b - a + .06, .08, .7), TIMBER, tint, along=0)
            for k in (a + .06, b - .06):
                p.box((k, h / 2, .29), (.1, h, .06), TIMBER, tint, along=1)
            p.box((c, .08, .3), (b - a, .16, .05), TIMBER, tint)
            if goods:
                for i in range(max(1, int((b - a) / .55))):
                    goods(p, a + .3 + i * .55, h + .07, p.R.uniform(-.1, .1), i)
        p.solid((0, hi / 2, 0), (w, hi, .6))
        p.spot("work_counter", (-w * .1, 0, -.72), 0)
        p.spot("customer", (-w * .1, 0, .95), 180)


def shelves(p, x, z, w=1.8, h=2.1, yaw=0, rows=4, fill=None, tint=OLD_OAK, d=.38):
    with p.at(x, FLOOR, z, yaw):
        for s in (-1, 1):
            p.box((s * (w / 2 - .03), h / 2, 0), (.06, h, d), TIMBER, tint, along=1)
        p.flat([(-w / 2, 0, -d / 2 + .02), (w / 2, 0, -d / 2 + .02), (w / 2, h, -d / 2 + .02), (-w / 2, h, -d / 2 + .02)], BOARDS, (.5, .4, .32), (0, 0, 1))
        for r in range(rows):
            y = .12 + r * (h - .2) / (rows - .4)
            p.box((0, y, 0), (w, .045, d), TIMBER, tint, along=0)
            if fill:
                n = int(w / .17)
                q = -w / 2 + .1
                while q < w / 2 - .12:
                    q += fill(p, q, y + .025, 0, r)
        p.box((0, h, 0), (w + .08, .07, d + .06), TIMBER, tint, along=0)
        p.solid((0, h / 2, 0), (w, h, d))


def books(p, x, y, z, r):
    w = p.R.uniform(.035, .075)
    if p.R.random() < .1:
        return w * 2
    h = p.R.uniform(.2, .32)
    p.box((x, y + h / 2, z + p.R.uniform(-.03, .03)), (w * .92, h, .2), CLOTH, p.R.choice([TEAL, OCHRE, RED, (.3, .24, .42), (.34, .4, .24), (.5, .36, .24), CREAM]), along=1, vary=.2, skip="bk")
    return w


def jars(p, x, y, z, r):
    s = p.R.uniform(.055, .085)
    h = p.R.uniform(.14, .28)
    c = p.R.choice([(.5, .2, .16), (.72, .52, .18), (.24, .44, .42), (.4, .5, .2), (.46, .3, .5), (.8, .76, .66)])
    p.lathe([(s * .8, 0), (s, h * .3), (s, h * .7), (s * .55, h)], GLASS if p.R.random() < .3 else SOIL, c, 7, (x, y, z), vary=.15)
    p.lathe([(s * .6, h), (s * .6, h + .03)], CLOTH, CREAM, 6, (x, y, z))
    return s * 2.3


def pots(p, x, y, z, r):
    s = p.R.uniform(.08, .13)
    p.lathe([(s * .6, 0), (s, s * .8), (s * .9, s * 1.5), (s * .6, s * 1.8), (s * .75, s * 2)], SOIL, p.R.choice([ROSE, HONEY, (.36, .5, .52), CREAM]), 9, (x, y, z), vary=.15)
    return s * 2.4


def loaves(p, x, y, z, r):
    p.rock((x + .08, y + .07, z), (.12, .08, .09), SOIL, p.R.choice([(.82, .54, .24), (.7, .42, .18), (.9, .66, .34)]), 8, 4, .06, smooth=True)
    return .25


def cloths(p, x, y, z, r):
    w = p.R.uniform(.2, .3)
    c = p.R.choice([TEAL, OCHRE, RED, ROSE, SAGE, SKY, CREAM, (.4, .3, .5)])
    for i in range(p.R.randint(2, 5)):
        p.box((x + w / 2, y + .03 + i * .055, z), (w, .05, .28), CLOTH, p.vary(c, .3), along=0, skip="b")
    return w + .04


def boots(p, x, y, z, r):
    for k in (0, .1):
        p.box((x + .05 + k, y + .05, z + .02), (.08, .1, .24), CLOTH, (.4, .26, .16), vary=.2)
        p.lathe([(.045, .08), (.055, .28)], CLOTH, (.42, .28, .18), 6, (x + .05 + k, y, z - .05), vary=.2)
    return .26


def tools(p, x, y, z, r):
    k = p.R.randint(0, 2)
    p.beam((x + .03, y + .02, z - .1), (x + .05, y + .02, z + .14), .03, tint=PALE_OAK)
    p.box((x + .04, y + .05, z - .12), (.12 if k else .05, .06, .07), METAL, IRON)
    return .16


def gems(p, x, y, z, r):
    c = p.R.choice([(.3, .7, .75), (.8, .3, .3), (.5, .4, .85), (.85, .7, .3), (.4, .75, .45)])
    p.box((x + .05, y + .015, z), (.11, .03, .14), CLOTH, (.24, .16, .28))
    p.lathe([(.0, 0), (.035, .03), (.0, .07)], GLASS, c, 6, (x + .05, y + .02, z), smooth=False)
    p.lathe([(.05, 0), (.05, .012)], GOLD, PLAIN, 8, (x + .05, y + .022, z), caps=False)
    return .15


def on_top(fn):
    return lambda p, x, y, z, i: fn(p, x - .08, y, z, i)


def seat(p, x, z, yaw=0, size="mid", tint=OLD_OAK, back=True):
    """Chair with an open lower back, so a tail has somewhere to go."""
    h = {"small": FIT["seat_small"], "mid": FIT["seat"], "broad": FIT["seat_broad"]}[size]
    w = {"small": .38, "mid": .46, "broad": .72}[size]
    with p.at(x, FLOOR, z, yaw):
        p.box((0, h, 0), (w, .06, w * .95), TIMBER, tint, along=0)
        for sx in (-1, 1):
            for sz in (-1, 1):
                t = .06 if size != "broad" else .1
                top = h if sz > 0 or not back else h + .55
                p.box((sx * (w / 2 - .04), top / 2, sz * (w / 2 - .05)), (t, top, t), TIMBER, tint, along=1)
        if back:
            for y in (.34, .5):
                p.box((0, h + y, -w / 2 + .05), (w, .09, .04), BOARDS, TEAL if y < .4 else tint, along=0)
        p.spot("sit_" + size, (0, h - .02, .02), 0)


def stool(p, x, z, h=.46, r=.18, tint=OLD_OAK, y=FLOOR):
    p.lathe([(r, h - .05), (r, h)], TIMBER, tint, 9, (x, y, z))
    for i in range(3):
        a = i * math.tau / 3 + .4
        p.beam((x + math.cos(a) * r * .5, y + h - .04, z + math.sin(a) * r * .5), (x + math.cos(a) * r, y, z + math.sin(a) * r), .045, tint=tint)


def dining(p, x, z, yaw=0, w=1.7, sizes=("mid", "broad", "small", "mid"), meal=True, h=.78):
    with p.at(x, 0, z, yaw):
        table(p, 0, 0, w, .95, FLOOR, 0, h)
        p.solid((0, .5, 0), (w, .9, .95))
        for i, size in enumerate(sizes):
            s = 1 if i % 2 else -1
            seat(p, (-.25 + .5 * (i // 2)) * w, s * .82, 180 if s > 0 else 0, size)
        if meal:
            for i in range(len(sizes)):
                q = ((-.25 + .5 * (i // 2)) * w, FLOOR + h + .03, (.26 if i % 2 else -.26))
                p.lathe([(.07, 0), (.12, .025)], SOIL, CREAM, 9, q)
                mug(p, q[0] + .17, q[1], q[2])
            p.lathe([(.1, 0), (.14, .1), (.13, .16)], SOIL, OCHRE, 9, (0, FLOOR + h + .03, 0))
            candle(p, .2, FLOOR + h + .03, 0)


def candle(p, x, y, z):
    p.lathe([(.05, 0), (.05, .015)], METAL, BRONZE, 7, (x, y, z))
    p.lathe([(.022, .01), (.022, .13)], CLOTH, CREAM, 6, (x, y, z))
    p.lathe([(0, .13), (.014, .155), (0, .2)], METAL, (1, .7, .3), 5, (x, y, z), kind=FIRE, caps=False)


def lamp_hang(p, x, z, y, drop=.7):
    p.beam((x, y, z), (x, y - drop + .3, z), .02, layer=METAL, tint=IRON)
    lantern(p, x, y - drop, z, True)
    p.light((x, y - drop - .1, z), 1.0, 7.5)


def hearth(p, x, z, yaw=0, w=2.0, h=CEIL, layer=STONE, pot=True):
    """Fireplace with its back at the pen, mouth towards +Z."""
    with p.at(x, FLOOR, z, yaw):
        for s in (-1, 1):
            p.box((s * (w / 2 - .2), .65, .35), (.4, 1.3, .7), layer, PLAIN, along=0, grime=.3)
        p.box((0, 1.42, .35), (w + .1, .28, .8), TIMBER, OLD_OAK, along=0)
        p.box((0, (h - .12 + 1.5) / 2, .28), (w * .8, h - .12 - 1.5, .56), layer, PLAIN, along=0, taper=.12)
        p.flat([(-w / 2 + .4, 0, .06), (w / 2 - .4, 0, .06), (w / 2 - .4, 1.3, .06), (-w / 2 + .4, 1.3, .06)], layer, (.3, .27, .25), (0, 0, 1))
        p.box((0, .05, .75), (w + .3, .1, .7), FLAG, PLAIN, along=0)
        for i in range(4):
            a = i * .8
            p.beam((-.3 + .1 * i, .14, .2 + .05 * i), (.3 - .12 * i, .2 + .04 * i, .46), .1, layer=BARK)
        for i in range(7):
            q = (p.R.uniform(-.28, .28), .2, p.R.uniform(.2, .45))
            p.lathe([(.0, 0), (.07, .08), (.05, .2), (0, p.R.uniform(.32, .55))], METAL, (1, .5, .14), 5, q, kind=FIRE, caps=False)
        if pot:
            p.beam((-w / 2 + .4, 1.1, .3), (w / 2 - .4, 1.1, .3), .04, layer=METAL, tint=IRON)
            p.lathe([(.05, .52), (.2, .6), (.22, .76), (.17, .86)], METAL, IRON, 9, (.1, 0, .32), caps=False)
        candle(p, -w * .35, 1.56, .5)
        pots(p, w * .3, 1.56, .5, 0)
        p.solid((0, 1.2, .35), (w + .1, 2.4, .8))
        p.light((0, .6, .8), 2.0, 8.0, "fire")
        p.spot("warm", (.2, 0, 1.6), 180)


def rug(p, x, z, w=2.0, d=1.4, yaw=0, tint=RED, edge=OCHRE):
    with p.at(x, FLOOR + .012, z, yaw):
        p.flat([(-w / 2, 0, -d / 2), (w / 2, 0, -d / 2), (w / 2, 0, d / 2), (-w / 2, 0, d / 2)], CLOTH, edge, (0, 1, 0))
        k = .12
        p.flat([(-w / 2 + k, .004, -d / 2 + k), (w / 2 - k, .004, -d / 2 + k), (w / 2 - k, .004, d / 2 - k), (-w / 2 + k, .004, d / 2 - k)], WEAVE, tint, (0, 1, 0))
        for i in range(3):
            c = (i - 1) * w * .28
            p.flat([(c - .2, .008, 0), (c, .008, -.24), (c + .2, .008, 0), (c, .008, .24)], CLOTH, edge, (0, 1, 0))


def bed(p, x, z, yaw=0, size="mid", quilt=TEAL):
    L, W, h = {"small": (1.5, .8, .36), "mid": (2.1, 1.05, .46), "broad": (2.8, 1.9, .5), "round": (2.2, 2.2, .3)}[size]
    with p.at(x, FLOOR, z, yaw):
        if size == "round":  # a nest bed for those who curl up or coil
            p.lathe([(L / 2, 0), (L / 2 + .06, .16), (L / 2 - .1, h)], WEAVE, PLAIN, 16, (0, 0, 0))
            p.lathe([(L / 2 - .15, h - .06), (.0, h - .02)], CLOTH, quilt, 16, (0, 0, 0), caps=False)
            for i in range(5):
                a = i * 1.25
                p.rock((math.cos(a) * .7, h + .02, math.sin(a) * .7), (.34, .14, .26), CLOTH, p.R.choice([CREAM, ROSE, OCHRE]), 9, 5, .05, smooth=True)
        else:
            p.box((0, h * .55, 0), (W, h * .5, L), TIMBER, OLD_OAK, along=2)
            p.box((0, h + .02, .04), (W - .08, .2, L - .12), CLOTH, CREAM, along=0, vary=.03)
            p.box((0, h + .07, .25), (W + .02, .2, L * .66), CLOTH, quilt, along=0, vary=.04)
            p.box((0, h + .18, L * .02 - .04), (W + .03, .05, .24), CLOTH, CREAM, along=0)
            p.rock((0, h + .16, -L / 2 + .3), (W * .36, .1, .2), CLOTH, WHITEWASH, 9, 4, .03, smooth=True)
            p.box((0, h + .3, -L / 2), (W + .08, .9, .08), BOARDS, PLANK, along=1)
            p.box((0, h + .02, L / 2), (W + .08, .4, .08), BOARDS, PLANK, along=1)
        p.solid((0, .35, 0), (W, .7, L))
        p.spot("sleep_" + size, (0, h + .2, 0), 0)


def workbench(p, x, z, w=2.2, yaw=0, what=None):
    with p.at(x, FLOOR, z, yaw):
        p.box((0, .84, 0), (w, .12, .75), TIMBER, OLD_OAK, along=0)
        for sx in (-1, 1):
            for sz in (-1, 1):
                p.box((sx * (w / 2 - .15), .4, sz * .28), (.13, .8, .13), TIMBER, OLD_OAK, along=1)
        p.box((0, .25, 0), (w - .3, .05, .55), TIMBER, OLD_OAK, along=0)
        if what:
            for i in range(int(w / .45)):
                what(p, -w / 2 + .25 + i * .45, .9, p.R.uniform(-.15, .15), i)
        p.solid((0, .45, 0), (w, .9, .75))
        p.spot("work_counter", (0, 0, .85), 180)


def desk(p, x, z, yaw=0):
    with p.at(x, 0, z, yaw):
        table(p, 0, 0, 1.4, .8, FLOOR, 0, .78)
        with p.at(0, FLOOR + .81, 0):
            for i in range(4):
                p.box((-.4 + p.R.uniform(-.05, .05), .02 + i * .03, .1), (.24, .03, .32), CLOTH, p.R.choice([CREAM, TEAL, OCHRE, ROSE]), vary=.1)
            p.box((.12, .012, .05), (.44, .012, .32), CLOTH, CREAM)
            p.lathe([(.035, 0), (.04, .05), (.02, .06)], GLASS, (.16, .2, .3), 7, (.45, 0, -.12))
            p.beam((.45, .05, -.12), (.52, .24, -.18), .012, layer=CLOTH, tint=WHITEWASH)
            candle(p, .55, 0, .15)
        p.solid((0, .5, 0), (1.4, .9, .8))
        seat(p, 0, .8, 180)
        p.info["spots"][-1][0] = "desk"


def loom(p, x, z, yaw=0):
    with p.at(x, FLOOR, z, yaw):
        for s in (-1, 1):
            p.box((s * .8, .95, 0), (.1, 1.9, .1), TIMBER, OLD_OAK, along=1)
            p.box((s * .8, .06, .1), (.12, .12, 1.1), TIMBER, OLD_OAK)
            p.beam((s * .8, .7, 0), (s * .8, .7, .6), .09)
        for y, z_ in ((1.85, 0), (.7, .6), (1.1, .1)):
            p.beam((-.85, y, z_), (.85, y, z_), .1, tint=PALE_OAK)
        for i in range(30):
            q = -.7 + i * 1.4 / 29
            p.beam((q, 1.8, .05), (q, .76, .58), .012, layer=WEAVE, tint=CREAM)
        for i, c in enumerate((TEAL, OCHRE, TEAL, RED, CREAM)):
            a, b = V((0, .78, .57)).lerp(V((0, 1.5, .2)), i / 5), V((0, .78, .57)).lerp(V((0, 1.5, .2)), (i + 1) / 5)
            p.flat([(-.7, a.y, a.z), (.7, a.y, a.z), (.7, b.y, b.z), (-.7, b.y, b.z)], WEAVE, c, (0, .5, 1))
        p.solid((0, .9, .2), (1.8, 1.8, .9))
        p.spot("work_counter", (0, 0, 1.15), 180)


def anvil(p, x, z, yaw=0, y=FLOOR):
    with p.at(x, y, z, yaw):
        p.lathe([(.34, 0), (.29, .1), (.27, .46)], BARK, PLAIN, 10)
        p.box((0, .52, 0), (.34, .12, .24), METAL, IRON)
        p.box((0, .64, 0), (.2, .14, .14), METAL, IRON)
        p.box((0, .77, 0), (.6, .14, .2), METAL, IRON)
        p.tube([(.3, .78, 0), (.46, .79, 0), (.62, .81, 0)], [.08, .06, .01], METAL, IRON, 7)
        p.box((-.1, .86, 0), (.3, .03, .05), METAL, (1, .5, .15), kind=FIRE)
        p.solid((0, .42, 0), (.8, .84, .5))
        p.spot("work_hammer", (0, 0, .72), 180)


def forge(p, x, z, yaw=0, w=2.3, y=FLOOR, h=CEIL):
    with p.at(x, y, z, yaw):
        p.box((0, .45, .6), (w, .9, 1.2), STONE, PLAIN, along=0, grime=.5)
        p.box((0, 1.75, .35), (w * .9, 1.0, .9), STONE, (.62, .58, .55), along=0, taper=.35)
        p.box((0, (h + 2.1) / 2, .25), (.95, h - 2.1, .6), STONE, PLAIN, along=0)
        for k in range(26):
            q = (p.R.uniform(-.6, .6), .94, .65 + p.R.uniform(-.35, .35))
            hot = p.R.random() < .6
            p.rock(q, (.1, .08, .1), ROCK, (1, .42, .1) if hot else (.2, .18, .18), 5, 3, .2, kind=FIRE if hot else 0)
        with p.at(w / 2 + .45, 0, .6):  # bellows
            p.box((0, .7, 0), (.7, .1, .6), TIMBER, OLD_OAK)
            p.box((0, .95, 0), (.62, .4, .5), CLOTH, (.4, .26, .16), taper=.2)
            p.box((0, 1.18, 0), (.66, .06, .56), TIMBER, OLD_OAK)
        p.solid((0, 1.2, .5), (w, 2.4, 1.2))
        p.light((0, 1.2, 1.2), 2.4, 8.0, "fire")
        p.spot("work_forge", (0, 0, 1.75), 180)


def oven(p, x, z, yaw=0):
    with p.at(x, FLOOR, z, yaw):
        p.box((0, .4, .7), (2.0, .8, 1.4), BRICK, PLAIN, along=0)
        p.lathe([(1.0, .8), (.98, 1.2), (.75, 1.65), (.3, 1.9), (.24, CEIL - .1)], BRICK, PLAIN, 14, (0, 0, .7), caps=False)
        p.lathe([(1.04, .78), (1.04, .9)], STONE, PLAIN, 14, (0, 0, .7), caps=False)
        p.flat([(math.cos(math.pi * i / 8) * .42, .92 + math.sin(math.pi * i / 8) * .42, 1.72) for i in range(9)], METAL, (1, .46, .12), (0, 0, 1), kind=FIRE)
        for i in range(7):
            a = math.pi * (i + .5) / 7
            with p.at(math.cos(a) * .5, .92 + math.sin(a) * .5, 1.7, roll=math.degrees(a) - 90):
                p.box((0, 0, 0), (.22, .16, .18), BRICK, PLAIN)
        p.solid((0, 1.0, .7), (2.0, 2.0, 2.0))
        p.light((0, 1.2, 2.1), 1.8, 7.0, "fire")
        p.spot("work_oven", (0, 0, 2.5), 180)


def still(p, x, z, yaw=0):
    """An alchemist's bench of glass, copper and slow bubbles."""
    with p.at(x, 0, z, yaw):
        workbench(p, 0, 0, 2.4)
        with p.at(0, FLOOR + .9, 0):
            p.lathe([(.16, 0), (.24, .14), (.2, .3), (.07, .42), (.06, .6)], METAL, COPPER, 11, (-.75, 0, 0), caps=False)
            p.tube([(-.75, .6, 0), (-.5, .74, 0), (-.2, .56, 0), (-.1, .3, 0)], .025, METAL, COPPER, 6)
            for x_, c, s in ((-.05, (.3, .75, .6), .13), (.3, (.85, .5, .7), .1), (.6, (.95, .75, .3), .12), (.9, (.45, .5, .9), .09)):
                p.lathe([(s * .6, 0), (s, s * .7), (s * .8, s * 1.4), (s * .3, s * 2), (s * .34, s * 2.6)], GLASS, c, 9, (x_, 0, p.R.uniform(-.12, .12)), kind=FIRE if x_ in (.3, .6) else 0)


def tub(p, x, z, r=.6, h=.7, tint=(.2, .36, .4), y=FLOOR):
    p.lathe([(r * .92, 0), (r, h)], TIMBER, OLD_OAK, 14, (x, y, z), caps=False)
    for k in (.15, .8):
        p.lathe([(r * (.93 + .07 * k) + .012, h * k - .03), (r * (.93 + .07 * k) + .012, h * k + .03)], METAL, IRON, 14, (x, y, z), caps=False)
    p.lathe([(r * .97, h * .85), (0, h * .85)], METAL, tint, 14, (x, y, z), caps=False)
    p.solid((x, y + h / 2, z), (r * 1.7, h, r * 1.7))


def hides(p, x, z, yaw=0):
    with p.at(x, FLOOR, z, yaw):
        for s in (-1, 1):
            p.box((s * .75, .95, 0), (.08, 1.9, .08), TIMBER, OLD_OAK, along=1)
        for y in (.2, 1.85):
            p.box((0, y, 0), (1.6, .08, .08), TIMBER, OLD_OAK)
        hide = [(-.5, .4), (-.62, .75), (-.45, 1.0), (-.6, 1.55), (-.2, 1.65), (.2, 1.65), (.58, 1.5), (.45, 1.0), (.62, .7), (.5, .42), (0, .5)]
        for s in (-1, 1):
            for a, b in zip(hide, hide[1:] + hide[:1]):
                p.flat([(0, 1, s * .012), (*a, s * .012), (*b, s * .012)], CLOTH, (.66, .46, .3), (0, 0, s))
        for q in hide[::2]:
            p.beam((*q, 0), (math.copysign(.75, q[0] or 1), q[1], 0), .012, layer=WEAVE)
        p.solid((0, .95, 0), (1.6, 1.9, .2))


def mannequin(p, x, z, c=TEAL, yaw=0, s=1.0):
    with p.at(x, FLOOR, z, yaw, scale=s):
        p.lathe([(.22, 0), (.2, .04)], TIMBER, OLD_OAK, 9)
        p.lathe([(.03, .04), (.03, .8)], TIMBER, OLD_OAK, 6)
        p.lathe([(.34, .45), (.26, .8), (.17, 1.0), (.22, 1.25), (.2, 1.4), (.06, 1.5)], CLOTH, c, 11, caps=False)
        p.lathe([(.345, .44), (.35, .5)], CLOTH, OCHRE, 11, caps=False)
        p.lathe([(.05, 1.48), (.06, 1.6), (0, 1.64)], TIMBER, PALE_OAK, 7)


def piano(p, x, z, yaw=0):
    """The hall's strung bell-harp: a frame of wires and small bells."""
    with p.at(x, FLOOR, z, yaw):
        p.box((0, .5, 0), (1.9, .16, .8), TIMBER, OLD_OAK)
        for s in (-1, 1):
            p.box((s * .85, .22, 0), (.14, .45, .6), TIMBER, OLD_OAK, along=1)
            p.beam((s * .85, .55, -.2), (s * .85, 2.1 - (.5 if s > 0 else 0), -.2), .12, layer=GOLD, tint=PLAIN)
        p.beam((-.9, 2.1, -.2), (.9, 1.6, -.2), .12, layer=GOLD, tint=PLAIN)
        for i in range(15):
            q = -.75 + i * .107
            p.beam((q, .58, -.2), (q, 2.05 - (q + .9) * .27, -.2), .008, layer=METAL, tint=BRONZE)
        for i in range(6):
            bell(p, -.65 + i * .26, 1.78 - i * .07, -.08, .5 + .05 * i, True)
        p.solid((0, 1, 0), (1.9, 2, .8))
        p.spot("play", (0, 0, .8), 180)


def banner_wall(p, x, y, z, w=.9, h=2.0, a=TEAL, b=GOLD, yaw=0):
    """Cloth with the lake-fish roundel, hung on a wall facing +Z."""
    with p.at(x, y, z, yaw):
        p.beam((-w / 2 - .1, 0, .06), (w / 2 + .1, 0, .06), .06, layer=GOLD, tint=PLAIN)
        pts = [(-w / 2, 0), (w / 2, 0), (w / 2, -h * .85), (0, -h), (-w / 2, -h * .85)]
        p.flat([(q[0], q[1], .05) for q in pts], CLOTH, a, (0, 0, 1), kind=SWING)
        p.flat([(q[0], q[1], .045) for q in pts], CLOTH, a, (0, 0, -1), kind=SWING)
        for s in (-1, 1):
            p.flat([(s * w / 2, 0, .055), (s * (w / 2 - .07), 0, .055), (s * (w / 2 - .07), -h * .85, .055), (s * w / 2, -h * .85, .055)], CLOTH, OCHRE, (0, 0, 1), kind=SWING)
        c = -h * .42
        ring = [(math.cos(i * math.tau / 14) * w * .3, c + math.sin(i * math.tau / 14) * w * .3) for i in range(14)]
        inner = [(q[0] * .84, c + (q[1] - c) * .84) for q in ring]
        for i in range(14):
            j = (i + 1) % 14
            p.flat([(*ring[i], .058), (*ring[j], .058), (*inner[j], .058), (*inner[i], .058)], GOLD, PLAIN, (0, 0, 1), kind=SWING)
        k = w * .22
        fish = [(-1, .5), (-.55, .1), (0, .45), (.7, .25), (1, 0), (.7, -.25), (0, -.45), (-.55, -.1), (-1, -.5)]
        for f, g in zip(fish, fish[1:] + fish[:1]):
            p.flat([(0, c, .058), (f[0] * k, c + f[1] * k, .058), (g[0] * k, c + g[1] * k, .058)], GOLD, PLAIN, (0, 0, 1), kind=SWING)
