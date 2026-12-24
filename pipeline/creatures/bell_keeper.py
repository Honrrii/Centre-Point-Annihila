"""The metal custodian: a great bronze bell that never stopped tidying up.

Under the rim go six short legs, so it glides more than it walks. Rings turn
above, and between them a shuttered lamp on a jointed neck looks at one thing at
a time. One arm ends in a broad half-moon rake, the other in its own clapper;
when it is alarmed it rings itself.
"""
from giants import *  # noqa: F403
from solid import *  # noqa: F403

BRONZE, DARK, BRIGHT = (.80, .56, .30), (.42, .34, .26), (.95, .72, .36)


class BellKeeper(Giant):
    name = "bell_keeper"
    period, stride, lift, duty = 2.0, 1.2, .35, .60
    limbs = tuple(("hip_%d" % i, "knee_%d" % i, "foot_%d" % i, (np.sin(q), .5, np.cos(q)), (i % 2) * .5 + (i // 2) * .06) for i, q in enumerate(np.radians([30, 90, 150, 210, 270, 330])))
    core = "bell"
    wake_s, fall_s = 4.8, 4.2
    ember = (1., .72, .30)

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("bell", "root", (0, 2.6, 0)), ("chest", "bell", (0, 4.05, 0)), ("ring", "chest", (0, 4.7, 0)), ("neck", "chest", (0, 5.0, .1)), ("neck2", "neck", (0, 5.75, .1)), ("lamp", "neck2", (0, 5.95, .95)),
                ("lid_u", "lamp", (0, 6.0, 1.3)), ("lid_d", "lamp", (0, 5.9, 1.3))]
        for s, k in ((1, "l"), (-1, "r")):
            rows += [("arm_" + k, "chest", (s * 1.05, 4.55, 0)), ("fore_" + k, "arm_" + k, (s * 2.35, 4.9, .1)), ("hand_" + k, "fore_" + k, (s * 2.75, 2.7, .7))]
        for i, q in enumerate(np.radians([30, 90, 150, 210, 270, 330])):
            d = np.array([np.sin(q), 0, np.cos(q)])
            rows += [("hip_%d" % i, "bell", d * .95 + (0, 1.35, 0)), ("knee_%d" % i, "hip_%d" % i, d * 1.5 + (0, .85, 0)), ("foot_%d" % i, "knee_%d" % i, d * 1.35 + (0, .16, 0))]
        return rows

    def body(o):
        b = Body(o.rig, 31)
        R = b.R
        # The bell: a true bell's line, thick at the lip, with bands and a crack patched in gold.
        b.lathe("bell", (0, 0, 0), [(1.62, .95), (1.86, .80), (1.95, .92), (1.90, 1.12), (1.72, 1.42), (1.52, 1.85), (1.38, 2.3), (1.29, 2.8), (1.22, 3.25), (1.12, 3.55), (.90, 3.80), (.55, 3.95), (0, 4.0)], 48, tint=BRONZE, moss=.35, crease=50)
        b.lathe("bell", (0, 0, 0), [(1.60, .97), (1.30, 1.9), (1.0, 3.2), (0, 3.6)][::-1], 32, tint=DARK, moss=0, crease=60)
        for h, r in ((1.30, 1.82), (1.46, 1.73), (2.72, 1.33), (2.86, 1.31), (3.42, 1.21)):
            b.lathe("bell", (0, h, 0), [(r - .04, -.045), (r + .045, -.02), (r + .045, .02), (r - .04, .045)], 48, tint=BRIGHT, moss=.2)
        for i in range(12):  # plain bosses round the shoulder, and lit cuts between the bands
            q = i * np.pi / 6
            d = np.array([np.sin(q), 0, np.cos(q)])
            b.rock("bell", d * 1.27 + (0, 3.12, 0), .10, (0, 0, 0), BRIGHT, METAL, .1, n=2, cuts=2)
            r = np.linspace(1.62, 1.37, 7)
            y = np.linspace(1.62, 2.50, 7)
            w = np.array([0, .16, .02, -.16, -.02, .16, 0]) * (1 if i % 2 else -1)
            b.engrave("bell", np.array([(np.sin(q + w_) * 4, y_, np.cos(q + w_) * 4) for w_, y_ in zip(w, y)]), np.array([(0, y_, 0) for y_ in y]), .026)
        b.lathe("chest", (0, 0, 0), [(.62, 3.92), (.80, 4.05), (.80, 4.25), (.55, 4.40), (.42, 4.75), (.50, 5.0), (.30, 5.12), (0, 5.14)], 24, tint=DARK, moss=.15)
        # Rings on gimbals, turning at their own pace.
        for r, tilt, w in ((1.02, 14, .07), (.80, -24, .055)):
            q = np.linspace(0, 2 * np.pi, 37)
            ring = np.c_[np.sin(q) * r, q * 0, np.cos(q) * r] @ turn(x=tilt, z=tilt * .6).T + (0, 4.72, 0)
            b.tube("ring", ring[::3], [w] * 13, 6, BRIGHT, METAL, .1, knots=0)
            for i in range(0, 12, 3):
                b.rock("ring", ring[i * 3], w * 2.1, (0, 0, 0), BRONZE, METAL, .1, n=2, cuts=3)
        # Neck and lamp.
        b.tube("neck", [(0, 4.95, .1), (0, 5.4, -.12), (0, 5.78, .1)], [.17, .13, .15], 10, BRONZE, METAL, .2, knots=0)
        b.rock("neck2", (0, 5.78, .1), .20, (0, 0, 0), BRIGHT, METAL, .1, n=2, cuts=3)
        b.tube("neck2", [(0, 5.78, .1), (0, 6.02, .5), (0, 5.96, .92)], [.12, .10, .12], 10, BRONZE, METAL, .2, knots=0)
        b.lathe("lamp", (0, 5.95, .80), [(.16, 0), (.36, .10), (.44, .32), (.44, .62), (.50, .66), (.50, .74), (.38, .74)], 20, (90, 0, 0), BRONZE, moss=.15)
        b.rock("lamp", (0, 5.95, 1.36), (.32, .32, .20), (0, 0, 0), (1., .85, .5), CRYSTAL, 0, n=2, cuts=1, glow=1.)
        for i in range(3):
            q = np.radians(-40 + 40 * i)
            b.prism("lamp", (np.sin(q) * .38, 5.95 + np.cos(q) * .38, 1.05), (np.sin(q) * .62, 5.95 + np.cos(q) * .80, .60), .06, .02, 4, tint=BRIGHT, code=METAL, moss=.1)
        for k, a in (("lid_u", 0), ("lid_d", 180)):
            V = [(np.sin(t) * np.sin(q) * .43, 5.95 + np.cos(t) * .43, 1.32 + np.sin(t) * np.cos(q) * .30) for t in np.linspace(.15, 1.45, 6) for q in np.linspace(-1.5, 1.5, 12)]
            V = np.array(V)
            if a:
                V[:, 1] = 11.9 - V[:, 1]
            F = [f for i in range(5) for j in range(11) for f in ((i * 12 + j, i * 12 + j + 12, i * 12 + j + 13), (i * 12 + j, i * 12 + j + 13, i * 12 + j + 1))]
            b.add(k, V, np.array(F)[:, ::-1] if a else F, DARK, METAL, .1, 0, soft=True)
        # Arms: folding rods with counterweights.
        for s, k in ((1, "l"), (-1, "r")):
            b.rock("arm_" + k, (s * 1.05, 4.55, 0), .30, (0, 0, 0), BRIGHT, METAL, .15, n=2, cuts=4)
            for z in (-.13, .13):
                b.tube("arm_" + k, [(s * 1.0, 4.55, z), (s * 1.7, 4.85, z), (s * 2.4, 4.9, .1 + z)], [.085, .07, .08], 8, BRONZE, METAL, .25, knots=0)
            b.rock("fore_" + k, (s * 2.35, 4.9, .1), .22, (0, 0, 0), BRIGHT, METAL, .15, n=2, cuts=4)
            b.tube("fore_" + k, [(s * 2.2, 5.6, -.15), (s * 2.35, 4.9, .1), (s * 2.6, 3.7, .45), (s * 2.75, 2.7, .7)], [.05, .10, .085, .10], 8, BRONZE, METAL, .25, knots=0)
            b.lathe("fore_" + k, (s * 2.18, 5.45, -.18), [(0, 0), (.20, .05), (.24, .22), (.16, .38), (0, .42)], 14, tint=DARK, moss=.2)
        # Left: the rake, a half moon with broad tines.
        q = np.linspace(-1.35, 1.35, 9)
        b.tube("hand_l", np.c_[2.75 + np.sin(q) * 1.05, 1.62 - np.cos(q) * .55 + .62, q * 0 + .85], [.05] + [.11] * 7 + [.05], 8, BRIGHT, METAL, .15, knots=0)
        b.tube("hand_l", [(2.75, 2.75, .7), (2.75, 2.2, .8), (2.75, 1.7, .85)], [.10, .09, .11], 8, BRONZE, METAL, .2, knots=0)
        for x in np.linspace(-.9, .9, 7):
            y = 2.24 - np.cos(np.arcsin(np.clip(x / 1.05, -1, 1))) * .55
            b.prism("hand_l", (2.75 + x, y + .05, .85), (2.75 + x * 1.12, y - .85 + abs(x) * .25, 1.12), .10, .06, 4, .3, DARK, METAL, .2)
        # Right: the clapper.
        b.tube("hand_r", [(-2.75, 2.75, .7), (-2.75, 2.2, .75), (-2.75, 1.6, .8)], [.09, .08, .10], 8, BRONZE, METAL, .2, knots=0)
        b.lathe("hand_r", (-2.75, .78, .8), [(0, 0), (.30, .06), (.48, .28), (.50, .50), (.34, .76), (.16, 1.0), (0, 1.02)], 20, tint=DARK, moss=.15)
        b.lathe("hand_r", (-2.75, 1.16, .8), [(.46, -.05), (.54, 0), (.46, .05)], 20, tint=BRIGHT, moss=.1)
        for i in range(6):
            h, kn, f = (o.rig.head[o.rig.at[n % i]] for n in ("hip_%d", "knee_%d", "foot_%d"))
            b.tube("hip_%d" % i, [h, (h + kn) / 2 + (0, .1, 0), kn], [.17, .14, .13], 8, BRONZE, METAL, .2, knots=0)
            b.rock("knee_%d" % i, kn, .17, (0, 0, 0), BRIGHT, METAL, .1, n=2, cuts=4)
            b.tube("knee_%d" % i, [kn, f + (0, .05, 0)], [.12, .10], 8, DARK, METAL, .2, knots=0)
            b.lathe("foot_%d" % i, f + (0, -.16, 0), [(.30, 0), (.31, .08), (.16, .20), (.10, .30), (0, .3)], 12, tint=BRONZE, moss=.3)
        b.grass(16, ("bell", "chest"), height=.22, blades=6)
        # A little of what it has been tending, caught on the rim.
        for q in (.5, 2.4, 4.4):
            b.vine("bell", (np.sin(q) * 1.33, 2.95, np.cos(q) * 1.33), .9, (np.sin(q) * .35, np.cos(q) * .35), .13)
        return b.mesh(ao=1.1)

    # --- movement
    def eye(o, p, shut):
        """How far the lamp's lids are closed, 0 to 1."""
        p.r("lid_u", x=-62 * (1 - shut)).r("lid_d", x=62 * (1 - shut))

    def sway(o, p, u, drop):
        a = 2 * np.pi * u
        p.r("chest", y=3 * np.sin(a)).r("ring", y=90 * u).r("neck", x=2.5 * np.sin(a * 2)).r("lamp", x=-3 * np.sin(a * 2 - .5))
        o.eye(p, .25)
        for s, k in ((1, "l"), (-1, "r")):
            p.r("arm_" + k, y=6 * np.sin(a)).r("fore_" + k, x=5 * np.sin(a * 2 - .6 + s))

    def walk(o, p, t, u, turning=0.):
        super().walk(p, t, u, turning)

    def breathe(o, p, t, much=1.):
        p.m("bell", y=-.03 * (1 + np.sin(t * 2 * np.pi / 6)) * much)

    def idle(o, p, t, u):
        """Rakes a few strokes at nothing, looks at the result."""
        o.breathe(p, t)
        k = np.sin(np.pi * np.clip(u * 2, 0, 1))
        a = np.sin(2 * np.pi * u * 4) * k
        p.r("ring", y=90 * u).r("arm_l", y=-14 * k + 9 * a).r("fore_l", x=-9 * a - 6 * k).r("neck", x=14 * k).r("lamp", x=16 * k, y=8 * a)
        o.eye(p, .30 + .7 * np.exp(-((u - .7) / .02) ** 2))
        o.plant(p)

    def look(o, p, t, u):
        y = ramp(t, (0, 0), (1.2, 42), (2.6, 42), (3.6, -38), (5.4, -38), (7, 0))
        k = float(ramp(t, (0, 0), (1, 1), (6, 1), (7, 0)))
        p.r("chest", y=y * .4).r("neck", x=16 * k, y=y * .3).r("neck2", x=-10 * k).r("lamp", y=y * .6, x=6 * k).r("ring", y=90 * u)
        o.eye(p, .25 - .25 * k + .5 * np.exp(-((t - 3.1) / .12) ** 2))
        o.plant(p)

    def asleep(o, p, d):
        """The bell sits on the ground and everything else folds away behind it."""
        p.m("bell", y=-.86 * d).r("bell", z=5 * d, x=3 * d).r("neck", x=62 * d).r("neck2", x=40 * d).r("lamp", x=24 * d)
        for s, k in ((1, "l"), (-1, "r")):
            p.r("arm_" + k, y=s * 34 * d, z=-s * 22 * d).r("fore_" + k, x=20 * d, z=-s * 14 * d)
        o.eye(p, .25 + .75 * d)
        o.plant(p, {l[2]: tuple(-o.home[l[2]] * np.array([.35, 0, .35]) * d) for l in o.limbs})

    def wake(o, p, t, u):
        d = float(ramp(u, (0, 1), (.2, .96), (.6, .3), (.9, -.03), (1, 0)))
        o.asleep(p, d)
        p.r("bell", z=2.4 * np.sin(u * 30) * np.exp(-u * 4)).r("ring", y=90 * ease(u))

    def attacks(o):
        o.strikes = {"rake": dict(time=2.6, start=1.0, end=1.4, next=2.1), "clap": dict(time=2.8, start=1.25, end=1.42, next=2.3), "toll": dict(time=4.0, start=1.9, end=2.1, next=3.4)}
        return {"rake": (2.6, o.rake), "clap": (2.8, o.clap), "toll": (4.0, o.toll)}

    def rake(o, p, t, u):
        a = float(hit(t, (0, 0), (.75, 1), (.95, 1.05), (1.42, -1, "in"), (1.75, -1.05, "out"), (2.6, 0)))
        w = float(ease(min(t / .5, (2.6 - t) / .6, 1)))
        p.r("chest", y=-46 * a).r("arm_l", y=-40 * a - 40 * w, z=10 * w).r("fore_l", x=-34 * w, y=-20 * a).r("hand_l", x=-22 * w).r("neck", x=12 * w).r("lamp", y=30 * a).r("ring", y=90 * u).r("arm_r", y=20 * w)
        p.m("bell", y=-.12 * w)
        o.eye(p, .1)
        o.plant(p)

    def clap(o, p, t, u):
        """The clapper goes over the top."""
        r = float(hit(t, (0, 0), (.95, 1), (1.18, 1.05), (1.34, -.28, "in"), (1.8, -.24), (2.8, 0)))
        w = float(ease(min(t / .5, (2.8 - t) / .7, 1)))
        p.r("chest", y=26 * w, x=-8 * max(r, 0) + 16 * max(-r, 0)).r("arm_r", y=44 * w, x=-84 * r - 0 * w, z=-6 * w).r("fore_r", x=-52 * max(r, 0) - 30 * w).r("neck", x=8 * w).r("lamp", x=8 * w, y=-20 * w).r("ring", y=90 * u)
        p.m("bell", y=-.15 * max(-r, 0) * 3 + .05 * shiver(t, 1.34, 1, 4, 26))
        o.eye(p, .1)
        o.plant(p)

    def toll(o, p, t, u):
        """Lifts on its legs, and the clapper swings into its own side."""
        k = float(ramp(t, (0, 0), (1.3, 1), (2.6, 1), (4, 0)))
        a = float(hit(t, (0, 0), (1.4, 1), (1.7, 1.03), (1.95, -.10, "in"), (2.4, .25, "out"), (4, 0)))
        q = shiver(t, 1.95, 1, 1.4, 34)
        p.m("bell", y=.30 * k, x=.05 * q).r("bell", z=2.2 * q).r("arm_r", y=-10 * k, z=40 * a - 26 * k * (1 - a)).r("fore_r", z=26 * a - 16 * k * (1 - a)).r("arm_l", z=26 * k, y=30 * k).r("neck", x=-10 * k + q).r("lamp", x=-18 * k).r("ring", y=90 * u, x=3 * q)
        o.eye(p, .6 * k + .2)
        o.plant(p)

    def guard(o, p, t, u):
        """Settles onto its lip; the lamp withdraws and the rake goes in front."""
        s = np.sin(2 * np.pi * u)
        p.m("bell", y=-.55 + .02 * s).r("neck", x=-22).r("neck2", x=62).r("lamp", x=-30).r("ring", y=90 * u)
        p.r("arm_l", y=-78, z=-14).r("fore_l", x=-14, z=-10).r("arm_r", y=66, z=14).r("fore_r", x=-14, z=10)
        o.eye(p, .8)
        o.plant(p)

    def charge(o, p, t, u):
        k = float(ramp(t, (0, 0), (1.3, 1), (2.0, 1), (2.6, 0)))
        p.r("ring", y=float(ramp(t, (0, 0), (2.6, 720)))).m("ring", y=.35 * k).m("bell", y=.2 * k, x=.012 * np.sin(t * 60) * k).r("neck", x=-14 * k).r("arm_l", z=30 * k).r("arm_r", z=-30 * k)
        o.eye(p, .25 - .25 * k)
        o.plant(p)

    def flinch(o, p, t, u):
        k = np.exp(-t * 3.2) * (1 - np.exp(-t * 26))
        q = shiver(t, 0, 1, 2.6, 36)
        p.m("bell", z=-.3 * k).r("bell", x=-10 * k, z=2.5 * q).r("neck", x=-20 * k).r("lamp", y=30 * k + 4 * q).r("ring", x=8 * q).r("arm_l", z=20 * k).r("arm_r", z=-20 * k)
        o.eye(p, .25 + .7 * k)
        o.plant(p)

    def stagger(o, p, t, u):
        """Rocks right over on its rim and back, like a dropped bowl."""
        w = np.exp(-t * .9) * (1 - t / 3)
        p.m("bell", y=-.35 * w, x=-.35 * np.sin(t * 5.2) * w).r("bell", z=17 * np.sin(t * 5.2) * w, x=9 * np.cos(t * 5.2) * w * (1 - np.exp(-t * 8)))
        p.r("neck", x=38 * w, z=24 * np.sin(t * 5.2 - .8) * w).r("lamp", x=20 * w).r("arm_l", z=-24 * np.sin(t * 5.2 - .5) * w).r("arm_r", z=-24 * np.sin(t * 5.2 - .5) * w).r("ring", x=20 * np.sin(t * 6) * w, y=90 * u)
        o.eye(p, .25 + .5 * w)
        o.plant(p)

    def fall(o, p, t, u):
        """The legs go, it lands on its rim, tips, and the lamp shuts."""
        a = float(hit(t, (0, 0), (.5, .1), (1.0, 1, "in"), (4.2, 1)))
        b = float(hit(t, (1.0, 0), (2.1, 1, "in"), (2.4, .93, "out"), (2.7, 1, "in"), (4.2, 1)))
        p.m("bell", y=-.90 * a - .55 * b, x=.9 * b).r("bell", z=-64 * b, y=10 * b).r("neck", x=70 * a, z=-24 * b).r("neck2", x=50 * a).r("lamp", x=20 * a, z=-20 * b).r("ring", x=30 * b, z=-26 * b).m("ring", y=-.25 * b)
        p.r("arm_l", z=-10 * a + 34 * b, x=20 * b).r("fore_l", z=20 * b).r("arm_r", z=40 * a + 20 * b, x=-20 * b).r("fore_r", z=30 * a)
        o.eye(p, float(ramp(t, (2.4, .3), (3.4, 1))))
        for i in range(6):
            p.r("hip_%d" % i, x=20 * b * np.cos(i), z=20 * a * np.sin(i * 2)).r("knee_%d" % i, x=-30 * a * np.cos(i), z=30 * a * np.sin(i))
