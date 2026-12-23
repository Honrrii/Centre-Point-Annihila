"""The crystalline sentinel: a split geode that stands on needles it does not
touch. Nothing joins its pieces but the pull of what is inside, so when it is
struck the pieces drift, and when it is spent they simply drop."""
from giants import *  # noqa: F403
from solid import *  # noqa: F403

TEAL, VIOLET = (.16, .62, .66), (.44, .26, .78)


class ShardSentinel(Giant):
    name = "shard_sentinel"
    period, stride, lift, duty = 3.4, 2.6, 1.5, .74
    core = "heart"
    wake_s, fall_s = 4.6, 3.6
    ember = (.42, .95, 1.)
    turn_by = 30.
    NEEDLES = ((1, 1, .0), (-1, -1, .25), (-1, 1, .5), (1, -1, .75))

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("heart", "root", (0, 4.6, 0)), ("shell_l", "heart", (.5, 4.6, 0)), ("shell_r", "heart", (-.5, 4.6, 0)), ("ring", "heart", (0, 5.0, 0)), ("dust", "heart", (0, 3.2, 0))]
        for i, (x, z, _) in enumerate(o.NEEDLES):
            rows.append(("needle_%d" % i, "root", (x * 1.75, 3.1, z * 1.75)))
        for i in range(8):
            q = i * np.pi / 4
            rows.append(("shard_%d" % i, "ring", (np.sin(q) * 2.0, 6.0, np.cos(q) * 2.0)))
        return rows

    def body(o):
        b = Body(o.rig, 23)
        R = b.R
        crust = (.46, .46, .54)
        # Two halves of a stone egg, lined with crystal, a gap between them.
        for s, k in ((1, "l"), (-1, "r")):
            for i in range(11):
                q, h = np.radians(-78 + 156 * ((i * .618) % 1)), -.95 + 1.9 * i / 10
                out = np.array([s * np.cos(q) * np.sqrt(1 - h * h * .8), h * 1.35, np.sin(q) * np.sqrt(1 - h * h * .8)])
                b.rock("shell_" + k, np.array((s * .28, 4.6, 0)) + out * 1.0, (.52, .50, .52), tuple(R.uniform(-40, 40, 3)), np.array(crust) * R.uniform(.8, 1.2), ROCK, .5, rough=.08)
            for i in range(26):  # teeth pointing in
                q, h = R.uniform(-1.3, 1.3), R.uniform(-.8, .8)
                out = np.array([s * np.cos(q) * np.sqrt(1 - h * h), h * 1.3, np.sin(q) * np.sqrt(1 - h * h)])
                base = np.array((s * .30, 4.6, 0)) + out * .80
                b.prism("shell_" + k, base, base - out * R.uniform(.30, .55) + R.normal(size=3) * .06, .11, .09, 6, .5, TEAL if R.random() < .6 else VIOLET, CRYSTAL, 0)
            for i in range(7):  # and a few that broke through
                q, h = R.uniform(-1., 1.), R.uniform(-.2, 1.)
                out = unit(np.array([s * np.cos(q), h, np.sin(q)]))
                base = np.array((s * .30, 4.6, 0)) + out * 1.05
                b.prism("shell_" + k, base, base + out * R.uniform(.7, 1.4), .20, .15, 6, .45, TEAL, CRYSTAL, 0, wobble=.4)
        b.rock("heart", (0, 4.6, 0), .40, (0, 0, 0), (.7, 1., 1.), CRYSTAL, 0, n=2, cuts=16, glow=1.)
        # Needles: long lances, points down.
        for i, (x, z, _) in enumerate(o.NEEDLES):
            out = unit((x, 0, z))
            top, foot = np.array((x * 1.55, 5.6, z * 1.55)), np.array((x * 2.0, -.15, z * 2.0))
            b.prism("needle_%d" % i, top + (foot - top) * .42, foot, .40, .30, 6, .55, TEAL if i % 2 else VIOLET, CRYSTAL, 0, wobble=.4, rings=2)
            b.prism("needle_%d" % i, top + (foot - top) * .46, top, .40, .26, 6, .45, TEAL if i % 2 else VIOLET, CRYSTAL, 0, wobble=.4, rings=2)
            for j in range(4):
                a = R.uniform(0, 6.28)
                d = np.array([np.cos(a), 0, np.sin(a)])
                base = top + (foot - top) * R.uniform(.30, .52)
                b.prism("needle_%d" % i, base + d * .15, base + d * R.uniform(.45, .7) + (0, R.uniform(.1, .7), 0), .13, .10, 6, .5, TEAL, CRYSTAL, 0)
            b.rock("needle_%d" % i, top + (foot - top) * .44, (.50, .34, .50), (0, R.uniform(0, 90), 0), crust, ROCK, .7)
        # A slow ring of shards above, the only thing like a head it has.
        for i in range(8):
            q = i * np.pi / 4
            out = np.array([np.sin(q), 0, np.cos(q)])
            c, L = np.array((0, 6.0, 0)) + out * 2.0, 1.0 if i % 2 else 1.5
            b.prism("shard_%d" % i, c, c + (0, L, 0), .22, .17, 5, .55, VIOLET if i % 2 else TEAL, CRYSTAL, 0, wobble=.5)
            b.prism("shard_%d" % i, c, c - (0, L * .7, 0), .22, .15, 5, .6, VIOLET if i % 2 else TEAL, CRYSTAL, 0, wobble=.5)
        for i in range(24):
            q, r = R.uniform(0, 6.28), R.uniform(.2, 1.2)
            b.rock("dust", (np.sin(q) * r, R.uniform(1.6, 3.2), np.cos(q) * r), R.uniform(.05, .18), (0, 0, 0), crust, ROCK, .3, n=1, cuts=5)
        b.grass(18, ("shell_l", "shell_r"), height=.3, blades=6)
        return b.mesh(ao=1.4)

    # --- movement
    def pose(o, p, t, spread=0., spin=0., open_=0., tilt=0., needles=None, rise=0., lean=0.):
        """spread: how far the ring opens; tilt: it tips forward like a mouth."""
        p.m("heart", y=.12 * np.sin(t * np.pi / 3) + rise).r("heart", x=lean)
        p.r("shell_l", z=-9 * open_, y=22 * open_).r("shell_r", z=9 * open_, y=-22 * open_).m("shell_l", x=.35 * open_).m("shell_r", x=-.35 * open_)
        p.r("ring", x=tilt).r("ring", y=spin).r("dust", y=-spin * 1.0)
        for i in range(8):
            q = i * np.pi / 4
            out = np.array([np.sin(q), 0, np.cos(q)])
            p.m("shard_%d" % i, *(out * spread + (0, .16 * np.sin(t * 2 * np.pi / 6 * (1 + i % 2) + i), 0)))
        for i in range(4):
            f, h, tip = needles[i] if needles else ((0, 0), 0, 0)
            x, z, _ = o.NEEDLES[i]
            p.m("needle_%d" % i, f[0], h + .05 * np.sin(t * np.pi / 3 + i), f[1]).r("needle_%d" % i, x=tip)

    def idle(o, p, t, u):
        o.pose(p, t, spin=45 * u)  # an eighth of a turn, where the ring looks the same

    def walk(o, p, t, u, turning=0.):
        n = []
        load = 0.
        for i, (x, z, when) in enumerate(o.NEEDLES):
            f, h, sw = step(u + when, o.duty, o.stride if not turning else 0., o.lift)
            tip = f * 5
            if turning:
                a, h, sw = step(u + when, o.duty, turning, o.lift * .7)
                r = np.array([x * 1.75, 0, z * 1.75])
                q = turn(y=a) @ r - r
                n.append(((q[0], q[2]), h, 0))
            else:
                n.append(((0, f), h, tip))
            s = ((u + when) % 1.) * o.period
            load += np.exp(-s * 5) * np.sin(s * 16)
        o.pose(p, 6 * u, spin=90 * u, needles=n, rise=-.05 * load, lean=0 if turning else 7)
        p.r("ring", z=2 * load).r("heart", z=3 * np.sin(2 * np.pi * u))

    def look(o, p, t, u):
        """The ring tips over and points, every shard, at what it has noticed."""
        k = float(ramp(t, (0, 0), (1.6, 1), (5.2, 1), (7, 0)))
        o.pose(p, t * 6 / 7, tilt=74 * k, spin=45 * u, open_=.35 * k, spread=-.4 * k, lean=5 * k)
        p.m("ring", z=1.6 * k, y=-.3 * k)

    def asleep(o, p, d):
        """Shut, down among its needles, which lie like fallen crystal."""
        o.pose(p, 0, open_=-.1 * d, spread=-.35 * d, rise=-3.0 * d)
        p.m("ring", y=-1.1 * d)
        for i, (x, z, _) in enumerate(o.NEEDLES):
            p.m("needle_%d" % i, x * 1.7 * d, -2.1 * d, z * 1.7 * d).r("needle_%d" % i, x=-z * 58 * d, z=x * 40 * d)
        for i in range(8):
            q = i * np.pi / 4
            p.r("shard_%d" % i, x=62 * np.cos(q) * d, z=-62 * np.sin(q) * d).m("shard_%d" % i, y=-1.4 * d)
        p.m("dust", y=1.4 * d)

    def wake(o, p, t, u):
        d = float(ramp(u, (0, 1), (.2, 1), (.62, .1), (.8, -.06), (1, 0)))
        o.asleep(p, d)
        k = np.exp(-((u - .15) / .1) ** 2)
        for i in range(8):
            p.r("shard_%d" % i, x=3 * np.sin(u * 160 + i) * k)
        p.r("ring", y=45 * ease(u))

    def attacks(o):
        o.strikes = {"lance": dict(time=2.2, start=1.0, end=1.2, next=1.8), "whirl": dict(time=3.4, start=1.3, end=2.4, next=2.9), "burst": dict(time=3.6, start=1.9, end=2.1, next=3.1)}
        return {"lance": (2.2, o.lance), "whirl": (3.4, o.whirl), "burst": (3.6, o.burst)}

    def lance(o, p, t, u):
        """A front needle lifts, aims, and is simply elsewhere."""
        r = float(hit(t, (0, 0), (.7, 1), (.95, 1.05), (1.06, -1, "in"), (1.4, -.95), (2.2, 0)))
        up, out = max(r, 0), max(-r, 0)
        o.pose(p, t * 6 / 2.2, tilt=30 * up, lean=-7 * up + 12 * out, needles=[((-.9 * up - 1.6 * out, -1.0 * up + 3.2 * out), 1.9 * up + .0 * out, -62 * up - 34 * out)] + [((0, 0), 0, 0)] * 3, spin=45 * u)
        p.m("needle_0", y=.5 * out)

    def whirl(o, p, t, u):
        """The ring drops to the height of a person and spins wide."""
        k = float(ramp(t, (0, 0), (1.1, 1), (2.4, 1), (3.4, 0)))
        spin = float(hit(t, (0, 0), (1.1, -40), (2.5, 1100, "s"), (3.4, 1125, "out")))
        o.pose(p, t * 6 / 3.4, spread=2.1 * k, spin=spin, rise=.35 * k)
        p.m("ring", y=-3.6 * k).r("dust", y=spin)
        for i in range(8):
            q = i * np.pi / 4
            p.r("shard_%d" % i, x=66 * np.cos(q) * k, z=-66 * np.sin(q) * k)

    def burst(o, p, t, u):
        """Closes tight, then opens all at once."""
        k = float(hit(t, (0, 0), (1.5, -1), (1.85, -1.08), (2.0, 1.2, "in"), (2.5, .9), (3.6, 0)))
        shut = max(-k, 0)
        o.pose(p, t * 6 / 3.6, open_=1.5 * max(k, 0) - .25 * shut, spread=2.0 * max(k, 0) - 1.1 * shut, rise=-.8 * shut + .3 * max(k, 0), spin=90 * u, needles=[((x * k * .5, z * k * .5), 0, 0) for x, z, _ in o.NEEDLES])
        p.m("ring", y=-1.0 * shut).r("heart", x=.8 * np.sin(t * 40) * shut)

    def guard(o, p, t, u):
        """The shards stand before it like a fence."""
        o.pose(p, 6 * u, tilt=88, spin=45 * u, spread=.2, lean=-4)
        p.m("ring", z=2.3, y=-1.0)
        for i in range(8):
            p.r("shard_%d" % i, x=-88)

    def charge(o, p, t, u):
        k = float(ramp(t, (0, 0), (1.3, 1), (2.0, 1), (2.6, 0)))
        o.pose(p, t * 6 / 2.6, open_=.7 * k, spread=.5 * k, rise=.5 * k, spin=float(ramp(t, (0, 0), (2.6, 360))))

    def flinch(o, p, t, u):
        k = np.exp(-t * 3) * (1 - np.exp(-t * 26))
        o.pose(p, t * 6 / 1.1, spread=1.0 * k, open_=1.0 * k, lean=-12 * k)
        p.m("heart", z=-.6 * k)
        for i in range(8):
            p.r("shard_%d" % i, x=40 * k * np.sin(i * 2.1), z=40 * k * np.cos(i * 1.3))

    def stagger(o, p, t, u):
        k = float(hit(t, (0, 0), (.5, 1, "in"), (1.7, .9), (3, 0)))
        o.pose(p, t * 2, spread=.8 * k, open_=.9 * k, rise=-1.7 * k, lean=14 * k)
        p.r("heart", z=16 * k).r("ring", x=20 * k, z=-24 * k)
        for i, (x, z, _) in enumerate(o.NEEDLES):
            p.r("needle_%d" % i, z=x * 14 * k * (1 + i % 2), x=-z * 9 * k)
        for i in range(8):
            p.r("shard_%d" % i, x=50 * k * np.sin(i * 2.1), z=50 * k * np.cos(i * 1.3)).m("shard_%d" % i, y=-1.0 * k * (i % 3) / 2)

    def fall(o, p, t, u):
        """Whatever held the pieces lets go, from the top down."""
        def drop(at, floor, bounce=.12):
            s = max(t - at, 0)
            y = min(4.9 * s * s, floor)
            land = at + np.sqrt(floor / 4.9)
            return -(y - (bounce * abs(np.sin((t - land) * 9)) * np.exp(-(t - land) * 5) if t > land else 0))
        k = float(ease(t / .5))
        o.pose(p, 0, spread=.3 * k, open_=.5 * k)
        a = float(hit(t, (.9, 0), (1.75, 1, "in"), (3.6, 1)))
        p.m("heart", y=drop(.9, 3.55)).r("heart", z=22 * a, x=12 * a).r("shell_l", z=-46 * a).r("shell_r", z=40 * a).m("shell_l", x=.7 * a, y=-.25 * a).m("shell_r", x=-.6 * a, y=-.2 * a)
        for i in range(8):
            q = i * np.pi / 4
            s = float(hit(t, (.35 + .07 * i, 0), (1.3 + .07 * i, 1, "in"), (3.6, 1)))
            p.m("shard_%d" % i, np.sin(q) * 1.1 * s, drop(.35 + .07 * i, 5.0) - p.pos[o.rig.at["heart"]][1] * 1.0, np.cos(q) * 1.1 * s).r("shard_%d" % i, x=(80 + 6 * i) * np.cos(q) * s, z=-84 * np.sin(q) * s)
        for i, (x, z, _) in enumerate(o.NEEDLES):
            s = float(hit(t, (.7 + .12 * i, 0), (1.7 + .12 * i, 1, "in"), (3.6, 1)))
            p.m("needle_%d" % i, x * 1.6 * s, -2.75 * s, z * 1.4 * s).r("needle_%d" % i, x=-z * 60 * s, z=x * 52 * s)
        p.m("dust", y=1.0 * a).r("dust", x=20 * a)
