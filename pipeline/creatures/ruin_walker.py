"""The ruin that gets up: four columns, a piece of roof, and the arch of a door
that no longer leads anywhere, which it carries low in front and swings.

Asleep it is a ruin and nothing else. Its drums do not quite line up. That is
the only warning.
"""
from giants import *  # noqa: F403
from solid import *  # noqa: F403

PALE, WARM, GREY = (.68, .66, .59), (.65, .57, .46), (.49, .50, .49)


class RuinWalker(Giant):
    name = "ruin_walker"
    period, stride, lift, duty = 4.8, 2.6, .8, .74
    limbs = (("hip_fl", "knee_fl", "foot_fl", (1, .1, .5), .0), ("hip_br", "knee_br", "foot_br", (-1, .1, -.5), .25), ("hip_fr", "knee_fr", "foot_fr", (-1, .1, .5), .5), ("hip_bl", "knee_bl", "foot_bl", (1, .1, -.5), .75))
    core = "deck"
    wake_s, fall_s = 7., 5.
    ember = (.62, 1., .72)

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("deck", "root", (0, 5.0, 0)), ("chest", "deck", (0, 5.4, .8)), ("stair", "deck", (0, 5.6, -1.4)), ("neck", "chest", (0, 5.7, 2.0)), ("arch", "neck", (0, 5.6, 3.1)), ("eye", "deck", (0, 4.2, 0))]
        for x, a in ((1, "l"), (-1, "r")):
            for z, c in ((1, "f"), (-1, "b")):
                rows += [("hip_" + c + a, "deck", (x * 1.7, 4.8, z * 1.75)), ("knee_" + c + a, "hip_" + c + a, (x * 2.25, 2.7, z * 2.0)), ("foot_" + c + a, "knee_" + c + a, (x * 2.05, .42, z * 2.15))]
        return rows

    def body(o):
        b = Body(o.rig, 41)
        R = b.R
        # The deck: what is left of a floor, in courses, with a broken edge.
        for x in (-1.35, 0, 1.35):
            for z in (-1.5, -.1, 1.35):
                b.box("deck", (x + R.uniform(-.06, .06), 5.05 + R.uniform(-.05, .05), z), (1.5, .72, 1.6), (R.uniform(-2, 2), R.uniform(-3, 3), R.uniform(-2, 2)), np.array(PALE) * R.uniform(.85, 1.1), ASHLAR, .72)
        for x, z, w, d in [(-1.7, 0, .7, 4.2), (1.7, .2, .7, 3.8), (0, -2.15, 3.4, .6), (.1, 2.05, 3.5, .6)]:
            b.box("deck", (x, 5.55, z), (w, .45, d), (0, R.uniform(-2, 2), 0), np.array(WARM) * R.uniform(.9, 1.1), CARVED if abs(x) > 1 else ASHLAR, .6)
        # Below, a ring of cut stone with light in the letters.
        b.lathe("eye", (0, 4.38, 0), [(.55, .12), (.98, .12), (1.05, 0), (.98, -.22), (.62, -.22), (.55, .12)], 20, tint=GREY, code=ROCK, moss=.1)
        b.engrave("eye", [(np.sin(q) * .8 + .13 * np.sin(q * 9) * np.sin(q), 2.0, np.cos(q) * .8 + .13 * np.sin(q * 9) * np.cos(q)) for q in np.linspace(.1, 6.1, 44)], [(np.sin(q) * .8, 6, np.cos(q) * .8) for q in np.linspace(.1, 6.1, 44)], .03)
        # Walls that kept standing on it, and a stair that goes up to nothing.
        for i in range(7):
            h = [1.5, 2.3, 2.9, 2.2, 1.2, .8, .5][i]
            z = -1.9 + i * .62
            for j in range(int(h / .5)):
                b.box("chest" if z > .3 else "deck", (-1.62 + R.uniform(-.03, .03), 6.0 + j * .5, z + (.15 if j % 2 else 0)), (.55, .52, .66), (0, R.uniform(-3, 3), R.uniform(-1.5, 1.5)), np.array(PALE) * R.uniform(.82, 1.1), ASHLAR, .5, .05)
        for i in range(7):
            b.box("stair", (.75, 5.75 + i * .36, .55 - i * .46), (1.6, .40, .62), (0, R.uniform(-2, 2), 0), np.array(PALE) * R.uniform(.85, 1.08), FLAG, .7)
            b.box("stair", (.75, 5.55 + i * .22, .55 - i * .46), (1.2, .5 + i * .28, .5), (0, 0, 0), GREY, STONE, .3)
        b.lathe("chest", (1.5, 5.75, 1.55), [(.42, 0), (.42, .16), (.31, .26), (.29, 1.45), (.31, 1.5), (0, 1.52)], 16, (0, 0, 4), PALE, ASHLAR, .6)  # stump of a column
        b.lathe("deck", (-.2, 5.95, -.9), [(.28, 0), (.30, .2), (.27, 1.2), (0, 1.22)], 14, (0, 20, 90), PALE, ASHLAR, .8)  # and one that fell
        # The neck: two beams and a lump of keystone; then the arch, low in front.
        for x in (-.75, .75):
            b.box("neck", (x, 5.72, 2.4), (.50, .55, 2.0), (4, x * 5, 0), WARM, ASHLAR, .72)
        b.box("neck", (0, 5.95, 2.1), (1.3, .5, .9), (0, 4, 0), PALE, CARVED, .5)
        n = 9
        for i in range(n):  # voussoirs hang from the neck, open side down
            a = np.radians(-82 + 164 * i / (n - 1))
            c = np.array((np.sin(a) * 1.55, 3.95 + np.cos(a) * 1.62, 3.45))
            b.box("arch", c, (.62, .86 if i != 4 else 1.15, .95), (0, 0, -np.degrees(a)), np.array(WARM if i % 2 else PALE) * R.uniform(.88, 1.08), ASHLAR if i != 4 else CARVED, .5)
        for s in (-1, 1):
            for j in range(3):
                b.box("arch", (s * 1.62, 3.62 - j * .62, 3.45), (.80, .62, .98), (0, R.uniform(-4, 4), 0), np.array(PALE) * R.uniform(.85, 1.1), ASHLAR, .62)
            b.box("arch", (s * 1.62, 1.72, 3.45), (1.05, .42, 1.2), (0, 0, s * 3), GREY, ROCK, .2)
        b.lathe("arch", (0, 5.05, 3.98), [(0, 0), (.20, .02), (.26, .08), (.20, .14), (0, .10)], 14, (90, 0, 0), (.9, 1., .8), CRYSTAL, 0, 1.)
        b.engrave("arch", [(np.sin(q) * 1.55, 3.95 + np.cos(q) * 1.62, 6) for q in np.linspace(-1.35, 1.35, 30)], [(np.sin(q) * 1.55, 3.95 + np.cos(q) * 1.62, 3) for q in np.linspace(-1.35, 1.35, 30)], .03)
        # Legs of drums, none quite true.
        for x, a in ((1, "l"), (-1, "r")):
            for z, c in ((1, "f"), (-1, "b")):
                k = c + a
                hip, knee, foot = (o.rig.head[o.rig.at[q + k]] for q in ("hip_", "knee_", "foot_"))
                b.box("hip_" + k, hip + (0, -.05, 0), (1.15, .55, 1.15), (0, R.uniform(-8, 8), 0), WARM, CARVED, .4)
                for bone, p0, p1, m, r in (("hip_" + k, hip - (0, .3, 0), knee, 3, .47), ("knee_" + k, knee, foot + (0, .1, 0), 4, .43)):
                    d = p1 - p0
                    L = np.linalg.norm(d)
                    tilt = (np.degrees(np.arctan2(-d[2], -d[1])) * -1, 0, np.degrees(np.arctan2(d[0], -d[1])))
                    for j in range(m):
                        at = p0 + d * (j + .5) / m + np.array([R.uniform(-.05, .05), 0, R.uniform(-.05, .05)])
                        h = L / m * .5
                        w = r * R.uniform(.96, 1.08)
                        b.lathe(bone, at, [(0, -h), (w * .93, -h), (w, -h * .86), (w * .985, 0), (w, h * .86), (w * .93, h), (0, h)], 18, tilt, np.array(PALE) * R.uniform(.8, 1.1), ASHLAR, .72)
                b.box("knee_" + k, knee, (1.05, .42, 1.05), (0, R.uniform(-20, 20), 0), GREY, ROCK, .7)
                b.box("foot_" + k, foot + (0, .0, 0), (1.25, .50, 1.25), (0, R.uniform(-8, 8), 0), WARM, CARVED, .4)
                b.box("foot_" + k, foot + (0, -.22, 0), (1.5, .36, 1.5), (0, R.uniform(-8, 8), 0), PALE, ASHLAR, .6)
        for x, y, z, L, bone in [(-1.9, 5.7, -1., 2.4, "deck"), (-1.95, 5.7, .4, 1.5, "deck"), (1.95, 5.6, -.6, 2.8, "deck"), (2., 5.6, 1., 1.4, "deck"), (-.9, 5.4, 3.95, 1.1, "arch"), (1.3, 5.0, 3.95, 1.7, "arch"), (.4, 5.5, -2.45, 2.2, "deck"), (-1.0, 5.5, -2.45, 3.0, "deck")]:
            b.vine(bone, (x, y, z), L, leaf=.2)
        b.leaves("deck", (-1.3, 6.4, -2.2), .55, 90, .26, ((.10, .18, .06), (.28, .36, .12)))
        b.tube("stair", [(1.2, 8.0, -2.2), (1.25, 8.9, -2.3), (1.0, 9.7, -2.2)], [.10, .08, .03], 6, (.80, .78, .72), BARK, .2)
        b.leaves("stair", (1.05, 9.75, -2.2), .75, 170, .28, ((.46, .16, .04), (.86, .42, .10)), .8)
        b.grass(70, ("deck", "stair", "chest", "arch"), height=.36, blades=7)
        return b.mesh(ao=1.7)

    # --- movement
    def swing(o, p, x=0., y=0., z=0.):
        p.r("neck", x=x * .5, y=y * .5).r("arch", x=x * .5, y=y * .5, z=z)

    def sway(o, p, u, drop):
        a = 2 * np.pi * u
        p.r("chest", z=.8 * np.sin(a)).r("stair", x=1.0 * drop)
        o.swing(p, 4 * np.sin(a * 2 - .6), 7 * np.sin(a), 5 * np.sin(a - .6))

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("deck", y=-.05 * (1 + np.sin(a)))
        o.swing(p, 2 * np.sin(a - .8), 3 * np.sin(a), 1.5 * np.sin(a))
        o.plant(p)

    def look(o, p, t, u):
        """Holds the arch up and looks at you through it."""
        k = float(ramp(t, (0, 0), (1.8, 1), (5.4, 1), (7, 0)))
        o.swing(p, -34 * k, float(ramp(t, (0, 0), (2, -22), (3, -22), (4.6, 24), (5.4, 24), (7, 0))))
        p.m("deck", y=-.35 * k, z=.2 * k).r("deck", x=-4 * k)
        o.plant(p)

    def asleep(o, p, d):
        """Down on its floor, legs folded out like fallen columns."""
        p.m("deck", y=-4.05 * d).r("deck", z=3 * d, x=-2 * d).m("eye", y=.5 * d).m("neck", y=.05 * d)
        p.m("arch", y=2.45 * d, z=.3 * d)
        o.plant(p, {"foot_fl": (2.3 * d, 0, .9 * d), "foot_fr": (-2.0 * d, 0, 1.5 * d), "foot_bl": (1.9 * d, 0, -1.4 * d), "foot_br": (-2.4 * d, 0, -.7 * d)},
                {"foot_fl": turn(y=12 * d), "foot_br": turn(y=-16 * d), "foot_fr": turn(y=30 * d)})

    def wake(o, p, t, u):
        d = float(ramp(u, (0, 1), (.2, .985), (.42, .72), (.52, .75), (.74, .3), (.8, .33), (.95, -.02), (1, 0)))
        o.asleep(p, d)
        q = np.sin(t * 38) * np.exp(-((u - .16) / .08) ** 2)
        p.r("deck", x=5 * np.exp(-((u - .42) / .08) ** 2) - 5 * np.exp(-((u - .74) / .08) ** 2)).r("stair", z=.8 * q).r("chest", z=.6 * q)
        o.plant(p, {"foot_fl": (2.3 * d, .5 * np.exp(-((u - .34) / .04) ** 2), .9 * d), "foot_fr": (-2.0 * d, .5 * np.exp(-((u - .46) / .04) ** 2), 1.5 * d), "foot_bl": (1.9 * d, .5 * np.exp(-((u - .62) / .04) ** 2), -1.4 * d), "foot_br": (-2.4 * d, .5 * np.exp(-((u - .7) / .04) ** 2), -.7 * d)})

    def attacks(o):
        o.strikes = {"ram": dict(time=3.2, start=1.35, end=1.65, next=2.7), "swipe": dict(time=3.4, start=1.4, end=1.95, next=2.9), "stomp": dict(time=3.6, start=1.75, end=1.95, next=3.0)}
        return {"ram": (3.2, o.ram), "swipe": (3.4, o.swipe), "stomp": (3.6, o.stomp)}

    def ram(o, p, t, u):
        """Rocks back on its hind columns and drives the arch forward."""
        k = float(hit(t, (0, 0), (1.0, -1), (1.3, -1.05), (1.52, 1.1, "in"), (1.9, 1.), (3.2, 0)))
        b, f = max(-k, 0), max(k, 0)
        p.m("deck", z=-.95 * b + 1.25 * f, y=-.25 * b - .35 * f).r("deck", x=-7 * b + 5 * f)
        o.swing(p, 30 * b - 58 * f)
        p.m("arch", z=.5 * f)
        o.plant(p)

    def swipe(o, p, t, u):
        a = float(hit(t, (0, 0), (1.05, 1), (1.35, 1.05), (1.95, -1, "in"), (2.4, -1.05, "out"), (3.4, 0)))
        w = float(ease(min(t / .6, (3.4 - t) / .8, 1)))
        p.m("deck", y=-.7 * w, x=.5 * a).r("deck", y=-9 * a, z=3 * a)
        o.swing(p, -10 * w, -74 * a, 26 * a)
        o.plant(p)

    def stomp(o, p, t, u):
        """The front half lifts off the ground, and is dropped."""
        r = float(hit(t, (0, 0), (1.3, 1), (1.6, 1.03), (1.82, -.06, "in"), (2.3, 0), (3.6, 0)))
        q = shiver(t, 1.82, 1, 3, 20)
        p.m("deck", y=.7 * r + .08 * q, z=-.7 * r).r("deck", x=-17 * r + 1.2 * q)
        o.swing(p, -16 * r + 4 * q)
        o.plant(p, {"foot_fl": (0, 2.5 * r, .3 * r), "foot_fr": (0, 2.2 * r, .3 * r)}, {"foot_fl": turn(x=-12 * r), "foot_fr": turn(x=-12 * r)})

    def guard(o, p, t, u):
        s = np.sin(2 * np.pi * u)
        p.m("deck", y=-1.3 + .04 * s, z=-.3).r("deck", x=5)
        o.swing(p, 10 + s)
        p.m("arch", z=-.5, y=.75)
        o.plant(p)

    def charge(o, p, t, u):
        k = float(ramp(t, (0, 0), (1.3, 1), (2.0, 1), (2.6, 0)))
        p.m("deck", y=-.6 * k).r("eye", y=float(ramp(t, (0, 0), (2.6, 360)))).m("eye", y=-.7 * k).r("deck", z=.5 * np.sin(t * 32) * k)
        o.swing(p, -18 * k)
        o.plant(p)

    def flinch(o, p, t, u):
        k = np.exp(-t * 3.4) * (1 - np.exp(-t * 26))
        q = shiver(t, 0, 1, 4, 28)
        p.m("deck", z=-.35 * k, y=-.12 * k).r("deck", x=-4 * k, z=3 * k).r("stair", x=2 * q).r("chest", z=2 * q)
        o.swing(p, -16 * k, 16 * k, 8 * q)
        o.plant(p)

    def stagger(o, p, t, u):
        """One front column folds and the floor tips after it."""
        k = float(hit(t, (0, 0), (.6, 1, "in"), (1.7, .92), (3, 0)))
        p.m("deck", y=-1.4 * k, x=.7 * k, z=.3 * k).r("deck", z=-13 * k, x=8 * k).r("stair", z=2 * shiver(t, .6, 1, 3, 22))
        o.swing(p, -26 * k, 20 * k, 10 * k)
        o.plant(p, {"foot_fl": (1.1 * k, 0, .6 * k)})

    def fall(o, p, t, u):
        """Comes down as buildings do: a corner, then the rest, then the dust."""
        a = float(hit(t, (0, 0), (1.1, .10), (1.9, .62, "in"), (2.2, .60), (2.8, 1, "in"), (5, 1)))
        q = shiver(t, 1.9, 1, 4, 20) + 1.3 * shiver(t, 2.8, 1, 3, 18)
        p.m("deck", y=-4.15 * a + .08 * q, x=.8 * a).r("deck", z=-9 * a, x=6 * a).r("stair", z=-16 * a + q, x=-8 * a).m("stair", y=-.3 * a).r("chest", z=5 * a).m("eye", y=.5 * a)
        p.m("arch", y=1.2 * a, z=1.0 * a).r("arch", x=-68 * a, z=9 * a)
        o.plant(p, {"foot_fl": (2.6 * a, 0, 1.2 * a), "foot_fr": (-2.4 * a, 0, 1.9 * a), "foot_bl": (2.4 * a, 0, -1.8 * a), "foot_br": (-1.8 * a, 0, -2.2 * a)},
                {"foot_fl": turn(y=30 * a, z=-10 * a), "foot_br": turn(y=-26 * a), "foot_fr": turn(y=-40 * a, z=8 * a)})
