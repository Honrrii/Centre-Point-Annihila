"""Golden Horizon: farms, wilds, harbor works, carts and street furniture."""
from kit_upper import *  # noqa: F403

DRY = (.86, .72, .4)


def pair(name, seed, fn, **info):
    """Draw the near and the far version of a small piece with one function."""
    for far in (False, True):
        p = Piece(name, seed, far)
        fn(p)
        p.info.update(info)


# --- Farms ------------------------------------------------------------------------

def farms():
    M, T = dict(layer=SHINGLE, tint=(.74, .56, .42)), dict(layer=THATCH, moss=.2)
    w1 = lambda c, *xs: [("win", x, 1.2, 1.1, 1.15, {"shutters": c}) for x in xs]

    def barn_in(p, X, Z, h):
        for s in (-1, 1):
            for i in range(3):  # stalls down both sides, a wide aisle between
                z = -Z + 2.2 + i * 3.6
                p.box((s * (X - 1.8), .8, z + 1.7), (3.6, 1.3, .1), BOARDS, PLANK, along=0)
                p.beam((s * (X - 3.6), 0, z + 1.7), (s * (X - 3.6), h, z + 1.7), .24, tint=OLD_OAK)
                p.solid((s * (X - 1.8), .8, z + 1.7), (3.6, 1.4, .2))
                p.rock((s * (X - 1.6), FLOOR, z), (1.3, .16, 1.2), WEAVE, DRY, 9, 3, .2)
                p.box((s * (X - .4), .6, z), (.6, .5, 1.6), TIMBER, OLD_OAK)
                p.spot("animal", (s * (X - 1.8), FLOOR, z), -90 * s)
        for i in range(9):
            p.box((p.R.uniform(-1.6, 1.6), FLOOR + .3 + .6 * (i // 5), -Z + .7 + (i % 2) * .8), (1.1, .6, .7), WEAVE, DRY, along=0, vary=.1)
        lamp_hang(p, 0, 1, h, 1.0)
        workbench(p, X - .6, Z - 1.4, 2.0, -90, on_top(tools))

    def barn_out(p, w, d, e):
        p.box((0, e + 2.4, d / 2 + .7), (.2, .26, 1.8), TIMBER, OLD_OAK)
        if not p.far:
            rope(p, 0, d / 2 + 1.4, e + 1.9, .1, 2)
            for i in range(5):
                p.box((-w / 2 + .9 + (i % 3) * .3, .3 + .6 * (i // 3), d / 2 + .9 + (i % 2) * .5), (1.1, .6, .7), WEAVE, DRY, along=0)
    simple_shop("barn_o", 601, 13, 14, (BOARDS, (.62, .3, .24)), None, M, {"f": [("open", 0, 3.6, 3.6, (.7, .62, .5))], "b": [("open", 0, 3.6, 3.6, (.7, .62, .5))], "l": w1(CREAM, -3, 3), "r": w1(CREAM, -3, 3)}, {}, barn_in,
                hs=(4.8, 4.8), rise=4.6, along="z", chim=(), floor=SOIL, ftint=DRY, wall_in=(BOARDS, PLANK), extra=barn_out)
    home("farmhouse_o", 602, 11.6, 8.0, (STONE, HONEY), (PLASTER, (.88, .74, .54)), T, {"f": [("open", 0, DOOR_W, DOOR_H, (.74, .4, .24)), *w1((.74, .4, .24), -3.8, 3.8)], "b": w1((.74, .4, .24), -3), "l": w1((.74, .4, .24), 1)},
         {"f": [("win", x, 4.3, .95, 1.0, {"shutters": (.74, .4, .24)}) for x in (-3.8, 0, 3.8)], "b": [("win", 0, 4.3, .95, 1.0, {})], "l": [("win", 0, 4.3, .95, 1.0, {})]}, hs=(3.5, 5.8), rise=3.6, porch=True, chim=((.5, .1),))

    def granary(p):
        for x in (-2.4, 0, 2.4):
            for z in (-1.8, 1.8):
                p.lathe([(.26, 0), (.18, .8), (.42, .85), (.42, .98)], ROCK, PLAIN, 6 if p.far else 9, (x, 0, z), caps=False)
        with p.at(0, 1.0, 0):
            ways = storey(p, 6.2, 5.0, 0, 2.9, BOARDS, (.72, .54, .36), op)
            frame(p, 6.2, 5.0, 0, 2.9, gaps={"f": [(0, HOME_W)]}, studs=2)
            crown(p, 6.2, 5.0, 2.9, 2.6, "x", (BOARDS, (.72, .54, .36)), **T)
            shell_solids(p, 6.2, 5.0, 2.8, ways)
            p.solid((0, 3.7, 0), (6.2, 1.6, 5.0))
        with p.at(0, 0, 5.1):  # a proper flight up to the door
            stairs(p, 1.8, 1.02, 1.7, BOARDS, PLANK)
        p.box((0, .95, 2.95), (1.8, .14, .9), BOARDS, PLANK, along=0)
        p.solid((0, .87, 2.95), (1.8, .3, .9))
        if not p.far:
            for i in range(5):
                sack(p, 2.0 + (i % 3) * .5, 3.0 + (i % 2) * .4, 0, 30 * i)
    op = {"f": [("door", 0, PLANK)]}
    pair("granary", 603, granary)
    q = Piece("granary__in", 1103)
    with q.at(0, 1.0):
        room(q, 5.6, 4.4, 2.78, holes_of(op, 2.9), wall_layer=BOARDS, wall_tint=PLANK)
    SHELLS["granary"] = dict(X=2.8, Z=2.2, h=2.78, holes=holes_of(op, 2.9), at=(0, 1.0, 0), hearth=None, fine=False)

    # Windmill: eight-sided tower you can enter; sails are their own piece and turn in the wind.
    for far in (False, True):
        p = Piece("mill_tower_o", 604, far)
        n, r0, r1, H = 8, 5.0, 3.3, 11
        ap = lambda y: (r0 + (r1 - r0) * y / H) * math.cos(math.pi / n)
        for i in range(n):
            a = i * 360 / n
            with p.at(0, 0, 0, a):
                hw = lambda y: (r0 + (r1 - r0) * y / H) * math.sin(math.pi / n)
                y2 = FLOOR + DOOR_H
                q = lambda x, y: (x, y, ap(y))
                if i == 0:
                    for s in (-1, 1):
                        p.flat([q(s * DOOR_W / 2, 0), q(s * hw(0), 0), q(s * hw(y2), y2), q(s * DOOR_W / 2, y2)], PLASTER, WHITEWASH, (0, .1, 1), grime=.4)
                    p.flat([q(-hw(y2), y2), q(hw(y2), y2), q(hw(H), H), q(-hw(H), H)], PLASTER, WHITEWASH, (0, .1, 1))
                    with p.at(0, 0, ap(0) - .15):
                        open_door(p, 0, DOOR_W, DOOR_H, tint=RED)
                else:
                    p.flat([q(-hw(0), 0), q(hw(0), 0), q(hw(1.4), 1.4), q(-hw(1.4), 1.4)], STONE, PLAIN, (0, .1, 1), grime=.6)
                    p.flat([q(-hw(1.4), 1.4), q(hw(1.4), 1.4), q(hw(H), H), q(-hw(H), H)], PLASTER, WHITEWASH, (0, .1, 1))
                    p.solid((0, H / 2, ap(0) - .55), (hw(0) * 2, H, .6))
                p.beam((hw(0), 0, ap(0)), (hw(H), H, ap(H)), .2, tint=OLD_OAK)
                if i % 2 == 0:
                    for y in (5.2, 8.2):
                        with p.at(0, 0, ap(y) + .02):
                            win(p, 0, y, .9, 1.1)
        for s in (-1, 1):
            with p.at(0, 0, 0):
                p.solid((s * 1.45, H / 2, ap(0) - .55), (1.2, H, .6))
        p.solid((0, H / 2 + 1.5, ap(0) - .9), (DOOR_W, H - 3, .6))
        hip_roof(p, r1 + .3, H, 3.4, 8, SHINGLE, SLATE, .45)
        p.lathe([(r1 + .4, H - .1), (r1 + .5, H + .2)], TIMBER, OLD_OAK, 8, caps=False)
        p.beam((0, H + .9, 0), (0, H + .9, 4.6), .42, tint=OLD_OAK)
        p.info["sails"] = [0, H + .9, 4.5]
        p.solid((0, FLOOR / 2 - .1, 4.66), (DOOR_W, .2, .74), math.degrees(math.atan2(FLOOR, .7)))  # the sill, eased
        p.solid((0, FLOOR / 2 - .2, 0), (8.6, FLOOR + .4, 8.6))
    q = Piece("mill_tower_o__in", 1104)
    room(q, 6.6, 6.6, 4.4, {"f": [(0, DOOR_W, FLOOR, FLOOR + DOOR_H, "door")]}, wall_layer=PLASTER, wall_tint=WHITEWASH)
    with q.at(0, FLOOR, -1.1):  # the stones and the great wheel
        q.lathe([(1.2, 0), (1.2, .5)], ROCK, PLAIN, 16)
        q.lathe([(1.1, .56), (1.1, .95), (.3, 1.0)], ROCK, PALE, 16)
        q.lathe([(.14, .9), (.14, 4.2)], TIMBER, OLD_OAK, 8, caps=False)
        q.lathe([(1.5, 3.2), (1.5, 3.4)], TIMBER, OLD_OAK, 18)
        for i in range(18):
            a = i * math.tau / 18
            q.box((math.sin(a) * 1.5, 3.1, math.cos(a) * 1.5), (.1, .3, .1), TIMBER, PALE_OAK)
        q.solid((0, .6, 0), (2.4, 1.2, 2.4))
        q.spot("work_counter", (0, 0, 1.6), 180)
    for i in range(8):
        sack(q, -2.8 + (i % 2) * .5, 2.6 - (i // 2) * .55, FLOOR, 25 * i)
    counter(q, 2.3, 1.2, 1.8, -90, panel=HONEY, goods=lambda p, x, y, z, i: p.lathe([(.1, 0), (.14, .12)], WEAVE, PLAIN, 8, (x, y, z)))
    lamp_hang(q, 1.4, 0, 4.4, 1.2)

    def sails(p):
        p.lathe([(.3, -.2), (.34, .1), (0, .4)], TIMBER, OLD_OAK, 8)
        for i in range(4):
            with p.at(0, 0, 0, roll=i * 90 + 20):
                p.beam((0, 0, 0), (0, 7.4, 0), .2, tint=OLD_OAK)
                for k in range(3 if p.far else 9):
                    y = 1.6 + k * (.68 if not p.far else 2.2)
                    p.beam((0, y, .02), (1.6, y, .22), .07, tint=OLD_OAK)
                p.beam((1.55, 1.6, .22), (1.55, 7.1, .22), .08, tint=OLD_OAK)
                for o in (1, -1):
                    p.flat([(.1, 1.7, .06), (1.5, 1.7, .24), (1.5, 6.9, .24), (.1, 6.9, .06)], CLOTH, (.86, .8, .68), (0, 0, o))
    pair("mill_sails", 605, sails, float=True)

    def well(p):
        p.lathe([(1.1, 0), (1.1, .85), (.8, .85), (.8, .2)], ROCK, PLAIN, 14, caps=False)
        p.flat([(math.cos(i * math.tau / 10) * .8, .35, math.sin(i * math.tau / 10) * .8) for i in range(10)], METAL, (.16, .3, .34), (0, 1, 0))
        for s in (-1, 1):
            p.beam((s * 1.0, .4, 0), (s * 1.0, 2.7, 0), .16)
        p.beam((-1.2, 2.1, 0), (1.2, 2.1, 0), .16, tint=PALE_OAK)
        with p.at(0, 0, 0, 90):
            pitched(p, 2.0, 2.4, 2.6, .9, eave=.2, verge=.25, layer=THATCH)
        p.solid((0, .45, 0), (2, .9, 2))
        p.spot("work_counter", (0, 0, 1.5), 180)
    pair("well", 606, well)

    def hay(p):
        p.lathe([(1.3, 0), (1.55, .7), (1.35, 1.7), (.5, 2.7), (0, 3.0)], THATCH, PLAIN, 7 if p.far else 12)
        p.beam((0, 2.6, 0), (0, 3.6, 0), .1)
        p.solid((0, 1, 0), (2.4, 2.4, 2.4))
    pair("haystack", 607, hay)

    def crow(p):
        p.beam((0, 0, 0), (0, 2.1, 0), .1)
        p.beam((-.8, 1.5, 0), (.8, 1.5, 0), .08)
        p.lathe([(.34, .8), (.2, 1.6), (.1, 1.7)], CLOTH, TEAL, 8, caps=False)
        for s in (-1, 1):
            p.lathe([(.14, 0), (.1, .5)], CLOTH, TEAL, 6, (s * .5, 1.3, 0))
        p.rock((0, 1.9, 0), (.19, .2, .19), WEAVE, DRY, 8, 5, .05)
        p.lathe([(.42, 2.02), (.2, 2.06), (.12, 2.4), (0, 2.5)], WEAVE, OCHRE, 9, caps=False)
    pair("scarecrow", 608, crow)

    def trough(p):
        p.box((0, .4, 0), (2.4, .5, .8), TIMBER, OLD_OAK)
        p.flat([(-1.1, .66, -.32), (1.1, .66, -.32), (1.1, .66, .32), (-1.1, .66, .32)], METAL, (.24, .42, .46), (0, 1, 0))
        p.solid((0, .4, 0), (2.4, .8, .8))
    pair("trough", 609, trough)

    def hives(p):
        for i in range(3):
            p.box((i * 1.1 - 1.1, .3, 0), (.8, .08, .7), TIMBER, OLD_OAK)
            for s in (-1, 1):
                p.box((i * 1.1 - 1.1 + s * .3, .15, 0), (.08, .3, .5), TIMBER, OLD_OAK)
            p.lathe([(.32, .34), (.34, .55), (.24, .85), (0, 1.0)], WEAVE, DRY, 10, (i * 1.1 - 1.1, 0, 0))
        p.solid((0, .5, 0), (3, 1, .7))
    pair("beehives", 610, hives)
    pair("fence_farm", 611, lambda p: [p.solid((0, .6, 0), (4, 1.2, .2))] + ([fence(p, [(-2, 0), (2, 0)], 1.05)] if not p.far else [p.box((0, y, 0), (4, .1, .08), TIMBER, OLD_OAK) for y in (.4, .85)]))

    def crop(kind):  # 2 x 2 m of rows, drawn many times
        def f(p):
            n = 3 if p.far else 7
            for i in range(3):
                for k in range(n):
                    x, z = -.67 + i * .67 + p.R.uniform(-.1, .1), -1 + (k + .5) * 2 / n + p.R.uniform(-.08, .08)
                    if kind == "wheat":
                        for a in (0, 60, 120) if not p.far else (0, 90):
                            with p.at(x, 0, z, a + p.R.uniform(-15, 15), p.R.uniform(-9, 9)):
                                w = .2 if not p.far else .36
                                p.flat([(-w, 0, 0), (w, 0, 0), (w * 1.1, .95, .05), (-w * 1.1, .95, .05)], WEAVE, p.vary((.86, .68, .34), .15), (0, .6, 1), kind=SWING, grime=[.5, .5, 0, 0])
                                p.flat([(-w, 0, 0), (w, 0, 0), (w * 1.1, .95, .05), (-w * 1.1, .95, .05)], WEAVE, p.vary((.86, .68, .34), .15), (0, .6, -1), kind=SWING, grime=[.5, .5, 0, 0])
        return f
    for far in (False, True):
        for nm, seed, c, s, y in (("crop_cabbage", 620, (.52, .7, .5), .24, .14), ("crop_pumpkin", 621, (.92, .5, .16), .26, .2)):
            p = Piece(nm, seed, far)
            for i in range(3):
                for k in range(3 if nm.endswith("e") else 2):
                    q = (-.67 + i * .67 + p.R.uniform(-.08, .08), y, -.7 + k * (.7 if nm.endswith("e") else 1.2) + p.R.uniform(-.15, .15))
                    if nm.endswith("e"):
                        p.rock(q, (s * .7, s * .75, s * .7), GRASS, p.vary((.7, .86, .62), .1), 5 if far else 8, 3 if far else 5, .1)
                        for j in range(0 if far else 6):
                            a = j * 1.05
                            with p.at(q[0], .04, q[2], math.degrees(a), -28):
                                p.flat([(-.12, 0, .06), (.12, 0, .06), (.17, .06, .28), (0, .1, .38), (-.17, .06, .28)], GRASS, p.vary(c, .15), (0, 1, 0))
                    else:
                        if (i + k) % 2:
                            p.lathe([(.05, 0), (.2, .02), (.27, .15), (.2, .3), (.05, .29)], CLOTH, p.vary(c, .15), 7 if far else 12, (q[0], 0, q[2]))
                            p.beam((q[0], .28, q[2]), (q[0] + .04, .38, q[2]), .05, layer=GRASS)
                        for j in range(1 if far else 4):
                            p.rock((q[0] + p.R.uniform(-.3, .3), .14, q[2] + p.R.uniform(-.3, .3)), (.17, .05, .17), GRASS, p.vary((.5, .66, .34), .2), 6, 2, .3)
            p.info["float"] = True


# --- Harbor works and carts ----------------------------------------------------------------

def harbor():
    def quay(p):  # 8 m of quay edge; paving level y=0, water about 1.1 below
        p.flat([(-4, -3, 0), (4, -3, 0), (4, 0, 0), (-4, 0, 0)], STONE, PLAIN, (0, 0, 1), grime=[1, 1, .5, .5])
        n = 4 if p.far else 9
        for i in range(n):
            p.box((-4 + (i + .5) * 8 / n, -.1, -.2), (8 / n - .03, .34, .8), ASHLAR, HONEY, along=0, jitter=.02, grime=.4)
        for x in (-3.4, .6):
            p.lathe([(.17, 0), (.15, .5), (.24, .58), (.22, .74), (0, .78)], METAL if x > 0 else TIMBER, IRON if x > 0 else OLD_OAK, 9, (x, 0, -.3))
        p.box((0, -1.9, -.32), (8, 3.3, .5), ASHLAR, (.62, .6, .54), along=0, vary=.03, grime=.6)  # the wall it stands on
        if not p.far:
            for x in (-2.0, 2.2):
                p.beam((x, .0, .12), (x, -2.6, .12), .24, .18, tint=DARK_OAK)
            for i in range(7):
                p.box((3.2, -.3 - i * .32, .1), (.6, .06, .1), TIMBER, OLD_OAK)
            rope(p, -2.6, -.5, .02, .24)
        p.solid((0, -.1, -1.0), (8, .28, 2.1))
    pair("quay", 640, quay, float=True)

    def pier(p):  # 6 m long, 3 m wide, deck top y=0
        for i in range(5 if p.far else 20):
            k = 6 / (5 if p.far else 20)
            p.box((p.R.uniform(-.04, .04), -.06, -3 + (i + .5) * k), (3.0, .1, k - .03), BOARDS, p.vary(PLANK, .12), along=0, grime=.2)
        for s in (-1, 1):
            p.box((s * 1.2, -.24, 0), (.2, .26, 6), TIMBER, OLD_OAK)
            for z in (-2.4, 2.4):
                p.lathe([(.15, -5), (.14, .75 if z > 0 else .1)], BARK, PLAIN, 5 if p.far else 9, (s * 1.42, 0, z))
                if z > 0 and not p.far:
                    p.lathe([(.18, .3), (.18, .5)], WEAVE, PLAIN, 9, (s * 1.42, 0, z), caps=False)
        p.solid((0, -.2, 0), (3.0, .4, 6))
    pair("pier", 641, pier, float=True)

    def lamp(p):
        p.beam((0, -.4, 0), (0, 3.6, 0), .18, tint=OLD_OAK)
        p.beam((0, 3.3, 0), (.8, 3.45, 0), .1)
        p.beam((0, 2.8, 0), (.5, 3.4, 0), .07)
        lantern(p, .72, 3.05, 0, True)
        p.light((.72, 3.0, 0), 1.4, 10)
        p.solid((0, 1.5, 0), (.25, 3, .25))
        if not p.far:
            bell(p, .4, 3.0, 0, .6)
    pair("lamp_harbor", 642, lamp, float=True)

    def lampq(p):
        p.box((0, .2, 0), (.55, .4, .55), ASHLAR, HONEY)
        p.lathe([(.11, .4), (.08, .8), (.065, 3.2)], METAL, IRON, 7, caps=False)
        for s in (-1, 1):
            p.tube([(0, 2.9, 0), (s * .3, 3.15, 0), (s * .55, 3.0, 0)], .03, METAL, IRON, 5)
            lantern(p, s * .55, 2.7, 0, True)
        p.light((0, 2.9, 0), 1.5, 10)
        p.solid((0, 1.5, 0), (.4, 3, .4))
    pair("lamp_quarter", 643, lampq)

    def rack(p):  # fish drying
        for s in (-1, 1):
            p.beam((s * 1.6, 0, -.5), (s * 1.6, 2.2, 0), .1)
            p.beam((s * 1.6, 0, .5), (s * 1.6, 2.2, 0), .1)
        for y in (1.3, 2.15):
            p.beam((-1.8, y, 0), (1.8, y, 0), .07)
            for i in range(5 if p.far else 10):
                with p.at(-1.5 + i * (.75 if p.far else .33), y - .27, 0, 0, 90):
                    fish(p, (0, 0, 0), .46, yaw=180)
        p.solid((0, 1, 0), (3.4, 2, .5))
    pair("fish_rack", 644, rack)

    def nets(p):
        for s in (-1, 0, 1):
            p.beam((s * 2.2, 0, 0), (s * 2.2, 2.4, 0), .12)
        p.beam((-2.3, 2.35, 0), (2.3, 2.35, 0), .08)
        if not p.far:
            net(p, -2.1, -.1, .5, 2.3, 0)
            net(p, .1, 2.1, .4, 2.3, .02, tint=(.4, .54, .5))
            rope(p, -1.4, .5)
            lobster_pot(p, 1.5, .5)
        p.solid((0, 1, 0), (4.6, 2, .3))
        p.spot("work_counter", (-.8, 0, .8), 180)
    pair("net_rack", 645, nets)

    def pile_(p):
        crate(p, 0, 0, .8, 0, 5)
        crate(p, .9, .1, .7, 0, -12)
        crate(p, .4, 0, .6, .8, 20)
        barrel(p, -.8, .2, 1.0)
        if not p.far:
            barrel(p, -.7, -.6, .9)
            sack(p, 1.3, .7)
            rope(p, .2, .85)
        p.solid((.2, .6, 0), (2.4, 1.2, 1.2))
    pair("cargo_a", 646, pile_)

    def pile2(p):
        for i in range(3):
            barrel(p, i * .75 - .7, 0, 1.0)
        with p.at(0, 1.15, 0):
            barrel(p, -.3, 0, .9)
        for i in range(0 if p.far else 4):
            sack(p, -1.4 + i * .1, .6 + i * .3, 0, 40 * i)
        p.solid((0, .6, 0), (2.4, 1.2, .9))
    pair("cargo_b", 647, pile2)

    def bench_(p):
        p.box((0, FIT["seat"], 0), (2.2, .08, FIT["bench_depth_broad"]), TIMBER, OLD_OAK, along=0)
        for s in (-.85, .85):
            p.box((s, .22, 0), (.14, .44, .5), ASHLAR, HONEY)
            p.beam((s, .4, -.28), (s, 1.0, -.38), .08)
        p.box((0, .95, -.37), (2.2, .16, .06), TIMBER, OLD_OAK, along=0)  # open below for tails
        p.solid((0, .3, 0), (2.2, .6, .6))
        for i, z in enumerate((-.5, .5)):
            p.spot("sit_mid", (z, FIT["seat"], 0), 0)
    pair("bench_broad", 648, bench_)

    def wheel(p, x, y, z, r):
        with p.at(x, y, z, 0, 0, 90):
            p.lathe([(r, -.05), (r, .05), (r - .1, .05), (r - .1, -.05), (r, -.05)], TIMBER, OLD_OAK, 10 if p.far else 18, caps=False)
            p.lathe([(.13, -.12), (.13, .12)], TIMBER, OLD_OAK, 8)
            for i in range(4):
                a = i * math.pi / 4
                p.beam((math.cos(a) * r * .92, 0, math.sin(a) * r * .92), (-math.cos(a) * r * .92, 0, -math.sin(a) * r * .92), .06)

    def cart(p):
        for s in (-1, 1):
            wheel(p, s * .82, .62, 0, .62)
        p.box((0, .8, 0), (1.4, .1, 2.3), BOARDS, PLANK, along=2)
        for s in (-1, 1):
            p.box((s * .7, 1.05, 0), (.06, .42, 2.3), BOARDS, TEAL, along=2)
            p.beam((s * .5, .8, 1.1), (s * .42, .75, 2.9), .08)
        p.box((0, 1.05, -1.15), (1.4, .42, .06), BOARDS, TEAL, along=0)
        if not p.far:
            for i in range(5):
                sack(p, -.4 + (i % 3) * .4, -.7 + (i // 3) * .7, .85, 30 * i)
        p.solid((0, .8, 0), (1.9, 1.4, 2.5))
    pair("cart", 649, cart)

    def wagon(p):  # caravan with a hooped cloth roof
        for s in (-1, 1):
            wheel(p, s * 1.1, .75, 1.6, .7)
            wheel(p, s * 1.1, .85, -1.5, .82)
        p.box((0, 1.2, 0), (2.0, .16, 5.0), BOARDS, PLANK, along=2)
        for s in (-1, 1):
            p.box((s * 1.0, 1.65, 0), (.08, .8, 5.0), BOARDS, (.62, .26, .2), along=2)
            p.box((s * 1.05, 2.02, 0), (.12, .1, 5.1), TIMBER, OCHRE)
        n = 7
        for k in range(3):  # stripes of cloth over the hoops
            for i in range(n):
                a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
                for o in (1, -1):
                    p.flat([(math.cos(a) * 1.15, 2.05 + math.sin(a) * 1.5, z) for a, z in ((a0, 2.4 - k * 1.6), (a1, 2.4 - k * 1.6), (a1, .8 - k * 1.6), (a0, .8 - k * 1.6))], CLOTH, (CREAM, (.86, .66, .38), CREAM)[k], (math.cos((a0 + a1) / 2) * o, math.sin((a0 + a1) / 2) * o, 0))
        p.beam((0, 1.0, 2.4), (0, .8, 5.0), .12)
        lantern(p, .9, 3.0, 2.6, True)
        for i in range(4):
            crate(p, -.5 + (i % 2) * .9, -1.6 + (i // 2) * 1.1, .7, 1.3, 6 * i)
        p.solid((0, 1.7, 0), (2.4, 3.2, 5.0))
        p.light((.9, 3.0, 2.8), .9, 7)
    pair("caravan", 650, wagon)

    def cog(p):  # lake trader moored at the long pier
        from harbor_kit import Hull, hull, sail
        H = Hull(13, 4.4, 1.7, .9, .66, 1.2)
        hull(p, H, (.4, .28, .2), 5 if p.far else 9, 9 if p.far else 17, band=OCHRE)
        p.box((0, .8, -.4), (3.4, .1, 8.6), BOARDS, PLANK, along=2)
        p.lathe([(.2, .3), (.13, 11)], TIMBER, OLD_OAK, 9, (0, 0, .6))
        p.beam((-3.6, 9.4, .7), (3.6, 9.4, .7), .18)
        n = 6
        for i in range(n):  # furled square sail in cream and teal
            x = -3.3 + i * 1.32
            p.rock((x, 9.05, .8), (.72, .34, .34), CLOTH, CREAM if i % 2 else TEAL, 8, 5, .1)
        for s in (-1, 1):
            for z in (-3.6, 3.4):
                p.beam((s * 1.9, 1.7, z), (0, 10.4, .6), .035, layer=WEAVE)
        p.box((0, 1.7, -4.9), (3.0, 1.5, 1.9), BOARDS, (.62, .26, .2), along=1)
        for i in range(0 if p.far else 6):
            crate(p, -.8 + (i % 3) * .8, 1.6 + (i // 3) * .9, .72, .85, 8 * i)
        banner_wall(p, 0, 11.8, .6, .7, 1.4, RED)
        lantern(p, 0, 3.1, -5.9, True)
        p.light((0, 3, -5.9), .9, 7)
        p.solid((0, 1.0, 0), (4.2, 2.6, 11))
    pair("cog", 651, cog, float=True)

    def spool(p):
        with p.at(0, 0, 0):
            p.lathe([(.7, 0), (.7, .1), (.3, .12), (.3, .9), (.7, .92), (.7, 1.02)], TIMBER, OLD_OAK, 14)
            p.lathe([(.5, .14), (.56, .5), (.5, .88)], WEAVE, PLAIN, 14, caps=False)
        p.solid((0, .5, 0), (1.3, 1, 1.3))
    pair("rope_spool", 652, spool)

    def footbridge(p):  # 9 m timber hump over the stream
        n = 8 if p.far else 26
        f = lambda t: .2 + .8 * math.sin(math.pi * t)
        for i in range(n):
            a, b = i / n, (i + 1) / n
            z0, z1 = 4.5 - 9 * a, 4.5 - 9 * b
            m = (f(a) + f(b)) / 2
            with p.at(0, m, (z0 + z1) / 2, 0, math.degrees(math.atan2(f(b) - f(a), 9 / n))):
                p.box((0, 0, 0), (3.0, .1, 9 / n - .02), BOARDS, p.vary(PLANK, .1), along=0)
        for k in range(4):
            a, b = k / 4, (k + 1) / 4
            ang = math.degrees(math.atan2(f(b) - f(a), 2.25))
            z = 4.5 - 9 * (a + b) / 2
            p.solid((0, (f(a) + f(b)) / 2 - .15, z), (3.0, .4, 2.3), ang)
            for s in (-1, 1):
                p.beam((s * 1.45, f(a) + 1.05, 4.5 - 9 * a), (s * 1.45, f(b) + 1.05, 4.5 - 9 * b), .12)
                p.beam((s * 1.45, f(a) - .2, 4.5 - 9 * a), (s * 1.45, f(b) - .2, 4.5 - 9 * b), .26, .2)
                p.beam((s * 1.45, f(a) - .3, 4.5 - 9 * a), (s * 1.45, f(a) + 1.15, 4.5 - 9 * a), .13)
                p.solid((s * 1.45, (f(a) + f(b)) / 2 + .5, z), (.16, 1.2, 2.3), ang)
    pair("footbridge", 653, footbridge, float=True)
    pair("signpost", 654, lambda p: [p.beam((0, 0, 0), (0, 2.7, 0), .16), *[p.box((s * .55, y, .1), (1.2, .28, .05), BOARDS, c, along=0) for s, y, c in ((1, 2.4, TEAL), (-1, 2.05, OCHRE), (1, 1.7, CREAM))], p.solid((0, 1, 0), (.25, 2, .25))])

    def bunting(p):  # 12 m string of pennants
        f = lambda t: -1.1 * 4 * t * (1 - t)
        p.tube([(-6 + 12 * i / 10, f(i / 10), 0) for i in range(11)], .015, WEAVE, CREAM, 3)
        for i in range(24):
            t = (i + .5) / 24
            x, y = -6 + 12 * t, f(t)
            for o in (1, -1):
                p.flat([(x - .16, y, 0), (x + .16, y, 0), (x, y - .42, 0)], CLOTH, [TEAL, OCHRE, RED, CREAM][i % 4], (0, 0, o), kind=SWING)
        for x in (-6, 6):  # the poles that hold it
            p.beam((x, -4.9, 0), (x, .16, 0), .13, .13, tint=DARK_OAK)
            p.box((x, -4.6, 0), (.42, .36, .42), STONE, PLAIN, along=0, jitter=.02, grime=.5)
            p.solid((x, -3.6, 0), (.34, 2.4, .34))
    pair("bunting", 655, bunting, float=True)


# --- Wilds ----------------------------------------------------------------------------------

def wilds():
    T = dict(layer=THATCH, moss=.6)
    home("ranger_hut_o", 660, 8.4, 7.4, (BOARDS, (.5, .4, .3)), None, dict(layer=SHINGLE, tint=(.5, .56, .4), moss=.8), {"f": [("open", 0, DOOR_W, DOOR_H, SAGE), ("win", 2.8, 1.2, 1.0, 1.1, {})], "l": [("win", 0, 1.2, 1.0, 1.1, {})]}, {},
         hs=(3.5, 3.5), rise=3.0, chim=((.5, 0),))
    OLD = (.62, .64, .58)

    def moss(p, pts, s=.4):
        for q in pts:
            p.rock(q, (s * p.R.uniform(.6, 1.3), s * .35, s * p.R.uniform(.6, 1.3)), GRASS, p.vary((.46, .6, .32), .2), 6, 3, .35)

    def rubble(p, r, n):
        for _ in range(n // 3 if p.far else n):
            a, d = p.R.uniform(0, math.tau), r * math.sqrt(p.R.random())
            s = p.R.uniform(.2, .6)
            with p.at(math.sin(a) * d, s * .3, math.cos(a) * d, p.R.uniform(0, 90), p.R.uniform(-25, 25)):
                p.box((0, 0, 0), (s * 1.6, s, s * 1.1), ASHLAR, OLD, jitter=.05, grime=.5)

    def ruin_arch(p):
        arch_wall(p, 8, 0, 7.2, 4.2, 3.4, 2.1, 1.3, ASHLAR, OLD, grime=.5)
        for i in range(5):
            p.box((-3 + i * 1.5, 7.3 + .3 * (i % 2), -.65), (1.2, .7 + .4 * (i % 3), 1.2), ASHLAR, OLD, jitter=.06, grime=.4)
        moss(p, [(-3 + i * 1.1, 7.8, -.6) for i in range(6)])
        p.flat([(-1.8, 6.0, .04), (1.8, 6.0, .04), (1.8, 6.9, .04), (-1.8, 6.9, .04)], CARVED, OLD, (0, 0, 1))
        rubble(p, 6, 14)
        for s in (-1, 1):
            p.solid((s * 3.05, 3.5, -.65), (1.9, 7, 1.3))
    pair("ruin_arch", 661, ruin_arch)

    def ruin_wall(p):
        hs = [1.2, 2.6, 4.2, 4.6, 3.1, 1.8, .9]
        for i, h in enumerate(hs):
            p.box((-4.5 + i * 1.5, h / 2 - .1, 0), (1.52, h, 1.0), ASHLAR, OLD, along=0, jitter=.05, grime=.5)
        moss(p, [(-4.5 + i * 1.5, h, 0) for i, h in enumerate(hs)], .5)
        rubble(p, 5, 9)
        p.solid((0, 1.6, 0), (8, 3.4, 1.0))
    pair("ruin_wall", 662, ruin_wall)

    def ruin_tower(p):
        n = 14
        for i in range(n):
            a = i * 360 / n
            if i in (0,):
                continue
            h = 5 + 4 * math.sin(i * .9) + (i % 3)
            with p.at(0, 0, 0, a):
                p.box((0, h / 2, 4), (1.9, h, .9), ASHLAR, OLD, along=0, jitter=.04, grime=.4)
                p.solid((0, h / 2, 4), (1.9, h, .9))
        moss(p, [(math.sin(i) * 3.9, 5 + 4 * math.sin(i * .45 / .4487 * .9) + 1, math.cos(i) * 3.9) for i in range(0)])
        p.lathe([(3.6, 0), (3.6, .1), (0, .11)], FLAG, OLD, 14)
        bell(p, 0, .12, 0, 5.0, False)  # a fallen bell, tongue gone; no story claimed
        p.solid((0, .7, 0), (1.5, 1.4, 1.5))
        p.spot("look", (0, .1, 2.6), 180)
        rubble(p, 6.5, 12)
    pair("ruin_tower", 663, ruin_tower)

    def hollow(p):  # a giant dead oak, open inside
        n = 9 if p.far else 18
        for i in range(n):
            a0, a1 = i * math.tau / n, (i + 1) * math.tau / n
            if abs((a0 + a1) / 2 - math.tau) < .42 or (a0 + a1) / 2 < .42:
                lo = 3.4
            else:
                lo = -.4
            prof = [(4.6, -.4), (3.7, .9), (3.2, 3.4), (2.9, 7), (3.0, 10.5)]
            wob = lambda a, y: 1 + .09 * math.sin(a * 5 + y * .3) + .05 * math.sin(a * 11)
            for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
                if y1 <= lo + .01:
                    continue
                P = [(math.sin(a) * r * wob(a, y), y, math.cos(a) * r * wob(a, y)) for a, r, y in ((a0, r0, y0), (a1, r0, y0), (a1, r1, y1), (a0, r1, y1))]
                m = V((math.sin((a0 + a1) / 2), .1, math.cos((a0 + a1) / 2)))
                p.flat(P, BARK, OLD_OAK, m, smooth=False, grime=.3)
                p.flat([(x * .84, y, z * .84) for x, y, z in P], BARK, DARK_OAK, -m)
            if lo < 0:
                with p.at(0, 0, 0, math.degrees((a0 + a1) / 2)):
                    p.solid((0, 4, 3.1), (1.4 if n > 9 else 2.6, 8, .8))
        for i in range(7):  # broken limbs with tufts of leaf
            a = i * .95 + .3
            q = [V((math.sin(a) * 2.6, 8 + i * .3, math.cos(a) * 2.6)), V((math.sin(a) * 5, 10.4 + i * .4, math.cos(a) * 5)), V((math.sin(a + .3) * 7.4, 11.2 + i * .5, math.cos(a + .3) * 7.4))]
            p.tube(q, [.8, .45, .12], BARK, OLD_OAK, 6)
            for k in range(2 if p.far else 5):
                p.rock(q[2] + V((p.R.uniform(-1, 1), p.R.uniform(-.4, .8), p.R.uniform(-1, 1))), (1.1, .7, 1.1), GRASS, p.vary((.8, .56, .26), .25), 7, 4, .35)
        for i in range(0 if p.far else 16):  # shelf fungus
            a = p.R.uniform(.6, 5.6)
            y = p.R.uniform(.8, 5)
            p.lathe([(.34, 0), (.3, .07), (0, .1)], CLOTH, (.9, .66, .4), 8, (math.sin(a) * 3.45, y, math.cos(a) * 3.45))
        p.flat([(math.sin(i * math.tau / 12) * 3, .1, math.cos(i * math.tau / 12) * 3) for i in range(12)], SOIL, PLAIN, (0, 1, 0))
        p.solid((0, 9, 0), (5, 2, 5))
        p.light((0, 2.6, -1), .9, 7, "glow")
    pair("hollow_tree_o", 664, hollow)
    q = Piece("hollow_tree_o__in", 1164)
    bench(q, -1.3, -1.0, 1.6, .1, 60, .46)
    for i in range(9):
        a = 1 + i * .5
        s = q.R.uniform(.1, .3)
        q.lathe([(s * .3, 0), (s * .25, s * 1.4)], CLOTH, CREAM, 7, (math.sin(a) * 2.2, .1, math.cos(a) * 2.2), caps=False)
        q.lathe([(s, s * 1.3), (s * .8, s * 1.8), (0, s * 2.1)], GLASS, (.5, .8, .75), 9, (math.sin(a) * 2.2, .1, math.cos(a) * 2.2), kind=FIRE, caps=False)
    candle(q, .4, .1, -1.7)

    def cave(p):  # a rocky knoll with a walk-in chamber
        n = 10 if p.far else 20
        R = 8.5
        def shell(R, H, o, tint, wob):
            rows = [0, .25, .5, .72, .9, 1.0]
            for i in range(n):
                for j in range(len(rows) - 1):
                    P = []
                    for a, t in ((i, rows[j]), (i + 1, rows[j]), (i + 1, rows[j + 1]), (i, rows[j + 1])):
                        an = a * math.tau / n
                        k = 1 + wob * (math.sin(an * 3 + t * 5) * .6 + math.sin(an * 7 + t * 9) * .4)
                        e = t * math.pi / 2
                        P.append((math.sin(an) * R * k * math.cos(e) ** .7 if t < 1 else 0, H * math.sin(e) * k - .5 * (t == 0), math.cos(an) * R * k * math.cos(e) ** .7 if t < 1 else 0))
                    mid = (i + .5) * math.tau / n
                    if j < 2 and (mid < .34 or mid > math.tau - .34):
                        continue
                    P = P if j < len(rows) - 2 else P[:3]
                    c = sum((V(q) for q in P), V()) / len(P)
                    p.flat(P, ROCK, p.vary(tint, .1), (c + V((0, 1, 0))) * o, grime=.35)
        shell(R, 7.5, 1, (.66, .62, .58), .14)
        shell(R - 1.6, 5.2, -1, (.5, .5, .54), .08)
        for i in range(n):
            mid = (i + .5) * 360 / n
            if mid < 20 or mid > 340:
                continue
            with p.at(0, 0, 0, mid):
                p.solid((0, 2.5, R - 1.1), (math.tau * R / n + .3, 5, 1.6))
        p.solid((0, 6, 0), (10, 2, 10))
        for s in (-1, 1):
            p.rock((s * 3.0, 1.4, 7.6), (1.3, 2.4, 1.4), ROCK, (.66, .62, .58), 8, 6, .25)
        p.rock((0, 4.9, 7.0), (3.4, 1.2, 1.4), ROCK, (.66, .62, .58), 9, 5, .2, False)
        p.flat([(math.sin(i * math.tau / 14) * (R - 1), .06, math.cos(i * math.tau / 14) * (R - .4)) for i in range(14)], ROCK, (.5, .5, .5), (0, 1, 0))
        for i in range(5 if p.far else 16):
            a, t = p.R.uniform(0, math.tau), p.R.uniform(.3, .9)
            p.rock((math.sin(a) * R * math.cos(t) ** .7, 7.6 * math.sin(t), math.cos(a) * R * math.cos(t) ** .7), (1.1, .4, 1.1), GRASS, p.vary((.5, .62, .32), .2), 7, 3, .35)
        p.light((-2, 1.4, -3), 1.4, 8, "glow")
        p.light((3, 1.2, -1), 1.0, 7, "glow")
        p.info["dark"] = True
    pair("cave_mouth", 665, cave)
    q = Piece("cave_mouth__in", 1165)
    for cx, cz, m in ((-2.6, -3.6, 7), (3.6, -1.4, 6), (.6, -5.4, 5)):
        for i in range(m):
            a = q.R.uniform(0, math.tau)
            h = q.R.uniform(.5, 1.7)
            with q.at(cx + math.sin(a) * .7, 0, cz + math.cos(a) * .6, math.degrees(a), q.R.uniform(5, 30)):
                q.lathe([(.16, 0), (.2, h * .6), (0, h)], GLASS, (.36, .74, .8), 6, kind=FIRE, smooth=False)
    q.lathe([(1.5, .1), (1.4, .16), (0, .17)], METAL, (.2, .44, .5), 16, (-.8, 0, .4), caps=False)
    for i in range(14):
        q.rock((q.R.uniform(-4, 4), 0, q.R.uniform(-5, 3)), (.4, .3, .4), ROCK, (.55, .55, .58), 7, 4, .25)

    def cairn(p):
        for i in range(7):
            a = i * math.tau / 7
            s = 1.0 + .3 * math.sin(i * 2.1)
            y = 0
            with p.at(math.sin(a) * 6, 0, math.cos(a) * 6, i * 40):
                for k in range(5):
                    r = (.8 - k * .13) * s
                    p.rock((p.R.uniform(-.06, .06), y + r * .3, 0), (r, r * .42, r * .9), ROCK, p.vary((.68, .66, .6), .1), 9, 5, .12, False)
                    y += r * .66
                p.solid((0, 1, 0), (1.4, 2, 1.4))
        p.rock((0, .1, 0), (1.9, .4, 1.5), ROCK, (.62, .62, .6), 12, 4, .08)
        for i in range(5):
            bell(p, math.sin(i * 1.26) * .8, .46, math.cos(i * 1.26) * .6, .5 + .1 * i, False)
    pair("cairn_ring", 666, cairn)

    def giant(p):
        """An enormous construct asleep in the hillside, 24 m long, moss-grown.
        Scenery: Honri wants the open wilds' constructs HUGE. No history is implied."""
        ST = (.6, .62, .6)

        def slab(c, s, yaw=0, pitch=0, roll=0, t=.15):
            with p.at(*c, yaw, pitch, roll):
                p.box((0, 0, 0), s, ASHLAR, p.vary(ST, .06), along=0, taper=t, jitter=.12, grime=.35)
                if not p.far:
                    for k in (-.32, .32):
                        p.box((0, s[1] * k, 0), (s[0] * 1.03, s[1] * .06, s[2] * 1.03), ASHLAR, p.vary(ST, .1), along=0)
        slab((0, 2.6, 0), (8.5, 6.2, 7.0), 0, 0, 90, .1)  # trunk on its side
        slab((-5.6, 2.2, .4), (5.2, 4.4, 6.0), 8, 0, 90)  # hips
        slab((6.6, 2.3, 1.2), (3.6, 3.6, 3.8), 0, 18, 84, .05)  # head resting on an arm
        for s in (-.8, .8):  # closed eyes, a dull warm line
            with p.at(8.1, 2.3 + s, 3.0, 24, 0, 0):
                p.box((0, 0, .1), (.7, .1, .1), METAL, (.9, .6, .3), kind=FIRE)
        slab((4.4, .9, 4.4), (6.4, 1.9, 2.2), -14)
        slab((8.4, .8, 3.6), (3.0, 1.7, 2.6), 30)
        slab((1.2, 5.6, 1.4), (6.6, 2.0, 2.3), 24, 0, -16)
        slab((-10.4, 1.7, 1.2), (6.6, 3.2, 3.2), 10)
        slab((-14.6, 1.4, 3.2), (5.6, 2.6, 2.8), 48)
        slab((-10.0, 4.0, .2), (6.0, 2.6, 3.0), -6, 0, 6)
        slab((-14.4, 2.8, .2), (5.0, 2.4, 2.8), 28, 0, 20)
        moss(p, [(p.R.uniform(-13, 7), p.R.uniform(4.4, 6.2) if abs(x) < 4 else 4.0, p.R.uniform(-2, 2.4)) for x in range(-10, 7, 2 if p.far else 1)], 1.5)
        for i in range(2 if p.far else 6):  # small trees rooted on it
            q = (-9 + i * 2.6, 5.4, p.R.uniform(-1, 1))
            p.beam(q, (q[0], q[1] + 2, q[2]), .16, layer=BARK)
            p.rock((q[0], q[1] + 2.6, q[2]), (1.0, 1.1, 1.0), GRASS, p.vary((.7, .62, .3), .2), 7, 5, .3)
        p.solid((0, 2.8, 0), (7, 6, 7))
        p.solid((-6, 2.2, .4), (5.4, 5, 6))
        p.solid((6.6, 2.2, 1.6), (4.2, 4.4, 4.4))
        p.solid((-12, 2, 1.2), (8, 4.6, 4.6))
        p.solid((5.4, .9, 4.2), (8, 1.8, 2.4))
        p.light((8.6, 2.3, 3.8), .8, 7, "glow")
    pair("resting_giant", 667, giant)

    def ring(p):  # the ring in the northern sky: a silhouette only, meaning left to Honri
        n = 40 if p.far else 72
        for r, w, h, layer in ((1.0, .055, .05, CARVED), (.93, .02, .07, GOLD), (1.07, .016, .06, GOLD)):
            q = [(math.cos(i * math.tau / n) * r * 100, math.sin(i * math.tau / n) * r * 100, 0) for i in range(n + 1)]
            p.tube(q, w * 100 / 2, layer, PALE if layer == CARVED else PLAIN, 6)
        for i in range(12):
            a = i * math.tau / 12
            with p.at(math.cos(a) * 100, math.sin(a) * 100, 0, 0, 0, math.degrees(a) - 90):
                p.box((0, 0, 0), (7, 13, 8), ASHLAR, PALE, taper=.3)
    pair("sky_ring", 668, ring, float=True)

    def town(p):  # a faraway settlement, never reached
        for i in range(16):
            x, z = p.R.uniform(-40, 40), p.R.uniform(-22, 22)
            w, d, h = p.R.uniform(7, 12), p.R.uniform(6, 9), p.R.uniform(4, 8)
            with p.at(x, 0, z, p.R.uniform(0, 180)):
                p.box((0, h / 2 - 2, 0), (w, h + 4, d), PLASTER, CREAM, skip="b")
                win(p, 0, h * .4, 1.6, 1.4) if p.far else None
                roof_plain(p, w, d, h, p.R.uniform(3, 5), layer=SHINGLE, tint=p.R.choice([SLATE, (.7, .5, .4)]))
        for x in (-12, 14):
            p.lathe([(3, -2), (2.6, 18)], ASHLAR, PALE, 8, (x, 0, 0), caps=False)
            p.lathe([(3.4, 18), (0, 27)], GLAZED, PLAIN, 8, (x, 0, 0), caps=False)
    pair("far_town", 669, town, float=True)


def all_():
    homes()
    stalls()
    waterfront()
    quarter()
    upper()
    farms()
    harbor()
    wilds()
