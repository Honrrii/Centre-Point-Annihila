"""The root-bound colossus: three long legs, two trailing arms, no face.

Roots grew round the stones of something built, then lifted it. The ribs are a
cage, and in the cage hangs a seed the size of a cart, which swings toward
whatever it is minding. It walks one leg at a time, like a tall stool learning.
"""
from giants import *  # noqa: F403
from solid import *  # noqa: F403

BARK_A, BARK_B, PALE = (.66, .54, .42), (.50, .42, .36), (.80, .70, .54)


class HollowGrove(Giant):
    name = "hollow_grove"
    period, stride, lift, duty = 6.0, 3.6, 1.3, .70
    limbs = (("hipf", "kneef", "footf", (0, .4, 1), .0), ("hip_l", "knee_l", "foot_l", (1, .4, -.4), .333), ("hip_r", "knee_r", "foot_r", (-1, .4, -.4), .667))
    wake_s, fall_s = 7., 6.
    ember = (1., .62, .16)

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("hips", "root", (0, 6.6, 0)), ("chest", "hips", (0, 7.8, 0)), ("crown", "chest", (0, 11.2, 0)), ("seed", "chest", (0, 10.7, 0)),
                ("bough_l", "crown", (.8, 11.9, .1)), ("bough_r", "crown", (-.8, 11.9, 0)),
                ("hipf", "hips", (0, 6.4, .9)), ("kneef", "hipf", (0, 4.1, 2.5)), ("footf", "kneef", (0, .5, 2.4))]
        for s, k in ((1, "l"), (-1, "r")):
            rows += [("hip_" + k, "hips", (s * .85, 6.4, -.5)), ("knee_" + k, "hip_" + k, (s * 2.3, 4.2, -1.4)), ("foot_" + k, "knee_" + k, (s * 2.1, .5, -1.7)),
                     ("arm_" + k, "chest", (s * 1.7, 10.8, .1)), ("elbow_" + k, "arm_" + k, (s * 2.9, 8.3, .1)), ("wrist_" + k, "elbow_" + k, (s * 3.0, 5.3, .7)), ("tip_" + k, "wrist_" + k, (s * 2.9, 3.5, 1.2))]
        return rows

    def body(o):
        b = Body(o.rig, 11)
        cut = (.80, .77, .70)
        R = b.R

        def strand(bone, a, c, r0, r1, n, spread, tint=BARK_A, sides=6):
            """Several roots twisting round one another from a to c."""
            a, c = np.asarray(a, float), np.asarray(c, float)
            d = unit(c - a)
            x = unit(np.cross(d, (.1, .2, 1)))
            y = np.cross(d, x)
            for i in range(n):
                q = 2 * np.pi * i / n + R.uniform(-.3, .3)
                w = R.uniform(1.2, 2.6) * (1 if i % 2 else -1)
                us = np.linspace(-.05, 1.05, 6)
                pts = [a + (c - a) * u + (x * np.cos(q + w * u) + y * np.sin(q + w * u)) * spread * (1 - .35 * u) * R.uniform(.75, 1.15) for u in us]
                b.tube(bone, pts, np.linspace(r0, r1, 6) * R.uniform(.75, 1.25), sides, np.array(tint) * R.uniform(.8, 1.2), BARK, .5)

        # What it grew through: cut blocks, still coursed, held in the pelvis and feet.
        for x, y, z, w, h, d, a in [(0, 6.55, .1, 1.5, .7, 1.3, 6), (-.5, 7.15, 0, 1.1, .55, 1.1, -10), (.55, 7.2, -.1, .9, .5, 1.0, 14), (.05, 7.7, .05, 1.3, .45, .95, 3)]:
            b.box("hips" if y < 7 else "chest", (x, y, z), (w * 1.3, h * 1.15, d * 1.25), (R.uniform(-5, 5), a, R.uniform(-5, 5)), cut, ASHLAR, .6)
        strand("hips", (0, 5.8, 0), (0, 7.7, 0), .20, .16, 9, 1.05)
        # Ribs: a cage open at the front.
        for i in range(13):
            q = np.radians(28 + i * (304 / 12))
            out = np.array([np.sin(q), 0, np.cos(q)])
            w = R.uniform(-.25, .25)
            side = np.array([out[2], 0, -out[0]])
            pts = [(0, 7.4, 0) + out * .75, (0, 8.5, 0) + out * 1.75 + side * w, (0, 9.8, 0) + out * 2.0 - side * w, (0, 11.0, 0) + out * 1.45, (0, 11.8, 0) + out * .4]
            b.tube("chest", pts, np.array([.24, .19, .16, .18, .22]) * R.uniform(.8, 1.2), 7, np.array(BARK_A if i % 3 else BARK_B) * R.uniform(.85, 1.15), BARK, .5)
        for h, r in ((8.3, 1.66), (10.4, 1.86)):  # withies tying them
            q = np.linspace(.6, 5.7, 12)
            b.tube("chest", np.c_[np.sin(q) * r, h + .18 * np.sin(q * 3), np.cos(q) * r], [.05] + [.085] * 10 + [.05], 5, BARK_B, BARK, .4)
        # The seed, on a stalk from the top of the cage.
        b.tube("seed", [(0, 11.4, 0), (.08, 10.9, .05), (0, 10.35, 0)], [.11, .08, .12], 6, PALE, BARK, .1)
        b.rock("seed", (0, 9.5, 0), (.66, .98, .66), (0, 0, 0), (1., .62, .20), CRYSTAL, 0, n=3, cuts=2, rough=.03, glow=.35)
        for i in range(6):
            q = i * np.pi / 3
            pts = [(np.sin(q + j * .12) * r, h, np.cos(q + j * .12) * r) for j, (r, h) in enumerate([(.10, 10.5), (.56, 10.0), (.72, 9.5), (.50, 8.85), (.05, 8.45)])]
            b.tube("seed", pts, [.06, .07, .05, .05, .02], 5, PALE, BARK, .0)
        # Shoulders and the long arms.
        for s, k in ((1, "l"), (-1, "r")):
            strand("chest", (s * .5, 11.5, -.1), (s * 1.9, 10.7, .1), .24, .20, 5, .30, BARK_B)
            strand("arm_" + k, (s * 1.65, 10.9, .1), (s * 2.9, 8.25, .1), .21, .16, 5, .30)
            b.rock("arm_" + k, (s * 1.85, 10.9, .05), (.62, .55, .62), (0, 0, s * 20), cut, ASHLAR, .8)
            strand("elbow_" + k, (s * 2.9, 8.4, .1), (s * 3.0, 5.25, .7), .17, .12, 5, .27, BARK_B)
            b.rock("elbow_" + k, (s * 2.93, 8.3, .1), (.40, .42, .40), (0, 0, 0), BARK_A, BARK, .5)
            strand("wrist_" + k, (s * 3.0, 5.4, .7), (s * 2.95, 4.6, .9), .14, .11, 5, .22)
            for i in range(5):  # fingers that were rootlets
                q = i * 2 * np.pi / 5
                o1 = np.array([np.cos(q), 0, np.sin(q)])
                b.tube("wrist_" + k, [np.array((s * 2.95, 4.75, .85)) + o1 * .14, np.array((s * 2.95, 4.1, .98)) + o1 * .34, np.array((s * 2.92, 3.55, 1.15)) + o1 * .30], [.10, .075, .06], 5, PALE, BARK, .1)
                b.tube("tip_" + k, [np.array((s * 2.92, 3.6, 1.14)) + o1 * .30, np.array((s * 2.9, 3.0, 1.3)) + o1 * .22, np.array((s * 2.9, 2.4, 1.6)) + o1 * .08], [.06, .045, .012], 5, PALE, BARK, .1)
            for i in range(3):
                b.vine("arm_" + k, (s * (1.9 + i * .35), 10.4 - i * .8, .1), R.uniform(1.2, 2.4))
        # Legs, each a twist of roots splaying into a foot that grips.
        for hip, knee, foot in (("hipf", "kneef", "footf"), ("hip_l", "knee_l", "foot_l"), ("hip_r", "knee_r", "foot_r")):
            h = {n: o.rig.head[o.rig.at[n]] for n in (hip, knee, foot)}
            strand(hip, h[hip] + (0, .2, 0), h[knee], .23, .17, 6, .40)
            b.rock(knee, h[knee], (.52, .48, .52), (0, 0, 0), BARK_B, BARK, .8)
            strand(knee, h[knee], h[foot] + (0, .1, 0), .18, .17, 6, .32, BARK_B)
            b.box(foot, h[foot] + (0, -.02, 0), (1.05, .75, 1.05), (0, R.uniform(0, 60), 0), cut, ASHLAR, .8)
            for i in range(8):
                q = i * np.pi / 4 + R.uniform(-.2, .2)
                d = np.array([np.sin(q), 0, np.cos(q)])
                L = R.uniform(1.0, 1.6)
                b.tube(foot, [h[foot] + (0, .55, 0) + d * .2, h[foot] + d * .66 + (0, .1, 0), h[foot] + d * L * .8 + (0, -.36, 0), h[foot] + d * L * 1.1 + (0, -.46, 0)], [.17, .16, .11, .03], 6, BARK_A, BARK, .5)
        # Crown: boughs and autumn leaves, thin enough to see sky through.
        gold = ((.44, .20, .04), (.90, .58, .12))
        for bone, s in (("crown", 0), ("bough_l", 1), ("bough_r", -1)):
            root = np.array([s * .4, 11.6, 0.])
            for i in range(4 if s else 5):
                q = R.uniform(-.9, .9) + (0 if s > 0 else np.pi if s < 0 else i * 1.25)
                L = R.uniform(1.6, 2.5)
                out = np.array([np.cos(q), 0, np.sin(q)])
                end = root + out * L * (1. if s else .55) + (0, R.uniform(1.1, 2.2) + (.9 if not s else 0), 0)
                mid = (root + end) / 2 + (0, .15, 0) + R.normal(size=3) * .15
                b.tube(bone, [root, mid, end], [.17, .10, .04], 6, BARK_A, BARK, .3)
                b.leaves(bone, end + (0, .1, 0), R.uniform(.75, 1.05), 150, .34, gold, .6)
                b.leaves(bone, mid + (0, .35, 0), .55, 60, .30, gold, .6)
        for i in range(10):
            q = R.uniform(0, 6.28)
            b.vine("chest", (np.sin(q) * 1.7, 10.2, np.cos(q) * 1.7), R.uniform(1.0, 2.6))
        b.grass(46, ("hips", "footf", "foot_l", "foot_r", "arm_l", "arm_r"), height=.42, blades=8)
        for bone in ("footf", "foot_l", "foot_r"):
            c = o.rig.head[o.rig.at[bone]]
            q = np.linspace(0, 6.1, 20)
            b.engrave(bone, np.c_[c[0] + 3 * np.sin(q), q * 0 + .55, c[2] + 3 * np.cos(q)], np.c_[q * 0 + c[0], q * 0 + .55, q * 0 + c[2]], .022, out=.0)
        return b.mesh(ao=1.8)

    # --- movement
    def hang(o, p, t, much=1., lag=0.):
        """Arms and seed swing late, after whatever the body did."""
        for s, k in ((1, "l"), (-1, "r")):
            p.r("arm_" + k, x=3 * np.sin(t + lag + s) * much, z=s * 2 * much).r("elbow_" + k, x=-4 * np.sin(t + lag + s - .6) * much).r("wrist_" + k, x=-5 * np.sin(t + lag + s - 1.2) * much).r("tip_" + k, x=-6 * np.sin(t + lag + s - 1.7) * much)
        for s, k in ((1, "l"), (-1, "r")):
            p.r("bough_" + k, z=1.4 * np.sin(t + s * .5) * much)

    def sway(o, p, u, drop):
        a = 2 * np.pi * u
        p.r("chest", x=3.0 * np.sin(a * 3 - .7), z=2.6 * np.sin(a - .4), y=3 * np.sin(a)).r("crown", x=-2 * np.sin(a * 3 - 1.4), z=-2.2 * np.sin(a - .9))
        p.r("seed", x=9 * np.sin(a * 3 - 1.8), z=7 * np.sin(a - 1.2))
        o.hang(p, a, 1.8)

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        o.breathe(p, t, .8)
        p.r("crown", z=1.2 * np.sin(a)).r("seed", x=3 * np.sin(a), z=3 * np.cos(a))
        o.hang(p, a)
        o.plant(p)

    def look(o, p, t, u):
        """The seed swings toward you and stays there, against its own weight."""
        k = float(ramp(t, (0, 0), (2.2, 1), (5.2, 1), (7, 0)))
        p.m("hips", y=-.7 * k).r("chest", x=15 * k).r("seed", x=-30 * k + 3 * np.sin(t * 2) * k).r("crown", x=-10 * k)
        o.hang(p, t * .9 * (1 - u), k)
        o.plant(p)

    def asleep(o, p, d):
        """Folded to the ground like a tent, arms wound round the cage: a thicket."""
        p.m("hips", y=-4.6 * d).r("hips", y=14 * d).r("chest", x=6 * d).r("crown", x=8 * d).m("crown", y=-.5 * d)
        for s, k in ((1, "l"), (-1, "r")):
            p.r("arm_" + k, z=s * 8 * d, x=-18 * d).r("elbow_" + k, x=-74 * d, y=-s * 34 * d).r("wrist_" + k, y=-s * 60 * d, x=-10 * d).r("tip_" + k, y=-s * 40 * d)
            p.r("bough_" + k, z=-s * 16 * d)
        o.plant(p, {"footf": (0, 0, 1.7 * d), "foot_l": (1.7 * d, 0, -.8 * d), "foot_r": (-1.7 * d, 0, -.8 * d)})

    def wake(o, p, t, u):
        d = float(ramp(u, (0, 1), (.18, .98), (.5, .55), (.6, .58), (.94, -.03), (1, 0)))
        o.asleep(p, d)
        k = np.sin(np.pi * u)
        p.r("seed", x=16 * np.sin(u * 14) * k, z=10 * np.cos(u * 11) * k).r("crown", x=2 * np.sin(u * 60) * np.exp(-((u - .3) / .15) ** 2))
        o.plant(p, {"footf": (0, .8 * np.exp(-((u - .42) / .05) ** 2), 1.7 * d), "foot_l": (1.7 * d, .8 * np.exp(-((u - .56) / .05) ** 2), -.8 * d), "foot_r": (-1.7 * d, .8 * np.exp(-((u - .7) / .05) ** 2), -.8 * d)})

    def attacks(o):
        o.strikes = {"lash": dict(time=3.4, start=1.35, end=1.85, next=2.8), "slam": dict(time=4.2, start=2.05, end=2.25, next=3.5), "stomp": dict(time=3.0, start=1.3, end=1.5, next=2.5)}
        return {"lash": (3.4, o.lash), "slam": (4.2, o.slam), "stomp": (3.0, o.stomp)}

    def lash(o, p, t, u):
        """One arm uncoils from behind: shoulder, elbow, wrist, each a beat later."""
        def wave(lag):
            return float(hit(t, (0, 0), (1.0 + lag, 1), (1.25 + lag, 1.04), (1.65 + lag, -1, "in"), (2.2 + lag, -1.05, "out"), (3.4, 0)))
        a, c, e = wave(0), wave(.10), wave(.18)
        w = float(ease(min(t / .6, (3.4 - t) / .8, 1)))
        p.m("hips", y=-1.0 * w).r("hips", y=-10 * a).r("chest", y=-34 * a, x=16 * w)
        p.r("arm_l", y=-50 * a - 20 * w, x=-46 * w, z=20 * a * w).r("elbow_l", x=-12 * w, y=-42 * c).r("wrist_l", y=-46 * e).r("tip_l", y=-40 * e)
        p.r("arm_r", x=24 * w, z=-14 * w).r("seed", x=-12 * w, z=18 * a)
        o.plant(p)

    def slam(o, p, t, u):
        """Both arms rise like boughs in a wind, and come down together."""
        r = float(hit(t, (0, 0), (1.5, 1), (1.85, 1.04), (2.1, -.5, "in"), (2.9, -.42), (4.2, 0)))
        up, down = max(r, 0), max(-r, 0)
        q = shiver(t, 2.1, 1, 3, 20)
        p.m("hips", y=-.2 * up - 2.6 * down + .1 * q).r("chest", x=-12 * up + 62 * down + q).r("crown", x=6 * up - 22 * down + 3 * q).r("seed", x=20 * up - 50 * down)
        for s, k in ((1, "l"), (-1, "r")):
            p.r("arm_" + k, x=-150 * up - 104 * down, z=s * 14 * up).r("elbow_" + k, x=-22 * up - 4 * down).r("wrist_" + k, x=-20 * up - 10 * down).r("tip_" + k, x=-30 * up - 20 * down)
        o.plant(p, {"footf": (0, 0, .3 * down)})

    def stomp(o, p, t, u):
        r = float(hit(t, (0, 0), (.95, 1), (1.15, 1), (1.36, 0, "in"), (3, 0)))
        p.m("hips", z=-.6 * r, y=.1 * r + .08 * shiver(t, 1.36, 1, 4, 22)).r("chest", x=-8 * r)
        o.hang(p, t * 2, 1.2 * np.sin(np.pi * u))
        o.plant(p, {"footf": (0, 3.0 * r, 1.0 * r)}, {"footf": turn(x=-18 * r)})

    def guard(o, p, t, u):
        """Arms crossed over the open side of the cage."""
        s1 = np.sin(2 * np.pi * u)
        p.m("hips", y=-1.0 + .06 * s1).r("chest", x=8).r("seed", x=12)
        for s, k in ((1, "l"), (-1, "r")):
            p.r("arm_" + k, x=-34 + s * 5, z=s * 6).r("elbow_" + k, x=-62, y=-s * 52).r("wrist_" + k, y=-s * 34, x=-14).r("tip_" + k, y=-s * 30)
        o.plant(p)

    def charge(o, p, t, u):
        k = float(ramp(t, (0, 0), (1.3, 1), (2.0, 1), (2.6, 0)))
        p.m("hips", y=-.5 * k).r("chest", x=-7 * k + .5 * np.sin(t * 30) * k).r("seed", x=2 * np.sin(t * 26) * k)
        for s, k2 in ((1, "l"), (-1, "r")):
            p.r("arm_" + k2, z=s * 52 * k, x=-12 * k).r("elbow_" + k2, z=s * 24 * k).r("wrist_" + k2, z=s * 20 * k)
        o.plant(p)

    def flinch(o, p, t, u):
        k = np.exp(-t * 3.2) * (1 - np.exp(-t * 24))
        p.m("hips", y=-.2 * k, z=-.4 * k).r("chest", x=-11 * k, y=-9 * k).r("crown", x=9 * k + 2 * shiver(t, 0, 1, 4, 24)).r("seed", x=34 * k, z=20 * shiver(t, .1, 1, 2, 7))
        o.hang(p, t * 4, 2 * k)
        o.plant(p)

    def stagger(o, p, t, u):
        k = float(hit(t, (0, 0), (.6, 1, "in"), (1.7, .9), (3, 0)))
        p.m("hips", y=-2.0 * k, x=.9 * k).r("hips", z=-10 * k).r("chest", z=-12 * k, x=14 * k).r("crown", z=8 * k, x=8 * k).r("seed", z=30 * k * np.cos(t * 3))
        p.r("arm_l", x=-50 * k, z=20 * k).r("elbow_l", x=-10 * k).r("arm_r", x=30 * k, z=-34 * k)
        o.plant(p, {"foot_l": (.9 * k, 0, .4 * k)})

    def fall(o, p, t, u):
        """The knees fold one by one and the cage comes to rest round its seed."""
        a = float(hit(t, (0, 0), (1.2, .12), (2.3, .5, "in"), (2.8, .5), (3.8, 1, "in"), (6, 1)))
        q = shiver(t, 3.8, 1, 3, 18)
        p.m("hips", y=-5.3 * a + .1 * q, z=.8 * a, x=.7 * a).r("hips", x=14 * a, z=-12 * a).r("chest", x=30 * a + q, z=-10 * a).r("crown", x=22 * a, z=-14 * a).m("crown", y=-.7 * a).r("seed", x=-40 * a)
        for s, k in ((1, "l"), (-1, "r")):
            p.r("arm_" + k, x=-40 * a, z=s * 34 * a).r("elbow_" + k, x=-20 * a, z=s * 30 * a).r("wrist_" + k, z=s * 22 * a).r("bough_" + k, z=-s * 24 * a)
        o.plant(p, {"footf": (.5 * a, 0, 2.0 * a), "foot_l": (2.0 * a, 0, -.6 * a), "foot_r": (-1.6 * a, 0, -1.4 * a)})
