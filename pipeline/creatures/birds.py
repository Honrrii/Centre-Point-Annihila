"""Birds from one table of measures. A wing is two panels of feathers: spread in
the resting mesh, and turned down flat against the flank to fold."""
from flesh import *  # noqa: F403
from rig import *  # noqa: F403

T = np.array


class Bird:
    name = ""
    body_y, body = .20, (.055, .060, .11)      # height of the middle; half width, height, length
    tilt = -12.                                # nose up
    neck = ((0, .035, .070), (0, .075, .095), (0, .115, .11))  # from the middle of the body: base, middle, head
    neck_r = (.032, .024, .022)
    skull = .026
    beak = (.035, .010, 0.)                    # length, thickness, droop
    wing = (.10, .085, .15)                    # inner span, chord, primaries
    tail_l, tail_w, tail_n = .10, .016, 7
    leg = (.012, .006)                         # thigh and shank thickness
    hip_x, toe = .028, .035
    colours = dict(back=(.4, .3, .2), front=(.6, .5, .4), wing=(.3, .22, .16), tip=(.1, .08, .08), beak=(.2, .18, .15), leg=(.4, .3, .2), eye=(.05, .03, .02))
    detail = (.0052, 3600)
    flap_s, flap = .42, 48.
    walk_speed, run_speed, walk_s = .5, 9., .5
    stoop = 40.
    lantern = (.5, 1., .85)
    height = 1.

    def __init__(o):
        o.rig = Rig(o.bones())
        o.strikes = {}
        o.home = {"foot_" + s: o.rig.head[o.rig.at["foot_" + s]].copy() for s in "lr"}

    def bones(o):
        c = T([0, o.body_y, 0])
        w, h, l = o.body
        n = [c + T(q) for q in o.neck]
        a, chord, prim = o.wing
        o.c, o.sh = n[2], c + (w * .75, h * .45, l * .38)
        y = o.body_y
        rows = [("root", None, (0, 0, 0)), ("hips", "root", c), ("neck", "hips", n[0]), ("neck2", "neck", n[1]), ("head", "neck2", n[2]), ("jaw", "head", n[2] + (0, -o.skull * .3, o.skull * .7)), ("tail", "hips", c + (0, h * .1, -l * .85))]
        for s, k in ((1, "l"), (-1, "r")):
            f = T([s, 1, 1])
            rows += [("wing_" + k, "hips", o.sh * f), ("wing2_" + k, "wing_" + k, (o.sh + (a, 0, 0)) * f), ("wing3_" + k, "wing2_" + k, (o.sh + (a + prim * .10, 0, 0)) * f),
                     ("leg_" + k, "hips", (s * o.hip_x, y - h * .35, -l * .05)), ("shin_" + k, "leg_" + k, (s * o.hip_x, y * .52, -.16 * y)), ("foot_" + k, "shin_" + k, (s * o.hip_x, y * .035, .02 * y))]
        return rows

    def build(o):
        b = o.b = Beast(o.rig, sum(map(ord, o.name)))
        c, (w, h, l), K, s = T([0, o.body_y, 0]), o.body, o.colours, o.skull
        n = [c + T(q) for q in o.neck]
        b.ball("hips", c, (w, h, l), (o.tilt, 0, 0), k=h * .4)
        b.ball("hips", c + (0, h * .12, l * .35), (w * .92, h * .95, l * .6), (o.tilt, 0, 0), k=h * .5)
        b.limb("hips", c - (0, 0, l * .3), c + (0, h * .15, -l * 1.15), h * .62, h * .20, k=h * .5)
        b.limb("neck", n[0] - (0, h * .2, l * .15), n[1], o.neck_r[0], o.neck_r[1], k=h * .6)
        b.limb("neck2", n[1], n[2], o.neck_r[1], o.neck_r[2], k=s * .6)
        b.ball("head", n[2], (s * .86, s * .92, s * 1.12), k=s * .5)
        b.ball("leg_l", (o.hip_x, o.body_y - h * .6, -l * .08), (o.leg[0] * 1.5, h * .55, o.leg[0] * 2.1), k=h * .3)
        o.shape(b)
        b.skin(o.detail[0], o.detail[1], lambda P, N, on: o.paint(P, N, on), .35 * s, .9, PLUME)
        L, r, droop = o.beak
        q = n[2] + (0, -s * .12, s * .92)
        b.tube("head", [q - (0, 0, s * .3), q + (0, r * .2, L * .45), q + (0, -droop * L, L)], [r * 1.25, r * .85, r * .08], 8, K["beak"], HORN, 0, knots=0)
        b.tube("jaw", [q - (0, r * .7, s * .3), q + (0, -r * .6, L * .42), q + (0, -droop * L * .8 - r * .3, L * .92)], [r * .9, r * .55, r * .06], 6, T(K["beak"]) * .8, HORN, 0, knots=0)
        b.eye(tuple(n[2] + (s * .74, s * .18, s * .42)), s * .24, K["eye"], lid=T(K.get("lid", K["back"])) * .8, shine=o.shine)
        sh, fo = o.rig.head[o.rig.at["shin_l"]], o.rig.head[o.rig.at["foot_l"]]
        for sg, k in ((1, "l"), (-1, "r")):
            f = T([sg, 1, 1])
            top = o.rig.head[o.rig.at["leg_l"]]
            b.tube("leg_" + k, [(top - (0, h * .4, 0)) * f, sh * f], [o.leg[0], o.leg[1] * 1.2], 7, K["leg"], SKIN, 0, knots=.05)
            b.tube("shin_" + k, [sh * f, fo * f], [o.leg[1] * 1.25, o.leg[1]], 7, K["leg"], SKIN, 0, knots=.05)
            for ang in (-28, 0, 28, 180):
                d = turn(y=ang) @ T([0, 0, 1.]) * o.toe * (.55 if ang == 180 else 1)
                e = fo * f
                b.tube("foot_" + k, [e, e * (1, .4, 1) + d * .55, e * (1, 0, 1) + d + (0, o.leg[1] * .25, 0)], [o.leg[1] * .9, o.leg[1] * .7, o.leg[1] * .15], 5, K["leg"], SKIN, 0, knots=0)
        o.wings(b)
        t = o.rig.head[o.rig.at["tail"]]
        for i in range(o.tail_n):
            u = (i / max(o.tail_n - 1, 1) - .5) * 2
            d = turn(y=u * o.fan) @ T([0, -.12, -1.])
            b.leaf("tail", t + (u * w * .3, (1 - abs(u)) * .004 + .001 * i, 0), t + d * o.tail_l * (1 - o.fork * (1 - abs(u))), o.tail_w, .1, (0, 1, 0), mix(K["wing"], K["tip"], .35), code=PLUME, rows=6, point=0, pair=False)
        o.extra(b)
        return b.finish()

    body_mesh = build
    shine, fan, fork, slots = 0., 16., 0., .35

    def wings(o, b):
        a, chord, prim = o.wing
        K, s = o.colours, o.sh
        w = a / 8
        for i in range(9):    # secondaries, then two rows of coverts laid over them
            x = (i + .2) / 8.4 * a
            b.leaf("wing_l", s + (x, 0, chord * .22), s + (x + a * .02, -.02 * chord, -chord * (.95 - .10 * np.sin(i * 1.9) ** 2)), w * .98, .12, (0, 1, 0), mix(K["wing"], K["tip"], .25 + .1 * (i % 2)), code=PLUME, rows=6, point=0)
        for row, (z0, z1, lift) in enumerate(((.30, -.42, .05), (.38, .0, .10))):
            for i in range(8):
                x = (i + .1 + .4 * row) / 8 * a
                b.leaf("wing_l", s + (x, lift * chord * .5, chord * z0), s + (x, lift * chord, chord * z1), w * 1.05, .2, (0, 1, 0), T(mix(K["wing"], K["back"], .4 + .4 * row)) * (.9 + .2 * (i % 2)), code=PLUME, rows=5, point=0)
        for sg, k in ((1, "l"), (-1, "r")):
            f = T([sg, 1, 1])
            b.tube("wing_" + k, [(s + (-a * .1, 0, chord * .2)) * f, (s + (a * .5, chord * .04, chord * .40)) * f, (s + (a * 1.02, 0, chord * .28)) * f], [chord * .11, chord * .085, chord * .06], 7, K["back"], PLUME, .8, knots=0)
            e = s + (a, 0, 0)
            b.tube("wing2_" + k, [(e + (-a * .03, 0, chord * .28)) * f, (e + (prim * .25, 0, chord * .24)) * f, (e + (prim * .5, 0, chord * .08)) * f], [chord * .085, chord * .06, chord * .015], 6, K["back"], PLUME, .8, knots=0)
        for i in range(9):    # primaries: a fan from trailing edge to wingtip
            u = i / 8
            ang = np.radians(-8 + 84 * u)
            L = prim * (.62 + .42 * np.sin(np.pi * (.25 + u * .45)))
            base = s + (a + prim * .16 * u, .002 * i * a, chord * (.10 + .08 * u))
            b.leaf("wing2_l" if u < .5 else "wing3_l", base, base + T([np.sin(ang), .0, -np.cos(ang)]) * L, w * (1.05 - o.slots * u), .1, (0, 1, 0), mix(K["wing"], K["tip"], .45 + .5 * u), code=PLUME, rows=6, point=0)
        for i in range(6):
            u = i / 5
            ang = np.radians(-8 + 74 * u)
            base = s + (a + prim * .12 * u, .06 * chord, chord * (.18 + .06 * u))
            b.leaf("wing2_l" if u < .5 else "wing3_l", base, base + T([np.sin(ang), 0, -np.cos(ang)]) * prim * .46, w * 1., .2, (0, 1, 0), T(mix(K["wing"], K["back"], .4)) * (.9 + .2 * (i % 2)), code=PLUME, rows=5, point=0)

    def shape(o, b):
        pass

    def extra(o, b):
        pass

    def paint(o, P, N, on):
        K = o.colours
        c = mix(K["back"], T(K["back"]) * 1.4, sm(-.3, .6, fractal(P * 1.2 / o.skull, 3)))
        c = mix(c, K["front"], sm(.15, -.45, N[:, 1] - .35 * N[:, 2]))
        return c

    # --- posing
    def fold(o, p, open_, up=0., sweep=0., tuck=0.):
        """open_ 0 folded, 1 spread; up: degrees the wings are raised."""
        a, chord, prim = o.wing
        h = o.body[1]
        c = 1 - open_
        for s, k in ((1, "l"), (-1, "r")):
            p.m("wing_" + k, x=s * o.body[0] * .04 * c, y=h * .42 * c, z=-o.body[2] * .10 * c)
            p.face("wing_" + k, p.world("hips")[0] @ turn(x=-13 * c, y=s * (-13 * c + sweep * open_)) @ turn(z=s * (-84 * c + up * open_)) @ turn(x=(4 * c)))
            p.m("wing2_" + k, x=-s * a * .52 * c, y=chord * .10 * c)
            p.r("wing3_" + k, y=s * 40 * c)
            p.r("wing2_" + k, y=s * (24 * c + (30 * tuck + sweep * .6) * open_), z=s * up * .35 * open_)

    def stand(o, p, moved=None, turned=None):
        for s in "lr":
            k = "foot_" + s
            p.ik("leg_" + s, "shin_" + s, k, o.home[k] + (T(moved[k], float) if moved and k in moved else 0), (0, 0, -1), turn(x=(turned or {}).get(k, 0.)))

    def trail(o, p, k=1.):
        for s in "lr":
            p.r("leg_" + s, x=70 * k).r("shin_" + s, x=20 * k).r("foot_" + s, x=60 * k)

    def clips(o):
        rows = {"idle": (5., o.idle, True), "walk": (o.walk_s, o.walk, True), "run": (o.walk_s * .55, o.walk, True), "graze": (4., o.peck, True), "look": (4., o.alert, True), "lie": (5., o.roost, True), "fly": (o.flap_s, o.fly, True), "glide": (3., o.glide, True),
                "takeoff": (.55, o.takeoff, False), "flinch": (.4, o.flinch, False), "die": (1.1, o.fall, False)}
        rows.update(o.attacks())
        return {k: bake(o.rig, fn, s, 30, loop) for k, (s, fn, loop) in rows.items()}

    def attacks(o):
        return {}

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        look = np.round(np.sin(a) * 1.4 + np.sin(a * 2 + 1)) / 2  # birds look in jumps
        p.m("hips", y=.006 * o.body_y * np.sin(a * 2)).r("neck", y=14 * look).r("head", y=22 * look, z=6 * look).r("tail", x=-8 * max(0, np.sin(a * 3)) ** 8)
        o.fold(p, 0)
        o.stand(p)

    def alert(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=.05 * o.body_y).r("hips", x=-12).r("neck", x=-8).r("head", x=14, y=26 * np.sign(np.sin(a)) * min(1, abs(np.sin(a)) * 6))
        o.fold(p, 0)
        o.stand(p)

    def walk(o, p, t, u):
        a = 2 * np.pi * u
        st = o.walk_speed * o.walk_s * .6
        m, r = {}, {}
        for s, ph in (("l", 0), ("r", .5)):
            z, y, sw = step(u + ph, .6, st, .28 * o.body_y)
            m["foot_" + s] = (0, y, z)
            r["foot_" + s] = 0 if sw < 0 else 50 * np.sin(np.pi * sw)
        p.m("hips", y=.02 * o.body_y * np.sin(a * 2)).r("hips", z=3 * np.sin(a))
        p.m("head", z=.5 * o.skull * np.sin(a * 2)).r("neck", x=4 * np.sin(a * 2))
        o.fold(p, 0)
        o.stand(p, m, r)

    def peck(o, p, t, u):
        k = float(ramp(t, (0, 0), (.5, 1), (2.6, 1), (3.2, 0), (4, 0)))
        j = max(0, np.sin(t * 11)) ** 2 * k
        p.r("hips", x=o.stoop * k).m("hips", y=-.10 * o.body_y * k).r("neck", x=(30 + 12 * j) * k).r("neck2", x=24 * k).r("head", x=(4 + 8 * j) * k, y=10 * np.sin(t * 2.3) * k).r("tail", x=-10 * k)
        o.fold(p, 0)
        o.stand(p)

    def roost(o, p, t, u):
        p.m("hips", y=-.52 * o.body_y + o.body[1] * .3 + .003 * np.sin(2 * np.pi * u)).r("neck", x=-20, y=60).r("neck2", x=20, y=50).r("head", x=16, y=20)
        o.fold(p, 0)
        o.stand(p)

    def fly(o, p, t, u):
        a = 2 * np.pi * u
        up = o.flap * np.sin(a) + 8
        p.m("hips", y=-.18 * o.body_y * np.sin(a - .5) * .5)
        o.level(p)
        o.fold(p, 1, up, 6 * np.cos(a), .9 * max(0, np.cos(a)))
        for s, k in ((1, "l"), (-1, "r")):
            p.r("wing2_" + k, z=s * o.flap * .45 * np.sin(a - 1.1))
        o.trail(p)

    def level(o, p):
        p.r("hips", x=6)

    def glide(o, p, t, u):
        a = 2 * np.pi * u
        o.level(p)
        o.fold(p, 1, 9 + 2 * np.sin(a), 0)
        p.r("hips", z=3 * np.sin(a)).r("tail", z=-6 * np.sin(a))
        o.trail(p)

    def takeoff(o, p, t, u):
        g = float(ramp(t, (0, 0), (.16, 1), (.30, 0)))
        op = float(ramp(t, (.10, 0), (.30, 1)))
        p.m("hips", y=(-.24 * g + .10 * op) * o.body_y).r("hips", x=-26 * op * (1 - u))
        o.fold(p, op, float(ramp(t, (.15, 0), (.32, 70), (.50, -35), (.55, -20))))
        if op < .6:
            o.stand(p)
        else:
            o.trail(p, (op - .6) / .4)

    def flinch(o, p, t, u):
        k = np.exp(-t * 8) * (1 - np.exp(-t * 60))
        p.m("hips", y=-.12 * o.body_y * k).r("hips", x=-16 * k, z=14 * k).r("head", x=20 * k)
        o.fold(p, .45 * k, 30)
        o.stand(p)

    def fall(o, p, t, u):
        k = float(hit(t, (0, 0), (.55, 1, "in"), (1.1, 1)))
        p.m("root", y=(o.body[0] * .9) * k).r("root", z=-86 * k)
        p.m("hips", x=-(o.body_y * .0) * k)
        p.r("neck", x=26 * k, y=20 * k).r("head", x=20 * k)
        o.fold(p, .5 * k, 20 * k)
        for s in "lr":
            p.r("leg_" + s, x=40 * k).r("shin_" + s, x=-60 * k)
        if k < .02:
            o.stand(p)

    def facts(o):
        return {"walk": o.walk_speed, "run": o.run_speed, "strikes": o.strikes, "size": o.height, "lantern": o.lantern, "nose": [float(x) for x in o.c], "flies": True}


class Heron(Bird):
    """Still as a post in the shallows until it is not."""
    name = "heron"
    height = .95
    body_y, body = .56, (.085, .10, .19)
    tilt = -16.
    neck = ((0, .075, .155), (0, .28, .13), (0, .42, .22))
    neck_r = (.050, .026, .024)
    skull = .036
    beak = (.155, .013, .02)
    wing = (.34, .27, .42)
    tail_l, tail_w = .15, .03
    leg = (.020, .0095)
    hip_x, toe = .045, .085
    colours = dict(back=(.42, .47, .53), front=(.86, .84, .80), wing=(.36, .40, .47), tip=(.10, .11, .15), beak=(.72, .52, .20), leg=(.42, .38, .26), eye=(.75, .62, .15), lid=(.2, .2, .24))
    detail = (.0095, 5500)
    flap_s, flap = 1.05, 36.
    walk_speed, run_speed, walk_s = .42, 8., 1.5

    def paint(o, P, N, on):
        c = super().paint(P, N, on)
        k = on("neck", "neck2", "head")
        c = mix(c, (.84, .83, .80), k)
        streak = sm(.55, .8, noise(P * (70, 14, 70))) * sm(.4, .8, N[:, 2]) * on("neck", "neck2")
        c = mix(c, (.18, .19, .24), streak * .8)
        crown = on("head") * sm(.012, .022, P[:, 1] - o.c[1]) + on("head") * sm(.012, .003, np.abs(P[:, 1] - o.c[1] - .012)) * sm(.0, -.02, P[:, 2] - o.c[2])
        return mix(c, (.09, .10, .14), np.clip(crown, 0, 1))

    def extra(o, b):
        c = o.c
        b.tuft("head", [(c + (q * .012, .022, -.028), (q * .1, -.25, -1)) for q in (1, -1)], .16, .005, (.09, .10, .14), droop=.5, count=2, spread=.1, code=PLUME)
        b.tuft("neck", [(o.rig.head[o.rig.at["neck"]] + (q, .0, .035), (0, -1, .35)) for q in (-.02, 0, .02)], .16, .006, (.80, .79, .77), (.92, .92, .92), droop=.4, count=5, spread=.3, code=PLUME)

    def level(o, p):
        p.r("hips", x=14).r("neck", x=-62).r("neck2", x=128).r("head", x=-72)

    def trail(o, p, k=1.):
        for s in "lr":
            p.r("leg_" + s, x=78 * k).r("shin_" + s, x=-8 * k).r("foot_" + s, x=70 * k)

    def peck(o, p, t, u):
        """Long stillness, then the spear."""
        lean = float(ramp(t, (0, 0), (.9, 1), (3.4, 1), (4, 0)))
        k = float(hit(t, (2.1, 0), (2.24, 1, "in"), (2.6, .9), (3.1, 0)))
        p.r("hips", x=16 * lean + 14 * k).r("neck", x=-8 * lean + 74 * k).r("neck2", x=34 * lean + 22 * k).r("head", x=-10 * lean - 40 * k).r("jaw", x=16 * float(hit(t, (2.12, 0), (2.2, 1), (2.3, 0))))
        o.fold(p, 0)
        o.stand(p, {"foot_l": (0, 0, .08 * lean)})

    def roost(o, p, t, u):
        p.m("hips", y=.003 * np.sin(2 * np.pi * u)).r("neck", x=-50).r("neck2", x=106).r("head", x=-46)
        o.fold(p, 0)
        o.stand(p, {"foot_l": (0, .26, .02)}, {"foot_l": 70})


class Grouse(Bird):
    """Brown as the bracken it sits in; goes up under your feet like a door slamming."""
    name = "mossgrouse"
    height = .38
    body_y, body = .185, (.082, .088, .135)
    neck = ((0, .06, .085), (0, .10, .115), (0, .145, .13))
    neck_r = (.050, .036, .032)
    skull = .033
    beak = (.026, .012, .25)
    wing = (.12, .12, .13)
    tail_l, tail_w, tail_n = .15, .022, 9
    leg = (.022, .009)
    hip_x, toe = .038, .045
    colours = dict(back=(.36, .25, .15), front=(.52, .42, .30), wing=(.34, .24, .15), tip=(.14, .10, .08), beak=(.16, .14, .12), leg=(.46, .38, .28), eye=(.06, .03, .02))
    detail = (.0072, 4200)
    flap_s, flap = .17, 58.
    walk_speed, run_speed, walk_s = .45, 11., .42

    def paint(o, P, N, on):
        c = super().paint(P, N, on)
        bars = sm(.1, .5, np.sin(P[:, 2] * 190 + noise(P * 40) * 3))
        c = mix(c, (.13, .09, .07), bars * .55 * sm(-.5, .3, N[:, 1]))
        moss = sm(.1, .5, fractal(P * 15, 3)) * sm(.2, .8, N[:, 1])
        c = mix(c, (.26, .30, .12), moss * .7)
        return mix(c, (.72, .22, .12), on("head") * sm(.012, .006, np.linalg.norm((P - o.c) * (0, 1, 1) - (0, .022, .012), axis=1)))


class Rook(Bird):
    """Keeps company. Settles in a crowd, goes up in a crowd."""
    name = "rook"
    height = .42
    body_y, body = .20, (.056, .064, .12)
    neck = ((0, .040, .085), (0, .075, .115), (0, .110, .140))
    neck_r = (.040, .034, .030)
    skull = .031
    beak = (.058, .013, .12)
    wing = (.17, .135, .26)
    tail_l, tail_w = .14, .020
    leg = (.014, .0065)
    toe = .045
    colours = dict(back=(.085, .085, .125), front=(.11, .11, .16), wing=(.075, .08, .125), tip=(.045, .045, .07), beak=(.42, .40, .38), leg=(.10, .09, .10), eye=(.04, .03, .03))
    detail = (.0066, 3200)
    flap_s, flap = .52, 46.
    walk_speed, run_speed, walk_s = .4, 9., .5


class Duskowl(Bird):
    """Round-faced and noiseless; its face catches lamplight. A working design."""
    name = "duskowl"
    height = .5
    body_y, body = .20, (.088, .115, .10)
    tilt = -58.
    neck = ((0, .085, .030), (0, .115, .040), (0, .165, .045))
    neck_r = (.075, .068, .062)
    skull = .072
    beak = (.026, .010, .9)
    wing = (.21, .20, .27)
    tail_l, tail_w = .13, .026
    leg = (.022, .013)
    hip_x, toe = .038, .042
    fan = 12.
    slots = .1
    colours = dict(back=(.46, .36, .28), front=(.80, .72, .60), wing=(.42, .33, .26), tip=(.20, .16, .16), beak=(.26, .22, .20), leg=(.72, .64, .52), eye=(.10, .05, .02))
    detail = (.0082, 5200)
    flap_s, flap = .72, 44.
    walk_speed, run_speed, walk_s = .25, 7., .7
    shine = .35
    lantern = (1., .72, .35)

    def shape(o, b):
        b.both("head", tuple(o.c + (.034, .006, .048)), (.040, .046, .024), k=.02)

    def paint(o, P, N, on):
        c = super().paint(P, N, on)
        c = mix(c, (.22, .17, .15), sm(.45, .75, noise(P * (60, 22, 60))) * .75)
        d = P - o.c
        disc = on("head") * sm(.022, .04, d[:, 2])
        r = np.sqrt((np.abs(d[:, 0]) - .034) ** 2 + (d[:, 1] - .006) ** 2)
        c = mix(c, (.90, .84, .72), disc)
        c = mix(c, (.24, .16, .12), disc * sm(.036, .044, r) * sm(.058, .050, r))
        return mix(c, (.40, .28, .20), disc * sm(.022, .010, r) * .7)

    def extra(o, b):
        for q in (1, -1):
            b.leaf("head", o.c + (q * .036, .055, .012), o.c + (q * .072, .125, -.020), .014, .3, (0, .2, 1), (.30, .22, .18), code=PLUME, rows=5, pair=False)

    def build(o):
        o.eye_at = None
        return super().build()

    body_mesh = build

    def level(o, p):
        p.r("hips", x=52).r("neck", x=-34).r("head", x=-16)


ALL = [Heron, Grouse, Rook, Duskowl]
