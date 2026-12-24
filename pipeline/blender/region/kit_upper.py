"""Golden Horizon: Upper Bellhaven and the Grand Crossing.

Pale ashlar, teal glazed tile, gilded domes and round arches, after Honri's
UpperBellhaven picture. The stone language is one family with the village's
quoins and hearths, only dressed finer the higher the city climbs.
"""
from kit_town import *  # noqa: F403

WALLS = (ASHLAR, PALE)
arches = lambda xs, y, w, h, **k: [("arch", x, y, w, h, k) for x in xs]


def arcade_row(p, W, n, y0, y1, depth, spring, rise=None, tint=PALE, cols=True, gold=GOLD):
    """n arches on slim columns across W, at the pen's face."""
    b = W / n
    for i in range(n):
        with p.at((i - (n - 1) / 2) * b, 0, 0):
            arch_wall(p, b, y0 + spring, y1, b - .5, y0 + spring, rise, depth, ASHLAR, tint)
    for i in range(n + 1):
        x = (i - n / 2) * b
        if cols:
            column(p, x, -depth / 2, y0, y0 + spring, .2, tint, gold, 8)
        p.solid((x, y0 + spring / 2, -depth / 2), (.55, spring, .55))


def turret(p, x, z, r, y0, y1, gold=True):
    s = 8 if p.far else 14
    p.lathe([(r * 1.12, y0), (r * 1.12, y0 + .5), (r, y0 + .7), (r, y1)], ASHLAR, PALE, s, (x, 0, z), caps=False, vary=.02)
    p.lathe([(r, y1 - .5), (r * 1.2, y1 - .2), (r * 1.2, y1), (r, y1)], ASHLAR, PALE, s, (x, 0, z), caps=False, vary=.02)
    for i in range(4):
        with p.at(x + math.sin(i * math.pi / 2) * r * .97, 0, z + math.cos(i * math.pi / 2) * r * .97, i * 90):
            arch_window(p, 0, y1 - 2.4, min(.8, r * .7), 1.6)
    dome(p, (x, y1, z), r * 1.02, r * 1.25, GOLD if gold else GLAZED, PLAIN)


# --- Terraced houses --------------------------------------------------------------

def clear_floor(p, w, d, ways):
    """The plinth is one block; take it out where the rooms and doorways are."""
    p.cut(-w / 2 + .1, w / 2 - .1, FLOOR - .02, 1.0, -d / 2 + .1, d / 2 - .1)
    for k, gaps in ways.items():
        x, z, yaw, _ = sides(w, d)[k]
        with p.at(x, 0, z, yaw):
            for a, dw, top_ in gaps:
                p.cut(a - dw / 2 - .02, a + dw / 2 + .02, FLOOR + .001, FLOOR + .5, .06, .8)


def upper_house(name, seed, w, d, y1, y2, front, up, c, roof_, extra=None, floor_=(.46, .31, .21)):
    for far in (False, True):
        p = Piece(name, seed, far)
        p.box((0, .2, 0), (w + .3, .5, d + .3), ASHLAR, IVORY, along=0, vary=.02, skip="b")
        ways = storey(p, w, d, 0, y1, *WALLS, front, dressed=True)
        if not far:
            clear_floor(p, w, d, ways)
        cornice(p, w, d, y1 - .15, .22, .3, PALE)
        storey(p, w, d, y1 + .1, y2, *WALLS, up)
        if not far:
            frieze(p, w, d, y2 - .75, .6, IVORY)
        cornice(p, w, d, y2 - .1, .4, .42, PALE, gold=True)
        roof_(p, w, d, y2 + .3)
        if extra:
            extra(p, w, d, y1, y2)
        if ways:
            shell_solids(p, w, d, y1 - .1, ways)
            p.solid((0, (y1 + y2) / 2 + .6, 0), (w, y2 - y1 + 1.2, d))
        else:
            p.solid((0, y2 / 2 + .6, 0), (w, y2 + 1.2, d))
        if not far:
            for s in (-1, 1):  # potted laurels
                x = s * (w / 2 - .8)
                p.box((x, .35, d / 2 + .7), (.7, .7, .7), CARVED, IVORY, vary=.03)
                p.rock((x, 1.35, d / 2 + .7), (.48, .8, .48), GRASS, (.5, .68, .38), 9, 6, .16)
    q = Piece(name + "__in", seed + 500)
    room(q, w - INNER * 2, d - INNER * 2, y1 - .2, holes_of(front, y1), BOARDS, floor_, PLASTER, (.84, .8, .74), dado=(.34, .42, .44))
    SHELLS[name] = dict(X=w / 2 - INNER, Z=d / 2 - INNER, h=y1 - .2, holes=holes_of(front, y1), hearth=None, fine=True)


def houses():
    tiled = lambda p, w, d, y: hipped(p, w, d, y, 2.6, GLAZED)
    clay = lambda p, w, d, y: hipped(p, w, d, y, 2.4, CLAY)

    def terrace_roof(p, w, d, y):  # flat roof garden with a small dome
        p.flat([(-w / 2, y, -d / 2), (w / 2, y, -d / 2), (w / 2, y, d / 2), (-w / 2, y, d / 2)], FLAG, PALE, (0, 1, 0))
        for x, z, yaw, W in sides(w, d).values():
            with p.at(x, y, z, yaw):
                balusters(p, W, .95, PALE)
        with p.at(-w * .22, y, -d * .12):
            p.lathe([(2.0, 0), (2.0, 1.7)], ASHLAR, PALE, 8 if p.far else 16, caps=False, vary=.02)
            for i in range(4):
                with p.at(math.sin(i * math.pi / 2) * 1.97, 0, math.cos(i * math.pi / 2) * 1.97, i * 90):
                    arch_window(p, 0, .3, .7, 1.2)
            dome(p, (0, 1.7, 0), 2.1, 2.3, GOLD, PLAIN)
        for i in range(0 if p.far else 6):
            p.rock((w * .25 + p.R.uniform(-1.6, 1.6), y + .35, p.R.uniform(-d * .3, d * .3)), (.55, .5, .55), GRASS, (.6, .74, .42), 7, 4, .25)

    def portico(p, w, d, y1, y2):
        with p.at(0, 0, d / 2 + 2.2):
            arcade_row(p, 7.2, 3, 0, y1 + .1, .45, 2.5)
            p.box((0, y1 + .2, -1.1), (7.6, .25, 2.6), ASHLAR, PALE, along=0, vary=.02)
            with p.at(0, y1 + .32, .0):
                balusters(p, 7.4, .9, PALE)

    def side_turret(p, w, d, y1, y2):
        turret(p, w / 2 - .4, d / 2 - .4, 1.35, 0, y2 + 1.8)
        banner_wall(p, -w * .06, y2 - .9, d / 2 + .06, .8, 2.4)

    F = lambda *xs: arches(xs, 1.1, 1.1, 2.0)
    U = lambda y, xs, **k: arches(xs, y, 1.0, 1.9, **k)
    upper_house("up_house_a", 501, 13.4, 9.4, 3.9, 7.9, {"f": [("door", 0, TEAL, 1), *F(-4.8, 4.8)], "b": F(-3, 3), "l": F(0), "r": F(0)},
                {"f": [*U(4.8, (-4.8, -2.4, 2.4, 4.8)), ("arch", 0, 4.6, 1.3, 2.3, {})], "b": U(4.8, (-4, 0, 4)), "l": U(4.8, (-2, 2)), "r": U(4.8, (-2, 2))}, TEAL, terrace_roof, extra=portico)
    upper_house("up_house_b", 502, 12.4, 9.8, 4.0, 8.2, {"f": [("door", -2.6, (.3, .36, .5), 1), *F(1.2, 4.2)], "b": F(-3, 3), "l": F(0)},
                {"f": U(4.9, (-4.2, -1.4, 1.4, 4.2), balcony=True), "b": U(4.9, (-3, 0, 3)), "l": U(4.9, (-2.4, 2.4)), "r": U(4.9, (-2.4, 2.4))}, TEAL, tiled, extra=side_turret)
    upper_house("up_house_d", 504, 10.6, 9.0, 3.9, 11.4, {"f": [("door", 0, OCHRE, 1), *F(-3.4, 3.4)], "b": F(0), "l": F(-2, 2), "r": F(-2, 2)},
                {k: [("arch", x, y, 1.0, 1.9, {"balcony": k == "f" and x == 0}) for y in (4.8, 8.3) for x in xs] for k, xs in {"f": (-3.4, 0, 3.4), "b": (-3, 3), "l": (-2, 2), "r": (-2, 2)}.items()}, TEAL, clay)

    upper_house("up_house_c_o", 503, 13.0, 9.6, 4.1, 8.1, {"f": [("open", 0, DOOR_W, DOOR_H, TEAL), *F(-4.4, 4.4)], "b": F(-1.4), "l": F(1.5)},
                {"f": U(4.9, (-4.4, -2.2, 0, 2.2, 4.4)), "b": U(4.9, (-3, 3)), "l": U(4.9, (0,)), "r": U(4.9, (0,))}, TEAL, tiled,
                extra=lambda p, w, d, y1, y2: (turret(p, -w / 2 + .3, -d / 2 + .3, 1.5, 0, y2 + 2.4), stack(p, w * .4, -d * .12, y2 + .3, y2 + 3.4)))


# --- Gate, library, hall, academy, council ----------------------------------------------

def city_gate():
    for far in (False, True):
        p = Piece("city_gate", 520, far)
        arch_wall(p, 10.5, 0, 10.4, 6.4, 5.0, 3.2, 3.2, ASHLAR, PALE)
        for z, yaw in ((0, 0), (-3.2, 180)):
            with p.at(0, 0, z, yaw):
                p.flat([(-5.2, 9.1, .04), (5.2, 9.1, .04), (5.2, 10.0, .04), (-5.2, 10.0, .04)], CARVED, IVORY, (0, 0, 1))
                for s in (-1, 1):
                    banner_wall(p, s * 4.2, 8.6, .05, 1.1, 3.6, TEAL)
        with p.at(0, 0, -1.6):
            cornice(p, 10.5, 3.2, 10.2, .45, .5, PALE, gold=True)
            for i in range(7):
                p.box((-4.5 + i * 1.5, 11.1, 1.4), (.8, 1.0, .4), ASHLAR, PALE, along=0)
                p.box((-4.5 + i * 1.5, 11.1, -1.4), (.8, 1.0, .4), ASHLAR, PALE, along=0)
            bell(p, 0, 10.9, 0, 4.5)
            for s in (-1, 1):
                p.box((s * 1.2, 12.2, 0), (.4, 3.2, .5), ASHLAR, PALE, along=1)
            p.box((0, 13.6, 0), (3.2, .5, .7), CARVED, IVORY, along=0)
        for s in (-1, 1):
            turret(p, s * 7.6, -1.6, 2.9, 0, 14.5)
            if s < 0:
                p.solid((s * 7.6, 7, -1.6), (5.8, 14, 5.8))
            p.solid((s * 4.2, 5, -1.6), (2.0, 10, 3.2))
            lantern(p, s * 3.7, 3.6, .1) if not far else None
            p.light((s * 3.7, 3.7, .7), 1.3, 9)
        p.solid((0, 9.6, -1.6), (10.5, 2.6, 3.2))
        with p.at(7.6, 0, -1.6):  # the watch keeps a room in the right-hand tower
            if not far:
                p.cut(-.95, .95, -.1, FLOOR + HOME_H, 1.2, 3.4)
                p.cut(-1.9, 1.9, -.1, 3.4, -1.9, 1.9)
            deep_door(p, HOME_W, HOME_H, 1.75, 3.05, ASHLAR, PALE, TEAL)
            shell_solids(p, 5.8, 5.8, 3.5, {"f": [(0, HOME_W, FLOOR + HOME_H)]}, 1.15)
            p.solid((0, 9, 0), (5.8, 10.8, 5.8))
    q = Piece("city_gate__in", 1020)
    front = {"f": [("door", 0, TEAL)]}
    with q.at(7.6, 0, -1.6):
        room(q, 3.5, 3.5, 3.4, holes_of(front, 3.4), FLAG, PALE, ASHLAR, IVORY)
    SHELLS["city_gate"] = dict(X=1.75, Z=1.75, h=3.4, holes=holes_of(front, 3.4), at=(7.6, 0, -1.6), hearth=None, fine=True)


def great_house(name, seed, w, d, h, front, others, body, inside, floor=(FLAG, PALE), dado=(.32, .4, .42)):
    op = {"f": front, **others}
    for far in (False, True):
        p = Piece(name, seed, far)
        p.box((0, .15, 0), (w + 1.0, .4, d + 1.0), ASHLAR, IVORY, along=0, vary=.02, skip="b")
        ways = storey(p, w, d, 0, h, *WALLS, op, dressed=True)
        if not far:
            clear_floor(p, w, d, ways)
        if not far:
            for k, (x, z, yaw, W) in sides(w, d).items():
                with p.at(x, 0, z, yaw):
                    n = round(W / 4)
                    for i in range(n + 1):
                        q = -W / 2 + i * W / n
                        if all(abs(q - it[1]) > (it[2] / 2 + .4 if it[0] == "open" else 1.1) for it in op.get(k, [])):
                            p.box((q, h / 2, .1), (.55, h, .28), ASHLAR, IVORY, along=1, vary=.02, skip="k")
        frieze(p, w, d, h - 1.0, .8, IVORY)
        cornice(p, w, d, h - .1, .5, .55, PALE, gold=True)
        body(p, w, d, h)
        shell_solids(p, w, d, h, ways)
        p.solid((0, h + 1.5, 0), (w, 3, d))
    q = Piece(name + "__in", seed + 500)
    room(q, w - INNER * 2, d - INNER * 2, h - .1, holes_of(op, h), *floor, PLASTER, (.84, .8, .72), dado=dado, beams=True)
    inside(q, w / 2 - INNER, d / 2 - INNER, h - .1)


def temple_front(p, z, W, n, h, rise=2.2):
    """A columned porch with a carved pediment."""
    for i in range(n):
        x = -W / 2 + i * W / (n - 1)
        column(p, x, z + 2.6, 0, h, .36, PALE)
        p.solid((x, h / 2, z + 2.6), (.8, h, .8))
    p.box((0, h + .35, z + 1.4), (W + 1.2, .7, 3.4), ASHLAR, PALE, along=0, vary=.02)
    y = h + .7
    H = W / 2 + .7
    p.flat([(-H, y, z + 3.0), (H, y, z + 3.0), (0, y + rise, z + 3.0)], CARVED, IVORY, (0, 0, 1))
    for s in (-1, 1):
        p.beam((s * (H + .2), y, z + 1.4), (0, y + rise + .12, z + 1.4), .24, 3.5, tint=PALE, layer=ASHLAR, up=(0, 0, 1))
        p.beam((s * (H + .2), y + .14, z + 3.1), (0, y + rise + .28, z + 3.1), .1, .16, tint=PLAIN, layer=GOLD, up=(0, 0, 1))
        for k in range(1 if p.far else 3):  # shallow steps
            pass
    for i in range(3):
        p.box((0, .06 + i * .0 + .02 * i, z + 3.4 + (2 - i) * .35), (W + 2.2, .12 + .04 * i, .4), FLAG, PALE, along=0, vary=.02)


def civic():
    def lib_body(p, w, d, h):
        temple_front(p, d / 2, 12, 5, h - 1.2)
        with p.at(0, h + .4, -1):
            for s in (-1, 1):
                with p.at(s * w * .34, 0, 1):
                    hipped(p, w * .32, d, 0, 2.6, GLAZED)
            p.box((0, 1.0, 0), (w * .4, 2.2, d * .8), ASHLAR, PALE, along=0, vary=.02)
            p.lathe([(5.0, 2.0), (5.0, 5.2)], ASHLAR, PALE, 10 if p.far else 24, caps=False, vary=.02)
            for i in range(12):
                with p.at(math.sin(i * math.tau / 12) * 4.93, 0, math.cos(i * math.tau / 12) * 4.93, i * 30):
                    arch_window(p, 0, 2.6, 1.0, 2.1)
            dome(p, (0, 5.2, 0), 5.2, 5.4, GOLD, PLAIN, 12)

    def lib_in(p, X, Z, h):
        for s in (-1, 1):
            for i in range(4):
                shelves(p, s * (X * .3 + i * 2.35), -Z + .24, 2.1, 4.6, 0, 9, books)
            for i in range(2):  # stacks with aisles wide enough for antlers
                with p.at(0, 0, 0):
                    shelves(p, s * (X - 2.2 - i * 3.0), -Z * .22, 3.6, 2.5, 90, 5, books)
                    shelves(p, s * (X - 2.2 - i * 3.0) + .4, -Z * .22, 3.6, 2.5, -90, 5, books)
            table(p, s * X * .42, Z * .5, 3.6, 1.3, FLOOR, 0, .78)
            p.solid((s * X * .42, .5, Z * .5), (3.6, .9, 1.3))
            for k in range(3):
                seat(p, s * X * .42 - 1.2 + k * 1.2, Z * .5 - 1.1, 0, ("small", "mid", "broad")[k])
                seat(p, s * X * .42 - 1.2 + k * 1.2, Z * .5 + 1.1, 180, ("broad", "mid", "mid")[k])
                p.box((s * X * .42 - 1.2 + k * 1.2, FLOOR + .82, Z * .5 - .3), (.5, .03, .36), CLOTH, CREAM)
            candle(p, s * X * .42, FLOOR + .82, Z * .5)
            lamp_hang(p, s * X * .42, Z * .3, h, 2.4)
            lamp_hang(p, s * X * .55, -Z * .4, h, 2.4)
        counter(p, 0, -Z * .3, 3.6, 0, panel=(.32, .4, .42), goods=on_top(books))
        # The lake chart globe under the dome
        p.lathe([(.7, 0), (.5, .2), (.12, .4), (.12, 1.0)], GOLD, PLAIN, 12, (0, FLOOR, Z * .2), caps=False)
        prof = [(math.sin(i * math.pi / 10) * .95, 1.95 - math.cos(i * math.pi / 10) * .95) for i in range(11)]
        p.lathe(prof, CLOTH, (.36, .56, .6), 18, (0, FLOOR, Z * .2), caps=False)
        ring = [(math.cos(i * math.tau / 24) * 1.15, FLOOR + 1.95 + math.sin(i * math.tau / 24) * 1.15, Z * .2) for i in range(25)]
        p.tube(ring, .04, GOLD, PLAIN, 5)
        p.solid((0, 1.4, Z * .2), (1.8, 2.8, 1.8))
        rug(p, 0, Z * .2, 5, 4, 0, TEAL)
        shelves(p, 0, -Z + .24, 3.4, 4.6, 0, 9, books)
    great_house("library_o", 530, 27, 16, 7.0, [("open", 0, GRAND_W, GRAND_H, TEAL), *arches((-11.4, -8.4, 8.4, 11.4), 1.3, 1.5, 3.6)],
                {"b": arches((-11, -4, 4, 11), 5.0, 1.0, 1.4), "l": arches((-4, 4), 1.3, 1.4, 3.6), "r": arches((-4, 4), 1.3, 1.4, 3.6)}, lib_body, lib_in)

    def hall_body(p, w, d, h):
        temple_front(p, d / 2, 9, 4, h - 2.0)
        hipped(p, w * .72, d, h + .4, 4.2, GLAZED)
        for sx in (-1, 1):
            for sz in (-1, 1):
                turret(p, sx * (w / 2 - 1.4), sz * (d / 2 - 1.4), 1.9, 0, h + 3.2)
        banner_wall(p, -6.6, h - 1.4, d / 2 + .15, 1.2, 3.8, (.44, .34, .56))
        banner_wall(p, 6.6, h - 1.4, d / 2 + .15, 1.2, 3.8, TEAL)

    def hall_in(p, X, Z, h):
        with p.at(0, 0, -Z + 2.4):  # stage
            p.box((0, FLOOR + .35, 0), (X * 1.3, .7, 4.4), BOARDS, PLANK, along=0)
            p.solid((0, FLOOR + .35, 0), (X * 1.3, .7, 4.4))
            for s in (-1, 1):
                p.flat([(s * X * .66, 1, 2.0), (s * X * .42, 1, 2.0), (s * X * .5, h - .6, 2.0), (s * X * .66, h - .4, 2.0)], CLOTH, RED, (0, 0, 1), kind=SWING)
            with p.at(0, .7, -.4):
                piano(p, 0, 0, 0)
            for i in range(7):
                bell(p, -3 + i, 3.4 + .4 * math.sin(i * .5), -1.6, 1.4 - i * .12)
            p.beam((-3.6, 4.3, -1.6), (3.6, 4.3, -1.6), .14, layer=GOLD, tint=PLAIN)
            p.spot("perform", (2.2, FLOOR + .7, .8), 0)
        for r in range(4):  # wide shallow rows, each a different seat height
            z = -Z * .02 + r * 1.75
            for s in (-1, 1):
                hh = (FIT["seat_small"], FIT["seat"], FIT["seat"], FIT["seat_broad"])[r]
                bench(p, s * X * .42, z, X * .56, FLOOR, 0, hh)
                p.solid((s * X * .42, FLOOR + hh / 2, z), (X * .56, hh, .5))
                for k in range(3):
                    p.spot("sit_" + ("small", "mid", "mid", "broad")[r], (s * X * .42 + (k - 1) * X * .18, FLOOR + hh, z), 180)
        for s in (-1, 1):
            for z in (-Z * .1, Z * .55):
                lamp_hang(p, s * X * .6, z, h, 2.2)
        p.light((0, 3.6, -Z + 3), 1.8, 10)
    great_house("concert_hall_o", 531, 24, 18, 8.0, [("open", 0, GRAND_W, GRAND_H, (.44, .34, .56)), *arches((-6.6, 6.6), 1.3, 1.6, 4.0)],
                {"l": arches((-3, 3), 2.0, 1.3, 3.4), "r": arches((-3, 3), 2.0, 1.3, 3.4)}, hall_body, hall_in, floor=(BOARDS, PLANK), dado=(.4, .3, .4))

    def acad_body(p, w, d, h):
        with p.at(0, 0, d / 2 + 2.6):
            arcade_row(p, w - 6, 7, 0, h - 2.4, .5, 2.9, 1.0)
            p.box((0, h - 2.25, -1.3), (w - 5.6, .3, 3.0), ASHLAR, PALE, along=0, vary=.02)
            with p.at(0, h - 2.1, 0):
                balusters(p, w - 6, .95, PALE)
        for s in (-1, 1):
            with p.at(s * w * .33, 0, 0):
                hipped(p, w * .34, d, h + .4, 3.0, GLAZED)
        with p.at(0, h + .4, 0):  # observatory drum
            p.lathe([(3.6, 0), (3.6, 2.8)], ASHLAR, PALE, 10 if p.far else 20, caps=False, vary=.02)
            for i in range(8):
                with p.at(math.sin(i * math.tau / 8) * 3.54, 0, math.cos(i * math.tau / 8) * 3.54, i * 45):
                    arch_window(p, 0, .5, .9, 1.9)
            dome(p, (0, 2.8, 0), 3.8, 3.9, GLAZED, PLAIN, 10)
            p.beam((0, 5.4, 1.4), (0, 8.0, 5.0), .55, layer=METAL, tint=BRONZE)

    def acad_in(p, X, Z, h):
        # Orrery of brass rings: only the sun, the lake moon and plain worlds
        c = (X * .55, FLOOR + 2.4, 0)
        p.lathe([(.9, 0), (.7, .25), (.14, .5), (.14, 2.3)], GOLD, PLAIN, 12, (c[0], FLOOR, c[2]), caps=False)
        for i, r in enumerate((.7, 1.15, 1.6)):
            with p.at(*c, 0, 14 * i - 10, 9 * i):
                p.tube([(math.cos(k * math.tau / 28) * r, 0, math.sin(k * math.tau / 28) * r) for k in range(29)], .03, GOLD, PLAIN, 5)
                p.rock((r, 0, 0), (.13, .13, .13), GLASS, [(.4, .7, .8), (.8, .4, .3), (.7, .8, .5)][i], 9, 6, 0, False, smooth=True)
        p.rock(c, (.32, .32, .32), METAL, (1, .74, .3), 12, 8, 0, False, smooth=True, kind=FIRE)
        p.solid((c[0], 1.4, 0), (1.8, 2.8, 1.8))
        p.light(c, 1.4, 8, "glow")
        rug(p, c[0], 0, 5.4, 5.0, 0, (.24, .3, .46))
        for r in range(3):  # lecture side
            for k in range(2):
                desk(p, -X * .35 - r * 2.6, -Z * .35 + k * 3.4, 90)
        p.box((-X * .1, 1.8, -Z + .3), (4.2, 1.8, .08), BOARDS, (.2, .28, .26), along=0)
        for i in range(5):
            q = (-X * .1 - 1.5 + i * .75, 1.5 + .4 * (i % 2), -Z + .36)
            p.tube([(q[0] + math.cos(k * math.tau / 10) * .22, q[1] + math.sin(k * math.tau / 10) * .22, q[2]) for k in range(11)], .012, CLOTH, WHITEWASH, 4)
        counter(p, -X * .1, -Z + 1.7, 2.6, 0, panel=(.24, .3, .46), goods=on_top(books))
        for x in (-X * .8, -X * .55, X * .3, X * .55, X * .8):
            shelves(p, x, -Z + .24, 2.4, 4.0, 0, 8, books if x > 0 else jars)
        for x in (-X * .6, -X * .1, X * .4):
            lamp_hang(p, x, Z * .35, h, 1.8)
    great_house("academy_o", 532, 28, 14, 7.0, [("open", 0, GRAND_W, GRAND_H, (.24, .32, .5)), *arches((-11.5, -8, -4.6, 4.6, 8, 11.5), 1.3, 1.4, 3.2)],
                {"b": arches((-10, 10), 4.9, 1.0, 1.4), "l": arches((-3, 3), 1.3, 1.4, 3.4), "r": arches((-3, 3), 1.3, 1.4, 3.4)}, acad_body, acad_in, dado=(.26, .32, .46))

    def council_body(p, w, d, h):
        temple_front(p, d / 2, 10, 4, h - 1.4)
        with p.at(0, h + .3, 0):
            p.lathe([(7.4, 0), (7.4, 3.0)], ASHLAR, PALE, 12 if p.far else 28, caps=False, vary=.02)
            for i in range(12):
                with p.at(math.sin(i * math.tau / 12) * 7.3, 0, math.cos(i * math.tau / 12) * 7.3, i * 30):
                    arch_window(p, 0, .5, 1.2, 2.1)
            dome(p, (0, 3.0, 0), 7.6, 6.6, GOLD, PLAIN, 16)
        for sx in (-1, 1):
            for sz in (-1, 1):
                turret(p, sx * (w / 2 - .6), sz * (d / 2 - .6), 1.5, h - .4, h + 3.4)

    def council_in(p, X, Z, h):
        n = 12
        for i in range(n):  # one ring: nobody sits at the head
            a = i * math.tau / n + math.pi / n
            with p.at(math.sin(a) * 3.0, 0, math.cos(a) * 2.6 - .6, math.degrees(a) + 180):
                seat(p, 0, -.9, 0, ("broad", "mid", "small")[i % 3])
        p.lathe([(2.7, .0), (2.7, .08)], TIMBER, OLD_OAK, 24, (0, FLOOR + .74, -.6))
        p.lathe([(1.6, .0), (.5, .3), (.5, .74)], CARVED, IVORY, 16, (0, FLOOR, -.6), caps=False)
        p.lathe([(.9, .083), (.86, .085)], GOLD, PLAIN, 20, (0, FLOOR + .74, -.6), caps=False)
        for i in range(8):
            a = i * math.tau / 8
            candle(p, math.sin(a) * 1.4, FLOOR + .83, math.cos(a) * 1.4 - .6)
        p.solid((0, .5, -.6), (4.6, .9, 4.6))
        for i, c in enumerate((TEAL, OCHRE, RED, SAGE, (.44, .34, .56))):
            banner_wall(p, (i - 2) * X * .4, h - .7, -Z + .05, 1.0, 3.0, c)
        for s in (-1, 1):
            bench(p, s * (X - .6), 0, 5, FLOOR, 90, .5)
            lamp_hang(p, s * X * .55, 0, h, 1.8)
            for z in (-Z * .7, Z * .7):
                column(p, s * X * .7, z, FLOOR, h, .28, PALE)
                p.solid((s * X * .7, 2, z), (.6, 4, .6))
        rug(p, 0, Z * .72, 3.4, 2.2, 0, RED)
    great_house("council_o", 533, 20, 16, 7.0, [("open", 0, GRAND_W, GRAND_H, RED), *arches((-7, 7), 1.3, 1.5, 3.6)],
                {"b": arches((-7, 0, 7), 4.4, 1.2, 1.9), "l": arches((-4, 0, 4), 1.3, 1.4, 3.6), "r": arches((-4, 0, 4), 1.3, 1.4, 3.6)}, council_body, council_in)


# --- The great bell --------------------------------------------------------------------------

BELFRY = 27.6


def bell_tower():
    """Climbable: a square stair winds up the shaft to an open belfry."""
    S = 11.0
    In = S / 2 - .8
    for far in (False, True):
        p = Piece("bell_tower_o", 540, far)
        # podium and arcade skirt
        p.box((0, .1, 0), (19, .5, 19), ASHLAR, IVORY, along=0, vary=.02, skip="b")
        for x, z, yaw, W in sides(17, 17).values():
            with p.at(x, 0, z, yaw):
                arcade_row(p, W, 5, 0, 5.6, .5, 3.1, 1.25)
        p.box((0, 5.75, 0), (17.6, .3, 17.6), FLAG, PALE, along=0, vary=.02)
        for x, z, yaw, W in sides(17.2, 17.2).values():
            with p.at(x, 5.9, z, yaw):
                balusters(p, W, 1.0, PALE)
        op = {"f": [("open", 0, GRAND_W, GRAND_H, TEAL)]}
        for k in "blr":
            op[k] = arches((0,), 7.5, 1.3, 3.0)
        with p.at(0, .24, 0):
            ways = storey(p, S, S, 0, BELFRY, *WALLS, op, dressed=True)
        for k, (x, z, yaw, W) in sides(S, S).items():
            with p.at(x, 0, z, yaw):
                for y in (12.5, 18.5):
                    arch_window(p, 0, y, 1.3, 3.2, balcony=y > 15)
                for s in (-1, 1):
                    p.box((s * (S / 2 - .55), BELFRY / 2, .16), (1.3, BELFRY, .4), ASHLAR, IVORY, along=1, vary=.02, skip="k")
                banner_wall(p, 0, 25.6, .1, 1.7, 3.6, TEAL) if k in "fb" else None
        frieze(p, S + .1, S + .1, 23.0 - .2, 1.2, IVORY)
        cornice(p, S, S, BELFRY - .5, .8, .8, PALE, gold=True)
        # belfry
        for x, z, yaw, W in sides(S - .4, S - .4).values():
            with p.at(x, BELFRY, z, yaw):
                arch_wall(p, W, 0, 9.4, 5.8, 4.4, 2.9, .9, ASHLAR, PALE, x=0)
                with p.at(0, .28, -.3):
                    balusters(p, 5.8, 1.0, PALE)
                p.solid((0, .8, -.4), (5.8, 1.6, .4))
                for s in (-1, 1):
                    p.solid((s * (W / 4 + 1.45), 4, -.45), (W / 2 - 2.9, 8, .9))
        with p.at(0, BELFRY, 0):
            bell(p, 0, 3.4, 0, 15.0)  # 4.6 m across
            p.beam((-5, 7.6, 0), (5, 7.6, 0), .6, tint=OLD_OAK)
            p.beam((0, 7.6, -5), (0, 7.6, 5), .5, tint=OLD_OAK)
            cornice(p, S - .4, S - .4, 9.2, .7, .7, PALE, gold=True)
            for sx in (-1, 1):
                for sz in (-1, 1):
                    turret(p, sx * (S / 2 - .9), sz * (S / 2 - .9), 1.0, 9.8, 12.4)
            p.lathe([(4.3, 9.9), (4.3, 11.6)], ASHLAR, PALE, 10 if far else 24, caps=False, vary=.02)
            dome(p, (0, 11.6, 0), 4.6, 5.4, GOLD, PLAIN, 12)
            p.light((0, 2.2, 0), 2.6, 16)
        with p.at(0, .24, 0):
            for k in "fbrl":
                x, z, yaw, W = sides(S, S)[k]
                with p.at(x, 0, z, yaw):
                    for a, b in spans(W, [(g[0], g[1]) for g in ways.get(k, [])]):
                        p.solid(((a + b) / 2, BELFRY / 2, -.4), (b - a, BELFRY, .8))
                    for g in ways.get(k, []):
                        p.solid((g[0], (BELFRY + g[2]) / 2, -.4), (g[1], BELFRY - g[2], .8))
        p.solid((0, .1, 0), (19, .5, 19))
    q = Piece("bell_tower_o__in", 1040)
    y0 = .36
    for k, (x, z, yaw, W) in sides(In * 2, In * 2).items():
        with q.at(x, 0, z, yaw):
            wall(q, W, y0, BELFRY, ASHLAR, (.74, .72, .7), [(0, GRAND_W, 0, .24 + FLOOR + GRAND_H)] if k == "f" else [], out=-1, grime=.15)
            if k == "f":
                with q.at(0, 0, 0):
                    reveal(q, 0, GRAND_W, 0, .24 + FLOOR + GRAND_H, -.55, ASHLAR, PLAIN)
            for y in (12.5, 18.5):
                q.face([(-.6, y, -.05), (.6, y, -.05), (.6, y + 2.8, -.05), (-.6, y + 2.8, -.05)], [(0, 3), (1.3, 3), (1.3, 0), (0, 0)], GLASS, PLAIN, (0, 0, -1), kind=ROOM)
    q.flat([(-In, y0, -In), (In, y0, -In), (In, y0, In), (-In, y0, In)], FLAG, PALE, (0, 1, 0))
    # Flights along the walls, landings in the corners; 1.9 m wide for broad climbers.
    w_, rise = 1.9, (BELFRY - y0) / 8
    y, run = y0, In * 2 - 2 * w_
    for i in range(8):
        a = i * 90  # start in the back left corner, turning
        with q.at(0, 0, 0, a):
            with q.at(-In + w_ / 2, y, In - w_, 0):
                stairs(q, w_, rise, run, FLAG, PALE)
                q.flat([(-w_ / 2, -.3, 0), (w_ / 2, -.3, 0), (w_ / 2, rise - .3, -run), (-w_ / 2, rise - .3, -run)], ASHLAR, IVORY, (0, -1, 0))
                q.flat([(w_ / 2, -.3, 0), (w_ / 2, .17, 0), (w_ / 2, rise + .02, -run), (w_ / 2, rise - .3, -run)], ASHLAR, IVORY, (1, 0, 0))
                for k in range(6):  # rail
                    t = (k + .5) / 6
                    q.beam((w_ / 2 - .08, rise * t, -run * t), (w_ / 2 - .08, rise * t + 1.05, -run * t), .06, layer=GOLD, tint=PLAIN)
                q.beam((w_ / 2 - .08, 1.05, 0), (w_ / 2 - .08, rise + 1.05, -run), .09, tint=OLD_OAK)
                ang = math.degrees(math.atan2(rise, run))
                q.solid((w_ / 2 - .05, rise / 2 + .6, -run / 2), (.1, 1.1, math.hypot(run, rise)), ang)
            q.box((-In + w_ / 2, y + rise - .15, -In + w_ / 2), (w_, .3, w_), FLAG, PALE, along=0)
            q.solid((-In + w_ / 2, y + rise - .15, -In + w_ / 2), (w_, .3, w_))
            if i < 7:
                q.light((-In + .5, y + rise + 2.2, -In + .5), .8, 7)
                lantern(q, -In + .35, y + rise + 2.0, -In + .35)
        y += rise
    # The last landing opens on the belfry floor; the well stays open around the ropes.
    top_ = y0 + rise * 8
    i = 8
    k = w_
    with q.at(0, 0, 0, 7 * 90):
        # floor everywhere except over the last flight
        q.box((k / 2, top_ - .15, 0), (In * 2 - k, .3, In * 2), BOARDS, PLANK, along=0)
        q.solid((k / 2, top_ - .15, 0), (In * 2 - k, .3, In * 2))
        q.box((-In + k / 2, top_ - .15, In - k / 2), (k, .3, k), BOARDS, PLANK, along=0)
        q.solid((-In + k / 2, top_ - .15, In - k / 2), (k, .3, k))
        q.beam((-In + k + .05, top_ + 1.0, In - k), (-In + k + .05, top_ + 1.0, -In + k), .1, tint=OLD_OAK)
        q.beam((-In, top_ + 1.0, In - k), (-In + k, top_ + 1.0, In - k), .1, tint=OLD_OAK)
        for t in range(6):
            q.beam((-In + k + .05, top_, In - k - t * (In * 2 - 2 * k) / 5), (-In + k + .05, top_ + 1, In - k - t * (In * 2 - 2 * k) / 5), .07, layer=GOLD, tint=PLAIN)
        q.solid((-In + k + .05, top_ + .5, 0), (.1, 1.1, In * 2 - 2 * k))
        q.solid((-In + k / 2, top_ + .5, In - k), (k, 1.1, .1))
    for s in (-1, 1):  # the ringers' floor
        q.tube([(s * .5, top_, 0), (s * .52, 14, 0), (s * .5, 1.6, 0)], .035, WEAVE, CREAM, 5)
        q.spot("ring", (s * 1.2, y0, 0), -90 * s)
    q.lathe([(1.5, y0), (1.5, y0 + .02)], GOLD, PLAIN, 24, caps=False)
    q.spot("look", (0, top_, -In + 1.2), 180)
    q.spot("look", (In - 1.4, top_, 1.6), 90)


# --- Terraces, stairs, fountains, gardens ----------------------------------------------------

def terraces():
    for far in (False, True):
        p = Piece("terrace_wall", 550, far)  # 8 m wide, top of the wall at y=0
        H = 15
        p.flat([(-4, -H, 0), (4, -H, 0), (4, 0, 0), (-4, 0, 0)], ASHLAR, IVORY, (0, 0, 1), grime=[.8, .8, .1, .1])
        with p.at(0, 0, .5):
            arch_wall(p, 6.6, -H, -1.2, 4.6, -4.6, 2.0, .5, ASHLAR, PALE, back=False)
            p.box((0, -.85, -.1), (8, .5, .9), CARVED, IVORY, along=0, vary=.02)
            p.box((0, -.45, -.1), (8, .3, 1.2), ASHLAR, PALE, along=0, vary=.02)
        for s in (-1, 1):
            p.box((s * 3.65, -H / 2, .45), (.7, H, .9), ASHLAR, PALE, along=1, vary=.02, taper=0)
        with p.at(0, 0, .05):
            p.box((0, -.15, 0), (8, .36, .6), ASHLAR, PALE, along=0, vary=.02)
            balusters(p, 8, 1.05, PALE)
        p.solid((0, .1, 0), (8, 2.4, .5))
        if not far:
            for i in range(26):  # ivy
                x, y = p.R.uniform(-2, 2), -p.R.uniform(1.4, 5) * p.R.random() - 1.3
                p.rock((x, y, .1), (.3, .35, .12), GRASS, p.vary((.5, .66, .36), .25), 5, 3, .4, False)
        p.info["float"] = True
    for nm, rise, run, w in (("stair_market", 11, 26, 12), ("stair_scholars", 13, 28, 12), ("stair_bell", 14, 27, 10)):
        for far in (False, True):  # origin at the foot, climbing to -Z
            p = Piece(nm, 551, far)
            half, land = (run - 3) / 2, 3.0
            for i, (y, z) in enumerate(((0, 0), (rise / 2, -half - land))):
                with p.at(0, y, z):
                    stairs(p, w, rise / 2, half, FLAG, PALE)
            p.box((0, rise / 2 - .15, -half - land / 2), (w, .3, land), FLAG, PALE, along=0)
            p.solid((0, rise / 2 - .25, -half - land / 2), (w, .5, land))
            for s in (-1, 1):
                x = s * (w / 2 + .35)
                for y, z in ((0, 0), (rise / 2, -half - land)):
                    n = 5
                    for k in range(n):
                        a, b = k / n, (k + 1) / n
                        with p.at(x, y + rise / 2 * b, z - half * (a + b) / 2, 90):
                            p.box((0, -1.4, 0), (half / n, 3.0, .8), ASHLAR, PALE, along=0, vary=.02)
                            balusters(p, half / n, .95, PALE)
                    p.solid((x, y + rise / 4 + .4, z - half / 2), (.6, 2.2, math.hypot(half, rise / 2)), math.degrees(math.atan2(rise / 2, half)))
                for y, z in ((0, .5), (rise / 2, -half - land / 2), (rise, -run - .4)):
                    p.box((x, y + .7, z), (1.1, 1.8, 1.1), CARVED, IVORY, vary=.02)
                    p.lathe([(.5, 1.6), (.62, 1.7), (.3, 1.9), (.5, 2.3), (.42, 2.35)], ASHLAR, PALE, 10, (x, y, z), caps=False)
                    p.rock((x, y + 2.5, z), (.55, .4, .55), GRASS, (.58, .74, .42), 8, 5, .25)
                    p.solid((x, y + 1, z), (1.1, 2.4, 1.1))
            p.info["float"] = True


def garden_pieces():
    W_ = (.24, .5, .54)
    for nm, r, tiers in (("fountain_grand", 4.6, 3), ("fountain_small", 1.9, 2)):
        for far in (False, True):
            p = Piece(nm, 560, far)
            s = 10 if far else 24
            k = r / 4.6
            p.lathe([(r + .5, 0), (r + .5, .14), (r, .16), (r, .62), (r + .16, .66), (r + .16, .78), (r - .3, .78), (r - .36, .2)], ASHLAR, PALE, s, caps=False, vary=.02)
            p.lathe([(r - .33, .62), (.01, .62)], METAL, W_, s, caps=False)
            y, pool, wide = .3, .62, r - .36  # height and width of the water each tier falls into
            for t in range(tiers - 1):
                q = r * (.46 if t == 0 else .25)
                p.lathe([(q * .3, y), (q * .22, y + 1.0 * k + .4), (q * .5, y + 1.2 * k + .5), (q, y + 1.35 * k + .7), (q * 1.02, y + 1.42 * k + .75), (q * .9, y + 1.36 * k + .72)], CARVED if t else ASHLAR, IVORY, s, caps=False, vary=.02)
                p.lathe([(q * .94, y + 1.36 * k + .72), (.01, y + 1.36 * k + .74)], METAL, W_, s, caps=False)
                p.info.setdefault("falls", []).append([0, round(y + 1.4 * k + .74, 2), 0, round(q, 2), round(pool, 2), round(wide, 2)])
                pool, wide = y + 1.36 * k + .73, q * .9
                y += 1.2 * k + .6
            bell(p, 0, y + .7 * k, 0, 3.2 * k + 1, False)
            p.lathe([(.12, y), (.1, y + .8 * k), (.3 * k, y + .85 * k)], GOLD, PLAIN, 8, caps=False)
            p.solid((0, .5, 0), (r * 1.7, 1.2, r * 1.7))
            p.solid((0, .3, 0), (r * 2.1, .7, r * 1.0))
            p.solid((0, .3, 0), (r * 1.0, .7, r * 2.1))
    for far in (False, True):
        p = Piece("aqueduct", 561, far)  # 12 m bay, channel at y=0
        H = 26
        with p.at(0, 0, 1.3):
            arch_wall(p, 12, -H, -.6, 8.6, -5.6, 4.0, 2.6, ASHLAR, IVORY, grime=.2)
        with p.at(0, 0, .8):
            arch_wall(p, 12, -.6, .9, .02, -.5, .01, 1.6, ASHLAR, PALE, ring=False)
        for s in (-1, 1):
            p.box((0, .95, s * .85), (12, .2, .5), ASHLAR, PALE, along=0, vary=.02)
            p.box((0, -.5, s * 1.35), (12, .3, .4), CARVED, IVORY, along=0, vary=.02)
        p.flat([(-6, .6, -.8), (6, .6, -.8), (6, .6, .8), (-6, .6, .8)], METAL, W_, (0, 1, 0))
        for s in (-1, 1):
            p.solid((s * 5.15, -H / 2, 0), (1.7, H, 2.6))
        p.info["float"] = True
        p = Piece("gazebo", 562, far)
        for i in range(8):
            a = i * math.tau / 8
            column(p, math.sin(a) * 2.6, math.cos(a) * 2.6, 0, 3.6, .17, PALE)
            p.solid((math.sin(a) * 2.6, 1.6, math.cos(a) * 2.6), (.4, 3.2, .4))
        p.lathe([(3.4, 0), (3.4, .16), (0, .18)], FLAG, PALE, 16)
        p.lathe([(2.4, 3.6), (3.0, 3.6), (3.1, 4.1), (2.4, 4.1)], ASHLAR, PALE, 16, caps=False)
        dome(p, (0, 4.1, 0), 3.0, 2.7, GOLD, PLAIN)
        for i in range(0 if far else 3):
            a = math.pi * .5 + i * math.pi / 2
            with p.at(math.sin(a) * 1.9, .18, math.cos(a) * 1.9, math.degrees(a) + 180):
                bench(p, 0, 0, 1.6, 0, 0, .5)
                p.spot("sit_mid", (0, .5, 0), 0)
        p = Piece("pergola", 563, far)
        for z in (-4.5, -1.5, 1.5, 4.5):
            for s in (-1, 1):
                column(p, s * 1.9, z, 0, 3.4, .17, PALE)
                p.solid((s * 1.9, 1.6, z), (.4, 3.2, .4))
            p.box((0, 3.75, z), (5.0, .2, .22), TIMBER, OLD_OAK, along=0)
        for s in (-1, 1):
            p.box((s * 1.9, 3.55, 0), (.24, .24, 10), TIMBER, OLD_OAK)
        for i in range(12 if far else 70):
            q = (p.R.uniform(-2.4, 2.4), 3.85 + p.R.uniform(-.1, .2), p.R.uniform(-5, 5))
            p.rock(q, (.42, .2, .42), GRASS, p.vary((.5, .68, .38), .2), 5, 3, .35)
            if i % 3 == 0:
                for k in range(3):
                    p.rock((q[0], q[1] - .25 - k * .16, q[2]), (.09 - .02 * k, .1, .09 - .02 * k), CLOTH, (.6, .5, .82), 5, 3, .2)
        p = Piece("planter", 564, far)  # clipped bed with flowers, 5 x 2
        p.box((0, .25, 0), (5, .5, 2), ASHLAR, PALE, along=0, vary=.02)
        p.flat([(-2.3, .52, -.8), (2.3, .52, -.8), (2.3, .52, .8), (-2.3, .52, .8)], SOIL, PLAIN, (0, 1, 0))
        for i in range(8 if far else 34):
            q = (p.R.uniform(-2.2, 2.2), .62, p.R.uniform(-.7, .7))
            p.rock(q, (.22, .2, .22), GRASS, p.vary((.55, .72, .4), .2), 5, 3, .3)
            p.rock((q[0], .86, q[2]), (.12, .08, .12), CLOTH, p.R.choice([(.9, .5, .56), WHITEWASH, (.6, .5, .85), (.92, .74, .36)]), 5, 2, .2)
        p.solid((0, .4, 0), (5, .8, 2))
        p = Piece("statue", 565, far)  # a lake fish leaping round a bell: town emblem, no new figure
        p.box((0, .5, 0), (2, 1, 2), ASHLAR, PALE, along=0, vary=.02)
        p.box((0, 1.3, 0), (1.4, .7, 1.4), CARVED, IVORY, vary=.02)
        pts = [(math.cos(t * .26) * .8, 2.0 + t * .17, math.sin(t * .26) * .8) for t in range(15)]
        p.tube(pts, [.05 + .2 * math.sin(math.pi * min(1, i / 13 + .08)) for i in range(15)], GOLD, PLAIN, 6 if far else 9)
        bell(p, 0, 2.6, 0, 2.6, False)
        p.solid((0, 1.6, 0), (2, 3.2, 2))
        p = Piece("lamp_upper", 566, far)
        p.box((0, .15, 0), (.5, .3, .5), ASHLAR, PALE, vary=.02)
        p.lathe([(.13, .3), (.08, .7), (.06, 3.3)], METAL, IRON, 7, caps=False)
        p.lathe([(.12, 2.0), (.12, 2.08)], GOLD, PLAIN, 7, caps=False)
        p.lathe([(.15, 3.3), (.24, 3.75)], GLASS, PLAIN, 7, kind=LIT, caps=False)
        p.lathe([(.28, 3.75), (.05, 4.0), (0, 4.3)], GOLD, PLAIN, 7, caps=False)
        p.light((0, 3.5, 0), 1.5, 11)
        p.solid((0, 1.5, 0), (.3, 3, .3))
        p = Piece("banner_pole", 567, far)
        p.box((0, .2, 0), (.7, .4, .7), ASHLAR, PALE, vary=.02)
        p.lathe([(.09, .4), (.06, 7.2)], TIMBER, OLD_OAK, 7, caps=False)
        p.lathe([(0, 7.2), (.13, 7.35), (0, 7.8)], GOLD, PLAIN, 6, caps=False)
        with p.at(.62, 6.9, 0):
            banner_wall(p, 0, 0, 0, 1.0, 3.4, TEAL)
        p.solid((0, 1.5, 0), (.3, 3, .3))


# --- Grand Crossing ------------------------------------------------------------------------------

def grand_bridge():
    """Origin at the middle, water level y=0 in the world; deck 32 to 38 m."""
    A, B = 46.0, -46.0  # south end, north end
    half = 5.0
    deck = lambda z: 32 + (A - z) / 92 * 6 + 2.0 * math.cos(z / 92 * math.pi)  # gently humped
    span = [(5, 25, 15.5), (-30, 8, 6), (38, 7, 5)]  # centre z, half width, rise
    for far in (False, True):
        p = Piece("grand_bridge", 580, far)
        n = 24 if far else 92
        zs = [A + (B - A) * i / n for i in range(n + 1)]

        def under(z):
            for c, r, h in span:
                if abs(z - c) < r:
                    return deck(z) - 2.2 - h * (1 - math.sqrt(1 - ((z - c) / r) ** 2)) - (0 if r > 20 else 0)
            return -6.0
        cuts = sorted({*zs, *[c + s * (r - 1e-3) for c, r, _ in span for s in (-1, 1)], *[c + s * (r + 1e-3) for c, r, _ in span for s in (-1, 1)]}, reverse=True)
        for a, b in zip(cuts, cuts[1:]):
            if a > A or b < B:
                continue
            ya, yb, ua, ub = deck(a), deck(b), under(a), under(b)
            for s in (-1, 1):
                x = s * half
                p.flat([(x, ua, a), (x, ub, b), (x, yb, b), (x, ya, a)], ASHLAR, HONEY, (s, 0, 0), grime=[.7 if ua < 3 else .15, .7 if ub < 3 else .15, .05, .05])
            if ua > 0 or ub > 0:
                p.flat([(-half, ua, a), (half, ua, a), (half, ub, b), (-half, ub, b)], ASHLAR, HONEY, (0, -1, 0))
            p.flat([(-half, ya, a), (half, ya, a), (half, yb, b), (-half, yb, b)], FLAG, HONEY, (0, 1, 0), u=(1, 0, 0), grime=.25)
        if True:  # ring stones, string course, parapet
            for c, r, h in span:
                m = 9 if far else int(r * 2.2)
                for i in range(m):
                    a0, a1 = -math.pi / 2 + math.pi * i / m, -math.pi / 2 + math.pi * (i + 1) / m
                    P = []
                    for a, o in ((a0, 0), (a1, 0), (a1, 1), (a0, 1)):
                        z = c + math.sin(a) * r * .999
                        y = deck(z) - 2.2 - h * (1 - math.cos(a))
                        P.append((z + math.sin(a) * o * 1.1, y + math.cos(a) * o * 1.1))
                    for s in (-1, 1):
                        x = s * (half + .16)
                        p.flat([(x, y, z) for z, y in P], ASHLAR, p.vary(PALE, .08), (s, 0, 0))
        step_ = 11.5 if far else 4.6
        k = int((A - B) / step_)
        for i in range(k):
            z0, z1 = A - i * step_, A - (i + 1) * step_
            m, a = (z0 + z1) / 2, math.degrees(math.atan2(deck(z1) - deck(z0), z0 - z1))
            for s in (-1, 1):
                with p.at(s * (half - .15), deck(m), m, 90, 0, a):
                    balusters(p, step_ + .02, 1.15, PALE)
                    p.box((0, -.5, s * .3), (step_, .5, .5), CARVED, HONEY, along=0, vary=.02)
        q = int((A - B) / 7.6666)
        for i in range(q):
            z0, z1 = A - i * 92 / q, A - (i + 1) * 92 / q
            L, a = math.hypot(z0 - z1, deck(z1) - deck(z0)), math.degrees(math.atan2(deck(z1) - deck(z0), z0 - z1))
            m = (z0 + z1) / 2
            p.solid((0, (deck(z0) + deck(z1)) / 2 - .5, m), (half * 2, 1.0, L + .05), a)
            for s in (-1, 1):
                p.solid((s * (half - .1), deck(m) + .8, m), (.5, 2.4, L + .05), a)
        for z in (30.4, -20.6):  # great piers with buttresses and beacon bells
            for s in (-1, 1):
                for w_, y in ((2.6, 14), (1.8, 26), (1.2, deck(z) + .2)):
                    p.box((s * (half + w_ / 2 - .2), (y - 6) / 2, z), (w_, y + 6, 3.4 + w_), ASHLAR, p.vary(HONEY, .05), along=1, vary=.02, grime=.25)
                with p.at(s * (half + .7), deck(z), z, 90 * s):
                    p.box((0, .8, 0), (2.8, 2.0, 1.9), CARVED, IVORY, along=0, vary=.02)
                    for u in (-1, 1):
                        for v in (-1, 1):
                            column(p, u * .95, v * .6, 1.8, 4.6, .13, PALE)
                    bell(p, 0, 2.9, 0, 3.0)
                    dome(p, (0, 4.6, 0), 1.35, 1.4, GOLD, PLAIN)
                    p.light((0, 3.2, 0), 1.5, 14)
                with p.at(s * (half + .3), deck(z) - 3.4, z, 90 * s):
                    banner_wall(p, 0, 0, .55, 1.8, 6.5, TEAL)
        for z in (A, B):
            for s in (-1, 1):
                with p.at(s * (half + .5), deck(z), z):
                    p.box((0, 1.2, 0), (1.8, 6, 1.8), ASHLAR, PALE, along=1, vary=.02)
                    p.box((0, 4.3, 0), (2.2, .4, 2.2), CARVED, IVORY, along=0)
                    p.lathe([(.5, 4.5), (.62, 5.2)], GLASS, PLAIN, 8, kind=LIT, caps=False)
                    dome(p, (0, 5.2, 0), .75, .8, GOLD, PLAIN, 6)
                    p.light((0, 4.9, 0), 1.8, 14)
                    p.solid((0, 1.5, 0), (1.8, 6, 1.8))
        p.info["float"] = True


def upper():
    houses()
    city_gate()
    civic()
    bell_tower()
    terraces()
    garden_pieces()
    grand_bridge()
