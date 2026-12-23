"""The deer of the woods: hinds, stags and their young, and the one thing in
these woods that used to be a stag."""
from quad import *  # noqa: F403

RED, DARK, CREAM = (.42, .27, .16), (.22, .13, .08), (.74, .62, .46)


class Hind(Quad):
    name = "deer_hind"
    H, Hh, L = 1.02, 1.05, .78
    chest, belly, rump = (.15, .23), (.165, .19), (.145, .20)
    neck = ((0, .94, .10), (0, 1.17, .24), (0, 1.42, .33))
    neck_r = (.125, .078, .066)
    skull, muzzle, nose_down = .078, (.17, .050, .031), .42
    legs = (.075, .044, .031, .021, .025)
    thigh = .105
    tail = ((-.05, .16), .024)
    walk_speed, run_speed, walk_s, run_s = 1.15, 8.0, 1.05, .56
    detail = (.013, 9500)
    red, dark = RED, DARK
    young = 0.

    def shape(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.both("head", tuple(c + f * s * .55 + up * s * .32 + (s * .52, 0, 0)), s * .34, k=s * .3)   # brow over the eye
        b.both("head", tuple(o.nose - f * .012 + up * .006 + (.017, 0, 0)), .012, k=.012)

    def paint(o, P, N, on):
        y, z = P[:, 1] / o.H, P[:, 2]
        n = fractal(P * 5 / o.H, 3)
        c = mix(o.red, T(o.red) * 1.35, sm(-.4, .8, n))
        c = mix(c, o.dark, sm(.55, 1., N[:, 1]) * sm(.75, .98, y) * (1 - on("neck2", "head")) * .75)     # a dark line down the back
        c = mix(c, CREAM, sm(.0, -.75, N[:, 1]) * sm(.42, .55, y) * .85)                       # pale below
        c = mix(c, T(CREAM) * 1.05, sm(-o.L / 2 - .13 * o.H, -o.L / 2 - .19 * o.H, z) * sm(.60, .68, y) * sm(1.0, .92, y))  # rump
        c = mix(c, T(o.red) * .62, on("fcannon_l", "fcannon_r", "hcannon_l", "hcannon_r", "ffoot_l", "ffoot_r", "hfoot_l", "hfoot_r") * .7)
        if o.young:
            q = P[:, [1, 2]] / (.075 * o.H)
            cell = np.floor(q)
            j = cell + .5 + .3 * np.stack([noise(np.c_[cell, cell[:, :1] * 0 + 3]), noise(np.c_[cell, cell[:, :1] * 0 + 8])], 1)
            c = mix(c, (.92, .84, .70), sm(.30, .20, np.linalg.norm(q - j, axis=1)) * sm(.62, .72, y) * on("spine", "chest", "hips", "hupper_l", "hupper_r", "fupper_l", "fupper_r"))
        h = on("head", "jaw")
        d = np.linalg.norm(P - o.nose, axis=1)
        c = mix(c, T(CREAM) * .9, h * sm(.085, .05, d) * .8)
        c = mix(c, (.05, .04, .04), h * sm(.036, .026, d))
        c = mix(c, CREAM, sm(.0, -.6, N[:, 1]) * on("jaw", "head", "neck2") * .8)
        return c

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .62 + up * s * .18 + (s * .74, 0, 0)), s * .20)
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e, e + T((.13, .10, -.02)) * (o.H * .9 + .15), .044 * (o.H * .7 + .35), .55, (.25, -.1, 1), T(o.red) * .9, (.80, .66, .54))
        t = o.rig.head[o.rig.at["tail2"]]
        b.tuft("tail2", [(t, (0, -1, -.4))], .10 * o.H, .014, T(CREAM) * 1.1, (.9, .84, .74), count=9)


class Fawn(Hind):
    name = "deer_fawn"
    H, Hh, L = .60, .63, .40
    wf, wh = .065, .065
    chest, belly, rump = (.082, .118), (.086, .10), (.08, .105)
    neck = ((0, .95, .05), (0, 1.15, .12), (0, 1.36, .17))
    neck_r = (.062, .046, .042)
    skull, muzzle, nose_down = .058, (.080, .036, .023), .40
    legs = (.040, .026, .020, .014, .017)
    thigh = .058
    tail = ((-.03, .08), .015)
    walk_speed, run_speed, walk_s, run_s = .9, 6.0, .74, .42
    detail = (.0085, 7500)
    young = 1.
    red = (.47, .31, .18)


def antlers(b, o, size=1., tint=(.42, .32, .22), broken=False, glow=0.):
    base = o.c - o.face * o.skull * .15 + o.up * o.skull * .85
    for s in (1, -1):
        x = T([s, 1, 1])
        def q(*v):
            return base + T(v) * size * x
        beam = [q(.035, 0, 0), q(.13, .16, -.10), q(.24, .36, -.16), q(.27, .58, -.10), q(.20, .76, .0)]
        if broken and s < 0:
            beam = beam[:3]
        b.tube("head", beam, T([.024, .021, .018, .013, .004][:len(beam)]) * size ** .5, 7, tint, HORN, 0, glow, knots=.12)
        tines = [((.05, .05, -.02), (.09, .10, .13), (.10, .20, .20)), ((.13, .16, -.10), (.21, .24, .04), (.23, .36, .09)), ((.24, .36, -.16), (.36, .46, -.08), (.40, .58, -.02))]
        if not (broken and s < 0):
            tines += [((.27, .58, -.10), (.34, .70, -.14), (.35, .82, -.12)), ((.25, .64, -.07), (.22, .78, -.13), (.18, .88, -.14))]
        for t in tines:
            b.tube("head", [q(*v) for v in t], T([.015, .012, .003]) * size ** .5, 6, T(tint) * 1.15, HORN, 0, glow, knots=.1)


class Stag(Hind):
    name = "deer_stag"
    H, Hh, L = 1.24, 1.22, .94
    wf, wh = .135, .125
    chest, belly, rump = (.20, .31), (.20, .235), (.17, .235)
    neck = ((0, .92, .14), (0, 1.12, .30), (0, 1.34, .40))
    neck_r = (.20, .145, .10)
    skull, muzzle, nose_down = .098, (.20, .063, .040), .42
    legs = (.098, .056, .038, .026, .031)
    thigh = .128
    tail = ((-.05, .16), .028)
    walk_speed, run_speed, walk_s, run_s = 1.25, 8.4, 1.2, .62
    detail = (.016, 10500)
    red = (.34, .21, .13)

    def paint(o, P, N, on):
        c = super().paint(P, N, on)
        m = on("neck", "neck2") * sm(.2, -.2, N[:, 1] - .2) + on("chest") * sm(.25, .55, N[:, 2])
        return mix(c, T(DARK) * (1.0 + .3 * noise(P * 14))[:, None], np.clip(m, 0, 1) * .85)

    def extra(o, b):
        super().extra(b)
        antlers(b, o, 1.05)
        ruff = b.spots(110, lambda P, N: (P[:, 2] > o.L * .5 + .06) & (P[:, 1] > o.H * .70) & (P[:, 1] < o.H * 1.26) & (N[:, 1] < .25))
        by = {}
        for at, n, bone in ruff:
            if bone in ("neck", "neck2", "chest"):
                by.setdefault(bone, []).append((at - n * .02, n * .55 + T((0, -1, -.15))))
        for bone, places in by.items():
            b.tuft(bone, places, .15, .016, DARK, T(RED) * .85, count=3, spread=.35)

    def attacks(o):
        o.strikes = {"gore": dict(time=1.2, start=.62, end=.84, next=1.05)}
        return {"gore": (1.2, lambda p, t, u: o.gore(p, t, u, 1.2))}


class HollowStag(Stag):
    """What a stag becomes where the pale crystal grows: one antler snapped, the
    other grown on, ribs open, light where the heart should be. Hostile."""
    name = "hollow_stag"
    H, Hh, L = 1.42, 1.32, 1.02
    chest, belly, rump = (.185, .33), (.125, .19), (.155, .23)
    neck_r = (.165, .115, .095)
    legs = (.092, .048, .040, .026, .032)
    red, dark = (.17, .16, .18), (.06, .055, .07)
    walk_speed, run_speed, walk_s, run_s = 1.2, 7.4, 1.35, .62
    lantern = (.62, .42, 1.)
    grazes = False
    fluff = .4

    def shape(o, b):
        super().shape(b)
        for i in range(4):  # the flank has fallen in between the ribs
            b.both("spine", (.15, o.H * (.66 + .02 * i), .20 - i * .13), (.045, .11, .026), k=.03, rot=(16, 0, 0), cut=True)

    def paint(o, P, N, on):
        c = super().paint(P, N, on)
        bare = sm(.15, .5, fractal(P * 3.2 + 4, 3)) * on("spine", "chest", "hips", "hupper_l", "hupper_r")
        c = mix(c, (.36, .30, .30), bare * .7)
        return mix(c, (.03, .025, .04), on("fcannon_l", "fcannon_r", "hcannon_l", "hcannon_r", "ffoot_l", "ffoot_r", "hfoot_l", "hfoot_r") * .8)

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .62 + up * s * .18 + (s * .74, 0, 0)), s * .21, (.7, .6, 1.), lid=(.05, .04, .05), shine=1.)
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e, e + T((.15, .06, -.06)), .042, .55, (.25, -.1, 1), (.10, .09, .10), (.24, .18, .22))
        antlers(b, o, 1.35, (.20, .17, .20), True)
        # Crystal, growing out of the withers and down one shoulder.
        for i in range(26):
            z = b.R.uniform(-.22, .50)
            x = b.R.normal() * .07 + (.05 if i % 3 else .13)
            at = T([x, o.H * .98 - abs(x) * .8 + (z > .3) * .05, z])
            d = unit((x * 3, 1, -.35 + b.R.normal() * .3))
            L = b.R.uniform(.10, .34) * (1 - abs(z - .15))
            b.prism("chest" if z > .12 else "spine", at - d * .05, at + d * L, .032, .022, 5, .5, (.42, .30, .66), LIGHT, 0, b.R.uniform(.4, 1.), wobble=.5)
        b.rock("spine", (0, o.H * .68, .10), (.07, .12, .16), (0, 0, 0), (.6, .4, .9), LIGHT, 0, n=2, glow=1.)
        for i in range(5):
            for q in (1, -1):
                z = .27 - i * .13
                b.tube("spine", [(q * .03, o.H * .86, z), (q * .135, o.H * .74, z - .02), (q * .12, o.H * .58, z - .01), (q * .03, o.H * .50, z + .03)], [.012, .017, .015, .008], 6, (.62, .56, .48), HORN, 0, knots=.05)
        mane = b.spots(70, lambda P, N: (P[:, 2] > o.L * .4) & (P[:, 1] > o.H * .72) & (P[:, 1] < o.H * 1.26))
        by = {}
        for at, n, bone in mane:
            if bone in ("neck", "neck2", "chest"):
                by.setdefault(bone, []).append((at - n * .02, n * .4 + T((0, -1, -.1))))
        for bone, places in by.items():
            b.tuft(bone, places, .20, .013, (.05, .045, .06), (.16, .13, .18), count=2, spread=.3)

    def attacks(o):
        o.strikes = {"gore": dict(time=1.3, start=.67, end=.90, next=1.1), "rear": dict(time=1.7, start=.98, end=1.14, next=1.45), "charge": dict(time=1.5, start=.62, end=1.12, next=1.3)}
        return {"gore": (1.3, lambda p, t, u: o.gore(p, t, u, 1.3)), "rear": (1.7, o.rear), "charge": (1.5, o.charge)}

    def rear(o, p, t, u):
        r = float(hit(t, (0, 0), (.70, 1), (.86, 1.02), (1.04, 0, "in"), (1.7, 0)))
        p.m("hips", y=-.03 * o.H * r, z=-.05 * o.H * r).r("hips", x=-46 * r).r("neck", x=22 * r).r("head", x=16 * r).r("jaw", x=16 * r)
        paw = .10 * np.sin(t * 16) * r
        o.stance(p, {"ffoot_l": (0, (.95 + paw) * o.H * r, .10 * o.H * r), "ffoot_r": (0, (.88 - paw) * o.H * r, .16 * o.H * r), "hfoot_l": (0, 0, .16 * o.H * r), "hfoot_r": (0, 0, .10 * o.H * r)}, None, {"ffoot_l": 60 * r, "ffoot_r": 74 * r})

    def charge(o, p, t, u):
        """Head down and running: the step in the table carries it."""
        k = float(ramp(t, (0, 0), (.45, 1), (1.1, 1), (1.5, 0)))
        if .45 < t < 1.2:
            o.run(p, t, ((t - .45) / .5) % 1.)
        else:
            o.stance(p)
        o.head_down(p, .55 * k)
        p.r("head", x=16 * k)
