"""Golden Horizon: homes, the Golden Waterfront and the Artisan Quarter."""
from furnish import *  # noqa: F403

INNER = .3  # wall thickness
SHELLS = {}  # home -> what rooms.py needs to know of the space inside


def open_door(p, x, w, h, stone=False, tint=TEAL, lamp=True, y=0, double=True):
    """A doorway you can walk through. The game hangs its leaves: folded back
    against the wall they are the sign, all over the region, that a place is open."""
    y1 = FLOOR + h
    if p.far:
        p.flat([(x - w / 2, 0, .02), (x + w / 2, 0, .02), (x + w / 2, y1, .02), (x - w / 2, y1, .02)], BOARDS, tuple(c * .62 for c in tint), (0, 0, 1))
        return
    p.way(x, w, h, tint, FLOOR, double)
    reveal(p, x, w, 0, y1, INNER, ASHLAR if stone else TIMBER, PLAIN if stone else OLD_OAK, True)
    for s in (-1, 1):
        p.box((x + s * (w / 2 + .05), y1 / 2, .05), (.2, y1, .2), ASHLAR if stone else TIMBER, PLAIN if stone else OLD_OAK, along=1, grime=.2)
    p.box((x, y1 + .12, .06), (w + .6, .24, .26), ASHLAR if stone else TIMBER, PLAIN if stone else OLD_OAK, along=0, jitter=.01)
    p.box((x, FLOOR / 2, .35), (w + .7, FLOOR, .75), FLAG, PLAIN, along=0, grime=.4)
    if lamp:
        for s in (-1, 1) if double else (1,):
            lantern(p, x + s * (w + .28 if double else w / 2 + .42), y1 - .55, .05)
        p.light((x, y1 - .4, .9), .9 if double else .6, 6.5 if double else 5)


def deep_door(p, w, h, z0, z1, layer, tint, leaf):
    """A doorway through a tower's thick wall: a short passage from z0 out to z1."""
    if not p.far:
        for s in (-1, 1):
            p.box((s * (w / 2 + .15), (FLOOR + h) / 2, (z0 + z1) / 2), (.3, FLOOR + h, z1 - z0), layer, tint, along=0)
        p.box((0, FLOOR + h + .15, (z0 + z1) / 2), (w + .6, .3, z1 - z0), layer, tint, along=0)
        p.flat([(-w / 2, FLOOR, z0), (w / 2, FLOOR, z0), (w / 2, FLOOR, z1), (-w / 2, FLOOR, z1)], FLAG, tint)
    with p.at(0, 0, z1):
        open_door(p, 0, w, h, True, leaf, double=False)


def storey(p, w, d, y0, y1, layer, tint, op, cz=0, dressed=False):
    """One storey with its openings. op: {side: [(kind, x, ...)]}; returns doorways."""
    ways = {}
    for k in "fbrl":
        x, z, yaw, W = sides(w, d)[k]
        holes = []
        with p.at(x, 0, z + cz, yaw):
            for it in op.get(k, []):
                kind, a = it[0], it[1]
                if kind == "open":
                    dw, dh = (it[2], it[3]) if len(it) > 2 else (DOOR_W, DOOR_H)
                    open_door(p, a, dw, dh, dressed, it[4] if len(it) > 4 else TEAL)
                    holes.append((a, dw, 0, FLOOR + dh))
                    ways.setdefault(k, []).append((a, dw, FLOOR + dh))
                elif kind == "door":
                    dw, dh = HOME_W, home_height(y1)
                    open_door(p, a, dw, dh, len(it) > 3, it[2] if len(it) > 2 else PLANK, double=False)
                    holes.append((a, dw, 0, FLOOR + dh))
                    ways.setdefault(k, []).append((a, dw, FLOOR + dh))
                elif kind == "win":
                    win(p, a, *it[2:5], **(it[5] if len(it) > 5 else {}))
                elif kind == "arch":
                    arch_window(p, a, *it[2:5], **(it[5] if len(it) > 5 else {}))
            wall(p, W, y0, y1, layer, tint, holes)
    return ways


def home_height(h):
    """A front door as tall as its storey allows: antlers live here too."""
    return min(HOME_H, h - .45)


def holes_of(op, h):
    out = {}
    for k, items in op.items():
        for it in items:
            if it[0] == "open":
                dw, dh = (it[2], it[3]) if len(it) > 2 else (DOOR_W, DOOR_H)
                out.setdefault(k, []).append((it[1], dw, FLOOR, FLOOR + dh, "door"))
            elif it[0] == "door":
                out.setdefault(k, []).append((it[1], HOME_W, FLOOR, FLOOR + home_height(h), "door"))
            elif it[0] in ("win", "arch") and it[2] + it[4] < h:
                out.setdefault(k, []).append((it[1], it[3], it[2], it[2] + it[4]))
    return out


def top(p, w, d, y0, y1, h, cz=0, along="x", wall_=(PLASTER, CREAM), wood=OLD_OAK, op={}, gap={}, studs=3, **kw):
    """A framed upper storey under a pitched roof, ridge along x or z."""
    with p.at(0, 0, cz):
        storey(p, w, d, y0, y1, *wall_, op)
        frame(p, w, d, y0, y1, gaps={k: [(i[1], i[3] if i[0] == "win" else 1.3) for i in v] for k, v in op.items()}, studs=studs, wood=wood)
        crown(p, w, d, y1, h, along, wall_, wood, **kw)


def crown(p, w, d, y, h, along="x", wall_=(PLASTER, CREAM), wood=OLD_OAK, frame_=True, **kw):
    span, length, yaw = (d, w, 90) if along == "x" else (w, d, 0)
    with p.at(0, 0, 0, yaw):
        gable(p, span, length, y, h, *wall_, wood=wood, frame=frame_ and not p.far)
        for s in (-1, 1):  # attic lights
            with p.at(0, 0, s * length / 2, 0 if s > 0 else 180):
                if h > 2.2:
                    win(p, 0, y + h * .16, .7, .8)
        pitched(p, span, length, y, h, **kw)


def dormer(p, x, y, z, yaw=0, w=1.3, layer=SHINGLE, tint=PLAIN):
    with p.at(x, y, z, yaw):
        p.box((0, .5, -.9), (w, 1.3, 1.8), PLASTER, CREAM, skip="kb")
        win(p, 0, .12, w * .55, .8)
        with p.at(0, 0, -.8):
            pitched(p, w, 1.9, 1.12, .6, eave=.2, verge=.18, layer=layer, tint=tint, moss=.3)
            p.flat([(-w / 2, 1.12, .95), (w / 2, 1.12, .95), (0, 1.72, .95)], PLASTER, CREAM, (0, 0, 1))


def garden(p, w, d, spots=5):
    """Pots, a bench, firewood: signs of the people inside."""
    if p.far:
        return
    for i in range(spots):
        x = p.R.uniform(-w / 2 + .3, w / 2 - .3)
        if abs(x) < 1.6:
            continue
        r = p.R.random()
        if r < .45:
            s = p.R.uniform(.16, .26)
            p.lathe([(s * .7, 0), (s, s * 1.3), (s * 1.06, s * 1.4)], SOIL, p.R.choice([ROSE, HONEY, (.36, .5, .52)]), 9, (x, 0, d / 2 + .35))
            for _ in range(5):
                q = (x + p.R.uniform(-s, s) * .8, s * 1.6 + p.R.uniform(0, .2), d / 2 + .35 + p.R.uniform(-s, s) * .8)
                p.rock(q, (.1, .1, .1), GRASS, (.62, .78, .42), 5, 3, .3)
                p.rock((q[0], q[1] + .11, q[2]), (.05, .04, .05), CLOTH, p.R.choice([(.8, .3, .3), (.9, .7, .3), (.6, .44, .8), WHITEWASH]), 5, 2, .1)
        elif r < .65:
            barrel(p, x, d / 2 + .45, .9, water=True, open_top=True)
        elif r < .8:
            crate(p, x, d / 2 + .45, .5, yaw=p.R.uniform(-20, 20), fill=None)
        else:
            sack(p, x, d / 2 + .4)


# --- Homes -----------------------------------------------------------------------

SHUT = lambda c: {"shutters": c}


def home(name, seed, w, d, base, up, roof_, op, up_op, hs=(3.5, 6.1), rise=3.0, along="x", jut=.3, wood=OLD_OAK, porch=False, chim=((.36, 0),), dorm=(), boxes=True, cz=0):
    for far in (False, True):
        p = Piece(name, seed, far)
        one = up is None
        y1 = hs[0]
        ways = storey(p, w, d, 0, y1, *base, op)
        if base[0] in (STONE, ROCK, ASHLAR):
            corner_stones(p, w, d, 0, y1)
        else:
            corner_stones(p, w, d, 0, .5)
            frame(p, w, d, .4, y1, gaps={k: [(i[1], (i[2] if i[0] == "open" and len(i) > 2 else DOOR_W if i[0] == "open" else HOME_W if i[0] == "door" else i[3])) for i in v] for k, v in op.items()}, wood=wood)
        ro = dict(roof_)
        if one:
            crown(p, w, d, y1, rise, along, base if base[0] == PLASTER else (PLASTER, CREAM), wood, **ro)
            eaves, W, D = y1, w, d
        else:
            W, D, eaves = w + jut * 2, d + jut * 2, hs[1]
            if not p.far:
                for sz in (-1, 1):
                    n = int(w / 1.2)
                    for i in range(n + 1):
                        p.box((-w / 2 + i * w / n, y1 - .1, sz * (d / 2 + jut * .4)), (.16, .22, jut + .5), TIMBER, wood)
            p.flat([(-W / 2, y1 + .01, -D / 2), (W / 2, y1 + .01, -D / 2), (W / 2, y1 + .01, D / 2), (-W / 2, y1 + .01, D / 2)], BOARDS, DARK_OAK, (0, -1, 0))
            top(p, W, D, y1, eaves, rise, 0, along, up, wood, up_op, **ro)
        for fx, fz in chim:
            stack(p, fx * W, fz * D, 0 if abs(fx) >= .5 or abs(fz) >= .5 else eaves, eaves + rise + .9, brick=seed % 2 == 0)
        for dx in dorm:
            dormer(p, dx, eaves + rise * .22, D / 2 - .5, layer=ro.get("layer", SHINGLE), tint=ro.get("tint", PLAIN))
        if porch and not p.far:
            px = next((i[1] for i in op.get("f", []) if i[0] in ("door", "open")), 0)
            with p.at(px, 0, d / 2):
                for s in (-1, 1):
                    p.beam((s * 1.35, 0, 1.5), (s * 1.35, 3.2, 1.5), .18, tint=wood)
                    p.beam((s * 1.35, 2.7, 1.5), (s * .8, 3.2, 1.5), .11, tint=wood)
                with p.at(0, 0, .8):
                    roof(p, 2.7, 1.6, 3.2, .8, eave=.25, verge=.15, cols=3, rows=3, **{k: v for k, v in ro.items() if k in ("layer", "tint")})
                    p.flat([(-1.35, 3.2, .8), (1.35, 3.2, .8), (0, 4.0, .8)], PLASTER, CREAM, (0, 0, 1))
        garden(p, w, d, 7)
        if ways:
            shell_solids(p, w, d, y1 - .1, ways)
            p.solid((0, (y1 + eaves + rise * .6) / 2, 0), (W, eaves + rise * .6 - y1, D))
        else:
            p.solid((0, (eaves + rise * .5) / 2, 0), (w, eaves + rise * .5, d))
    q = Piece(name + "__in", seed + 500)
    room(q, w - INNER * 2, d - INNER * 2, y1 - .12, holes_of(op, y1), floor=BOARDS)
    outer = next(((x, z) for x, z in chim if max(abs(x), abs(z)) >= .5), None)  # a stack on an outer wall has its hearth inside
    SHELLS[name] = dict(X=w / 2 - INNER, Z=d / 2 - INNER, h=y1 - .12, holes=holes_of(op, y1), fine=False,
                        hearth=outer and (("r" if outer[0] > 0 else "l", outer[1] * d) if abs(outer[0]) >= .5 else ("f" if outer[1] > 0 else "b", outer[0] * w)))


def homes():
    S, T = dict(layer=SHINGLE, tint=SLATE), dict(layer=THATCH, moss=.25)
    G, C = dict(layer=GLAZED, tint=PLAIN), dict(layer=CLAY, tint=PLAIN)
    M = dict(layer=SHINGLE, tint=(.72, .56, .44))
    w1 = lambda c, *xs: [("win", x, 1.2, 1.0, 1.15, {"shutters": c}) for x in xs]
    u1 = lambda c, *xs: [("win", x, 4.35, .95, 1.05, {"shutters": c, "box": i == 0}) for i, x in enumerate(xs)]
    home("house_a", 101, 8.4, 6.6, (STONE, PLAIN), (PLASTER, CREAM), S, {"f": [("door", -1.2, TEAL), *w1(TEAL, 2.2)], "b": w1(TEAL, 0), "l": w1(TEAL, 0)},
         {"f": u1(TEAL, -2.2, 1.6), "b": u1(TEAL, -1, 2), "l": u1(TEAL, 0)}, along="z", porch=True, chim=((.5, -.1),))
    home("house_b", 102, 9.6, 6.4, (PLASTER, HONEY), None, T, {"f": [("door", 1.4, ROSE), *w1(ROSE, -2.4, 3.6)], "b": w1(ROSE, -2, 2), "r": w1(ROSE, 0)}, {},
         hs=(3.1, 3.1), rise=3.3, dorm=(-2.3,), chim=((-.5, 0),))
    home("house_c", 103, 7.6, 8.0, (STONE, HONEY), (PLASTER, (.78, .66, .5)), M, {"f": [("door", 1.2, OCHRE), *w1(OCHRE, -1.8)], "r": w1(OCHRE, -1, 2), "l": w1(OCHRE, 1)},
         {"f": u1(OCHRE, -1.8, 1.8), "r": u1(OCHRE, 0), "l": u1(OCHRE, 0)}, along="z", rise=3.4, chim=((-.5, -.15),))
    home("house_d", 104, 10.4, 6.8, (STONE, PLAIN), (BOARDS, (.44, .56, .58)), S, {"f": [("door", 0, RED), *w1(CREAM, -3.2, 3.2)], "b": w1(CREAM, -3, 0, 3)},
         {"f": u1(CREAM, -3.3, 0, 3.3), "b": u1(CREAM, -2, 2)}, dorm=(-2.4, 2.4), chim=((.5, .1), (-.5, -.1)))
    home("house_e", 105, 7.0, 6.2, (PLASTER, WHITEWASH), None, T, {"f": [("door", -.9, SAGE), *w1(SAGE, 1.7)], "l": w1(SAGE, 0), "b": w1(SAGE, 1)}, {},
         hs=(3.0, 3.0), rise=3.0, porch=True, chim=((.5, 0),))
    home("house_g", 107, 9.0, 7.2, (STONE, ROSE), (PLASTER, (.86, .72, .56)), C, {"f": [("door", 2.4, TEAL), *w1(TEAL, -2.4, 0)], "r": w1(TEAL, 0), "b": w1(TEAL, 0)},
         {"f": u1(TEAL, -2.6, 0, 2.6), "l": u1(TEAL, 0), "r": u1(TEAL, 0)}, hs=(3.5, 6.3), rise=2.8, chim=((0, -.5),))
    home("house_f_o", 106, 9.2, 7.4, (STONE, PLAIN), (PLASTER, CREAM), M, {"f": [("open", 0, DOOR_W, DOOR_H, OCHRE), *w1(OCHRE, -3.1, 3.1)], "b": w1(OCHRE, -2.6), "l": w1(OCHRE, -.6)},
         {"f": u1(OCHRE, -2.8, 0, 2.8), "b": u1(OCHRE, 0), "l": u1(OCHRE, 0), "r": u1(OCHRE, 1.6)}, rise=3.1, chim=((.5, .12),))
    home("house_h_o", 108, 10.6, 8.2, (PLASTER, CREAM), None, T, {"f": [("open", 0, DOOR_W, DOOR_H, SAGE), *w1(SAGE, -3.7, 3.7)], "b": w1(SAGE, -3, 1), "l": w1(SAGE, .8)}, {},
         hs=(3.5, 3.5), rise=4.0, dorm=(-2.8, 2.8), chim=((.5, .12),))


# --- Trade goods for outside --------------------------------------------------------

def fish(p, q, L=.4, tint=None, yaw=0, roll=90):
    tint = tint or p.R.choice([(.62, .7, .74), (.8, .56, .42), (.5, .62, .56), (.84, .8, .7)])
    with p.at(*q, yaw):
        k = L
        prof = [(.0, -.5), (.09, -.36), (.13, -.12), (.115, .14), (.05, .36), (.03, .4)]
        with p.at(0, 0, 0, pitch=90):
            m = p.stack[-1].copy()
            from mathutils import Matrix
            p.stack[-1] = m @ Matrix.Diagonal((.55, 1, 1, 1))
            p.lathe([(r * k, y * k) for r, y in prof], CLOTH, tint, 7, caps=False, vary=.15)
            p.flat([(0, .38 * k, 0), (0, .56 * k, .13 * k), (0, .5 * k, 0), (0, .56 * k, -.13 * k)], CLOTH, p.vary(tint, .2), (1, 0, 0))
            p.flat([(0, .38 * k, 0), (0, .56 * k, .13 * k), (0, .5 * k, 0), (0, .56 * k, -.13 * k)], CLOTH, p.vary(tint, .2), (-1, 0, 0))


def fish_tray(p, x, y, z, w=.9, d=.6, n=5, yaw=0, tilt=12):
    with p.at(x, y, z, yaw, tilt):
        p.box((0, .03, 0), (w, .06, d), BOARDS, OLD_OAK, along=0)
        for s in (-1, 1):
            p.box((s * w / 2, .08, 0), (.04, .12, d), TIMBER, OLD_OAK)
            p.box((0, .08, s * d / 2), (w, .12, .04), TIMBER, OLD_OAK)
        p.flat([(-w / 2, .075, -d / 2), (w / 2, .075, -d / 2), (w / 2, .075, d / 2), (-w / 2, .075, d / 2)], ROCK, (1.0, 1.05, 1.1), (0, 1, 0))  # crushed ice
        c = p.R.choice([(.62, .7, .74), (.8, .56, .42), (.5, .62, .56), (.86, .8, .66), (.72, .5, .5)])
        for i in range(n):
            fish(p, (-w / 2 + (i + .5) * w / n, .12, p.R.uniform(-.03, .03)), d * .8, p.vary(c, .2), 180 + p.R.uniform(-9, 9))


def produce(c, r=.055, layer=SOIL):
    def f(p, x, y, z, i):
        with p.at(x, y, z):
            p.box((0, .07, 0), (.44, .14, .5), WEAVE, PLAIN, skip="b")
            for k in range(14):
                p.rock((p.R.uniform(-.17, .17), .15 + p.R.uniform(0, .07), p.R.uniform(-.2, .2)), (r, r * .9, r), layer, p.vary(c, .25), 6, 4, .05, smooth=True)
    return f


def awning(p, w, d, y0, y1, a, b, n=7, z=0):
    """Striped cloth from the back (z, y1) to the front (z+d, y0), scalloped."""
    for i in range(n):
        x0, x1 = -w / 2 + i * w / n, -w / 2 + (i + 1) * w / n
        c = a if i % 2 == 0 else b
        m = 1 if p.far else 3
        for j in range(m):
            t0, t1 = j / m, (j + 1) / m
            s = lambda t: y1 + (y0 - y1) * t - .14 * math.sin(math.pi * t)
            for o in (1, -1):
                p.flat([(x0, s(t0), z + d * t0), (x1, s(t0), z + d * t0), (x1, s(t1), z + d * t1), (x0, s(t1), z + d * t1)], CLOTH, c, (0, o, .3 * o), kind=SWING if j == m - 1 and not p.far else 0)
        if not p.far:
            for o in (1, -1):
                p.flat([(x0, y0, z + d), (x1, y0, z + d), (x1, y0 - .16, z + d + .02), ((x0 + x1) / 2, y0 - .27, z + d + .02), (x0, y0 - .16, z + d + .02)], CLOTH, c, (0, 0, o), kind=SWING)


def stall(name, seed, goods, a, b, w=3.2, extra=None, low=True):
    for far in (False, True):
        p = Piece(name, seed, far)
        for sx in (-1, 1):
            p.beam((sx * w / 2, 0, .75), (sx * w / 2, 2.75, .75), .12, tint=OLD_OAK)
            p.beam((sx * w / 2, 0, -.9), (sx * w / 2, 3.25, -.9), .12, tint=OLD_OAK)
            p.beam((sx * w / 2, 2.7, 1.1), (sx * w / 2, 3.2, -1.0), .08, tint=OLD_OAK)
        awning(p, w + .3, 2.3, 2.72, 3.3, a, b, z=-1.05)
        p.box((0, .42, .25), (w, .84, .9), BOARDS, a, along=1, vary=.05, grime=.4)
        p.box((0, .88, .25), (w + .1, .08, 1.0), TIMBER, OLD_OAK, along=0)
        if low:
            p.box((-w * .25, .28, .95), (w * .45, .56, .5), BOARDS, PLANK, along=1, grime=.4)
        if not p.far:
            n = int(w / .5)
            for i in range(n):
                goods(p, -w / 2 + .28 + i * (w - .1) / n, .92, .2, i)
            if low:
                goods(p, -w * .36, .56, .95, 1)
                goods(p, -w * .14, .56, .95, 2)
            lantern(p, w * .3, 2.55, .75, True)
            p.beam((-w / 2, 2.68, .75), (w / 2, 2.68, .75), .07, tint=OLD_OAK)
            if extra:
                extra(p, w)
        p.light((w * .3, 2.4, .8), .7, 5.5)
        p.solid((0, .5, .25), (w, 1.0, 1.0))
        p.spot("work_counter", (0, 0, -.75), 0)
        p.spot("customer", (w * .15, 0, 1.7), 180)
        p.spot("customer", (-w * .3, 0, 1.9), 170)


def hang_fish(p, w):
    for i in range(6):
        x = -w / 2 + .3 + i * .33
        p.beam((x, 2.66, .75), (x, 2.5, .75), .012, layer=WEAVE)
        with p.at(x, 2.24, .75, 0, 90):
            fish(p, (0, 0, 0), .46, yaw=180)


def stalls():
    tray = lambda p, x, y, z, i: fish_tray(p, x, y + .05, z, .46, .7, 3)
    stall("stall_fish", 201, tray, TEAL, WHITEWASH, 3.6, hang_fish)
    stall("stall_shell", 202, lambda p, x, y, z, i: (tray if i % 2 else produce((.72, .42, .34), .06, ROCK))(p, x, y, z, i), RED, CREAM, 3.2, hang_fish)
    fr = [produce((.8, .26, .16)), produce((.86, .6, .2)), produce((.5, .62, .24)), produce((.86, .46, .16), .07), produce((.44, .26, .46), .04)]
    stall("stall_fruit", 203, lambda p, x, y, z, i: fr[(i * 2) % 5](p, x, y, z, i), OCHRE, CREAM)
    stall("stall_cloth", 204, lambda p, x, y, z, i: cloths(p, x - .15, y, z, i), (.44, .36, .56), CREAM,
          extra=lambda p, w: [p.flat([(-w / 2 + i * .5, 2.6, -.85), (-w / 2 + .42 + i * .5, 2.6, -.85), (-w / 2 + .42 + i * .5, 1.2, -.85), (-w / 2 + i * .5, 1.2, -.85)], CLOTH, c, (0, 0, 1), kind=SWING) for i, c in enumerate((TEAL, OCHRE, ROSE, SAGE, SKY, RED))])
    stall("stall_pots", 205, lambda p, x, y, z, i: (pots(p, x, y, z - .2, i), pots(p, x + .1, y, z + .15, i)), ROSE, CREAM)
    stall("stall_bread", 206, lambda p, x, y, z, i: (p.box((x, y + .05, z), (.44, .1, .5), WEAVE), [loaves(p, x - .2 + k * .14, y + .07, z + (k % 2) * .2 - .1, 0) for k in range(3)]), HONEY, WHITEWASH)
    stall("stall_flowers", 207, lambda p, x, y, z, i: flowers(p, x, y + .1, z, .42), SAGE, CREAM)
    stall("stall_metal", 208, lambda p, x, y, z, i: (tools(p, x - .1, y, z, i), tools(p, x, y, z + .2, i), mug(p, x + .1, y, z - .25, BRONZE)), (.34, .4, .46), OCHRE)


# --- Waterfront ------------------------------------------------------------------------

def market_hall():
    W, D, H = 26, 13, 5.4
    for far in (False, True):
        p = Piece("market_hall_o", 301, far)
        xs = [-W / 2 + .7 + i * (W - 1.4) / 6 for i in range(7)]
        for z in (-D / 2 + .5, D / 2 - .5):
            for x in xs:
                p.box((x, .45, z), (.75, .9, .75), ASHLAR, PLAIN, taper=.12, along=0, grime=.5)
                p.box((x, (H + .9) / 2, z), (.38, H - .9, .38), TIMBER, OLD_OAK, along=1)
                p.solid((x, 1.5, z), (.7, 3, .7))
                for s in (-1, 1):
                    p.beam((x, H - 1.5, z), (x + s * 1.4, H - .2, z), .2, tint=OLD_OAK)
            p.box((0, H, z), (W, .42, .4), TIMBER, OLD_OAK, along=0)
            if not p.far:
                p.box((0, H - .75, z), (W, .5, .06), CARVED, HONEY, along=0, vary=.02)
        for x in xs:  # trusses
            p.beam((x, H, -D / 2 + .5), (x, H, D / 2 - .5), .32, tint=OLD_OAK)
            p.beam((x, H, 0), (x, H + 4.2, 0), .26, tint=OLD_OAK)
            for s in (-1, 1):
                p.beam((x, H + .1, s * D * .3), (x, H + 2.6, 0), .2, tint=OLD_OAK)
        with p.at(0, 0, 0, 90):
            pitched(p, D, W, H + .2, 4.4, layer=GLAZED, eave=1.1, verge=.9, thick=.18, moss=.2, cols=10)
            gable(p, D, W, H + .2, 4.4, BOARDS, (.5, .6, .58), frame=not p.far)
        for x in (-1, 1):  # painted fish on the gables
            with p.at(x * (W / 2 + .12), H + .5, 0, 90 * x):
                banner_wall(p, 0, 3.1, .1, 1.7, 2.7, TEAL)
        with p.at(0, H + 4.1, 0):  # bell cupola
            for sx in (-1, 1):
                for sz in (-1, 1):
                    p.beam((sx * 1.0, 0, sz * 1.0), (sx * 1.0, 2.5, sz * 1.0), .2)
            p.box((0, .3, 0), (2.4, .8, 2.4), BOARDS, HONEY, along=1)
            bell(p, 0, 1.1, 0, 3.4)
            hipped(p, 2.4, 2.4, 2.5, 1.7, GLAZED, eave=.4)
            p.light((0, 1.4, 0), .8, 6)
        p.flat([(-W / 2 - .5, .06, -D / 2 - .5), (W / 2 + .5, .06, -D / 2 - .5), (W / 2 + .5, .06, D / 2 + .5), (-W / 2 - .5, .06, D / 2 + .5)], FLAG, PLAIN, (0, 1, 0), u=(1, 0, 0), grime=.4)
        if not p.far:
            for i in range(6):
                lantern(p, xs[i] + 2.0, H - .5, 0, True)
                p.beam((xs[i] + 2, H - .2, -D / 2), (xs[i] + 2, H - .2, D / 2), .1)
            for i in (0, 2, 4):
                p.light((xs[i] + 3.5, H - .7, 0), 1.3, 9)
        p.info["float"] = False
    p = Piece("market_hall_o__in", 302)
    for i in range(5):  # display tables in two rows, aisles 2.6 m
        for s in (-1, 1):
            x = -W / 2 + 3.4 + i * 4.8
            z = s * 2.9
            p.box((x, .4, z), (3.4, .8, 1.3), BOARDS, [TEAL, CREAM, SKY][i % 3], along=1, grime=.5)
            p.box((x, .84, z), (3.6, .09, 1.5), TIMBER, OLD_OAK, along=0)
            for k in range(4):
                fish_tray(p, x - 1.3 + k * .87, .96, z + .3 * s, .8, .74, 4, 0 if s > 0 else 180, 14)
            if i % 2 == 0:
                for k in range(3):
                    p.lathe([(.22, 0), (.26, .16)], WEAVE, PLAIN, 10, (x - 1 + k, .9, z - s * .45))
                    for _ in range(8):
                        p.rock((x - 1 + k + p.R.uniform(-.13, .13), 1.06, z - s * .45 + p.R.uniform(-.13, .13)), (.05, .04, .06), ROCK, (.3, .32, .42), 5, 3, .1)
            p.solid((x, .5, z), (3.6, 1, 1.5))
            p.spot("work_counter", (x, 0, z - s * 1.35), 0 if s > 0 else 180)
            p.spot("customer", (x + .6, 0, z + s * 1.5), 180 if s > 0 else 0)
    for x in (-W / 2 + 1.6, W / 2 - 1.8):
        tub(p, x, 0, .75, .7, y=.06)
        for k in range(4):
            fish(p, (x + p.R.uniform(-.3, .3), .68, p.R.uniform(-.3, .3)), .45, yaw=p.R.uniform(0, 360))
    for i in range(7):
        crate(p, -W / 2 + 2.6 + i * 3.4, p.R.choice([-5.2, 5.2]), .6, .06, p.R.uniform(-20, 20))


def simple_shop(name, seed, w, d, base, up, roof_, op, up_op, inside, hs=(3.6, 6.4), rise=3.0, along="x", floor=BOARDS, ftint=PLANK, extra=None, jut=.3, chim=((.36, 0),), wall_in=(PLASTER, CREAM), dado=None, dress=False):
    """An open two-storey working building without an arcade."""
    for far in (False, True):
        p = Piece(name, seed, far)
        y1 = hs[0]
        ways = storey(p, w, d, 0, y1, *base, op, dressed=dress)
        corner_stones(p, w, d, 0, y1 if base[0] in (STONE, ROCK) else .5)
        if base[0] in (PLASTER, BOARDS):
            frame(p, w, d, .4, y1, gaps={k: [(i[1], i[2] if i[0] == "open" and len(i) > 2 else i[3] if i[0] == "win" else DOOR_W) for i in v] for k, v in op.items()})
        W, D = w + jut * 2, d + jut * 2
        if up:
            p.flat([(-W / 2, y1, -D / 2), (W / 2, y1, -D / 2), (W / 2, y1, D / 2), (-W / 2, y1, D / 2)], BOARDS, DARK_OAK, (0, -1, 0))
            top(p, W, D, y1, hs[1], rise, 0, along, up, op=up_op, studs=max(3, round(w / 2.4)), **roof_)
            eaves = hs[1]
        else:
            crown(p, w, d, y1, rise, along, base if base[0] != STONE else (PLASTER, CREAM), **roof_)
            eaves, W, D = y1, w, d
        for fx, fz in chim:
            stack(p, fx * W, fz * D, 0 if max(abs(fx), abs(fz)) >= .5 else eaves, eaves + rise + .9)
        if extra:
            extra(p, w, d, eaves)
        garden(p, w, d, 6)
        shell_solids(p, w, d, y1 - .1, ways)
        p.solid((0, (y1 + eaves + rise * .6) / 2, 0), (W, eaves + rise * .6 - y1, D))
    q = Piece(name + "__in", seed + 500)
    room(q, w - INNER * 2, d - INNER * 2, y1 - .12, holes_of(op, y1), floor, ftint, *wall_in, dado=dado)
    inside(q, w / 2 - INNER, d / 2 - INNER, y1 - .12)


def waterfront():
    market_hall()
    S, G, M = dict(layer=SHINGLE, tint=SLATE), dict(layer=GLAZED), dict(layer=SHINGLE, tint=(.72, .56, .44))
    w1 = lambda c, *xs: [("win", x, 1.2, 1.15, 1.25, {"shutters": c}) for x in xs]
    u1 = lambda c, *xs: [("win", x, 4.5, 1.0, 1.15, {"shutters": c, "box": True}) for x in xs]

    def office_in(p, X, Z, h):
        counter(p, -X * .3, .2, 3.0, 0, panel=TEAL, goods=on_top(books))
        desk(p, X * .55, -Z + 1.6, 180)
        shelves(p, -X * .45, -Z + .22, 2.4, 2.5, 0, 5, books)
        shelves(p, X * .55, -Z + .22, 1.8, 2.5, 0, 5, books)
        p.flat([(X - .03, 1.2, -1.2), (X - .03, 1.2, 1.4), (X - .03, 2.7, 1.4), (X - .03, 2.7, -1.2)], CLOTH, HONEY, (-1, 0, 0))  # chart of the lake
        p.tube([(X - .05, 1.5, -.9), (X - .05, 1.9, -.3), (X - .05, 1.8, .3), (X - .05, 2.3, .9)], .02, CLOTH, TEAL, 4)
        rug(p, -X * .1, Z * .55, 2.4, 1.5, 0, TEAL)
        bench(p, -X + .5, Z * .5, 1.8, FLOOR, 90, .5)
        bell(p, X * .1, 1.95, -Z + .5, 1.6)
        p.beam((X * .1, 2.5, -Z), (X * .1, 2.5, -Z + .6), .1)
        lamp_hang(p, 0, .8, h)
        hearth(p, -X + .02, -Z * .35, 90, 1.7, h, pot=False)

    def tower(p, w, d, e):  # lookout with the harbor bell
        with p.at(w * .32, 0, -d * .2):
            p.box((0, e + 2.2, 0), (2.9, 5.0, 2.9), BOARDS, WHITEWASH, along=1)
            if not p.far:
                framing(p, 2.9, 2.9, e + 1.8, e + 4.7, studs=1)
            for sx in (-1, 1):
                for sz in (-1, 1):
                    p.beam((sx * 1.3, e + 4.7, sz * 1.3), (sx * 1.3, e + 6.7, sz * 1.3), .18)
            bell(p, 0, e + 5.3, 0, 3.2)
            hipped(p, 2.9, 2.9, e + 6.7, 2.2, GLAZED, eave=.45)
            p.light((0, e + 5.6, 0), 1.2, 10)
        banner_wall(p, -w * .3, e + .2, d / 2 + .36, .8, 2.0)
    simple_shop("harbor_office_o", 311, 11, 8.4, (STONE, PLAIN), (BOARDS, (.42, .56, .58)), G, {"f": [("open", 0), *w1(CREAM, -3.6, 3.6)], "b": w1(CREAM, 2.4), "r": w1(CREAM, 2.2)},
                {"f": u1(CREAM, -3.4, 0, 3.4), "l": u1(CREAM, 0), "r": u1(CREAM, 0)}, office_in, extra=tower, chim=((-.5, -.17),))

    def inn_in(p, X, Z, h):
        hearth(p, -X + .02, -Z * .1, 90, 2.6, h)
        counter(p, X * .42, -Z + 1.9, 4.2, 0, panel=RED, goods=on_top(lambda p, x, y, z, i: mug(p, x + .1, y, z)))
        shelves(p, X * .42, -Z + .22, 3.8, 2.5, 0, 4, jars)
        for i in range(3):
            with p.at(X * .1 + i * 1.0 + 1.0, FLOOR + .35, -Z + .75, 90, 90):
                barrel(p, 0, 0, 1.0)
        dining(p, -X * .42, -Z * .5, 0, 1.9, ("broad", "mid", "small", "broad"))
        dining(p, -X * .42, Z * .5, 0, 1.9, ("mid", "small", "broad", "mid"))
        dining(p, X * .5, Z * .42, 90, 1.8, ("mid", "broad", "mid", "small"))
        for x in (-X * .4, X * .5):
            lamp_hang(p, x, 0, h, .9)
        piano(p, X - .6, -Z * .02, -90)
        banner_wall(p, X * .02, h - .5, -Z + .04, .9, 1.7, RED)
        rug(p, -X * .42, 0, 3.4, 1.6)

    def inn_sign(p, w, d, e):
        sign(p, -1.9, 3.3, d / 2 + .1, "fish", RED, 1.1) if not p.far else None
        for s in (-1, 1):
            p.beam((s * 4.6, 0, d / 2 + 2.4), (s * 4.6, 3.0, d / 2 + 2.4), .16)
        awning(p, 9.4, 2.4, 3.0, 3.5, RED, CREAM, 11, d / 2)
        if not p.far:
            for s in (-1, 1):
                bench(p, s * 3.2, d / 2 + 1.0, 1.9, 0, 0, .5)
                p.spot("sit_mid", (s * 3.2, .5, d / 2 + 1.05), 0)
    simple_shop("inn_o", 312, 15, 10, (STONE, HONEY), (PLASTER, CREAM), M, {"f": [("open", 0, GRAND_W, 3.0, RED), *w1(RED, -4.9, 4.9)], "b": w1(RED, -4.4), "r": w1(RED, 2.6)},
                {"f": u1(RED, -5.4, -2.7, 0, 2.7, 5.4), "b": u1(RED, -4, 0, 4), "l": u1(RED, 0), "r": u1(RED, 0)}, inn_in, extra=inn_sign, rise=3.8, chim=((-.5, -.05), (.3, -.2)), dado=PLANK)

    def chandlery_in(p, X, Z, h):
        counter(p, X * .1, -.5, 3.2, 0, panel=OCHRE, goods=on_top(tools))
        shelves(p, -X * .5, -Z + .22, 2.6, 2.4, 0, 4, tools)
        shelves(p, X * .45, -Z + .22, 2.6, 2.4, 0, 4, jars)
        for i in range(5):
            rope(p, -X + .5, -Z * .4 + i * .62, FLOOR, .26, 4)
        net(p, -X + .5, -X + 2.6, 1.2, 2.6, Z - .1)
        for i in range(3):
            with p.at(X - .12, 1.2 + i * .5, Z * .1, -90):
                p.beam((-1.2, 0, 0), (1.2, 0, .04), .05, tint=PALE_OAK)
                p.box((1.45, 0, .04), (.5, .16, .03), BOARDS, [TEAL, RED, OCHRE][i], along=0)
        lamp_hang(p, 0, .8, h)
        for i in range(3):
            barrel(p, X - .6, Z - .6 - i * .8, .85, FLOOR)
    simple_shop("chandlery_o", 313, 10.4, 8.2, (PLASTER, HONEY), (PLASTER, CREAM), S, {"f": [("open", 1.6, DOOR_W, DOOR_H, OCHRE), *w1(OCHRE, -2.9)], "r": w1(OCHRE, 0), "b": w1(OCHRE, 0)},
                {"f": u1(OCHRE, -2.4, 2.4), "l": u1(OCHRE, 0), "r": u1(OCHRE, 0)}, chandlery_in, along="z", rise=3.6,
                extra=lambda p, w, d, e: None if p.far else (sign(p, -.4, 3.3, d / 2 + .1, "bell", OCHRE, 1.0), [rope(p, -3.6 + i * .7, d / 2 + .6, 0, .28, 4) for i in range(2)]))

    def smoke_in(p, X, Z, h):
        for r in range(3):
            z = -Z + 1.3 + r * 1.35
            for y in (2.2, 2.75):
                p.beam((-X + .3, y, z), (X * .3, y, z), .06, tint=PALE_OAK)
                for i in range(9):
                    with p.at(-X + .6 + i * .5, y - .3, z, 0, 90):
                        fish(p, (0, 0, 0), .5, (.8, .52, .26), 180)
        for x in (-X * .55, -X * .05):
            p.lathe([(.7, 0), (.75, .3), (.6, .34)], STONE, PLAIN, 12, (x, FLOOR, -Z * .3), caps=False)
            for _ in range(8):
                p.rock((x + p.R.uniform(-.4, .4), FLOOR + .3, -Z * .3 + p.R.uniform(-.4, .4)), (.1, .07, .1), ROCK, (1, .4, .12), 5, 3, .2, kind=FIRE)
            p.solid((x, .4, -Z * .3), (1.4, .6, 1.4))
            p.light((x, .9, -Z * .3), 1.3, 6, "fire")
        counter(p, X * .55, Z * .1, 2.2, -90, panel=PLANK, goods=lambda p, x, y, z, i: fish(p, (x, y + .06, z), .4, (.8, .5, .24), 80))
        for i in range(4):
            crate(p, X - .5, -Z + .6 + i * .75, .6, FLOOR, 4 * i)
        lamp_hang(p, X * .5, Z * .3, h)
    simple_shop("smokehouse_o", 314, 9.6, 7.6, (STONE, (.66, .6, .56)), None, dict(layer=SHINGLE, tint=(.6, .5, .44)), {"f": [("open", 1.6, DOOR_W, DOOR_H, PLANK), *w1(PLANK, -2.6)], "r": w1(PLANK, 0)}, {}, smoke_in,
                hs=(3.7, 3.7), rise=3.2, chim=((-.2, 0), (.2, 0)), wall_in=(STONE, (.6, .54, .5)))
    for far in (False, True):
        p = Piece("netloft", 315, far)  # open ground floor with nets, closed loft
        w, d = 9, 7
        p.box((0, -1.62, 0), (w + .3, 3.2, d + .3), ASHLAR, (.62, .6, .54), along=0, vary=.03, grime=.6)  # footing out into the water
        for x in (-4.2, -1.4, 1.4, 4.2):
            for z in (-3.2, 3.2):
                p.box((x, 1.7, z), (.34, 3.4, .34), TIMBER, OLD_OAK, along=1)
                p.solid((x, 1.5, z), (.4, 3, .4))
        p.flat([(-w / 2, 3.4, -d / 2), (w / 2, 3.4, -d / 2), (w / 2, 3.4, d / 2), (-w / 2, 3.4, d / 2)], BOARDS, PLANK, (0, -1, 0))
        top(p, w, d, 3.4, 6.0, 3.0, 0, "x", (BOARDS, (.58, .4, .3)), op={"f": u1(CREAM, -2.4, 2.4), "b": u1(CREAM, 0), "l": u1(CREAM, 0)}, **S)
        p.solid((0, 5.4, 0), (w, 4, d))
        if not p.far:
            net(p, -4, -1.6, 1.4, 3.2, -3.2)
            net(p, 1.6, 4, 1.4, 3.2, 3.2)
            workbench(p, 0, -1.6, 3.2)
            for i in range(4):
                lobster_pot(p, -3.6 + i * .8, 2.2, 0, 20 * i)
                rope(p, 2.2 + i * .5, -2.4, 0, .22)
            lantern(p, 0, 3.0, 0, True)
        p.light((0, 2.8, 0), 1.0, 7)

    def boat_in(p, X, Z, h):
        from harbor_kit import Hull, hull, thwart
        with p.at(-.4, .9, 0, 0):
            H = Hull(5.6, 1.9, .8)
            hull(p, H, PALE_OAK, 6, 11)
            for t in (.3, .5, .72):
                thwart(p, H, t)
        for z in (-1.7, 0, 1.7):
            p.box((-.4, .5, z), (1.9, .3, .3), TIMBER, OLD_OAK)
            p.box((-.4, .3, z), (.4, .5, .4), TIMBER, OLD_OAK)
        p.solid((-.4, .8, 0), (2.0, 1.5, 5.4))
        workbench(p, X - .5, 0, 3.6, -90, on_top(tools))
        for i in range(5):
            p.beam((-X + .25 + i * .12, FLOOR, -Z + .5 + i * .5), (-X + .15, h - .3, -Z + .5 + i * .5), .16, .05, tint=PALE_OAK)
        logs(p, X - 1.2, -Z + 1.0, 1.6, 3)
        lamp_hang(p, X * .5, Z * .3, h)
        lamp_hang(p, -X * .6, -Z * .3, h)
    def boat_base(p, w, d, e):  # footing out into the water
        p.box((0, -1.62, 0), (w + .3, 3.2, d + .3), ASHLAR, (.62, .6, .54), along=0, vary=.03, grime=.6)
    simple_shop("boatshed_o", 316, 11, 10, (BOARDS, (.5, .6, .58)), None, S, {"f": [("open", 0, 3.6, 3.5, RED)], "b": [("open", 0, 3.6, 3.5, RED)], "l": w1(CREAM, -2, 2), "r": w1(CREAM, -2, 2)}, {}, boat_in,
                hs=(4.5, 4.5), rise=3.8, along="z", chim=(), wall_in=(BOARDS, PLANK), floor=BOARDS, extra=boat_base)
    for nm, seed, c, rr in (("stilt_home_a", 317, TEAL, T_ROOF), ("stilt_home_b", 318, OCHRE, dict(layer=SHINGLE, tint=(.6, .66, .6)))):
        stilt(nm, seed, c, rr)


T_ROOF = dict(layer=THATCH, moss=.3)


def stilt(name, seed, c, rr):
    """A shoreline home: deck over the water, steps down for swimmers."""
    for far in (False, True):
        p = Piece(name, seed, far)
        w, d = 7.4, 6.4
        Y = 1.1
        for x in (-4.4, -1.5, 1.5, 4.4):
            for z in (-3.6, -.6, 2.4, 5.2):
                p.lathe([(.17, -4), (.15, Y)], BARK, PLAIN, 5 if far else 8, (x, 0, z), caps=False)
        p.box((0, Y, .8), (9.6, .18, 9.6), BOARDS, PLANK, along=0, grime=.2)
        with p.at(0, Y + .09):
            ways = storey(p, w, d, 0, 2.9, BOARDS, (.62, .66, .6), op := {"f": [("door", -.8, c), ("win", 1.9, 1.1, 1.1, 1.1, {"shutters": c})], "l": [("win", 0, 1.1, 1.0, 1.1, {"shutters": c})], "r": [("win", 0, 1.1, 1.0, 1.1, {"shutters": c})], "b": [("win", 0, 1.1, 1.0, 1.1, {"shutters": c})]})
            frame(p, w, d, 0, 2.9, gaps={"f": [(-.8, HOME_W), (1.9, 1.1)]}, studs=2)
            crown(p, w, d, 2.9, 2.6, "x", (BOARDS, (.62, .66, .6)), **rr)
            stack(p, w * .3, -1, 2.9, 6.2)
            shell_solids(p, w, d, 2.8, ways)
            p.solid((0, 3.6, 0), (w, 1.4, d))
            if not p.far:
                fence(p, [(-4.7, 5.5), (-4.7, -3.8)], .95)
                net(p, 2.4, 4.6, .3, 1.7, 5.4)
                bench(p, 1.6, 3.7, 1.8, 0, 0, .5)
                lobster_pot(p, 3.9, 4.4, 0, 30)
                rope(p, -3.6, 4.6)
                p.spot("sit_mid", (1.6, .5, 3.75), 0)
                p.spot("fish", (3.6, 0, 5.2), 0)
        p.solid((0, Y - .1, .8), (9.6, .38, 9.6))
        with p.at(0, Y - .02, -3.9, 0, -11):  # wide ramp ashore, behind the house
            p.box((0, 0, -2.4), (2.6, .14, 5.0), BOARDS, PLANK, along=2, vary=.05)
        p.solid((0, Y - .56, -6.3), (2.6, .3, 5.2), -11)
        with p.at(-3.6, 0, 5.6):  # swimmers' steps
            for i in range(6):
                p.box((0, Y - .25 - i * .28, .2 + i * .3), (1.5, .08, .34), TIMBER, OLD_OAK)
            p.solid((0, .15, 1.0), (1.5, .3, 2.6), 42)
        p.info["float"] = True
    q = Piece(name + "__in", seed + 500)
    with q.at(0, Y + .09):
        room(q, w - INNER * 2, d - INNER * 2, 2.78, holes_of(op, 2.9), floor=BOARDS)
    SHELLS[name] = dict(X=w / 2 - INNER, Z=d / 2 - INNER, h=2.78, holes=holes_of(op, 2.9), at=(0, Y + .09, 0), hearth=None, fine=False)


# --- Artisan Quarter -------------------------------------------------------------------

def arcade_shop(name, seed, c, roof_, inside, up_wall=(PLASTER, CREAM), icon="anvil", w=12.6, d=8.6, along="x", rise=3.2, front=None, dome_=False, wall_in=(PLASTER, CREAM), floor=BOARDS, ftint=PLANK, extra=None, dado=None, chim=((.3, -.2),)):
    """Workshop under a stone arcade with a timbered upper floor (ArtisanQuarter)."""
    A_, cz, Y = 3.0, -1.5, 3.85
    op = {"f": [("open", 0, DOOR_W if not front else front, DOOR_H + (.1 if front else 0), c), ("win", -4.3, 1.1, 2.0, 1.6), ("win", 4.3, 1.1, 2.0, 1.6)],
          "b": [("win", -2.5, 1.3, 1.0, 1.2), ("win", 2.5, 1.3, 1.0, 1.2)]}
    for far in (False, True):
        p = Piece(name, seed, far)
        ways = storey(p, w, d, 0, Y, STONE, (.8, .76, .7), op, cz)
        zf = cz + d / 2 + A_
        bays = 3
        b = (w + .4) / bays
        for i in range(bays):
            with p.at((i - 1) * b, 0, zf):
                arch_wall(p, b, 0, Y, b - .75, 2.35, 1.15, .55, ASHLAR, HONEY)
        for i in range(bays + 1):
            x = (i - 1.5) * b
            if not p.far:
                column(p, x, zf - .27, 0, 2.55, .3, HONEY, GOLD if seed % 3 == 0 else CARVED)
                p.box((x, 2.62, zf - .27), (.95, .16, .95), CARVED, HONEY, along=0, vary=.02)
            p.solid((x, 1.6, zf - .27), (.75, 3.2, .75))
        for s in (-1, 1):  # arcade ends open on to the next one
            with p.at(s * (w / 2 + .2), 0, zf - A_ / 2, 90 * s):
                arch_wall(p, A_, 0, Y, A_ - .9, 2.35, 1.0, .5, ASHLAR, HONEY)
        W, D = w + .8, d + A_ + .5
        cu = cz + A_ / 2 + .1
        p.flat([(-W / 2, Y, cu - D / 2), (W / 2, Y, cu - D / 2), (W / 2, Y, cu + D / 2), (-W / 2, Y, cu + D / 2)], BOARDS, DARK_OAK, (0, -1, 0), u=(0, 0, 1))
        p.flat([(-w / 2, .05, cz + d / 2), (w / 2, .05, cz + d / 2), (w / 2, .05, zf + .4), (-w / 2, .05, zf + .4)], FLAG, HONEY, (0, 1, 0), u=(1, 0, 0), grime=.3)
        if not p.far:
            for i in range(9):  # jetty joists with carved ends
                x = -W / 2 + .4 + i * (W - .8) / 8
                p.box((x, Y + .06, zf + .3), (.2, .26, .9), TIMBER, OLD_OAK)
        uo = {"f": [("win", x, Y + .85, 1.05, 1.25, {"shutters": c, "box": i % 2 == 1}) for i, x in enumerate((-4.6, -1.6, 1.6, 4.6))],
              "b": [("win", x, Y + .85, 1.0, 1.15, {"shutters": c}) for x in (-3, 3)], "l": [("win", 0, Y + .85, 1.0, 1.15)], "r": [("win", 0, Y + .85, 1.0, 1.15)]}
        top(p, W, D, Y, Y + 2.9, rise, cu, along, up_wall, op=uo, studs=5, **roof_)
        for fx, fz in chim:
            stack(p, fx * W, cu + fz * D, Y + 2.9, Y + 2.9 + rise + .8)
        if not p.far:
            sign(p, 1.75, 3.2, zf + .05, icon, c, 1.0)
            lantern(p, -b, 3.0, zf - 1.5, True)
            lantern(p, b, 3.0, zf - 1.5, True)
        p.light((0, 2.9, zf - 1.4), 1.1, 7.5)
        if extra:
            extra(p, w, zf, Y)
        with p.at(0, 0, cz):
            shell_solids(p, w, d, Y - .25, ways)
        p.solid((0, Y + 2.2, cu), (W, 4.4, D))
    q = Piece(name + "__in", seed + 500)
    with q.at(0, 0, cz):
        room(q, w - INNER * 2, d - INNER * 2, Y - .3, holes_of(op, Y), floor, ftint, *wall_in, dado=dado)
        inside(q, w / 2 - INNER, d / 2 - INNER, Y - .3)


def front_goods(fn, c, b=CREAM):
    """A trestle of wares and a cloth awning under two arcade bays."""
    def f(p, w, zf, Y):
        with p.at(-w / 3 - .1, 0, zf + .15):
            awning(p, 3.7, 1.9, 2.5, 3.3, c, b, 7, 0)
            for s in (-1, 1):
                p.beam((s * 1.8, 0, 1.85), (s * 1.8, 2.5, 1.85), .09)
        if p.far:
            return
        with p.at(w / 3 + .1, 0, zf - .9):
            table(p, 0, 0, 2.8, .9, 0)
            for i in range(6):
                fn(p, -1.25 + i * .46, .8, p.R.uniform(-.2, .1), i)
            p.solid((0, .45, 0), (2.8, .9, .9))
    return f


def quarter():
    S, G, C, M = dict(layer=SHINGLE, tint=SLATE), dict(layer=GLAZED), dict(layer=CLAY), dict(layer=SHINGLE, tint=(.74, .56, .42))
    PL = (PLASTER, CREAM)

    def smith(p, X, Z, h):
        forge(p, -X * .45, -Z + .1, 0, 2.5, h=h)
        anvil(p, -X * .45, -.2)
        anvil(p, X * .15, -Z * .3, 20)
        tub(p, -X + .8, .2, .45, .7)
        workbench(p, X - .5, -Z * .3, 3.4, -90, on_top(tools))
        shelves(p, X * .4, -Z + .22, 2.6, 2.3, 0, 4, tools)
        counter(p, X * .5, Z - 2.0, 2.8, 0, panel=(.34, .38, .42), goods=on_top(tools))
        for i in range(8):  # finished blades and shields on the wall
            p.beam((-X + .08, 1.5, -Z * .2 + i * .42), (-X + .08, 2.5, -Z * .2 + i * .42), .07, .02, layer=METAL, tint=(.6, .62, .66))
        for i in range(3):
            barrel(p, -X + .5, Z - .7 - i * .8, .8, FLOOR, open_top=True)
        lamp_hang(p, X * .35, Z * .2, h)
    arcade_shop("smithy_hall_o", 401, (.38, .42, .46), S, smith, PL, "anvil", front=GRAND_W, wall_in=(STONE, (.7, .66, .62)), floor=FLAG, ftint=(.6, .57, .54), chim=((-.24, -.1),),
                extra=lambda p, w, zf, Y: None if p.far else (anvil(p, w / 3, zf + 1.3, 15, 0), front_goods(tools, (.38, .42, .46), OCHRE)(p, w, zf, Y)))

    def carp(p, X, Z, h):
        workbench(p, -X * .3, -Z * .35, 3.2, 0, on_top(tools))
        workbench(p, X * .5, -Z * .35, 2.6, 0)
        with p.at(X * .5, FLOOR + .92, -Z * .35):  # a cradle in the making
            p.box((0, .1, 0), (.9, .06, .45), BOARDS, PALE_OAK)
            for s in (-1, 1):
                p.box((0, .28, s * .22), (.9, .34, .04), BOARDS, PALE_OAK, along=0)
                p.box((s * .45, .32, 0), (.04, .46, .45), BOARDS, PALE_OAK, along=1)
        for i in range(9):
            p.beam((-X + .3 + i * .17, FLOOR, -Z + .5), (-X + .3 + i * .17, h - .4 - .1 * (i % 3), -Z + .12), .14, .05, tint=PALE_OAK)
        shelves(p, X * .45, -Z + .22, 3.0, 2.3, 0, 4, tools)
        logs(p, X - 1.1, Z - .9, 1.7, 3)
        seat(p, -X * .75, Z * .4, 90, "small")
        seat(p, -X * .75, Z * .7, 90, "mid")
        seat(p, -X * .5, Z * .7, 200, "broad")
        counter(p, X * .5, Z * .35, 2.4, 0, panel=OCHRE)
        lamp_hang(p, 0, .4, h)
        for _ in range(26):  # shavings
            p.rock((p.R.uniform(-X * .7, X * .7), FLOOR + .01, p.R.uniform(-Z * .3, Z * .2)), (.07, .02, .05), CLOTH, (.9, .76, .52), 5, 2, .4)
    arcade_shop("carpenter_o", 402, OCHRE, M, carp, (PLASTER, HONEY), "bell", along="z", rise=4.0, extra=front_goods(lambda p, x, y, z, i: pots(p, x, y, z, i), OCHRE))

    def tailor(p, X, Z, h):
        shelves(p, -X * .5, -Z + .22, 4.0, 2.6, 0, 5, cloths)
        shelves(p, X * .5, -Z + .22, 4.0, 2.6, 0, 5, cloths)
        workbench(p, 0, -Z * .3, 3.0, 0, on_top(cloths))
        loom(p, X - 1.2, .2, -60)
        for x, c, s in ((-X * .8, TEAL, 1.0), (-X * .62, RED, 1.25), (-X * .82, OCHRE, .68)):
            mannequin(p, x, Z * (.25 if s != .68 else .7), c, 30, s)
        counter(p, X * .5, Z - 1.6, 2.4, 0, panel=(.44, .36, .56), goods=on_top(cloths))
        rug(p, -X * .3, Z * .5, 2.6, 1.7, 0, (.44, .36, .56))
        lamp_hang(p, 0, .3, h)
    arcade_shop("tailor_o", 403, (.44, .36, .56), G, tailor, PL, "bell", extra=front_goods(cloths, (.44, .36, .56)), dado=(.5, .42, .5))

    def bakery(p, X, Z, h):
        oven(p, X * .5, -Z + .05)
        workbench(p, -X * .45, -Z * .35, 3.2, 0, lambda p, x, y, z, i: loaves(p, x, y, z, i))
        shelves(p, -X * .5, -Z + .22, 3.6, 2.3, 0, 4, loaves)
        counter(p, -X * .1, Z * .42, 3.6, 0, panel=HONEY, goods=lambda p, x, y, z, i: loaves(p, x - .08, y, z, i))
        for i in range(5):
            sack(p, X - .4, -Z * .1 + i * .55, FLOOR, 20 * i, s=1.1)
        dining(p, X * .62, Z * .55, 0, 1.2, ("mid", "small"), h=.72)
        lamp_hang(p, -X * .2, 0, h)
    arcade_shop("bakery_o", 404, RED, C, bakery, (PLASTER, HONEY), "bell", along="z", rise=3.8, chim=((.24, -.2),), extra=front_goods(loaves, RED), floor=FLAG, ftint=HONEY)

    def alch(p, X, Z, h):
        still(p, -X * .3, -Z * .35)
        for x in (-X * .55, X * .1, X * .72):
            shelves(p, x, -Z + .22, 3.0 if x < X * .5 else 2.0, 2.7, 0, 6, jars)
        counter(p, X * .45, Z * .3, 2.8, 0, panel=SAGE, goods=on_top(jars))
        desk(p, -X + 1.3, Z * .45, 90)
        for i in range(12):
            p.beam((-X * .6 + i * .6, h - .27, -.3), (-X * .6 + i * .6, h - .5, -.3), .01, layer=WEAVE)
            p.rock((-X * .6 + i * .6, h - .62, -.3), (.08, .2, .08), GRASS, p.R.choice([(.6, .7, .4), (.6, .46, .7), (.8, .6, .3)]), 5, 3, .3)
        tub(p, X - .9, -Z * .2, .5, .6, (.24, .6, .5))
        p.light((-X * .3, 1.6, -Z * .35), .9, 5, "glow")
        lamp_hang(p, X * .2, .6, h)
    arcade_shop("alchemist_o", 405, SAGE, dict(layer=SHINGLE, tint=(.56, .6, .5)), alch, (PLASTER, (.7, .72, .6)), "bell", extra=front_goods(jars, SAGE))

    def jewel(p, X, Z, h):
        for s in (-1, 1):
            counter(p, s * X * .5, .2, 3.0, 0, panel=(.24, .3, .44), goods=on_top(gems))
        workbench(p, 0, -Z + 1.0, 2.6, 0, on_top(gems))
        shelves(p, -X * .6, -Z + .22, 2.6, 2.4, 0, 5, gems)
        shelves(p, X * .6, -Z + .22, 2.6, 2.4, 0, 5, gems)
        rug(p, 0, Z * .55, 3.4, 1.8, 0, (.24, .3, .44), OCHRE)
        for x in (-X + .4, X - .4):
            column(p, x, Z - .5, FLOOR, h, .16)
        lamp_hang(p, 0, .8, h, .8)
        lamp_hang(p, -X * .5, -.4, h, .8)
        seat(p, X * .75, Z * .65, 200, "broad")
    arcade_shop("jeweler_o", 406, (.26, .34, .5), G, jewel, (PLASTER, WHITEWASH), "bell", along="z", rise=3.6, extra=front_goods(gems, (.26, .34, .5)), dado=(.3, .34, .42), floor=FLAG, ftint=PALE)

    def leather(p, X, Z, h):
        hides(p, -X * .6, -Z * .45, 15)
        hides(p, -X * .05, -Z * .62, -5)
        workbench(p, X * .5, -Z * .3, 3.0, 0, on_top(boots))
        shelves(p, X * .5, -Z + .22, 3.8, 2.3, 0, 4, boots)
        counter(p, X * .4, Z * .42, 2.8, 0, panel=(.44, .28, .18), goods=on_top(boots))
        tub(p, -X + .9, Z * .1, .6, .6, (.4, .24, .14))
        for i, y in enumerate((1.6, 2.1)):  # saddles for broad backs
            with p.at(-X + .35, y - .4, Z * .55 + i * .6, 90):
                p.lathe([(.3, -.35), (.36, 0), (.3, .35)], CLOTH, (.5, .3, .18), 8, (0, 0, 0))
        lamp_hang(p, 0, .3, h)
    arcade_shop("leather_o", 407, (.5, .32, .2), M, leather, (PLASTER, (.8, .7, .54)), "bell", extra=front_goods(boots, (.56, .36, .22)))

    # The guildhall closes the square with a dome, as in the ArtisanQuarter picture.
    W, D, H = 19, 12, 5.4
    op = {"f": [("open", 0, GRAND_W, GRAND_H, TEAL), *[("arch", x, 1.4, 1.4, 2.9) for x in (-7, -3.9, 3.9, 7)]], "b": [("arch", x, 1.4, 1.2, 2.6) for x in (-5, 5)], "l": [("arch", 0, 1.4, 1.3, 2.7)], "r": [("arch", 0, 1.4, 1.3, 2.7)]}
    for far in (False, True):
        p = Piece("guildhall_o", 410, far)
        ways = storey(p, W, D, 0, H, ASHLAR, (.62, .68, .72), op, dressed=True)
        cornice(p, W, D, H - .1, .35, .4, (.7, .74, .76))
        storey(p, W, D, H + .3, H + 4.2, ASHLAR, (.66, .72, .75), {k: [("arch", x, H + 1.0, 1.2, 2.3, {"balcony": k == "f" and x == 0}) for x in xs] for k, xs in {"f": (-7, -3.6, 0, 3.6, 7), "b": (-6, 0, 6), "l": (-3, 3), "r": (-3, 3)}.items()})
        cornice(p, W, D, H + 4.0, .5, .5, (.7, .74, .76), gold=True)
        for s in (-1, 1):
            with p.at(s * 6.2, 0, 0):
                hipped(p, 6.6, D, H + 4.5, 3.0, GLAZED, eave=.35)
        with p.at(0, H + 4.5, 0):
            p.lathe([(3.5, 0), (3.5, 2.6)], ASHLAR, (.7, .74, .77), 8 if far else 16, caps=False)
            for i in range(8):
                a = i * 45 + 22.5
                with p.at(math.sin(math.radians(a)) * 3.45, 0, math.cos(math.radians(a)) * 3.45, a):
                    arch_window(p, 0, .5, .8, 1.7)
            dome(p, (0, 2.6, 0), 3.7, 3.8, GLAZED, PLAIN)
        with p.at(0, 0, D / 2 + 1.7):  # porch
            for x in (-2.6, 2.6):
                column(p, x, 0, 0, 4.4, .3, (.76, .78, .78))
                p.solid((x, 2, 0), (.7, 4, .7))
            p.box((0, 4.7, -.8), (6.4, .6, 2.6), ASHLAR, (.72, .76, .78), along=0, vary=.02)
            p.box((0, 5.1, -.8), (6.8, .25, 3.0), ASHLAR, (.78, .8, .8), along=0, vary=.02)
        for s in (-1, 1):
            banner_wall(p, s * 5.45, H + 3.6, D / 2 + .1, 1.0, 3.0, TEAL if s < 0 else RED)
        shell_solids(p, W, D, H, ways)
        p.solid((0, H + 3, 0), (W, 5, D))
    q = Piece("guildhall_o__in", 910)
    X, Z = W / 2 - INNER, D / 2 - INNER
    room(q, X * 2, Z * 2, H - .1, holes_of(op, H), FLAG, PALE, PLASTER, (.84, .78, .68), dado=(.36, .3, .28))
    table(q, 0, -.6, 7.0, 1.6, FLOOR, 0, .8)
    q.solid((0, .5, -.6), (7, 1, 1.6))
    for i in range(5):
        for s in (-1, 1):
            seat(q, -2.8 + i * 1.4, -.6 + s * 1.35, 180 if s > 0 else 0, ("broad", "mid", "small", "mid", "broad")[i])
        candle(q, -2.6 + i * 1.3, FLOOR + .84, -.6)
    for x in (-X * .7, 0, X * .7):
        shelves(q, x, -Z + .22, 3.4, 3.0, 0, 6, books)
        lamp_hang(q, x, .4, H - .1, 1.5)
    hearth(q, -X + .02, .4, 90, 2.4, H - .1, pot=False)
    counter(q, X * .72, Z * .35, 3.0, -90, panel=(.3, .36, .4), goods=on_top(books))
    for i, c in enumerate((OCHRE, RED, SAGE, TEAL, (.44, .36, .56), (.5, .32, .2), HONEY)):
        banner_wall(q, -X + 1.2 + i * 2.6, H - .6, -Z + .45, .7, 1.4, c)
    rug(q, 0, Z * .55, 4.4, 1.9, 0, TEAL)
