"""Things people keep at home, at work and in store, for the rooms of rooms.py.

Every maker draws in its own pen: back against the wall at z = 0, middle at
x = 0, reaching towards +Z, floor at FLOOR. ITEMS says how much floor each one
takes: (maker, width, depth, height, free floor wanted in front). Things with
height 0 lie on the floor; WALL holds what hangs on a wall and takes none.
"""
from furnish import *  # noqa: F403
from furnish import seat as chair, table  # noqa: F401

INK = (.16, .17, .22)
CLAYPOT, LEATHER = (.66, .4, .28), (.42, .27, .17)


def back(fn, off, *a, **k):
    """A maker of furnish.py drawn about its middle, moved off the wall."""
    return lambda p: fn(p, 0, off, *a, **k)


def use(p, c, verb, what):
    """Something the player can handle: region_interiors.gd knows each `what`."""
    p.info.setdefault("uses", []).append([*p._world(c), verb, what])


def wardrobe(p, tint=PLANK, w=1.25):
    with p.at(0, FLOOR, 0):
        p.box((0, 1.0, .29), (w, 1.9, .54), BOARDS, tint, along=1, vary=.03, grime=.2)
        p.box((0, 1.98, .29), (w + .14, .12, .66), TIMBER, OLD_OAK, along=0)
        p.box((0, .06, .29), (w + .08, .12, .6), TIMBER, OLD_OAK, along=0)
        for s in (-1, 1):
            p.box((s * w * .245, 1.0, .57), (w * .42, 1.62, .03), BOARDS, tuple(c * .86 for c in tint), along=1)
            p.lathe([(0, -.03), (.03, 0), (0, .03)], METAL, BRONZE, 6, (s * .06, 1.0, .61))
        p.solid((0, 1.0, .3), (w, 2.0, .6))


def trunk(p):
    """Only its place: region_interiors.gd sets the chest there (piece `chest`),
    so that it can be opened and stay open."""
    with p.at(0, FLOOR, .32):
        p.solid((0, .3, 0), (1.0, .6, .54))
        p.info.setdefault("chests", []).append([*p._world((0, 0, 0)), p._yaw()])


def chest():
    """A household chest and its lid, hinged at the back edge."""
    w, tint = 1.0, (.5, .34, .22)
    p = Piece("chest", 71)
    for x, z, a, b in ((0, .24, w, .05), (0, -.24, w, .05), (-w / 2 + .025, 0, .05, .44), (w / 2 - .025, 0, .05, .44)):
        p.box((x, .23, z), (a, .44, b), BOARDS, tint, along=0 if a > b else 2, grime=.2)
    p.box((0, .06, 0), (w - .06, .04, .46), BOARDS, tint, along=0)
    for i in range(3):  # blankets
        p.box((-.24 + i * .24, .2 + .03 * (i % 2), 0), (.23, .2, .38), CLOTH, (TEAL, CREAM, RED)[i], vary=.05)
    for k in (-.36, .36):
        for s in (-1, 1):
            p.box((k * w, .23, s * .27), (.06, .45, .015), METAL, IRON)
    p.info["float"] = True
    q = Piece("chest_lid", 72)
    q.box((0, .07, .265), (w + .02, .14, .53), BOARDS, tint, along=0, taper=.12)
    for k in (-.36, 0, .36):
        q.box((k * w, .075, .265), (.06, .15, .55), METAL, IRON)
    q.box((0, .0, .535), (.14, .16, .03), METAL, BRONZE)
    q.info["float"] = True


def covers():
    """A quilt with somebody under it: laid over whoever sleeps in a bed."""
    p = Piece("covers", 73)
    for z0, z1, w, h in ((-.52, -.4, .44, .30), (-.4, .1, .5, .36), (.1, .7, .46, .30), (.7, 1.0, .4, .34)):
        p.rock((0, .06, (z0 + z1) / 2), (w, h, (z1 - z0) * .85), CLOTH, (.46, .5, .56), 14, 7, .02, smooth=True)
    p.box((0, .24, -.5), (.8, .06, .22), CLOTH, CREAM, along=0)
    p.info["float"] = True


def drawers(p, tint=PLANK):
    with p.at(0, FLOOR, 0):
        p.box((0, .45, .25), (1.1, .86, .46), BOARDS, tint, along=0, vary=.03)
        p.box((0, .92, .25), (1.2, .07, .54), TIMBER, OLD_OAK, along=0)
        for r in range(3):
            p.box((0, .19 + r * .27, .49), (1.0, .22, .025), BOARDS, tuple(c * .88 for c in tint), along=0)
            for s in (-.28, .28):
                p.lathe([(0, -.025), (.025, 0), (0, .025)], METAL, BRONZE, 6, (s, .19 + r * .27, .52))
        candle(p, -.4, .955, .25)
        jars(p, .15, .955, .22, 0)
        p.solid((0, .47, .25), (1.1, .95, .5))


def washstand(p):
    with p.at(0, FLOOR, 0):
        p.box((0, .74, .24), (.8, .06, .46), TIMBER, PALE_OAK, along=0)
        for sx in (-.34, .34):
            for sz in (.06, .42):
                p.box((sx, .36, sz), (.05, .72, .05), TIMBER, PALE_OAK, along=1)
        p.lathe([(.09, 0), (.2, .11), (.22, .12)], SOIL, CREAM, 12, (-.08, .77, .25), caps=False)
        p.lathe([(.19, .08), (0, .08)], METAL, (.3, .46, .5), 12, (-.08, .77, .25), caps=False)
        p.lathe([(.06, 0), (.1, .1), (.05, .22), (.07, .27)], SOIL, SKY, 9, (.27, .77, .22))
        p.box((.42, .56, .24), (.02, .36, .26), CLOTH, WHITEWASH)
        p.lathe([(.12, 0), (.15, .3)], TIMBER, OLD_OAK, 9, (0, 0, .24))
        p.solid((0, .4, .24), (.8, .8, .48))


def dresser(p):
    """Plates on show above, the everyday below."""
    with p.at(0, FLOOR, 0):
        p.box((0, .43, .25), (1.5, .84, .46), BOARDS, PLANK, along=1, vary=.03, grime=.2)
        p.box((0, .88, .27), (1.6, .07, .56), TIMBER, OLD_OAK, along=0)
        for s in (-1, 1):
            p.box((s * .73, 1.45, .13), (.05, 1.1, .24), TIMBER, OLD_OAK, along=1)
            p.box((s * .37, .42, .485), (.62, .66, .025), BOARDS, TEAL, along=1)
        for r in range(2):
            y = 1.3 + r * .42
            p.box((0, y, .13), (1.46, .04, .24), TIMBER, OLD_OAK, along=0)
            for i in range(5):
                with p.at(-.56 + i * .28, y + .13, .08, pitch=82):
                    p.lathe([(.0, 0), (.08, .004), (.115, .025)], SOIL, p.R.choice([CREAM, WHITEWASH, SKY, ROSE]), 9)
        p.box((0, 2.0, .15), (1.6, .08, .34), TIMBER, OLD_OAK, along=0)
        for i in range(4):
            mug(p, -.5 + i * .2, .93, .3)
        pots(p, .45, .92, .26, 0)
        p.solid((0, 1.0, .25), (1.5, 2.0, .5))


def kitchen(p):
    """Block, board, knife, whatever is for supper."""
    with p.at(0, FLOOR, 0):
        p.box((0, .8, .36), (1.7, .1, .68), TIMBER, PALE_OAK, along=0)
        p.box((0, .3, .34), (1.5, .05, .5), TIMBER, OLD_OAK, along=0)
        for sx in (-.76, .76):
            for sz in (.08, .62):
                p.box((sx, .4, sz), (.1, .78, .1), TIMBER, OLD_OAK, along=1)
        p.box((-.3, .87, .4), (.46, .03, .3), BOARDS, PLANK, along=0)
        for i in range(5):
            p.rock((-.42 + i * .07, .9, .4 + p.R.uniform(-.06, .06)), (.05, .05, .05), SOIL, p.R.choice([(.86, .5, .2), (.6, .66, .3), (.8, .3, .24)]), 6, 4, .1, smooth=True)
        p.box((-.02, .895, .42), (.03, .015, .24), METAL, (.6, .62, .66))
        pots(p, .3, .85, .3, 0)
        p.lathe([(.1, 0), (.17, .1), (.18, .12)], SOIL, OCHRE, 11, (.6, .85, .38), caps=False)
        for i in range(4):
            loaves(p, .5 + (i % 2) * .09, .86 + (i // 2) * .06, .36, 0)
        for x in (-.5, 0, .45):
            (pots if x else lambda *a: p.lathe([(.16, 0), (.19, .2), (.16, .26)], METAL, COPPER, 11, (0, .33, .34)))(p, x, .33, .34, 0)
        p.solid((0, .42, .35), (1.7, .85, .7))
        p.spot("cook", (0, 0, 1.12), 180)


def stove(p):
    """A tiled stove, its flue going up through the ceiling."""
    with p.at(0, FLOOR, 0):
        p.box((0, .1, .5), (1.1, .2, .95), FLAG, PLAIN, along=0)
        p.box((0, .85, .48), (.9, 1.3, .78), GLAZED, (.8, .86, .84), along=0)
        p.box((0, 1.54, .48), (1.02, .1, .9), ASHLAR, PALE, along=0)
        p.box((0, 1.9, .44), (.62, .62, .56), GLAZED, (.8, .86, .84), along=0, taper=.1)
        p.lathe([(.12, 2.2), (.12, 4.0)], METAL, IRON, 9, (0, 0, .44), caps=False)
        p.box((0, .62, .885), (.5, .46, .03), METAL, IRON)
        p.flat([(-.17, .5, .905), (.17, .5, .905), (.17, .74, .905), (-.17, .74, .905)], METAL, (1, .46, .12), (0, 0, 1), kind=FIRE)
        p.lathe([(.12, 0), (.17, .1), (.1, .2), (.05, .22)], METAL, COPPER, 10, (.2, 1.6, .6))
        p.solid((0, 1.0, .48), (1.0, 2.0, .95))
        p.light((0, .8, 1.1), 1.5, 7.0, "fire")
        p.spot("warm", (0, 0, 1.75), 180)


def big_hearth(p):
    hearth(p, 0, 0, 0, 2.0, p.ceiling)


def cot(p, size="mid", quilt=TEAL, two=False):
    """A bed with its head at the wall."""
    L, W, h = {"small": (1.5, .8, .36), "mid": (2.1, 1.05, .46), "broad": (2.8, 1.9, .5), "round": (2.2, 2.2, .3)}[size]
    bed(p, 0, L / 2 + .06, 0, size, quilt)
    if two:
        p.info["spots"].pop()
        with p.at(0, FLOOR, L / 2 + .06):
            for s in (-1, 1):
                p.rock((s * .45, h + .18, -L / 2 + .3), (.36, .1, .2), CLOTH, WHITEWASH, 9, 4, .03, smooth=True)
                p.spot("sleep_broad", (s * .45, h + .2, 0), 0)


def bunk(p, quilt=TEAL):
    with p.at(0, FLOOR, 1.05):
        for sx in (-.5, .5):
            for sz in (-1, 1):
                p.box((sx, .95, sz), (.1, 1.9, .1), TIMBER, OLD_OAK, along=1)
        for y in (.4, 1.4):
            p.box((0, y, 0), (1.0, .1, 2.0), TIMBER, OLD_OAK, along=2)
            p.box((0, y + .1, 0), (.92, .14, 1.94), CLOTH, CREAM, along=2, vary=.03)
            p.box((0, y + .13, .3), (.96, .14, 1.3), CLOTH, quilt, along=0)
            p.rock((0, y + .2, -.72), (.32, .09, .18), CLOTH, WHITEWASH, 8, 4, .03, smooth=True)
        p.beam((.52, 0, .5), (.52, 1.6, .5), .05)
        for i in range(4):
            p.beam((.54, .3 + i * .35, .5), (.54, .3 + i * .35, .9), .04)
        p.solid((0, .95, 0), (1.1, 1.9, 2.1))
        p.spot("sleep_mid", (0, .65, 0), 0)


def loft(p):
    """The way up to rooms this milestone keeps shut: a steep stair and a hatch."""
    h = p.ceiling
    with p.at(0, FLOOR, 0):
        n = 9
        for s in (-1, 1):
            p.beam((s * .4, 0, 1.45), (s * .4, h - .2, .35), .09, .2)
        for i in range(n):
            k = (i + .7) / n
            p.box((0, k * (h - .2), 1.45 - 1.1 * k), (.76, .05, .22), TIMBER, OLD_OAK, along=0)
        p.box((0, h - .2, .55), (1.0, .06, 1.05), BOARDS, PLANK, along=2)
        for x in (-.52, .52):
            p.box((x, h - .22, .55), (.08, .12, 1.15), TIMBER, OLD_OAK)
        p.box((0, h - .26, .95), (.16, .05, .05), METAL, IRON)
        p.solid((0, .9, .8), (.95, 1.8, 1.4))
        use(p, (0, 1.4, 1.5), "Try the hatch", "loft")
        p.spot("loft", (0, 0, 1.95), 180)


def armchair(p, tint=RED):
    with p.at(0, FLOOR, .42):
        p.box((0, .28, 0), (.86, .3, .74), CLOTH, tint, along=0, vary=.04)
        p.box((0, .47, .05), (.62, .12, .66), CLOTH, tuple(min(1, c * 1.2) for c in tint), along=0)
        p.box((0, .86, -.3), (.84, .72, .2), CLOTH, tint, along=0, vary=.04, taper=.1)
        for s in (-1, 1):
            p.box((s * .4, .5, .02), (.16, .32, .72), CLOTH, tint, along=2)
            for z in (-.3, .3):
                p.box((s * .36, .07, z), (.08, .14, .08), TIMBER, OLD_OAK)
        p.solid((0, .5, -.05), (.95, .95, .75))
        p.spot("sit_broad", (0, .52, .1), 0)


def clock(p):
    with p.at(0, FLOOR, 0):
        p.box((0, .3, .2), (.52, .6, .38), BOARDS, PLANK, along=1)
        p.box((0, 1.05, .19), (.38, .95, .3), BOARDS, PLANK, along=1)
        p.box((0, 1.05, .345), (.24, .78, .012), GLASS, INK)
        p.box((0, 1.8, .2), (.54, .56, .38), BOARDS, PLANK, along=1)
        p.box((0, 2.12, .2), (.62, .08, .46), TIMBER, OLD_OAK, along=0)
        with p.at(0, 1.8, .4, pitch=90):
            p.lathe([(0, 0), (.2, 0), (.22, .02)], CLOTH, CREAM, 14)
        p.beam((0, 1.8, .43), (.1, 1.9, .43), .02, layer=METAL, tint=IRON)
        p.beam((0, 1.8, .43), (-.03, 1.66, .43), .015, layer=METAL, tint=IRON)
        p.beam((0, 1.4, .355), (0, .86, .355), .012, layer=GOLD, tint=PLAIN)
        p.lathe([(0, -.05), (.06, 0), (0, .05)], GOLD, PLAIN, 9, (0, .84, .36))
        p.solid((0, 1.05, .2), (.54, 2.1, .4))
        use(p, (0, 1.5, .5), "Read the clock", "clock")


def easel(p, view=0):
    with p.at(0, FLOOR, .45):
        for s in (-1, 1):
            p.beam((s * .42, 0, .22), (s * .06, 1.85, -.08), .05, tint=PALE_OAK)
        p.beam((0, 0, -.42), (0, 1.8, -.1), .05, tint=PALE_OAK)
        p.box((0, .74, .17), (.8, .05, .1), TIMBER, PALE_OAK, along=0)
        with p.at(0, 1.18, .12, pitch=-9):
            canvas(p, .92, .74, view)
        p.box((.5, .5, .1), (.3, .03, .22), BOARDS, PLANK)
        for i in range(5):
            p.lathe([(.022, 0), (.02, .06)], CLOTH, (TEAL, OCHRE, RED, SKY, SAGE)[i], 6, (.4 + i * .05, .52, .1))
        p.solid((0, .8, 0), (.9, 1.6, .8))
        p.spot("work_counter", (0, 0, .95), 180)


def canvas(p, w, h, view=0):
    """A small painting: lake, hill, tower or flowers."""
    p.box((0, 0, 0), (w, h, .03), CLOTH, CREAM)
    sky = [(.62, .74, .84), (.9, .72, .5), (.5, .56, .74), (.78, .8, .74)][view % 4]
    q = lambda pts, c, z: p.flat([(a * w * .47, b * h * .46, z) for a, b in pts], CLOTH, c, (0, 0, 1))
    q([(-1, -1), (1, -1), (1, 1), (-1, 1)], sky, .018)
    if view % 4 == 0:
        q([(-1, -1), (1, -1), (1, -.1), (-1, -.1)], (.24, .42, .5), .020)
        q([(-1, -.1), (-.3, .3), (.2, -.1)], (.34, .44, .4), .021)
        q([(.2, -.3), (.6, -.3), (.42, .5)], WHITEWASH, .022)
    elif view % 4 == 1:
        q([(-1, -1), (1, -1), (1, -.3), (.2, .1), (-1, -.4)], (.46, .5, .24), .020)
        q([(.35, .05), (.6, .05), (.6, .6), (.47, .8), (.35, .6)], (.62, .5, .42), .021)
    elif view % 4 == 2:
        q([(-1, -1), (1, -1), (1, -.5), (-1, -.4)], (.2, .26, .34), .020)
        q([(-.14, -.45), (.14, -.45), (.12, .6), (0, .85), (-.12, .6)], (.84, .8, .74), .021)
        q([(-.05, .3), (.05, .3), (.05, .5), (-.05, .5)], (.95, .75, .35), .023)
    else:
        q([(-.16, -.9), (.16, -.9), (.24, -.3), (-.24, -.3)], (.3, .48, .56), .020)
        for i in range(7):
            a = i * .9
            x, y = math.cos(a) * .42 * (i % 3 + 1) / 3, .25 + math.sin(a) * .4 * (i % 3 + 1) / 3
            q([(x - .13, y), (x, y - .17), (x + .13, y), (x, y + .17)], [RED, OCHRE, (.6, .4, .7), WHITEWASH][i % 4], .021 + i * .0006)


def telescope(p):
    with p.at(0, FLOOR, .6):
        for i in range(3):
            a = i * math.tau / 3
            p.beam((0, 1.1, 0), (math.sin(a) * .42, 0, math.cos(a) * .42), .05, tint=OLD_OAK)
        p.tube([(-.05, 1.05, .45), (0, 1.25, 0), (.06, 1.55, -.42)], [.045, .07, .1], METAL, BRONZE, 10)
        p.lathe([(.08, -.06), (.08, .06)], GOLD, PLAIN, 9, (0, 1.16, 0))
        p.solid((0, .7, 0), (.7, 1.4, .8))
        use(p, (0, 1.2, .5), "Look through the telescope", "telescope")


def globe(p):
    with p.at(0, FLOOR, .4):
        p.lathe([(.26, 0), (.24, .05), (.05, .09), (.05, .55)], TIMBER, OLD_OAK, 10)
        for i in range(12):
            a, b = i * math.tau / 12, (i + 1) * math.tau / 12
            p.beam((math.cos(a) * .4, .92 + math.sin(a) * .4, 0), (math.cos(b) * .4, .92 + math.sin(b) * .4, 0), .03, layer=GOLD, tint=PLAIN)
        p.lathe([(0, -.34), (.2, -.27), (.33, -.08), (.33, .08), (.2, .27), (0, .34)], CLOTH, (.36, .5, .56), 14, (0, .92, 0), caps=False)
        p.solid((0, .6, 0), (.6, 1.2, .6))


def weapon_rack(p, w=1.6):
    with p.at(0, FLOOR, 0):
        for y in (.5, 1.35):
            p.box((0, y, .1), (w, .1, .14), TIMBER, OLD_OAK, along=0)
        for s in (-1, 1):
            p.box((s * (w / 2 - .05), .8, .08), (.1, 1.6, .12), TIMBER, OLD_OAK, along=1)
        for i in range(5):
            x = -w / 2 + .25 + i * (w - .5) / 4
            if i % 2:
                p.beam((x, 0, .24), (x, 2.0, .13), .04, tint=PALE_OAK)
                p.lathe([(.05, 1.98), (.06, 2.06), (0, 2.3)], METAL, (.62, .64, .68), 5, (x, 0, .13))
            else:
                p.box((x, .95, .2), (.07, .9, .02), METAL, (.6, .62, .66), along=1)
                p.box((x, 1.42, .2), (.26, .05, .05), METAL, BRONZE)
                p.box((x, 1.54, .2), (.04, .2, .04), CLOTH, LEATHER)
        p.solid((0, 1.0, .15), (w, 2.0, .34))


def armour_stand(p):
    with p.at(0, FLOOR, .35):
        p.lathe([(.24, 0), (.22, .05), (.035, .06), (.035, 1.7)], TIMBER, OLD_OAK, 9)
        p.lathe([(.26, .78), (.24, 1.0), (.3, 1.3), (.2, 1.46), (.1, 1.5)], METAL, (.5, .53, .57), 12, caps=False)
        for s in (-1, 1):
            p.rock((s * .33, 1.36, 0), (.14, .11, .15), METAL, (.46, .49, .53), 8, 4, .02, smooth=True)
        p.lathe([(.14, 1.62), (.15, 1.74), (.1, 1.88), (0, 1.93)], METAL, (.5, .53, .57), 11, caps=False)
        p.lathe([(.27, .74), (.29, .9)], CLOTH, TEAL, 12, caps=False)
        p.solid((0, .9, 0), (.6, 1.8, .5))


def crates(p, n=4, fill="apples"):
    with p.at(0, FLOOR, .42):
        for i in range(n):
            crate(p, -.42 + (i % 2) * .74, 0, .62 if i < 2 else .5, .0 if i < 2 else .62, p.R.uniform(-8, 8), fill=None)
        p.solid((-.05, .5, 0), (1.45, 1.0, .75))


def barrels(p, n=3):
    with p.at(0, FLOOR, .42):
        for i in range(n):
            barrel(p, (i - (n - 1) / 2) * .72, p.R.uniform(-.03, .03), 1.0, open_top=i == 1)
        p.solid((0, .45, 0), (n * .72, .9, .66))


def sacks(p, n=5):
    with p.at(0, FLOOR, .4):
        for i in range(n):
            sack(p, -.5 + (i % 3) * .48 + (i // 3) * .22, (i // 3) * -.06, .0 if i < 3 else .42, 30 * i, lying=i >= 3)
        p.solid((0, .35, 0), (1.5, .7, .6))


def hay(p):
    with p.at(0, FLOOR, .7):
        p.rock((0, .35, 0), (.95, .62, .65), THATCH, (.9, .78, .44), 11, 6, .12)
        p.beam((.5, .3, .3), (.75, 1.7, .55), .04, tint=PALE_OAK)
        p.solid((0, .45, 0), (1.6, .9, 1.1))


def churn(p):
    with p.at(0, FLOOR, .35):
        p.lathe([(.22, 0), (.17, .7), (.2, .78)], TIMBER, PALE_OAK, 11)
        p.beam((0, .78, 0), (0, 1.35, 0), .035, tint=OLD_OAK)
        for k in (.12, .6):
            p.lathe([(.225 - k * .06, k - .02), (.225 - k * .06, k + .02)], METAL, IRON, 11, caps=False)
        for x in (-.42, .42):
            p.lathe([(.14, 0), (.17, .22), (.13, .3)], METAL, (.66, .68, .7), 10, (x, 0, .02))
        p.solid((0, .4, 0), (1.1, .8, .5))


def cheeses(p, x, y, z, r):
    s = p.R.uniform(.1, .15)
    c = p.R.choice([(.92, .78, .42), (.86, .66, .3), (.94, .88, .7)])
    for i in range(p.R.randint(1, 2)):
        p.lathe([(s, 0), (s * 1.04, .05), (s, .1)], CLOTH, c, 11, (x + s, y + i * .1, z))
    return s * 2.15


def bottles(p, x, y, z, r):
    s = p.R.uniform(.035, .05)
    h = p.R.uniform(.2, .3)
    c = p.R.choice([(.2, .34, .26), (.34, .22, .14), (.44, .5, .5), (.5, .2, .18)])
    p.lathe([(s, 0), (s, h * .6), (s * .4, h * .78), (s * .42, h)], GLASS, c, 7, (x, y, z + p.R.uniform(-.05, .05)))
    return s * 2.6


def yarns(p, x, y, z, r):
    s = p.R.uniform(.07, .1)
    p.rock((x + s, y + s * .9, z), (s, s, s), WEAVE, p.R.choice([TEAL, OCHRE, RED, ROSE, SAGE, SKY, CREAM]), 8, 5, .05, smooth=True)
    return s * 2.1


def oddments(p, x, y, z, r):
    """One of everything: what a pawn shop or a curious person collects."""
    return p.R.choice([jars, pots, books, gems, bottles, boots, clocks_small, toys])(p, x, y, z, r)


def clocks_small(p, x, y, z, r):
    p.box((x + .09, y + .12, z), (.18, .24, .12), BOARDS, p.R.choice([PLANK, TEAL, ROSE]), along=1)
    with p.at(x + .09, y + .14, z + .065, pitch=90):
        p.lathe([(0, 0), (.06, 0), (.07, .008)], GOLD, CREAM, 10)
    return .22


def toys(p, x, y, z, r):
    k = p.R.randint(0, 2)
    c = p.R.choice([RED, TEAL, OCHRE, SAGE])
    if k == 0:   # boat
        p.box((x + .11, y + .04, z), (.2, .06, .09), BOARDS, c, along=0, taper=-.1)
        p.flat([(x + .11, y + .08, z), (x + .2, y + .08, z), (x + .11, y + .26, z)], CLOTH, CREAM, (0, 0, 1))
    elif k == 1:  # horse on wheels
        p.box((x + .1, y + .12, z), (.16, .08, .06), BOARDS, c)
        p.box((x + .17, y + .2, z), (.05, .12, .05), BOARDS, c)
        for s in (.04, .16):
            p.box((x + s, y + .05, z), (.03, .1, .06), TIMBER, OLD_OAK)
    else:        # blocks
        for i in range(3):
            p.box((x + .05 + (i % 2) * .08, y + .035 + (i // 2) * .07, z), (.07, .07, .07), BOARDS, (RED, OCHRE, SKY)[i])
    return .26


def maps(p, x, y, z, r):
    """Rolled charts, ends out."""
    for i in range(3):
        with p.at(x + .05 + (i % 2) * .05, y + .035 + (i // 2) * .05, z, pitch=90):
            p.lathe([(.028, -.16), (.028, .17)], CLOTH, p.vary(CREAM, .2), 7)
    return .16


def helmets(p, x, y, z, r):
    p.lathe([(.11, 0), (.12, .07), (.08, .18), (0, .22)], METAL, p.R.choice([(.5, .53, .57), BRONZE]), 10, (x + .13, y, z), caps=False)
    return .3


def ropes(p, x, y, z, r):
    rope(p, x + .15, z, y, .12, 2)
    return .34


def toolwall(p):
    """A bench under a board of hung tools."""
    workbench(p, 0, .42, 1.9, 0, lambda q, x, y, z, i: tools(q, x, y, z, i))
    with p.at(0, 0, 0):
        p.box((0, 1.75, .03), (1.8, .8, .04), BOARDS, PLANK, along=0)
        for i in range(8):
            x = -.75 + i * .21
            h = p.R.uniform(.25, .45)
            p.beam((x, 2.05, .08), (x, 2.05 - h, .08), .03, tint=PALE_OAK)
            p.box((x, 2.05 - h, .085), (p.R.choice([.05, .12, .16]), .08, .04), METAL, IRON)


def spinning_wheel(p):
    with p.at(0, FLOOR, .5):
        p.box((0, .42, 0), (.9, .07, .22), TIMBER, PALE_OAK, along=0)
        for x, z in ((-.38, -.12), (-.38, .12), (.4, 0)):
            p.beam((x * .9, .42, z * .4), (x, 0, z * 1.4), .05)
        for i in range(12):
            a, b = i * math.tau / 12, (i + 1) * math.tau / 12
            p.beam((.18 + math.cos(a) * .4, .92 + math.sin(a) * .4, 0), (.18 + math.cos(b) * .4, .92 + math.sin(b) * .4, 0), .035, tint=PALE_OAK)
            if i % 2:
                p.beam((.18, .92, 0), (.18 + math.cos(a) * .4, .92 + math.sin(a) * .4, 0), .018, tint=PALE_OAK)
        p.lathe([(.02, .45), (.07, .75), (.02, 1.05)], WEAVE, CREAM, 8, (-.38, .1, 0))
        p.solid((0, .6, 0), (1.1, 1.2, .4))
        p.spot("work_counter", (0, 0, .85), 180)


def basket_bed(p):
    """For the household animal."""
    with p.at(0, FLOOR, .4):
        p.lathe([(.32, 0), (.38, .13), (.33, .16)], WEAVE, PLAIN, 12, caps=False)
        p.lathe([(.32, .06), (0, .08)], CLOTH, ROSE, 12, caps=False)
        p.lathe([(.07, 0), (.1, .05)], SOIL, SKY, 9, (.55, 0, .05))


def plant(p):
    with p.at(0, FLOOR, .35):
        p.lathe([(.16, 0), (.24, .32), (.26, .36)], SOIL, p.R.choice([CLAYPOT, (.36, .5, .52), HONEY]), 11)
        for i in range(9):
            a = i * 2.4
            p.rock((math.cos(a) * .2, .55 + i * .07, math.sin(a) * .2), (.17, .13, .17), GRASS, (.42, .6, .32), 6, 4, .25)
        p.solid((0, .4, 0), (.45, .8, .45))


def rods(p):
    """Fishing rods in a stand, creel and boots under them."""
    with p.at(0, FLOOR, 0):
        p.box((0, 1.2, .08), (.9, .1, .12), TIMBER, OLD_OAK, along=0)
        for i in range(4):
            x = -.3 + i * .2
            p.beam((x, .02, .26), (x + .04, 2.35, .08), .024, tint=PALE_OAK)
        p.lathe([(.16, 0), (.2, .2), (.13, .28)], WEAVE, PLAIN, 10, (-.2, 0, .24))
        boots(p, .1, 0, .24, 0)
        p.solid((0, .7, .2), (.95, 1.4, .4))


def lute(p):
    with p.at(0, FLOOR, .3, pitch=-9):
        p.rock((0, .42, 0), (.2, .28, .1), BOARDS, (.7, .46, .24), 11, 6, .02, smooth=True)
        p.box((0, .95, .04), (.06, .66, .04), TIMBER, OLD_OAK, along=1)
        p.box((0, 1.3, .0), (.1, .16, .04), TIMBER, OLD_OAK)
        for i in range(4):
            p.beam((-.02 + i * .013, .32, .11), (-.02 + i * .013, 1.25, .07), .004, layer=METAL, tint=BRONZE)
    use(p, (0, 1.0, .5), "Pluck the strings", "strings")


def drum(p):
    with p.at(0, FLOOR, .4):
        p.lathe([(.27, 0), (.33, .3), (.29, .6)], BOARDS, RED, 14, caps=False)
        p.lathe([(.3, .59), (0, .61)], CLOTH, CREAM, 14, caps=False)
        for k in (.03, .57):
            p.lathe([(.32, k - .03), (.32, k + .03)], TIMBER, OLD_OAK, 14, caps=False)
        p.solid((0, .3, 0), (.6, .6, .6))
        use(p, (0, .8, .2), "Tap the drum", "drum")


def harp(p):
    piano(p, 0, .5)
    use(p, (0, 1.4, .7), "Touch the bell-harp", "strings")


def chess(p):
    with p.at(0, 0, .95):
        table(p, 0, 0, .8, .8, FLOOR, 0, .72)
        y = FLOOR + .76
        for i in range(8):
            for j in range(8):
                if (i + j) % 2:
                    a, b = -.24 + i * .06, -.24 + j * .06
                    p.flat([(a, y, b), (a + .06, y, b), (a + .06, y, b + .06), (a, y, b + .06)], BOARDS, INK, (0, 1, 0))
        for i in range(12):
            s, c = (-1, CREAM) if i % 2 else (1, INK)
            p.lathe([(.02, 0), (.01, .05), (.016, .07), (0, .09)], CLOTH, c, 6, (-.21 + (i * 5 % 8) * .06, y, s * (.09 + .06 * (i % 3))))
        p.solid((0, .45, 0), (.8, .8, .8))
        chair(p, 0, -.72, 0)
        chair(p, 0, .72, 180)
        use(p, (0, 1.1, 0), "Look at the board", "chess")


def supper(p, sizes=("mid", "mid"), meal=True):
    w = 1.7 if len(sizes) > 2 else 1.2
    dining(p, 0, 1.2, 0, w, sizes, meal)
    p.light((0, 1.3, 1.2), .6, 4.5)


def millstones(p):
    """A pair of stones on their bed, the shaft going up through the ceiling."""
    with p.at(0, FLOOR, .8):
        p.lathe([(.78, 0), (.78, .4)], TIMBER, OLD_OAK, 14)
        p.lathe([(.7, .4), (.7, .62)], ROCK, PLAIN, 16)
        p.lathe([(.68, .66), (.68, .9), (.2, .95)], ROCK, PALE, 16)
        p.lathe([(.08, .9), (.08, p.ceiling - FLOOR)], TIMBER, OLD_OAK, 8, caps=False)
        p.box((0, 1.45, 0), (.6, .4, .6), BOARDS, PLANK, taper=-.35)
        for s in (-1, 1):
            p.beam((s * .62, .4, 0), (s * .3, 1.3, 0), .07, tint=OLD_OAK)
        p.box((.62, .3, .5), (.3, .4, .3), WEAVE, CREAM, taper=.1)
        p.solid((0, .6, 0), (1.45, 1.2, 1.45))
        p.spot("work_counter", (0, 0, 1.25), 180)


def bench_seat(p, tint=OLD_OAK):
    with p.at(0, FLOOR, .32):
        p.box((0, .46, 0), (1.7, .07, .5), TIMBER, tint, along=0)
        for s in (-.7, .7):
            p.box((s, .22, 0), (.1, .44, .42), TIMBER, tint, along=1)
        p.solid((0, .25, 0), (1.7, .5, .5))
        for s in (-.45, .45):
            p.spot("sit_mid", (s, .47, .02), 0)


def model_stand(p):
    """A model ship on a small table."""
    with p.at(0, FLOOR, .35):
        table(p, 0, 0, .9, .5, 0, 0, .78)
        with p.at(0, .86, 0):
            p.box((0, .07, 0), (.56, .1, .15), BOARDS, RED, along=0, taper=-.15)
            p.box((0, .13, 0), (.6, .02, .17), BOARDS, PALE_OAK, along=0)
            for x, h in ((-.14, .42), (.1, .5)):
                p.beam((x, .1, 0), (x, h + .06, 0), .012)
                p.flat([(x - .12, .2, 0), (x + .1, .2, 0), (x + .07, h, 0), (x - .08, h, 0)], CLOTH, CREAM, (0, 0, 1))
                p.flat([(x - .12, .2, -.003), (x + .1, .2, -.003), (x + .07, h, -.003), (x - .08, h, -.003)], CLOTH, CREAM, (0, 0, -1))
        p.solid((0, .5, 0), (.9, 1.0, .5))


def candle_altar(p):
    """A quiet place: lights, flowers, a bell. No creed is written down yet."""
    with p.at(0, FLOOR, .45):
        p.box((0, .45, 0), (2.0, .9, .7), ASHLAR, PALE, along=0)
        p.box((0, .94, 0), (2.2, .08, .84), ASHLAR, IVORY, along=0)
        p.box((0, .985, 0), (.9, .012, .86), CLOTH, TEAL)
        for i in range(9):
            candle(p, -.95 + i * .24, .98, p.R.uniform(-.2, .2))
        bell(p, 0, 1.5, 0, .8, True)
        for s in (-1, 1):
            p.beam((s * .35, .98, 0), (s * .35, 1.7, 0), .05)
        p.beam((-.45, 1.7, 0), (.45, 1.7, 0), .06)
        p.solid((0, .5, 0), (2.0, 1.0, .75))
        p.light((0, 1.4, .4), 1.2, 7)
        use(p, (0, 1.2, .6), "Light a candle", "candle")


def pew(p):
    with p.at(0, FLOOR, .3):
        p.box((0, .45, 0), (2.2, .07, .46), TIMBER, OLD_OAK, along=0)
        p.box((0, .82, -.24), (2.2, .3, .06), BOARDS, PLANK, along=0)
        for s in (-1.05, 0, 1.05):
            p.box((s, .48, -.03), (.08, .96, .5), TIMBER, OLD_OAK, along=1)
        p.solid((0, .5, 0), (2.2, 1.0, .56))
        for s in (-.55, .55):
            p.spot("sit_mid", (s, .46, .04), 0)


def beehive(p):
    with p.at(0, FLOOR, .35):
        p.lathe([(.26, 0), (.32, .15), (.3, .35), (.18, .55), (0, .62)], WEAVE, (.86, .7, .4), 12)
        p.box((0, .06, .31), (.12, .06, .04), TIMBER, DARK_OAK)
        p.solid((0, .3, 0), (.6, .6, .6))


def bird_perch(p):
    with p.at(0, FLOOR, .35):
        p.lathe([(.2, 0), (.18, .04), (.025, .05), (.025, 1.5)], TIMBER, OLD_OAK, 9)
        p.beam((-.32, 1.5, 0), (.32, 1.5, 0), .045)
        for i in range(3):
            p.lathe([(.05, 0), (.06, .05)], METAL, BRONZE, 8, (-.3 + i * .3, 1.36 if i % 2 else 1.4, 0))
        p.solid((0, .7, 0), (.4, 1.4, .4))


# --- On the walls ---------------------------------------------------------------

def framed(view):
    def draw(p):
        with p.at(0, 1.75, .05):
            canvas(p, .8, .6, view)
            for s in (-1, 1):
                p.box((s * .42, 0, 0), (.06, .7, .06), GOLD, PLAIN)
                p.box((0, s * .32, 0), (.88, .06, .06), GOLD, PLAIN)
    return draw


def wall_map(p):
    with p.at(0, 1.75, .04):
        p.box((0, 0, 0), (1.1, .78, .015), CLOTH, (.88, .8, .62))
        q = lambda pts, c, z: p.flat([(a * .5, b * .34, z) for a, b in pts], CLOTH, c, (0, 0, 1))
        q([(-.2, -.9), (.9, -.9), (.95, .1), (.4, .3), (-.1, -.2)], (.45, .6, .64), .012)
        q([(-.9, .3), (-.4, .2), (-.3, .8), (-.8, .9)], (.6, .64, .42), .012)
        q([(-.9, -.8), (-.5, -.9), (-.35, -.4), (-.8, -.2)], (.76, .66, .36), .012)
        for i in range(8):
            q([(-.7 + i * .16, .05), (-.62 + i * .16, .05), (-.62 + i * .16, .1), (-.7 + i * .16, .1)], RED, .014)
        for s in (-1, 1):
            p.box((0, s * .4, .01), (1.2, .05, .05), TIMBER, OLD_OAK, along=0)


def pegs(p):
    p.box((0, 1.75, .04), (1.0, .1, .05), TIMBER, OLD_OAK, along=0)
    for i, c in enumerate((TEAL, LEATHER, OCHRE, RED)):
        x = -.36 + i * .24
        p.beam((x, 1.75, .05), (x, 1.78, .14), .025, tint=PALE_OAK)
        if i != 2:
            p.box((x, 1.42, .11), (.2, .62, .1), CLOTH, p.vary(c, .2), taper=.25, along=1)
        else:
            p.lathe([(.16, 0), (.1, .03), (.09, .12), (0, .15)], WEAVE, PLAIN, 10, (x, 1.7, .12))


def wall_shelf(fill):
    def draw(p):
        p.box((0, 1.6, .14), (1.1, .04, .26), TIMBER, OLD_OAK, along=0)
        for s in (-.42, .42):
            p.beam((s, 1.58, .22), (s, 1.38, .03), .035)
        x = -.5
        while x < .38:
            x += fill(p, x, 1.62, .14, 0)
    return draw


def herbs(p):
    p.beam((-.55, 2.1, .14), (.55, 2.1, .14), .03)
    for i in range(6):
        x = -.46 + i * .18
        c = [SAGE, (.4, .5, .28), (.6, .46, .6), (.7, .66, .36)][i % 4]
        p.lathe([(.015, 2.1), (.03, 1.98), (.09, 1.74), (.04, 1.64)], GRASS, c, 6, (x, 0, .14), vary=.2)


def nets(p):
    net(p, -.8, .8, 1.2, 2.2, .06, .1)
    for i in range(5):
        p.rock((-.7 + i * .35, 1.28 + (i % 2) * .12, .1), (.06, .06, .06), BARK, p.R.choice([RED, OCHRE, (.6, .44, .3)]), 6, 4, .1)


def wall_clocks(p):
    for i in range(5):
        x, y, s = -.6 + i * .3, 1.7 + (i % 2) * .28, .11 + (i % 3) * .025
        with p.at(x, y, .05, pitch=90):
            p.lathe([(s * 1.2, -.02), (s * 1.2, .02), (s, .025), (0, .025)], TIMBER if i % 2 else GOLD, OLD_OAK if i % 2 else PLAIN, 12)
            p.lathe([(0, .028), (s * .95, .028)], CLOTH, CREAM, 12, caps=False)
        p.beam((x, y, .085), (x + s * .6, y + s * .4, .085), .012, layer=METAL, tint=IRON)
        p.beam((x, y, .085), (x - s * .1, y + s * .7, .085), .01, layer=METAL, tint=IRON)


def ribbons(p):
    """Fair prizes and children's drawings, pinned in a row."""
    for i in range(6):
        x = -.6 + i * .24
        if i % 2:
            p.box((x, 1.7, .03), (.2, .26, .008), CLOTH, CREAM)
            p.flat([(x - .05, 1.66, .036), (x + .06, 1.66, .036), (x, 1.76, .036)], CLOTH, p.R.choice([RED, TEAL, OCHRE]), (0, 0, 1))
        else:
            with p.at(x, 1.76, .03, pitch=90):
                p.lathe([(.07, 0), (.05, .015), (0, .015)], CLOTH, p.R.choice([RED, SKY, OCHRE]), 9)
            p.flat([(x - .03, 1.72, .03), (x + .03, 1.72, .03), (x + .05, 1.5, .03), (x - .05, 1.5, .03)], CLOTH, RED, (0, 0, 1))


def sconce(p):
    p.box((0, 1.95, .04), (.14, .3, .06), METAL, BRONZE)
    candle(p, 0, 1.94, .12)
    p.light((0, 2.1, .4), .8, 5.5)


def notice(p):
    p.box((0, 1.7, .04), (1.3, .9, .05), BOARDS, PLANK, along=0)
    for i in range(7):
        x, y = -.45 + (i % 4) * .3, 1.9 - (i // 4) * .4
        p.box((x, y, .072), (.22, p.R.uniform(.24, .32), .006), CLOTH, p.vary(CREAM, .12))
        p.box((x, y + .1, .08), (.025, .025, .02), METAL, RED)


SHELF = {"books": books, "jars": jars, "pots": pots, "cloths": cloths, "boots": boots, "tools": tools, "gems": gems, "loaves": loaves,
         "cheeses": cheeses, "bottles": bottles, "yarns": yarns, "oddments": oddments, "clocks": clocks_small, "toys": toys, "maps": maps,
         "helmets": helmets, "ropes": ropes}

ITEMS = {
    "hearth": (big_hearth, 2.3, 1.1, 3.0, .9), "stove": (stove, 1.1, .95, 3.0, .9),
    "bed_small": (lambda p: cot(p, "small", p.quilt), .95, 1.6, 1.1, 0), "bed_mid": (lambda p: cot(p, "mid", p.quilt), 1.2, 2.25, 1.1, 0),
    "bed_broad": (lambda p: cot(p, "broad", p.quilt), 2.05, 2.95, 1.1, 0), "bed_two": (lambda p: cot(p, "broad", p.quilt, True), 2.05, 2.95, 1.1, 0),
    "bed_round": (lambda p: cot(p, "round", p.quilt), 2.35, 2.35, .8, 0), "bunk": (lambda p: bunk(p, p.quilt), 1.2, 2.15, 1.95, 0),
    "loft": (loft, 1.05, 1.6, 3.0, .8), "wardrobe": (wardrobe, 1.45, .65, 2.1, .7), "wardrobe_blue": (lambda p: wardrobe(p, (.34, .48, .56)), 1.45, .65, 2.1, .7),
    "trunk": (trunk, 1.1, .6, .6, .6), "drawers": (drawers, 1.25, .55, 1.0, .6), "washstand": (washstand, .95, .5, 1.05, .6),
    "dresser": (dresser, 1.65, .56, 2.1, .7), "kitchen": (kitchen, 1.8, .72, 1.05, .8), "armchair": (armchair, 1.0, .85, 1.2, .5),
    "armchair_blue": (lambda p: armchair(p, (.26, .4, .5)), 1.0, .85, 1.2, .5), "clock": (clock, .65, .45, 2.2, .5),
    "easel": (easel, 1.1, .95, 1.6, .7), "easel_tower": (lambda p: easel(p, 2), 1.1, .95, 1.6, .7), "easel_flowers": (lambda p: easel(p, 3), 1.1, .95, 1.6, .7),
    "telescope": (telescope, .9, 1.1, 1.6, .5), "globe": (globe, .8, .8, 1.3, .3), "weapon_rack": (weapon_rack, 1.65, .4, 2.3, .6),
    "armour_stand": (armour_stand, .8, .7, 1.95, .3), "crates": (crates, 1.6, .85, 1.1, .3), "barrels": (barrels, 2.2, .8, 1.0, .4),
    "sacks": (sacks, 1.6, .8, .8, .3), "hay": (hay, 1.9, 1.35, 1.0, .3), "churn": (churn, 1.2, .65, 1.3, .4), "toolwall": (toolwall, 2.0, .85, 2.2, .9),
    "spinning_wheel": (spinning_wheel, 1.2, .8, 1.3, .8), "basket_bed": (basket_bed, 1.2, .8, .15, 0), "plant": (plant, .7, .7, 1.2, 0),
    "rods": (rods, 1.0, .45, 2.3, .4), "lute": (lute, .5, .5, 1.3, .3), "drum": (drum, .75, .8, .6, .3), "harp": (harp, 2.0, .95, 2.1, .9),
    "chess": (chess, 1.0, 1.95, .9, .5), "bench": (bench_seat, 1.75, .6, .5, .5), "model": (model_stand, 1.0, .65, 1.4, .4),
    "altar": (candle_altar, 2.2, .95, 1.6, 1.0), "beehive": (beehive, .8, .75, .7, .3), "perch": (bird_perch, .75, .65, 1.5, .3),
    "loom": (back(loom, .55), 1.9, 1.2, 1.9, .8), "still": (back(still, .5), 2.4, .95, 1.6, .9), "mannequin": (back(mannequin, .4), .8, .8, 1.7, .3),
    "tub": (back(tub, .7), 1.4, 1.4, .7, .3), "hides": (back(hides, .3), 1.7, .5, 1.9, .6), "anvil": (back(anvil, .6), 1.4, .9, 1.0, .8),
    "workbench": (back(workbench, .42, 1.9), 2.0, .85, .95, .9), "potbench": (back(workbench, .42, 1.9, 0, on_top(pots)), 2.0, .85, .95, .9),
    "clockbench": (back(workbench, .42, 1.9, 0, on_top(clocks_small)), 2.0, .85, .95, .9), "gembench": (back(workbench, .42, 1.9, 0, on_top(gems)), 2.0, .85, .95, .9),
    "desk": (lambda p: desk(p, 0, .45), 1.6, 1.55, .95, .4),
    # free of the walls
    "supper2": (supper, 1.5, 2.4, .95, 0), "pew": (pew, 2.3, .65, 1.0, .5),
    "supper_wall": (lambda p: (dining(p, 0, .66, 90, 1.2, ("mid", "mid")), p.light((0, 1.3, .7), .6, 4.5)), 2.2, 1.25, .95, 0), "millstones": (millstones, 1.6, 1.6, 3.0, .9),
}
for k_, f_ in SHELF.items():
    ITEMS[f"shelf_{k_}"] = ((lambda f: lambda p: shelves(p, 0, .2, 1.6, 2.1, 0, 4, f))(f_), 1.7, .45, 2.15, .7)
    ITEMS[f"low_{k_}"] = ((lambda f: lambda p: shelves(p, 0, .2, 1.4, 1.05, 0, 2, f))(f_), 1.5, .45, 1.1, .6)

WALL = {"lake": (framed(0), 1.0), "hills": (framed(1), 1.0), "tower": (framed(2), 1.0), "flowers": (framed(3), 1.0), "map": (wall_map, 1.3), "pegs": (pegs, 1.1),
        "herbs": (herbs, 1.2), "nets": (nets, 1.7), "clocks": (wall_clocks, 1.6), "ribbons": (ribbons, 1.5), "sconce": (sconce, .4), "notice": (notice, 1.4),
        "banner": (lambda p: banner_wall(p, 0, 2.6, .05, .8, 1.6), 1.1),
        **{f"on_{k}": (wall_shelf(f), 1.2) for k, f in SHELF.items()}}
