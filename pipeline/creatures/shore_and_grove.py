"""The small, the feathered and the strange of the lands beyond: gull and
skimmer, seal and hullback crab, the bees that go about as a bear, and the
briar that waits. Skimmer and Honeymantle are from the project's field guide,
drawn to our own designs; the other names are working titles."""
from birds import Bird
from flesh import *  # noqa: F403
from quad import Quad
from rig import *  # noqa: F403
from small import Sprawl

T = np.array
BEE = 7  # wildlife.gdshader: hovers about its place


class Gull(Bird):
    """Owns the harbor. Lets people use it."""
    name = "quay_gull"
    height = .42
    body_y, body = .20, (.062, .070, .135)
    neck = ((0, .045, .085), (0, .095, .110), (0, .150, .125))
    neck_r = (.042, .032, .030)
    skull = .034
    beak = (.052, .012, .22)
    wing = (.135, .105, .27)
    tail_l, tail_w = .12, .022
    leg = (.012, .0065)
    hip_x, toe = .030, .045
    colours = dict(back=(.62, .67, .73), front=(.95, .94, .91), wing=(.60, .65, .71), tip=(.10, .10, .13), beak=(.92, .66, .20), leg=(.86, .56, .42), eye=(.88, .78, .35), lid=(.80, .55, .30))
    detail = (.0062, 4200)
    flap_s, flap = .62, 40.
    walk_speed, run_speed, walk_s = .55, 9.5, .46

    def paint(o, P, N, on):
        c = super().paint(P, N, on)
        c = mix(c, (.96, .95, .92), on("neck", "neck2", "head"))
        return mix(c, (.96, .95, .92), on("tail") + sm(-.10, -.16, P[:, 2]))


class Skimmer(Bird):
    """Skimmer-of-Two-Skies: flies in the air and in the water at once, one pair
    of wings for each, and will not say which it prefers."""
    name = "skimmer"
    height = .46
    body_y, body = .26, (.060, .062, .175)
    neck = ((0, .030, .115), (0, .062, .165), (0, .085, .215))
    neck_r = (.044, .034, .029)
    skull = .034
    beak = (.150, .012, -.02)
    wing = (.145, .100, .31)
    tail_l, tail_w, tail_n = .26, .020, 5
    fork, fan = .45, 13.
    leg = (.010, .005)
    hip_x, toe = .024, .030
    colours = dict(back=(.14, .22, .40), front=(.88, .90, .90), wing=(.18, .30, .52), tip=(.62, .80, .88), beak=(.90, .42, .22), leg=(.80, .40, .26), eye=(.06, .04, .05), lid=(.12, .18, .32))
    detail = (.0066, 4400)
    flap_s, flap = .86, 30.
    walk_speed, run_speed, walk_s = .30, 7.5, .6
    lantern = (.45, .85, 1.)
    fin = (.13, .070, .16)

    def bones(o):
        rows = super().bones()
        w, h, l = o.body
        o.fs = T([w * .72, o.body_y - h * .52, l * .10])
        for s, k in ((1, "l"), (-1, "r")):
            f = T([s, 1, 1])
            rows += [("fin_" + k, "hips", o.fs * f), ("fin2_" + k, "fin_" + k, (o.fs + (o.fin[0], 0, 0)) * f)]
        return rows

    def paint(o, P, N, on):
        c = super().paint(P, N, on)
        line = sm(.012, .002, np.abs(P[:, 1] - o.body_y - .004 + .05 * P[:, 2])) * (1 - on("tail"))
        return mix(c, (.55, .92, .98), line * .9)  # the waterline, painted on it

    def extra(o, b):
        a, chord, prim = o.fin
        deep, pale = (.10, .34, .42), (.50, .90, .90)
        for i in range(6):
            x = (i + .3) / 6 * a
            b.leaf("fin_l", o.fs + (x, 0, chord * .4), o.fs + (x + a * .05, 0, -chord * (.9 - .05 * i)), a / 6 * 1.2, .15, (0, 1, 0), mix(deep, pale, .15 + .06 * i), code=MEMBRANE, rows=5, point=0, glow=.12)
        for sg, k in ((1, "l"), (-1, "r")):
            f = T([sg, 1, 1])
            b.tube("fin_" + k, [(o.fs + (-a * .1, 0, chord * .3)) * f, (o.fs + (a * 1.02, 0, chord * .36)) * f], [.013, .009], 6, deep, SKIN, 0, knots=0)
        for i in range(7):
            u = i / 6
            ang = np.radians(-4 + 76 * u)
            at = o.fs + (a, .001 * i, chord * (.05 + .25 * u))
            b.leaf("fin2_l", at, at + T([np.sin(ang), 0, -np.cos(ang)]) * prim * (.7 + .3 * u), a / 6 * 1.05, .1, (0, 1, 0), mix(deep, pale, .4 + .5 * u), code=MEMBRANE, rows=5, point=0, glow=.3)

    def fold(o, p, open_, up=0., sweep=0., tuck=0.):
        super().fold(p, open_, up, sweep, tuck)
        c = 1 - open_
        for s, k in ((1, "l"), (-1, "r")):
            p.r("fin_" + k, y=s * (62 * c + 14 * open_ - sweep), z=s * (-14 * c - 26 * open_ - .55 * up * open_))
            p.r("fin2_" + k, y=s * 34 * c, z=s * -.3 * up * open_)

    def level(o, p):
        p.r("hips", x=3)


class Seal(Sprawl):
    """Ballast, with opinions. Hauls out on the warm side of the cove and stays."""
    name = "cove_seal"
    height = .62
    code = SKIN
    detail = (.019, 6500)
    spine = (("hips", "root", (0, .24, -.30)), ("spine", "hips", (0, .27, .05)), ("chest", "spine", (0, .30, .36)), ("neck", "chest", (0, .38, .56)), ("head", "neck", (0, .50, .70)), ("jaw", "head", (0, .47, .78)),
             ("tail", "hips", (0, .18, -.70)), ("tail2", "tail", (0, .12, -1.00)), ("flip_l", "chest", (.22, .20, .36)), ("flip_r", "chest", (-.22, .20, .36)), ("fan_l", "tail2", (.05, .10, -1.12)), ("fan_r", "tail2", (-.05, .10, -1.12)))
    walk_speed, run_speed, walk_s, run_s = .55, 1.9, .95, .56
    soft = .06
    lantern = (.6, .9, 1.)

    def __init__(o):
        super().__init__()
        o.nose = T([0, .52, .92])

    def clay(o, b):
        b.ball("hips", (0, .25, -.28), (.27, .24, .42), k=.2)
        b.ball("spine", (0, .28, .05), (.31, .28, .40), k=.2)
        b.ball("chest", (0, .31, .36), (.26, .26, .30), k=.16)
        b.limb("neck", (0, .34, .50), (0, .49, .68), .20, .135, k=.12)
        b.ball("head", (0, .515, .735), (.125, .115, .145), k=.06)
        b.ball("head", (0, .488, .855), (.072, .055, .070), k=.05)
        b.limb("tail", (0, .20, -.62), (0, .13, -.98), .17, .075, k=.12)
        b.limb("tail2", (0, .13, -.98), (0, .10, -1.12), .072, .045, k=.05)

    def paint(o, P, N, on):
        c = mix((.40, .42, .46), (.56, .57, .58), sm(-.4, .6, fractal(P * 4, 3)))
        c = mix(c, (.80, .77, .70), sm(.1, -.7, N[:, 1]) * .85)
        q = P / .11
        cell = np.floor(q)
        j = cell + .5 + .32 * np.stack([noise(cell * 1.7 + k) for k in (3, 9, 21)], 1)
        c = mix(c, (.20, .21, .25), sm(.38, .22, np.linalg.norm(q - j, axis=1)) * sm(-.1, .5, N[:, 1]) * .75)
        return mix(c, (.10, .09, .11), sm(.040, .026, np.linalg.norm(P - (0, .515, .920), axis=1)))

    def extra(o, b):
        b.eye((.088, .555, .800), .024, (.035, .025, .03), lid=(.30, .31, .34))
        for q in (1, -1):
            for i in range(5):
                a = T((q * (.030 + .010 * (i % 3)), .485 - .008 * i, .905 - .006 * i))
                b.tube("head", [a, a + T((q * (.09 + .02 * (i % 2)), -.02 - .010 * i, .015))], [.0022, .0006], 4, (.88, .86, .80), HORN, 0, knots=0)
        for i, (x, z, w) in enumerate(((.20, .16, .080), (.24, .10, .075), (.25, .03, .065))):  # five fingers in a mitten
            b.leaf("flip_l", (.20, .19, .37 - .04 * i), (.22 + x, .030, .38 + z - .10), w, .1, (0, 1, .2), (.32, .33, .38), code=SKIN, rows=6, point=0)
        for i, (x, w) in enumerate(((.05, .05), (.12, .055), (.18, .05))):
            b.leaf("fan_l", (.035, .10, -1.08), (.05 + x, .07 + .03 * i, -1.42 + .03 * i), w, .1, (0, 1, 0), (.30, .31, .36), code=SKIN, rows=6, point=0)

    def feet(o, p, moved=None, only=None):
        pass

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=.008 * np.sin(a * 2)).r("neck", y=12 * np.sin(a), x=-6).r("head", y=14 * np.sin(a), x=4 + 3 * np.sin(a * 2)).r("tail", x=5 * np.sin(a)).r("fan_l", y=8 * np.sin(a * 2)).r("fan_r", y=8 * np.sin(a * 2))

    def look(o, p, t, u):
        a = 2 * np.pi * u
        p.r("chest", x=-14).r("neck", x=-26, y=10 * np.sin(a)).r("head", x=26, y=12 * np.sin(a)).r("jaw", x=14 * max(0, np.sin(a * 3)) ** 3).r("flip_l", z=8).r("flip_r", z=-8)

    def graze(o, p, t, u):
        """Lies on its back's idea of its side and waves at nobody."""
        a = 2 * np.pi * u
        w = max(0, np.sin(a)) ** 2
        p.r("hips", z=26).m("hips", y=.02).r("chest", z=10).r("neck", x=16, z=8).r("head", x=6, z=10).r("flip_l", z=70 * w + 14 * np.sin(t * 7) * w, x=-20 * w).r("tail2", x=-14 * w).r("fan_l", y=14 * w).r("fan_r", y=14 * w)

    def lie(o, p, t, u):
        p.m("hips", y=.008 * np.sin(2 * np.pi * u)).r("chest", x=6).r("neck", x=28).r("head", x=2, z=10)

    def walk(o, p, t, u, speed=None, s=None):
        a = 2 * np.pi * u
        fast = 1.35 if speed else 1.
        up = max(0, np.sin(a)) * fast
        p.m("hips", y=.05 * up, z=.05 * np.cos(a) * fast).r("hips", x=9 * np.sin(a - .9) * fast).r("spine", x=-14 * np.sin(a) * fast).r("chest", x=-7 * np.sin(a + .5) * fast).r("neck", x=-8 + 8 * np.sin(a + .8)).r("head", x=8 * np.sin(a))
        p.r("tail", x=14 * np.sin(a - 1.4) * fast).r("tail2", x=14 * np.sin(a - 2) * fast)
        for q, k in ((1, "l"), (-1, "r")):
            p.r("flip_" + k, y=q * 26 * np.cos(a) * fast, z=q * 16 * up)

    def run(o, p, t, u):
        o.walk(p, t, u, o.run_speed)

    def flinch(o, p, t, u):
        k = np.exp(-t * 7) * (1 - np.exp(-t * 60))
        p.r("chest", x=-12 * k).r("neck", x=-24 * k, y=20 * k).r("jaw", x=20 * k)

    def die(o, p, t, u):
        k = float(hit(t, (0, 0), (.7, 1, "in"), (1.2, 1)))
        p.r("hips", z=34 * k).r("chest", z=14 * k).r("neck", x=34 * k).r("head", x=8 * k, z=16 * k)


class HullbackCrab(Sprawl):
    """As wide as a cart. Outgrows its shell every few years and takes the
    nearest thing of the right shape, which on this coast is a rowing boat."""
    name = "hullback"
    height = 1.25
    code = SKIN
    detail = (.030, 9500)
    spine = (("hips", "root", (0, .62, -.10)), ("spine", "hips", (0, .64, .10)), ("head", "spine", (0, .66, .62)), ("eye_l", "head", (.13, .76, .72)), ("eye_r", "head", (-.13, .76, .72)))
    legs = (("c", "spine", (.44, .60, .52), (.92, .74, .86), (.62, .34, 1.46), .25),
            ("a", "spine", (.54, .56, .30), (1.12, .92, .46), (1.42, .03, .66), 0.), ("m", "hips", (.58, .55, .02), (1.22, .96, .02), (1.58, .03, .04), .5), ("h", "hips", (.54, .56, -.28), (1.12, .90, -.46), (1.42, .03, -.68), 0.))
    walk_speed, run_speed, walk_s, run_s = .95, 3.0, .85, .42
    lift = .16
    soft = .05
    sway = 2.
    lantern = (.55, .95, 1.)

    def __init__(o):
        super().__init__()
        o.nose = T([0, .60, .86])

    def clay(o, b):
        b.ball("hips", (0, .62, -.14), (.60, .27, .52), k=.12)
        b.ball("spine", (0, .62, .22), (.60, .26, .46), k=.12)
        b.ball("head", (0, .60, .58), (.36, .19, .24), k=.10)
        for n, _, a, k, f, _ in o.legs:
            if n == "c":
                b.limb("c_l", a, k, .15, .16, k=.08)
                b.limb("cb_l", k, T(k) * .45 + T(f) * .55, .15, .19, k=.08)
                b.ball("cb_l", T(k) * .35 + T(f) * .65, (.17, .24, .27), (24, -28, 0), k=.10)
            else:
                b.limb(n + "_l", a, k, .125, .088, k=.06)
                b.limb(n + "b_l", k, f, .086, .022, k=.03)

    def paint(o, P, N, on):
        c = mix((.70, .32, .20), (.86, .48, .28), sm(-.4, .6, fractal(P * 3.2, 3)))
        c = mix(c, (.30, .20, .28), sm(.2, .9, N[:, 1]) * .55)
        c = mix(c, (.95, .82, .64), sm(.1, -.7, N[:, 1]) * .8)
        c = mix(c, (.94, .84, .70), sm(.45, .7, noise(P * 12 + 3)) * .45)
        return mix(c, (.18, .13, .18), np.clip(on("ab_l", "ab_r", "mb_l", "mb_r", "hb_l", "hb_r"), 0, 1) * sm(.40, .08, P[:, 1]))

    def extra(o, b):
        R = b.R
        shell, wood = (.80, .40, .24), [(.42, .52, .50), (.50, .58, .54), (.60, .56, .46)]
        for s, k in ((1, "l"), (-1, "r")):
            f = T([s, 1, 1])
            # Eyes on stalks.
            b.tube("eye_" + k, [T((.13, .74, .72)) * f, T((.16, .92, .80)) * f], [.036, .026], 7, shell, SKIN, 0, knots=.05)
            b.rock("eye_" + k, T((.165, .96, .81)) * f, (.052, .060, .052), (0, 0, 0), (.04, .03, .05), EYE, 0, n=2, cuts=0, rough=0)
            # Pincers: a fixed finger and one that works. The left is the big one.
            big = 1.28 if s > 0 else .92
            kn, ft = T(o.legs[0][3]) * f, T(o.legs[0][4]) * f
            w = kn * .30 + ft * .70
            fw = unit(ft - kn)
            side = unit(np.cross((0, 1, 0), fw))
            up = np.cross(fw, side)
            hook = lambda q: [w + side * q * .10 * big + fw * .05, w + side * q * .20 * big + fw * .24 * big, w + side * q * .15 * big + fw * .44 * big, w + side * q * .02 + fw * .58 * big + up * .02]  # noqa: E731
            b.tube("cb_" + k, hook(1), [.115 * big, .105 * big, .070 * big, .008], 9, shell, HORN, 0, knots=.05)
            b.tube("cc_" + k, hook(-1), [.100 * big, .090 * big, .060 * big, .008], 9, (.90, .56, .34), HORN, 0, knots=.05)
            for q, bone in ((1, "cb_"), (-1, "cc_")):
                h = hook(q)
                for i in range(4):
                    at = h[1] * (1 - i / 4) + h[2] * (i / 4) - side * q * .075 * big
                    b.rock(bone + k, at + fw * .04, (.030, .030, .030), (0, 0, 0), (.96, .88, .74), HORN, 0, n=1, cuts=2)
            for n in "amh":
                kn2 = T(dict((r[0], r[3]) for r in o.legs)[n]) * f
                for i in range(3):
                    at = kn2 * (1 - i * .16) + T(dict((r[0], r[4]) for r in o.legs)[n]) * f * i * .16
                    b.tube(n + "b_" + k, [at, at + T((s * .09, .07, 0))], [.030, .002], 5, (.94, .74, .52), HORN, 0, knots=0)
        for i in range(8):  # mouth parts
            b.tube("head", [((i - 3.5) * .045, .56, .78), ((i - 3.5) * .040, .47, .82)], [.022, .008], 5, (.92, .66, .44), HORN, 0, knots=0)
        # The boat, keel up, its stem forward. Planks lapped as boats are lapped.
        L0, L1 = -1.32, 1.02
        def sect(z):  # noqa: E306
            u = (z - L0) / (L1 - L0)
            return .82 * np.clip(1 - np.clip((u - .45) / .55, 0, 1) ** 2.2, 0, 1) * (.72 + .28 * np.clip(u / .4, 0, 1)) + .02, .84 + .16 * np.clip((u - .5) / .5, 0, 1) ** 2, .50 + .10 * np.sin(np.pi * u) - .22 * np.clip((u - .6) / .4, 0, 1) ** 2
        rows = 6
        for q in (1, -1):
            for r in range(rows):
                V, F, C = [], [], []
                tone = T(wood[r % 3]) * R.uniform(.85, 1.15)
                zs = np.linspace(L0, L1, 15)
                broken = r in (1, 2) and q < 0
                for z in zs:
                    w, y, h = sect(z)
                    for a, out in ((r / rows, .030), ((r + 1.12) / rows, .0)):
                        ang = a * np.pi / 2
                        V += [(q * (w * np.cos(ang) ** .8 if ang < np.pi / 2 else 0) + q * out, y + h * np.sin(min(ang, np.pi / 2)) + out * .4, z)]
                    C += [tone * (.75 + .5 * noise(T([[z * 9, r * 3.1, q]]))[0] * .5 + .1)] * 2
                for i in range(len(zs) - 1):
                    if broken and 5 <= i <= 7:
                        continue
                    k_ = i * 2
                    F += [(k_, k_ + 1, k_ + 3), (k_, k_ + 3, k_ + 2)] if q > 0 else [(k_, k_ + 3, k_ + 1), (k_, k_ + 2, k_ + 3)]
                b.add("hips", V, F, np.clip(T(C), 0, 1), HORN, 0, soft=True)
        b.tube("hips", [(0, 1.35, L0 - .02), (0, 1.43, -.6), (0, 1.45, .0), (0, 1.40, .55), (0, 1.27, 1.00), (0, .98, 1.12)], [.05, .05, .05, .05, .045, .04], 6, (.40, .32, .24), HORN, 0, knots=.03)
        for q in (1, -1):
            pts = [(q * (sect(z)[0] + .03), sect(z)[1] + .0, z) for z in np.linspace(L0, L1, 9)]
            b.tube("hips", pts, [.036] * 9, 6, (.72, .30, .22), HORN, 0, knots=0)  # what is left of a red gunwale
        b.box("hips", (0, 1.10, L0 + .0), (.62, .52, .05), (0, 0, 0), wood[1], HORN, 0, .02)
        b.tube("hips", [(-.50, 1.30, -.70), (-.10, 1.47, -.45), (.40, 1.36, -.30)], [.030] * 3, 6, (.76, .66, .46), HORN, 0, knots=.12)  # rope
        for i in range(46):  # barnacles and weed
            z = R.uniform(-1.2, .9)
            a = R.uniform(.05, 1.3)
            q = R.choice((1, -1))
            w, y, h = sect(z)
            at = T((q * w * np.cos(a) ** .8 * 1.03, y + h * np.sin(a) * 1.02, z))
            r = R.uniform(.022, .050)
            b.rock("hips", at, (r, r * .9, r), R.uniform(0, 50, 3), T((.86, .84, .76)) * R.uniform(.8, 1.1), HORN, 0, n=1, cuts=2)
        weed = [(T((q * (sect(z)[0] + .02), sect(z)[1] + .02, z)), (q * .5, -1, 0)) for q in (1, -1) for z in np.linspace(-1.15, .75, 9)]
        b.tuft("hips", weed, .36, .024, (.16, .26, .12), (.40, .50, .20), count=5, spread=.5, fluff=.2)

    def feet(o, p, moved=None, only=None):
        moved = moved or {}
        for s, k in ((1, "l"), (-1, "r")):
            moved.setdefault("cc_" + k, (0, 0, 0))
        super().feet(p, moved)

    def walk(o, p, t, u, speed=None, s=None):
        speed, s = speed or o.walk_speed, s or o.walk_s
        a = 2 * np.pi * u
        moved = {}
        for n, _, _, _, _, ph in o.legs[1:]:
            for k, off in (("l", 0), ("r", .5)):
                z, y, sw = step(u + ph + off, .55, speed * s * .55, o.lift * o.height)
                moved[n + "c_" + k] = (0, y, z)
        for k, q in (("l", 0), ("r", 2.)):
            moved["cc_" + k] = (0, .04 * np.sin(a + q), .03 * np.cos(a + q))
        p.m("hips", y=.02 * np.sin(a * 2)).r("hips", z=1.6 * np.sin(a))
        o.feet(p, moved)

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=.012 * np.sin(a * 2)).r("eye_l", z=-9 * np.sin(a), x=8 * np.sin(a * 2)).r("eye_r", z=-9 * np.sin(a + 1), x=8 * np.sin(a * 2 + 2))
        o.nip(p, max(0, np.sin(a * 2)) ** 6 * .4)
        o.feet(p, {"cc_l": (0, .03 * np.sin(a), 0), "cc_r": (0, .03 * np.sin(a + 2), 0)})

    def nip(o, p, k):
        p.r("cc_l", y=-34 * k).r("cc_r", y=34 * k)

    def graze(o, p, t, u):
        """Picks at the ground, one claw and then the other."""
        a = 2 * np.pi * u
        l, r = max(0, np.sin(a)), max(0, -np.sin(a))
        o.feet(p, {"cc_l": (-.30 * r, .16 * r - .18 * l, -.30 * r), "cc_r": (.30 * l, .16 * l - .18 * r, -.30 * l)})

    look = idle

    def lie(o, p, t, u):
        """Lowers the boat over itself. Now it is a boat."""
        p.m("hips", y=-.68 + .004 * np.sin(2 * np.pi * u)).r("eye_l", x=60).r("eye_r", x=60)
        m = {n + "c_" + k: ((-.62 if k == "l" else .62), 0, (0 if n == "m" else -.10 if n == "a" else .10)) for n in "amh" for k in "lr"}
        m.update({"cc_l": (-.34, -.20, -.62), "cc_r": (.34, -.20, -.62)})
        o.feet(p, m)

    def wake(o, p, t, u):
        k = 1 - float(ramp(t, (0, 0), (.25, .08), (.5, .08), (1.1, 1.05), (1.5, 1)))
        p.m("hips", y=-.68 * k).r("hips", z=5 * np.sin(t * 26) * (t < .5) * min(1, t * 4)).r("eye_l", x=60 * k).r("eye_r", x=60 * k)
        m = {n + "c_" + s: ((-.62 if s == "l" else .62) * k, 0, (0 if n == "m" else -.10 if n == "a" else .10) * k) for n in "amh" for s in "lr"}
        m.update({"cc_l": (-.34 * k, -.20 * k, -.62 * k), "cc_r": (.34 * k, -.20 * k, -.62 * k)})
        o.feet(p, m)

    def settle(o, p, t, u):
        o.wake(p, 1.5 * (1 - u), 1 - u)

    def threaten(o, p, t, u):
        k = float(ramp(t, (0, 0), (.4, 1), (1.6, 1), (2, 0)))
        p.r("hips", x=-9 * k)
        o.nip(p, k * (np.sin(t * 16) > 0))
        o.feet(p, {"cc_l": (.42 * k, .80 * k, -.30 * k), "cc_r": (-.42 * k, .70 * k, -.30 * k)})

    def stagger(o, p, t, u):
        k = float(hit(t, (0, 0), (.25, 1, "in"), (.7, .9), (1.4, 0)))
        p.m("hips", y=-.24 * k, z=-.16 * k).r("hips", z=13 * k, x=-6 * k).r("eye_l", x=40 * k).r("eye_r", x=20 * k)
        o.feet(p, {"cc_l": (.2 * k, -.2 * k, -.1 * k), "cc_r": (-.2 * k, .1 * k, -.2 * k)})

    def attacks(o):
        o.strikes = {"pinch": dict(time=1.5, start=.72, end=.88, next=1.25), "sweep": dict(time=1.8, start=.86, end=1.16, next=1.5), "slam": dict(time=2.1, start=1.10, end=1.26, next=1.8)}
        return {"sleep": (5., o.lie, True), "wake": (1.5, o.wake, False), "settle": (1.5, o.settle, False), "threaten": (2., o.threaten, False), "stagger": (1.4, o.stagger, False), "pinch": (1.5, o.pinch, False), "sweep": (1.8, o.sweep, False), "slam": (2.1, o.slam, False)}

    def pinch(o, p, t, u):
        """The big claw opens, thinks, and closes."""
        k = float(hit(t, (0, 0), (.62, -1), (.72, -1.06), (.84, 1, "in"), (1.05, .9), (1.5, 0)))
        b, f = max(-k, 0), max(k, 0)
        p.m("hips", z=-.14 * b + .20 * f).r("hips", y=-10 * b + 8 * f)
        p.r("cc_l", y=-46 * float(ramp(t, (.1, 0), (.55, 1), (.80, 1), (.87, 0))))
        o.feet(p, {"cc_l": (.10 * b - .30 * f, .28 * b + .06 * f, -.34 * b + .52 * f), "cc_r": (.0, .10 * b, -.1 * b)})

    def sweep(o, p, t, u):
        """Both claws thrown wide and brought together at knee height."""
        w = float(ramp(t, (0, 0), (.70, 1), (.86, 1.05), (1.08, -.75), (1.3, -.75), (1.8, 0)))
        o_, c = max(w, 0), max(-w, 0)
        p.m("hips", y=-.12 * o_, z=.14 * c - .08 * o_)
        o.nip(p, o_)
        o.feet(p, {"cc_l": (.72 * o_ - .52 * c, -.05 * o_, -.40 * o_ + .20 * c), "cc_r": (-.72 * o_ + .52 * c, -.05 * o_, -.40 * o_ + .20 * c)})

    def slam(o, p, t, u):
        """Stands up on its points and drops the boat."""
        k = float(hit(t, (0, 0), (.95, 1), (1.10, 1.04), (1.22, -1, "in"), (1.55, -.9), (2.1, 0)))
        up, dn = max(k, 0), max(-k, 0)
        p.m("hips", y=.30 * up - .52 * dn).r("hips", x=-13 * up + 3 * dn)
        o.feet(p, {"cc_l": (.30 * up, .55 * up - .1 * dn, -.2 * up), "cc_r": (-.30 * up, .55 * up - .1 * dn, -.2 * up)})

    def die(o, p, t, u):
        k = float(hit(t, (0, 0), (.7, 1, "in"), (1.2, 1)))
        p.m("hips", y=-.56 * k).r("hips", z=9 * k).r("eye_l", x=70 * k).r("eye_r", x=80 * k)
        o.feet(p, {n + "c_" + s: ((-.55 if s == "l" else .55) * k, .04 * k, 0) for n in "amh" for s in "lr"} | {"cc_l": (.1 * k, -.26 * k, -.2 * k), "cc_r": (-.1 * k, -.26 * k, -.3 * k)})


class Honeymantle(Quad):
    """Some eleven thousand bees who have agreed to be a bear. Nobody has found
    out what they were before, or whether the bear was asked."""
    name = "honeymantle"
    H, Hh, L = 1.12, 1.02, 1.02
    wf, wh = .20, .19
    chest, belly, rump = (.30, .34), (.32, .33), (.28, .32)
    neck = ((0, .92, .14), (0, .98, .34), (0, 1.02, .52))
    neck_r = (.27, .22, .18)
    skull, muzzle, nose_down = .165, (.19, .085, .062), .30
    legs = (.155, .115, .098, .088, .115)
    thigh = .20
    tail = ((-.02, .02), .05)
    foot, claw, toe_tint = "paw", 0., (.6, .4, .1)
    walk_speed, run_speed, walk_s, run_s = 1.05, 5.6, 1.25, .62
    detail = (.026, 9000)
    lying = (.22, 16., -8.)
    lantern = (1., .72, .26)
    bees = 2000

    def feet(o, b):
        pass

    def shape(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.both("head", tuple(c - f * s * .1 + up * s * .85 + (s * .75, 0, 0)), s * .38, k=.03)  # round ears

    def paint(o, P, N, on):
        return np.tile((.6, .4, .1), (len(P), 1))

    def extra(o, b):
        """The bear is measured, and then only the bees are kept."""
        spots = b.spots(o.bees)
        hide = next(q for q in b.parts if "open" in q)
        b.parts.remove(hide)
        R = b.R
        by = {}
        for a, n, bone in spots:
            by.setdefault(bone, []).append((a - n * R.uniform(-.02, .075) * (1 if R.random() < .7 else 2.2), n))
        gold, dark, glass = T((.96, .62, .12)), T((.24, .14, .07)), T((.95, .80, .50))
        for bone, places in by.items():
            V, F, C, who = [], [], [], []
            for a, n in places:
                was = len(V)
                d = unit(np.cross(n, R.normal(size=3)))        # each its own way, along the hide
                x = np.cross(d, n)
                r = R.uniform(.015, .025)
                k = len(V)
                ring = [n, x * .87 - n * .5, -x * .87 - n * .5]
                V += [a - d * r * 1.7] + [a - d * r * .35 + q * r * .85 for q in ring] + [a + d * r * .6 + q * r * .8 for q in ring] + [a + d * r * 1.5]
                C += [dark] + [gold * R.uniform(.9, 1.2)] * 3 + [dark if R.random() < .45 else gold] * 3 + [dark]
                for i in range(3):
                    j = (i + 1) % 3
                    F += [(k, k + 1 + j, k + 1 + i), (k + 1 + i, k + 1 + j, k + 4 + j), (k + 1 + i, k + 4 + j, k + 4 + i), (k + 4 + i, k + 4 + j, k + 7)]
                k = len(V)
                for q in (1, -1):
                    V += [a + n * r * .7 + d * r * .3, a + n * r * 1.1 + x * q * r * 1.5 - d * r * .4, a + n * r * .9 + x * q * r * .8 - d * r * 1.5]
                    C += [glass] * 3
                F += [(k, k + 1, k + 2), (k + 3, k + 5, k + 4)]
                who += [R.random()] * (len(V) - was)
            b.add(bone, V, F, T(C), BEE, T(who), .5, soft=True)
        # Two that have the job of being the eyes, and one, larger, somewhere in the middle.
        c, f, up, s = o.c, o.face, o.up, o.skull
        for q in (1, -1):
            b.rock("head", c + f * s * .72 + up * s * .25 + (q * s * .55, 0, 0), (.026, .026, .026), (0, 0, 0), (1., .80, .35), LIGHT, 0, n=2, cuts=0, rough=0, glow=1.)
        b.rock("chest", (0, o.H * .78, .18), (.10, .13, .10), (0, 0, 0), (1., .62, .16), LIGHT, 0, n=2, cuts=6, glow=1.)
        b.rock("spine", (0, o.H * .74, -.18), (.08, .10, .12), (0, 0, 0), (.95, .55, .14), LIGHT, 0, n=2, cuts=6, glow=.8)

    def alert(o, p, t, u):
        """Rears up, as bears do. It has seen it done."""
        a = 2 * np.pi * u
        p.m("hips", y=-.12 * o.H, z=-.24).r("hips", x=-58).r("neck", x=20).r("head", x=26, y=16 * np.sin(a))
        o.stance(p, {"ffoot_l": (0, .80 * o.H, -.20), "ffoot_r": (0, .74 * o.H, -.24)}, None, {"ffoot_l": 60, "ffoot_r": 60})


class BriarLurker(Sprawl):
    """Something the forest did, once, to someone. A knot of root under a rose
    bush that is not a rose bush. The flower in the middle is a lamp; the lamp is
    for you."""
    name = "briar_lurker"
    height = 1.5
    code = HORN
    detail = (.028, 7000)
    spine = (("hips", "root", (0, .62, -.22)), ("spine", "hips", (0, .74, .02)), ("chest", "spine", (0, .84, .26)), ("head", "chest", (0, .98, .48)), ("jaw", "head", (0, .88, .52)), ("lure", "head", (0, 1.18, .40)), ("lure2", "lure", (0, 1.56, .62)))
    legs = (("a", "chest", (.24, .80, .32), (.72, 1.12, .60), (.66, .03, 1.02), 0.), ("m", "spine", (.28, .70, .0), (.86, .94, -.04), (1.02, .03, .02), .5), ("h", "hips", (.22, .58, -.26), (.66, .80, -.66), (.74, .03, -.98), 0.))
    walk_speed, run_speed, walk_s, run_s = .95, 4.3, 1.05, .46
    lift = .16
    soft = .05
    sway = 3.
    lantern = (1., .55, .62)

    def __init__(o):
        super().__init__()
        o.nose = T([0, .94, .78])

    def clay(o, b):
        b.ball("hips", (0, .62, -.24), (.27, .23, .32), k=.10)
        b.ball("spine", (0, .74, .02), (.31, .27, .30), k=.10)
        b.ball("chest", (0, .84, .27), (.30, .26, .26), k=.10)
        b.limb("head", (0, .92, .40), (0, 1.00, .62), .17, .13, k=.08)
        b.limb("head", (0, 1.00, .60), (0, .97, .82), .12, .035, k=.05)
        b.limb("jaw", (0, .87, .52), (0, .83, .76), .075, .025, k=.03)
        for n, _, a, k, f, _ in o.legs:
            b.limb(n + "_l", a, k, .115, .070, k=.06)
            b.limb(n + "b_l", k, f, .068, .024, k=.03)

    def paint(o, P, N, on):
        c = mix((.24, .19, .15), (.40, .32, .24), sm(-.4, .6, fractal(P * T((9, 3, 9)), 3)))
        moss = sm(.0, .5, fractal(P * 4 + 5, 3)) * sm(.0, .7, N[:, 1])
        return mix(c, (.28, .38, .15), moss * .9)

    def extra(o, b):
        R = b.R
        wood = (.30, .24, .18)
        # Roots wound about the body and down each limb.
        for i in range(9):
            a0 = i * 2 * np.pi / 9
            pts = []
            for k, (z, y, w, h) in enumerate(((-.52, .56, .13, .11), (-.26, .62, .28, .24), (0, .74, .32, .28), (.26, .84, .31, .27), (.46, .95, .19, .17), (.64, 1.0, .13, .11))):
                a = a0 + k * .62
                pts.append(T((np.cos(a) * w, y + np.sin(a) * h, z)))
            for k in range(5):
                b.tube(("hips", "hips", "spine", "chest", "head")[k], [pts[k], (pts[k] + pts[k + 1]) / 2 * (1.04, 1.01, 1), pts[k + 1]], [.034, .036, .032], 6, T(wood) * R.uniform(.8, 1.4), HORN, 0, knots=.12)
        for n, _, a, k, f, _ in o.legs:
            for s, l in ((1, "l"), (-1, "r")):
                q = T([s, 1, 1])
                A, K, E = T(a) * q, T(k) * q, T(f) * q
                for j in range(3):
                    d = T((np.cos(j * 2.1), .4 * np.sin(j * 2.1), np.sin(j * 2.1))) * .075
                    b.tube(n + "_" + l, [A + d, (A + K) / 2 + d[[2, 1, 0]] * .9, K - d * .4], [.034, .030, .022], 6, T(wood) * R.uniform(.8, 1.4), HORN, 0, knots=.14)
                    b.tube(n + "b_" + l, [K - d * .4, (K + E) / 2 + d * .45, E + d * .5 * (1, 0, 1)], [.026, .022, .006], 6, T(wood) * R.uniform(.7, 1.2), HORN, 0, knots=.14)
                    b.tube(n + "b_" + l, [E + d * .3, E + d * 2.2 * (1, 0, 1) - (0, .02, 0)], [.018, .003], 5, T(wood) * .8, HORN, 0, knots=.1)
                for j in range(6):
                    u = R.random()
                    at = (A * (1 - u) + K * u) if j % 2 else (K * (1 - u * .7) + E * u * .7)
                    b.tube((n + "_" if j % 2 else n + "b_") + l, [at, at + unit(R.normal(size=3) + (s * .5, .5, 0)) * .16], [.022, .001], 5, (.52, .30, .22), HORN, 0, knots=0)
        # The bush on its back.
        for bone, at, r, count in (("hips", (0, .78, -.36), .42, 96), ("spine", (0, .96, -.04), .50, 130), ("chest", (0, 1.06, .24), .42, 90)):
            for i in range(5):
                d = unit(R.normal(size=3) * (1, .4, 1) + (0, .8, 0))
                at0 = T(at) - (0, .16, 0)
                side = R.normal(size=3) * .10
                b.tube(bone, [at0, at0 + d * r * .8 + side, at0 + d * r * 1.7 + side * 1.6 - (0, .10, 0)], [.024, .018, .004], 5, (.34, .26, .17), HORN, 0, knots=.1)
            for i in range(count):
                d = unit(R.normal(size=3) + (0, .35, 0))
                p_ = T(at) + d * r * R.uniform(.55, 1.05) * (1, .75, 1)
                q = unit(d + R.normal(size=3) * .7)
                b.leaf(bone, p_, p_ + q * R.uniform(.14, .22), .062, .3, d, T((.17, .28, .12)) * R.uniform(.8, 1.3), T((.36, .46, .20)) * R.uniform(.8, 1.2), code=PLUME, rows=3, pair=False)
            for i in range(4):
                d = unit(R.normal(size=3) + (0, .7, 0))
                p_ = T(at) + d * r * (1, .75, 1)
                for k in range(5):
                    x = unit(np.cross(d, (.2, .1, 1)))
                    y = np.cross(d, x)
                    a = k * 2 * np.pi / 5
                    b.leaf(bone, p_, p_ + unit((x * np.cos(a) + y * np.sin(a)) + d * .5) * .085, .040, .5, d, (.62, .16, .24), (.90, .48, .52), code=PLUME, rows=3, pair=False)
        # Teeth of thorn, sockets with something far back in them, and the lamp.
        for q in (1, -1):
            for i in range(5):
                z = .60 + i * .05
                b.tube("head", [(q * (.085 - .013 * i), .935, z), (q * (.088 - .013 * i), .855, z + .01)], [.015, .001], 5, (.80, .66, .48), HORN, 0, knots=0)
                b.tube("jaw", [(q * (.060 - .008 * i), .865, z - .03), (q * (.066 - .008 * i), .925, z - .02)], [.012, .001], 5, (.80, .66, .48), HORN, 0, knots=0)
            for i in range(7):  # leaves for eyebrows, so that it can hide its face
                b.leaf("head", (q * .03 * i, 1.10, .58 - .02 * i), (q * (.05 + .045 * i), 1.10 - .01 * i, .80 - .045 * i), .05, .3, (0, 1, 0), (.20, .32, .13), (.38, .48, .20), code=PLUME, rows=3, pair=False)
            b.rock("head", (q * .088, 1.045, .635), (.030, .020, .034), (0, q * 20, q * -20), (1., .50, .45), LIGHT, 0, n=2, cuts=0, rough=0, glow=.8)
            b.tube("head", [(q * .05, 1.09, .66), (q * .13, 1.09, .60), (q * .22, 1.20, .46), (q * .30, 1.38, .40)], [.030, .034, .024, .003], 7, wood, HORN, 0, knots=.14)
        b.tube("lure", [(0, 1.08, .42), (0, 1.36, .40), (0, 1.56, .62)], [.034, .024, .014], 7, (.34, .40, .18), HORN, 0, knots=.06)
        b.tube("lure2", [(0, 1.56, .62), (0, 1.60, .76), (0, 1.50, .86)], [.014, .012, .010], 6, (.38, .46, .20), HORN, 0, knots=0)
        at = T((0, 1.47, .88))
        b.rock("lure2", at, (.055, .062, .055), (0, 0, 0), (1., .72, .62), LIGHT, 0, n=2, cuts=0, rough=0, glow=1.)
        for ring, (k, lean, L) in enumerate(((6, 1.1, .20), (5, .5, .15))):
            for i in range(k):
                a = i * 2 * np.pi / k + ring * .5
                d = unit(T((np.cos(a) * lean, -.8, np.sin(a) * lean)))
                b.leaf("lure2", at + (0, .04, 0), at + (0, .03, 0) + d * L, .062, .5, (0, 1, .1), (.70, .14, .26), (1., .60, .58), code=MEMBRANE, rows=5, pair=False, glow=.25)

    def sway_lure(o, p, t, k=1.):
        p.r("lure", x=6 * np.sin(t * 2.5) * k, z=8 * np.sin(t * 1.9) * k).r("lure2", x=10 * np.sin(t * 2.5 - .9) * k, z=8 * np.sin(t * 1.9 - .8) * k)

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=.016 * np.sin(a * 2)).r("head", y=12 * np.sin(a), z=5 * np.sin(a * 2)).r("jaw", x=5 + 4 * np.sin(a * 2))
        o.lured(p, a)
        o.feet(p)

    look = graze = idle

    def lured(o, p, a):
        p.r("lure", x=6 * np.sin(a * 2), z=8 * np.sin(a)).r("lure2", x=10 * np.sin(a * 2 - .9), z=8 * np.sin(a - .8))

    def walk(o, p, t, u, speed=None, s=None):
        a = 2 * np.pi * u
        o.lured(p, a)
        p.m("hips", y=.03 * np.sin(a * 2)).r("head", y=5 * np.sin(a))
        super().walk(p, t, u, speed, s)

    TUCK = {"ac": (-.44, 0, -.50), "mc": (-.66, 0, .0), "hc": (-.44, 0, .50)}

    def tuck(o, p, k):
        p.m("hips", y=-.60 * k).r("chest", x=16 * k).r("head", x=58 * k)
        o.feet(p, {n + "_" + s: T(v) * (1 if s == "l" else -1, 1, 1) * k for n, v in o.TUCK.items() for s in "lr"})

    def lie(o, p, t, u):
        """Only the bush, and one flower, nodding."""
        a = 2 * np.pi * u
        p.r("lure", x=-20 + 4 * np.sin(a), z=5 * np.sin(a)).r("lure2", x=-16 + 6 * np.sin(a - .9))
        o.tuck(p, 1)

    def wake(o, p, t, u):
        k = 1 - float(ramp(t, (0, 0), (.16, .0), (.52, 1.10), (1., 1)))
        p.r("lure", x=-20 * k).r("lure2", x=-16 * k).r("jaw", x=40 * float(ramp(t, (.2, 0), (.5, 1), (.8, 1), (1, 0))))
        o.tuck(p, k)

    def settle(o, p, t, u):
        k = float(ramp(t, (0, 0), (1.4, 1), (1.8, 1)))
        p.r("lure", x=-20 * k).r("lure2", x=-16 * k)
        o.tuck(p, k)

    def threaten(o, p, t, u):
        k = float(ramp(t, (0, 0), (.4, 1), (1.6, 1), (2, 0)))
        p.r("hips", x=-15 * k).r("chest", x=-12 * k).r("head", x=16 * k, z=14 * np.sin(t * 8) * k).r("jaw", x=36 * k)
        o.sway_lure(p, t * 5, k)
        o.feet(p, {"ac_l": (.20 * k, (.80 + .06 * np.sin(t * 18)) * k, .1 * k), "ac_r": (-.20 * k, (.80 - .06 * np.sin(t * 18)) * k, .1 * k)})

    def stagger(o, p, t, u):
        k = float(hit(t, (0, 0), (.25, 1, "in"), (.8, .9), (1.5, 0)))
        p.m("hips", y=-.28 * k, z=-.14 * k).r("hips", z=15 * k).r("head", x=30 * k, y=20 * k)
        o.sway_lure(p, t * 4, k)
        o.feet(p)

    def attacks(o):
        o.strikes = {"lash": dict(time=1.35, start=.66, end=.86, next=1.1), "rake": dict(time=1.5, start=.70, end=1.0, next=1.25), "root": dict(time=2.4, start=1.15, end=1.3, next=2.1)}
        return {"sleep": (5., o.lie, True), "wake": (1., o.wake, False), "settle": (1.8, o.settle, False), "threaten": (2., o.threaten, False), "stagger": (1.5, o.stagger, False), "lash": (1.35, o.lash, False), "rake": (1.5, o.rake, False), "root": (2.4, o.root, False)}

    def lash(o, p, t, u):
        """One foreleg goes up and comes down like an axe with too many heads."""
        up = float(hit(t, (0, 0), (.55, 1), (.66, 1.04), (.80, 0, "in"), (1.35, 0)))
        on = float(hit(t, (.64, 0), (.80, 1, "in"), (1.0, .9), (1.35, 0)))
        p.r("hips", x=-14 * up + 5 * on, y=-12 * up + 8 * on).r("chest", x=-10 * up + 6 * on).r("head", x=14 * up - 10 * on).r("jaw", x=26 * (up + on)).m("hips", z=-.10 * up + .20 * on)
        o.sway_lure(p, t * 4, .6)
        o.feet(p, {"ac_l": (-.10 * up - .42 * on, 1.30 * up + .10 * on, .10 * up + .52 * on)})

    def rake(o, p, t, u):
        """Both forelegs round, one after the other, low."""
        a = float(hit(t, (0, 0), (.60, 1), (.70, 1.05), (.98, -1, "in"), (1.15, -1), (1.5, 0)))
        k = float(ramp(t, (0, 0), (.4, 1), (1.15, 1), (1.5, 0)))
        p.r("spine", y=16 * a).r("chest", y=22 * a).r("head", y=8 * a).r("jaw", x=20 * k)
        o.feet(p, {"ac_l": (.38 * a * k, .42 * k, (.28 - .12 * a) * k), "ac_r": (.38 * a * k, .42 * k, (.28 + .12 * a) * k)})

    def root(o, p, t, u):
        """Drives both forelegs into the ground. What comes up does so elsewhere."""
        up = float(hit(t, (0, 0), (.90, 1), (1.12, 1.04), (1.24, 0, "in"), (2.4, 0)))
        on = float(hit(t, (1.12, 0), (1.24, 1, "in"), (1.9, 1), (2.4, 0)))
        p.r("hips", x=-20 * up + 7 * on).r("chest", x=-12 * up + 9 * on).r("head", x=18 * up - 14 * on).r("jaw", x=34 * on).m("hips", y=-.12 * on)
        o.sway_lure(p, t * 5, up + on)
        o.feet(p, {"ac_l": (-.16 * up - .30 * on, 1.15 * up - .16 * on, -.05 * up + .02 * on), "ac_r": (.16 * up + .30 * on, 1.15 * up - .16 * on, -.05 * up + .02 * on)})

    def die(o, p, t, u):
        """Lets go of its shape, limb by limb, and is a bush again."""
        k = float(hit(t, (0, 0), (.8, 1, "in"), (1.2, 1)))
        p.m("hips", y=-.50 * k).r("hips", z=16 * k).r("head", x=50 * k, z=20 * k).r("lure", x=50 * k, z=30 * k).r("lure2", x=40 * k)
        o.feet(p, {n + "c_" + s: ((.16 if s == "l" else -.16) * k, .02 * k, (.12 if n == "a" else -.12 if n == "h" else 0) * k) for n in "amh" for s in "lr"})
