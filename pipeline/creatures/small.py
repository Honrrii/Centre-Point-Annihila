"""Low bodies on sprawling legs: lizard, frog, and the thing in the cave."""
from flesh import *  # noqa: F403
from rig import *  # noqa: F403

T = np.array


class Sprawl:
    """A backbone of joints from hips to head and any number of leg pairs."""
    name = ""
    height = .1
    lantern = (.5, 1., .85)
    code = SKIN
    detail = (.004, 4000)
    spine = ()     # (bone, parent, place)
    legs = ()      # (name, bone it hangs from, hip, knee, foot, phase)
    bend = (0, 1, 0)
    walk_speed, run_speed, walk_s, run_s = .3, 2., .5, .22
    lift = .2
    soft = .01
    sway = 10.

    def __init__(o):
        rows = [("root", None, (0, 0, 0))] + [(n, p, at) for n, p, at in o.spine]
        for n, on, a, b, c, _ in o.legs:
            for s, k in ((1, "l"), (-1, "r")):
                f = T([s, 1, 1])
                rows += [("%s_%s" % (n, k), on, T(a) * f), ("%sb_%s" % (n, k), "%s_%s" % (n, k), T(b) * f), ("%sc_%s" % (n, k), "%sb_%s" % (n, k), T(c) * f)]
        o.rig = Rig(rows)
        o.strikes = {}
        o.nose = o.rig.head[o.rig.at["head"]]

    def body(o):
        b = Beast(o.rig, sum(map(ord, o.name)))
        o.clay(b)
        b.skin(o.detail[0], o.detail[1], lambda P, N, on: o.paint(P, N, on), o.soft, .3, o.code)
        o.extra(b)
        return b.finish()

    def extra(o, b):
        pass

    def feet(o, p, moved=None, only=None):
        for n, on, a, b, c, _ in o.legs:
            for s, k in ((1, "l"), (-1, "r")):
                e = "%sc_%s" % (n, k)
                at = T(c) * (s, 1, 1) + (T(moved.get(e, (0, 0, 0))) if moved else 0)
                bend = T(o.bend) * (s, 1, 1) + T([s * .4, 0, 0])
                p.ik("%s_%s" % (n, k), "%sb_%s" % (n, k), e, at, bend)

    def walk(o, p, t, u, speed=None, s=None):
        speed, s = speed or o.walk_speed, s or o.walk_s
        a = 2 * np.pi * u
        moved = {}
        for n, on, *_, ph in o.legs:
            for k, off in (("l", 0), ("r", .5)):
                z, y, sw = step(u + ph + off, .55, speed * s * .55, o.lift * o.height)
                moved["%sc_%s" % (n, k)] = (0, y, z)
        o.wave(p, a, 1.)
        o.feet(p, moved)

    def wave(o, p, a, k):
        names = [n for n, *_ in o.spine if n not in ("jaw",)]
        for i, n in enumerate(names):
            p.r(n, y=o.sway * k * np.sin(a - i * .75) * (.5 if n == "hips" else 1))

    def run(o, p, t, u):
        o.walk(p, t, u, o.run_speed, o.run_s)

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=.02 * o.height * np.sin(a * 2)).r("head", y=16 * np.sin(a), x=-4)
        o.feet(p)

    look = idle
    graze = idle

    def lie(o, p, t, u):
        p.m("hips", y=-.18 * o.height).r("head", x=6)
        o.feet(p)

    def flinch(o, p, t, u):
        k = np.exp(-t * 7) * (1 - np.exp(-t * 60))
        p.m("hips", y=-.15 * o.height * k, z=-.4 * o.height * k).r("head", x=-20 * k, y=16 * k)
        o.feet(p)

    def die(o, p, t, u):
        k = float(hit(t, (0, 0), (.6, 1, "in"), (1.2, 1)))
        p.m("root", y=o.height * .75 * k).r("root", z=172 * k)
        for n, *_ in o.legs:
            for s in "lr":
                p.r(n + "_" + s, z=(-40 if s == "l" else 40) * k).r(n + "b_" + s, z=(-70 if s == "l" else 70) * k)

    def clips(o):
        rows = {"idle": (5., o.idle, True), "walk": (o.walk_s, o.walk, True), "run": (o.run_s, o.run, True), "graze": (5., o.graze, True), "look": (4., o.look, True), "lie": (5., o.lie, True), "flinch": (.45, o.flinch, False), "die": (1.2, o.die, False)}
        rows.update(o.attacks())
        return {k: bake(o.rig, fn, s, 30, loop) for k, (s, fn, loop) in rows.items()}

    def attacks(o):
        return {}

    def facts(o):
        return {"walk": o.walk_speed, "run": o.run_speed, "strikes": o.strikes, "size": o.height, "lantern": o.lantern, "nose": [float(x) for x in o.nose]}


class Lizard(Sprawl):
    """Suns itself on warm rock and is gone before your shadow lands."""
    name = "emberskink"
    height = .07
    spine = (("hips", "root", (0, .032, -.05)), ("spine", "hips", (0, .034, .0)), ("chest", "spine", (0, .035, .05)), ("head", "chest", (0, .040, .085)), ("tail", "hips", (0, .030, -.075)), ("tail2", "tail", (0, .020, -.13)), ("tail3", "tail2", (0, .012, -.19)))
    legs = (("f", "chest", (.020, .034, .052), (.050, .042, .040), (.062, .004, .062), 0.), ("h", "hips", (.020, .032, -.050), (.056, .042, -.030), (.066, .004, -.062), .5))
    detail = (.0034, 4200)
    walk_speed, run_speed, walk_s, run_s = .22, 2.6, .5, .16

    def clay(o, b):
        b.ball("hips", (0, .032, -.045), (.020, .017, .036), k=.02)
        b.ball("spine", (0, .034, .005), (.024, .019, .045), k=.02)
        b.ball("chest", (0, .035, .052), (.021, .018, .030), k=.02)
        b.limb("chest", (0, .036, .06), (0, .040, .085), .015, .013, k=.012)
        b.ball("head", (0, .041, .100), (.0165, .012, .021), k=.008)
        b.ball("head", (0, .038, .118), (.010, .0075, .014), k=.010)
        for x, r, a, c in (("tail", .014, (0, .030, -.075), (0, .020, -.13)), ("tail2", .009, (0, .020, -.13), (0, .012, -.19)), ("tail3", .0055, (0, .012, -.19), (.0, .007, -.27))):
            b.limb(x, a, c, r, r * .62, k=.01)
        for n, _, a, k, f, _ in o.legs:
            b.limb(n + "_l", a, k, .0085, .006, k=.006)
            b.limb(n + "b_l", k, f, .006, .0040, k=.003)
            b.ball(n + "c_l", f, (.0055, .0035, .008), k=.003)

    def paint(o, P, N, on):
        c = mix((.30, .20, .13), (.44, .30, .18), sm(-.3, .5, fractal(P * 40, 3)))
        line = sm(.0045, .002, np.abs(np.abs(P[:, 0]) - .010)) * sm(.1, .6, N[:, 1])
        c = mix(c, (.92, .60, .18), line * on("hips", "spine", "chest", "head", "tail"))
        c = mix(c, (.82, .28, .10), on("tail2", "tail3") + .5 * on("tail"))
        return mix(c, (.78, .68, .50), sm(-.1, -.7, N[:, 1]))

    def extra(o, b):
        b.eye((.0125, .046, .106), .0040, (.06, .03, .01), lid=(.30, .20, .12))
        for s, k in ((1, "l"), (-1, "r")):
            for n, _, a, q, f, _ in o.legs:
                for i in range(4):
                    d = turn(y=s * (-30 + i * 28)) @ T([0, 0, 1.]) * .016
                    e = T(f) * (s, 1, 1)
                    b.tube(n + "c_" + k, [e, e + d + (0, -.0028, 0)], [.0018, .0006], 4, (.30, .20, .13), SKIN, 0, knots=0)

    def look(o, p, t, u):
        """Push-ups, by which skinks settle most arguments."""
        a = 2 * np.pi * u
        k = max(0, np.sin(a * 5)) * (np.sin(a) > 0)
        p.m("hips", y=.006 * k).r("spine", x=-9 * k).r("head", x=-10 * k)
        o.feet(p)


class Frog(Sprawl):
    name = "bellfrog"
    height = .065
    spine = (("hips", "root", (0, .024, -.026)), ("chest", "hips", (0, .032, .010)), ("head", "chest", (0, .040, .026)), ("sac", "head", (0, .028, .034)))
    legs = (("f", "chest", (.020, .028, .016), (.034, .018, .008), (.030, .003, .028), 0.), ("h", "hips", (.016, .022, -.030), (.048, .020, .010), (.036, .003, -.026), 0.))
    detail = (.0025, 4200)
    walk_speed, run_speed, walk_s, run_s = .5, 1.6, .75, .5
    lantern = (.55, 1., .5)

    def clay(o, b):
        b.ball("hips", (0, .024, -.020), (.019, .015, .022), (-24, 0, 0), k=.012)
        b.ball("chest", (0, .030, .008), (.024, .018, .024), (-20, 0, 0), k=.012)
        b.ball("head", (0, .037, .032), (.021, .0125, .019), k=.010)
        b.both("head", (.0125, .048, .030), .0072, k=.004)
        b.ball("sac", (0, .026, .034), (.014, .009, .012), k=.006)
        for n, _, a, k, f, _ in o.legs:
            hind = n == "h"
            b.limb(n + "_l", a, k, .0105 if hind else .006, .007 if hind else .0045, k=.006)
            b.limb(n + "b_l", k, f, .007 if hind else .0045, .0035, k=.003)
            b.ball(n + "c_l", (f[0] * 1.02, .003, f[2] + (.010 if hind else .004)), (.006, .0028, .015 if hind else .007), k=.003)

    def paint(o, P, N, on):
        c = mix((.16, .34, .14), (.34, .52, .18), sm(-.3, .5, fractal(P * 55, 3)))
        c = mix(c, (.10, .18, .10), sm(.48, .62, noise(P * 95)) * sm(0, .5, N[:, 1]))
        c = mix(c, (.80, .76, .52), sm(.05, -.4, N[:, 1]))
        return mix(c, (.92, .74, .30), on("sac") * .7)

    def extra(o, b):
        b.eye((.0138, .0482, .0325), .0062, (.70, .48, .10), lid=(.22, .36, .14), slit=.3)

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        k = max(0, np.sin(a * 2)) ** 2
        p.m("sac", y=-.006 * k, z=.010 * k).m("hips", y=.0008 * np.sin(a * 6))
        o.feet(p)

    look = graze = lie = idle

    def hop(o, p, t, u, far):
        g = float(ramp(u, (0, 0), (.22, 1), (.32, 0)))
        a = float(np.clip((u - .28) / .50, 0, 1))
        up = np.sin(np.pi * a)
        p.m("hips", y=(-.008 * g + .055 * up)).r("hips", x=(8 * g - 34 * up * (1 - a) + 16 * up * a))
        k = float(ramp(u, (.26, 0), (.36, 1), (.62, 1), (.80, 0)))
        o.feet(p, {"hc_l": (-.012 * k, .040 * up, -.075 * k), "hc_r": (.012 * k, .040 * up, -.075 * k), "fc_l": (0, .055 * up, (.02 * a - .02) * k), "fc_r": (0, .055 * up, (.02 * a - .02) * k)})

    def walk(o, p, t, u):
        o.hop(p, t, u, 1)

    run = walk


class Crawler(Sprawl):
    """Six legs, no eyes, and an opinion about your lantern. Lives where the rain
    has never been. It feels its way with two long whips and folds the front pair
    of legs like a pocket knife. A working design, name included."""
    name = "gloomcrawler"
    height = .72
    code = SKIN
    detail = (.016, 9000)
    spine = (("hips", "root", (0, .44, -.25)), ("spine", "hips", (0, .47, .0)), ("chest", "spine", (0, .47, .28)), ("head", "chest", (0, .47, .50)), ("jaw_l", "head", (.05, .42, .62)), ("jaw_r", "head", (-.05, .42, .62)), ("whip_l", "head", (.06, .53, .62)), ("whip_r", "head", (-.06, .53, .62)), ("tail", "hips", (0, .45, -.50)), ("tail2", "tail", (0, .42, -.78)))
    legs = (("a", "chest", (.15, .42, .30), (.40, .60, .50), (.42, .02, .82), 0.), ("m", "spine", (.16, .42, .02), (.48, .62, .05), (.62, .02, .08), .5), ("h", "hips", (.15, .41, -.24), (.42, .60, -.42), (.52, .02, -.62), 0.))
    walk_speed, run_speed, walk_s, run_s = 1.1, 4.6, .8, .34
    lift = .28
    soft = .035
    sway = 4.
    lantern = (.45, .85, 1.)

    def __init__(o):
        super().__init__()
        o.nose = T([0, .46, .74])

    def clay(o, b):
        b.ball("hips", (0, .45, -.27), (.215, .185, .28), k=.06)
        b.ball("spine", (0, .47, .0), (.19, .165, .22), k=.05)
        b.ball("chest", (0, .47, .27), (.225, .19, .21), k=.06)
        b.ball("head", (0, .47, .54), (.150, .115, .18), (8, 0, 0), k=.05)
        b.limb("tail", (0, .45, -.45), (0, .42, -.78), .15, .085, k=.06)
        b.limb("tail2", (0, .42, -.78), (0, .36, -1.10), .085, .015, k=.04)
        for n, _, a, k, f, _ in o.legs:
            b.limb(n + "_l", a, k, .092 if n == "a" else .078, .046, k=.05)
            b.limb(n + "b_l", k, f, .056 if n == "a" else .044, .013, k=.02)

    def paint(o, P, N, on):
        c = mix((.52, .47, .50), (.72, .65, .64), sm(-.3, .5, fractal(P * 6, 3)))
        c = mix(c, (.50, .30, .36), sm(.45, .7, noise(P * 9 + 4)) * .5)
        c = mix(c, (.20, .17, .24), sm(.2, .9, N[:, 1]) * .55)
        tips = np.clip(on("ab_l", "ab_r", "mb_l", "mb_r", "hb_l", "hb_r"), 0, 1)
        return mix(c, (.14, .12, .17), tips * sm(.55, .15, P[:, 1]))

    def extra(o, b):
        # Plates down the back, each lapping the next like slate.
        for i in range(9):
            z = .62 - i * .155
            bone = "head" if z > .45 else "chest" if z > .14 else "spine" if z > -.12 else "hips" if z > -.42 else "tail"
            w = .215 * (1 - .55 * abs(i - 3.4) / 5)
            b.rock(bone, (0, .610 - .016 * abs(i - 3), z), (w, .055, .125), (-10, 0, 0), T((.20, .18, .25)) * b.R.uniform(.85, 1.2), HORN, 0, n=3, cuts=4, rough=.03)
            for q in (1, -1):
                if 0 < i < 8:
                    b.rock(bone, (q * w * .80, .575 - .016 * abs(i - 3), z - .06), (.018, .015, .026), (0, 0, 0), (.4, .9, 1.), LIGHT, 0, n=1, cuts=0, glow=.8)
        for s, k in ((1, "l"), (-1, "r")):
            f = T([s, 1, 1])
            b.tube("jaw_" + k, [T((.05, .42, .62)) * f, T((.12, .39, .72)) * f, T((.085, .37, .84)) * f, T((.02, .37, .88)) * f], [.024, .022, .013, .002], 8, (.15, .11, .14), HORN, 0, knots=.04)
            b.tube("whip_" + k, [T((.06, .53, .62)) * f, T((.22, .74, .82)) * f, T((.40, .72, 1.12)) * f, T((.52, .52, 1.36)) * f], [.012, .008, .005, .002], 6, (.46, .38, .42), SKIN, 0, knots=0)
            for n, _, a, q, e, _ in o.legs:
                e = T(e) * f
                b.tube(n + "b_" + k, [e + (T(q) * f - e) * .30, e + (T(q) * f - e) * .10, e - (0, .02, 0)], [.026, .017, .002], 6, (.10, .08, .11), HORN, 0, knots=0)
            for i in range(3):  # small teeth inside the scythe legs
                at = T(o.legs[0][3]) * (.75 - .2 * i) + T(o.legs[0][4]) * (.25 + .2 * i)
                b.tube("ab_" + k, [at * f, (at + (-.065, -.01, .05)) * f], [.018, .001], 5, (.10, .08, .11), HORN, 0, knots=0)

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=.012 * np.sin(a * 2)).r("head", y=10 * np.sin(a))
        o.whips(p, t, 1)
        o.feet(p)

    look = graze = idle

    def whips(o, p, t, k):
        for s, n in ((1, "l"), (-1, "r")):
            p.r("whip_" + n, x=13 * np.sin(t * 2 * np.pi * .8 + s) * k, y=17 * np.sin(t * 2 * np.pi * .6 + s * 2) * k)

    def walk(o, p, t, u, speed=None, s=None):
        a = 2 * np.pi * u
        for q, n in ((1, "l"), (-1, "r")):
            p.r("whip_" + n, x=9 * np.sin(a + q), y=12 * np.sin(a + q * 2))
        p.m("hips", y=.014 * np.sin(a * 2))
        super().walk(p, t, u, speed, s)

    def lie(o, p, t, u):
        p.m("hips", y=-.28 + .006 * np.sin(2 * np.pi * u)).r("tail", y=30).r("tail2", y=40)
        o.feet(p, {n + "c_" + k: ((-.16 if k == "l" else .16), 0, 0) for n in "amh" for k in "lr"})

    def rear(o, p, k):
        p.r("hips", x=-16 * k).m("hips", y=.02 * k).r("spine", x=-14 * k).r("chest", x=-16 * k).r("head", x=30 * k).r("jaw_l", y=30 * k).r("jaw_r", y=-30 * k)

    def threaten(o, p, t, u):
        k = float(ramp(t, (0, 0), (.4, 1), (1.6, 1), (2, 0)))
        o.rear(p, k)
        o.whips(p, t * 2, 1)
        s = .05 * np.sin(t * 20) * k
        o.feet(p, {"ac_l": (.10 * k, (.75 + s) * k, .05 * k), "ac_r": (-.10 * k, (.75 - s) * k, .05 * k)})

    def stagger(o, p, t, u):
        k = float(hit(t, (0, 0), (.25, 1, "in"), (.7, .9), (1.3, 0)))
        p.m("hips", y=-.20 * k, z=-.12 * k).r("hips", z=12 * k).r("chest", y=14 * k).r("head", x=22 * k)
        o.feet(p)

    def attacks(o):
        o.strikes = {"scythe": dict(time=1.05, start=.46, end=.62, next=.9), "bite": dict(time=.95, start=.42, end=.56, next=.8)}
        return {"threaten": (2., o.threaten, False), "stagger": (1.3, o.stagger, False), "scythe": (1.05, o.scythe, False), "bite": (.95, o.bite, False)}

    def scythe(o, p, t, u):
        """Both front legs up, open, and shut."""
        up = float(hit(t, (0, 0), (.40, 1), (.46, 1), (.58, 0, "in"), (1.05, 0)))
        on = float(hit(t, (.44, 0), (.58, 1, "in"), (.75, .9), (1.05, 0)))
        o.rear(p, up)
        p.m("hips", z=-.10 * up + .20 * on)
        o.feet(p, {"ac_l": (.12 * up - .34 * on, .85 * up + .25 * on, .02 * up + .42 * on), "ac_r": (-.12 * up + .34 * on, .85 * up + .25 * on, .02 * up + .42 * on)})

    def bite(o, p, t, u):
        k = float(hit(t, (0, 0), (.36, -1), (.50, 1, "in"), (.62, .9), (.95, 0)))
        b, f = max(-k, 0), max(k, 0)
        p.m("hips", z=-.14 * b + .30 * f, y=-.05 * b).r("chest", x=-10 * b + 6 * f).r("head", x=12 * b - 12 * f)
        j = float(ramp(t, (0, 0), (.36, 1), (.48, 1), (.54, -.3), (.95, 0)))
        p.r("jaw_l", y=38 * j).r("jaw_r", y=-38 * j)
        o.feet(p)

    def die(o, p, t, u):
        """Legs draw in; it goes down like a dropped umbrella."""
        k = float(hit(t, (0, 0), (.7, 1, "in"), (1.2, 1)))
        p.m("hips", y=-.32 * k).r("hips", z=14 * k).r("head", x=20 * k).r("tail", y=34 * k).r("tail2", y=30 * k)
        o.feet(p, {n + "c_" + s: ((-.30 if s == "l" else .30) * k, .05 * k, 0) for n in "amh" for s in "lr"})
