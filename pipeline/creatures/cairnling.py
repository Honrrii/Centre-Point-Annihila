"""Small constructs: walkers' cairns that took offence. Five stones and two
feet, about as high as a person's hip. The stones do not touch; they are only
polite about where they float. A pack of them gathers where paths were marked."""
from giants import *  # noqa: F403
from solid import *  # noqa: F403


class Cairnling(Giant):
    name = "cairnling"
    period, stride, lift, duty = .62, .85, .20, .52
    limbs = ()
    core = "base"
    sink = .02
    wake_s, fall_s = 1.6, 1.8
    ember = (1., .50, .20)
    turn_by = 40.

    def bones(o):
        return [("root", None, (0, 0, 0)), ("base", "root", (0, .34, 0)), ("belly", "base", (0, .56, 0)), ("mid", "belly", (0, .74, 0)), ("head", "mid", (0, .92, .02)), ("tip", "head", (0, 1.06, .02)),
                ("foot_l", "root", (.16, .08, 0)), ("foot_r", "root", (-.16, .08, 0)), ("fist_l", "belly", (.40, .54, .06)), ("fist_r", "belly", (-.40, .54, .06))]

    def body(o):
        b = Body(o.rig, 53)
        for bone, y, s, t in [("base", .33, (.29, .13, .25), (.60, .60, .60)), ("belly", .55, (.24, .10, .22), (.74, .68, .58)), ("mid", .73, (.18, .085, .17), (.52, .54, .60)), ("head", .90, (.15, .095, .14), (.76, .74, .70)), ("tip", 1.05, (.08, .055, .075), (.62, .54, .46))]:
            b.rock(bone, (0, y, 0), s, (b.R.uniform(-6, 6), b.R.uniform(0, 90), b.R.uniform(-6, 6)), t, STONE + 0 if bone == "x" else ROCK, .55, n=3, cuts=6, rough=.05)
        for y, r in ((.445, .10), (.645, .08), (.815, .06)):
            b.rock("base" if y < .5 else "belly" if y < .7 else "mid", (0, y, 0), (r, .03, r), (0, 0, 0), (1., .7, .4), CRYSTAL, 0, n=1, cuts=2, glow=1.)
        for x in (-.055, .055):
            b.rock("head", (x, .905, .135), (.022, .028, .02), (0, 0, 0), (1., .8, .5), CRYSTAL, 0, n=1, cuts=2, glow=1.)
        for s, k in ((1, "l"), (-1, "r")):
            b.rock("foot_" + k, (s * .16, .08, .02), (.105, .08, .14), (0, s * 12, 0), (.52, .52, .54), ROCK, .4, n=2, cuts=6)
            b.rock("fist_" + k, (s * .40, .54, .06), (.095, .10, .095), (0, 0, 0), (.66, .62, .56), ROCK, .3, n=2, cuts=6)
        b.grass(9, ("tip", "mid", "base"), height=.10, blades=6, width=.008)
        m = b.mesh(ao=.35)
        return m

    def stack(o, p, lean=(0., 0.), gap=0., twist=0., lag=0.):
        for i, n in enumerate(("belly", "mid", "head", "tip")):
            p.r(n, x=lean[0] / 3, z=lean[1] / 3, y=twist / 3).m(n, y=gap * (.6 + .3 * i))
        return p

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        o.stack(p, (2 * np.sin(a), 3 * np.sin(a * 2)), .015 * (1 + np.sin(a * 2)), 12 * np.sin(a))
        for s, k in ((1, "l"), (-1, "r")):
            p.m("fist_" + k, y=.03 * np.sin(a * 2 + s))

    def walk(o, p, t, u, turning=0.):
        for s, k, w in ((1, "l", 0.), (-1, "r", .5)):
            f, h, sw = step(u + w, o.duty, o.stride if not turning else .12, o.lift)
            p.m("foot_" + k, 0, h, f * .8).m("fist_" + k, z=-f * .45, y=.04)
        hop = abs(np.sin(2 * np.pi * u))
        p.m("base", y=.05 * hop).r("base", x=6, z=5 * np.sin(2 * np.pi * u))
        o.stack(p, (5, -9 * np.sin(2 * np.pi * u - .6)), .02 * (1 - hop), 8 * np.sin(2 * np.pi * u))

    def look(o, p, t, u):
        y = float(ramp(t, (0, 0), (.8, 50), (2.4, 50), (3.4, -50), (5.6, -50), (7, 0)))
        k = float(ramp(t, (0, 0), (.8, 1), (6, 1), (7, 0)))
        o.stack(p, (-4 * k, 0), .035 * k, y * 1.4)

    def asleep(o, p, d):
        """A cairn. Only a cairn."""
        p.m("base", y=-.21 * d)
        for i, n in enumerate(("belly", "mid", "head", "tip")):
            p.m(n, y=-.012 * d)
        for s, k in ((1, "l"), (-1, "r")):
            p.m("foot_" + k, x=s * .20 * d, z=.10 * d, y=-.01 * d).m("fist_" + k, x=-s * .03 * d, y=-.26 * d, z=-.22 * d)

    def wake(o, p, t, u):
        d = float(ramp(u, (0, 1), (.3, 1), (.6, .2), (.75, -.2), (1, 0)))
        o.asleep(p, d)
        o.stack(p, (0, 5 * np.sin(u * 50) * np.exp(-u * 5)), .06 * np.exp(-((u - .7) / .12) ** 2))

    def attacks(o):
        o.strikes = {"punch": dict(time=1.1, start=.48, end=.62, next=.95), "slam": dict(time=1.5, start=.78, end=.92, next=1.3), "throw": dict(time=1.6, start=.85, end=.95, next=1.4)}
        return {"punch": (1.1, o.punch), "slam": (1.5, o.slam), "throw": (1.6, o.throw)}

    def punch(o, p, t, u):
        k = float(hit(t, (0, 0), (.40, -1), (.55, 1.1, "in"), (.68, 1), (1.1, 0)))
        o.stack(p, (6 * max(k, 0), 0), 0, -30 * k)
        p.m("fist_l", x=-.24 * max(k, 0), z=.62 * max(k, 0) - .20 * max(-k, 0), y=.12 * max(k, 0)).m("base", z=.10 * k).r("base", x=8 * k)

    def slam(o, p, t, u):
        r = float(hit(t, (0, 0), (.55, 1), (.70, 1.05), (.82, -.2, "in"), (1.0, -.15), (1.5, 0)))
        up, dn = max(r, 0), max(-r, 0)
        p.m("base", y=.42 * up, z=.25 * np.clip(t / .8, 0, 1) * (1 - np.clip((t - 1.1) / .4, 0, 1))).r("base", x=-14 * up + 60 * dn)
        o.stack(p, (-14 * up + 40 * dn, 0), .05 * up)
        for s, k in ((1, "l"), (-1, "r")):
            p.m("fist_" + k, y=.50 * up - .5 * dn, x=-s * .22 * up, z=.12 * up + .7 * dn).m("foot_" + k, y=.38 * up, z=.12 * up)

    def throw(o, p, t, u):
        """Throws its own fist, and grows impatient until it rolls back."""
        k = float(hit(t, (0, 0), (.60, -1), (.88, 1, "in"), (1.6, 0)))
        out = float(hit(t, (.86, 0), (1.05, 1, "out"), (1.6, 0)))
        o.stack(p, (8 * k, 0), 0, -26 * k)
        p.m("fist_r", z=-.3 * max(-k, 0) + .6 * max(k, 0) + 1.4 * out, y=.45 * max(-k, 0) + .1 * out, x=.2 * out)

    def guard(o, p, t, u):
        s = np.sin(2 * np.pi * u)
        o.stack(p, (6, 0), -.012)
        p.m("base", y=-.05 + .008 * s).m("fist_l", x=-.27, z=.26, y=.12).m("fist_r", x=.27, z=.26, y=.22)

    def charge(o, p, t, u):
        k = float(ramp(t, (0, 0), (1.3, 1), (2.0, 1), (2.6, 0)))
        o.stack(p, (0, 3 * np.sin(t * 40) * k), .06 * k, float(ramp(t, (0, 0), (2.6, 360))))

    def flinch(o, p, t, u):
        k = np.exp(-t * 5) * (1 - np.exp(-t * 40))
        p.m("base", z=-.14 * k).r("base", x=-20 * k)
        o.stack(p, (-34 * k, 20 * k), .05 * k)

    def stagger(o, p, t, u):
        w = np.exp(-t * 1.1) * (1 - t / 3)
        a = t * 7
        p.r("base", x=14 * np.sin(a) * w, z=16 * np.cos(a) * w)
        o.stack(p, (46 * np.sin(a - .7) * w, 46 * np.cos(a - .7) * w), .03 * w)
        for s, k in ((1, "l"), (-1, "r")):
            p.m("fist_" + k, y=-.3 * w)

    def fall(o, p, t, u):
        """Remembers it is a pile of stones."""
        for i, (n, at, y) in enumerate([("base", .30, .21), ("belly", .22, .27), ("mid", .15, .50), ("head", .08, .66), ("tip", 0., .84)]):
            pass
        k = float(hit(t, (0, 0), (.15, .05), (.60, 1, "in"), (1.8, 1)))
        b = abs(np.sin((t - .6) * 9)) * np.exp(-(t - .6) * 5) * .08 if t > .6 else 0
        p.m("base", y=-.21 * k)
        # Each stone is moved in the frame of the one below, so undo what that did.
        spots = {"belly": (.34, -.36, .10), "mid": (-.62, -.16, .28), "head": (.50, -.17, .24), "tip": (-.12, -.12, -.52)}
        for n, (x, y, z) in spots.items():
            p.m(n, x * k, y * k + b * .5, z * k)
        p.r("belly", y=40 * k).r("head", y=60 * k)
        for s, q in ((1, "l"), (-1, "r")):
            p.m("fist_" + q, y=-.10 * k + b, x=s * .14 * k, z=-.2 * k)
