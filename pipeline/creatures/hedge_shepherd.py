"""A gentle one of the great forest: a tor that let the ivy have it.

Long in the arm and short in the leg, with no neck to speak of; it goes about
bent, because everything it looks after is small. Ivy hangs from it like a cloak
nobody has taken off for centuries, flowers grow where rain collects, and there
is a nest on one shoulder it walks carefully for. It kneels to talk."""
from giants import *  # noqa: F403
from solid import *  # noqa: F403

BLOOM = (((.62, .16, .24), (.92, .44, .48)), ((.72, .62, .30), (.98, .92, .72)), ((.40, .28, .62), (.70, .58, .92)))


class HedgeShepherd(Giant):
    name = "hedge_shepherd"
    period, stride, lift, duty = 4.8, 2.7, .8, .70
    limbs = (("thigh_l", "shin_l", "foot_l", (.3, 0, 1), .0), ("thigh_r", "shin_r", "foot_r", (-.3, 0, 1), .5))
    wake_s, fall_s = 7.0, 5.0
    ember = (1., .66, .22)

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("hips", "root", (0, 3.5, -.3)), ("waist", "hips", (0, 4.3, -.25)), ("chest", "waist", (0, 5.5, 0)), ("head", "chest", (0, 7.0, 1.25)), ("mantle", "chest", (0, 7.0, -.8))]
        for s, k in ((1, "l"), (-1, "r")):
            rows += [("thigh_" + k, "hips", (s * 1.05, 3.3, -.25)), ("shin_" + k, "thigh_" + k, (s * 1.35, 1.9, .15)), ("foot_" + k, "shin_" + k, (s * 1.3, .5, -.25)),
                     ("arm_" + k, "chest", (s * 2.35, 6.7, .15)), ("fore_" + k, "arm_" + k, (s * 3.0, 4.2, .15)), ("hand_" + k, "fore_" + k, (s * 2.9, 1.9, .75)), ("fingers_" + k, "hand_" + k, (s * 2.9, 1.25, 1.15))]
        return rows

    def body(o):
        b = Body(o.rig, 31)
        R = b.R
        grey, warm, dark, pale = (.66, .67, .66), (.72, .66, .56), (.42, .44, .45), (.80, .79, .73)

        def stone(bone, at, size, rot=(0, 0, 0), tint=grey, moss=.55, n=3):
            b.rock(bone, at, size, rot, tint, moss=moss, n=n, cuts=8, rough=.10)

        stone("hips", (0, 3.45, -.3), (1.35, .85, 1.05), (6, 0, 3), grey)
        stone("hips", (.75, 3.85, -.65), (.75, .55, .7), (0, 30, -16), warm)
        stone("hips", (-.8, 3.75, -.6), (.75, .6, .7), (0, -20, 14), dark)
        stone("waist", (0, 4.4, -.2), (1.45, .62, 1.15), (-4, 12, -4), warm)
        stone("chest", (.1, 5.35, .05), (1.85, .85, 1.35), (6, -8, 4), grey)
        stone("chest", (-.15, 6.2, .0), (2.15, .85, 1.45), (10, 10, -4), warm)
        stone("chest", (.1, 6.95, -.25), (1.95, .75, 1.35), (12, -6, 3), grey)
        stone("chest", (1.0, 5.75, 1.05), (.65, .55, .4), (0, 20, 12), dark)
        stone("chest", (-.85, 5.95, 1.15), (.75, .5, .4), (0, -16, -10), pale)
        stone("chest", (.05, 5.2, 1.15), (.7, .4, .35), (0, 0, 6), pale)
        # A long, patient face: brow, nose and jaw are three stones that found each other.
        stone("head", (0, 7.05, 1.45), (.82, .78, .72), (10, 0, 0), grey, .35, 4)
        stone("head", (0, 7.42, 1.92), (.86, .24, .34), (16, 0, 2), warm, .7)
        stone("head", (0, 6.98, 2.12), (.19, .40, .22), (-8, 0, 0), pale, .1)
        stone("head", (0, 6.48, 1.82), (.60, .27, .42), (6, 0, -2), dark, .5)
        stone("head", (.52, 6.85, 1.85), (.26, .24, .22), (0, 24, 0), grey, .4)
        stone("head", (-.52, 6.85, 1.85), (.27, .22, .22), (0, -24, 0), grey, .4)
        for s in (1, -1):
            b.rock("head", (s * .34, 7.13, 2.03), (.16, .13, .10), (0, 0, 0), (.04, .035, .04), moss=0, n=2)
            b.rock("head", (s * .34, 7.13, 2.115), (.072, .066, .04), (0, 0, 0), (1., .8, .45), moss=0, n=2, glow=.97)
        for i in range(9):  # a beard of hanging moss
            x = (i - 4) * .13
            b.vine("head", (x, 6.32 - .02 * abs(i - 4), 2.02 - abs(x) * .25), R.uniform(.6, 1.15) * (1.2 - abs(x)), leaf=.11)
        for s, k in ((1, "l"), (-1, "r")):
            stone("arm_" + k, (s * 2.45, 6.75, .05), (1.0, .95, 1.0), (0, s * 20, s * -12), warm if s > 0 else grey)
            stone("arm_" + k, (s * 2.8, 5.55, .15), (.66, .95, .68), (0, 0, s * 12), grey if s > 0 else dark)
            stone("arm_" + k, (s * 2.98, 4.65, .15), (.58, .55, .58), (0, 40, 0), dark)
            stone("fore_" + k, (s * 3.0, 3.75, .25), (.72, .72, .72), (-10, 0, 0), warm if s < 0 else grey)
            stone("fore_" + k, (s * 2.95, 2.85, .50), (.82, .72, .80), (-14, 30, 0), grey)
            stone("hand_" + k, (s * 2.9, 1.72, .80), (.88, .58, .74), (-10, 0, 0), pale if s > 0 else warm, .3)
            stone("hand_" + k, (s * 2.22, 1.55, 1.05), (.26, .46, .30), (16, 0, s * 26), dark, .3)
            for i in range(4):
                x = s * 2.9 + (i - 1.5) * .42
                stone("fingers_" + k, (x, 1.18, 1.28), (.20, .36, .24), (18, 0, (i - 1.5) * -4), (grey, warm)[i % 2], .2, 2)
                stone("fingers_" + k, (x, .72, 1.40), (.17, .28, .20), (4, 0, 0), (dark, grey)[i % 2], .15, 2)
            stone("thigh_" + k, (s * 1.2, 2.75, -.05), (.75, .95, .80), (-14, 0, s * 8), dark)
            stone("shin_" + k, (s * 1.34, 1.45, .02), (.66, .75, .68), (12, 0, 0), warm)
            stone("foot_" + k, (s * 1.32, .42, .10), (.92, .45, 1.15), (0, s * 8, 0), grey, .7)
            for i in range(3):
                stone("foot_" + k, (s * 1.32 + (i - 1) * .52, .28, 1.05), (.28, .26, .32), (0, 0, 0), dark, .4, 2)
        # Roots hold it where mortar would.
        root = (.50, .40, .28)
        for s in (1, -1):
            k = "l" if s > 0 else "r"
            b.tube("chest", [(s * 2.0, 7.4, -.6), (s * 1.9, 6.7, 1.25), (s * 1.1, 5.5, 1.5), (s * .4, 4.9, 1.25)], [.20, .17, .12, .06], 7, root, BARK, .5)
            b.tube("chest", [(s * 1.4, 7.6, .3), (s * .6, 6.4, 1.55), (s * -.5, 5.6, 1.5)], [.14, .11, .05], 6, root, BARK, .5)
            b.tube("arm_" + k, [(s * 2.2, 7.6, .4), (s * 3.3, 6.6, .75), (s * 3.2, 5.4, -.45), (s * 2.6, 4.7, -.3)], [.17, .15, .11, .06], 7, root, BARK, .5)
            b.tube("fore_" + k, [(s * 2.5, 4.2, .7), (s * 3.65, 3.5, .6), (s * 3.3, 2.7, -.25), (s * 2.4, 2.3, .4)], [.13, .12, .10, .05], 6, root, BARK, .5)
            b.tube("thigh_" + k, [(s * .7, 3.4, .5), (s * 1.8, 2.9, .5), (s * 1.6, 2.1, -.6)], [.12, .11, .05], 6, root, BARK, .5)
        # The cloak of ivy: from the shoulders down the back, and from each arm.
        for i in range(36):
            a = (i / 35 - .5) * np.pi * 1.25
            x, z = 2.25 * np.sin(a), -.35 - 1.25 * np.cos(a)
            b.vine("mantle", (x, 7.35 - .35 * abs(np.sin(a)) + R.uniform(-.2, .15), z), R.uniform(2.6, 4.3) * (1 - .25 * abs(np.sin(a))), (R.uniform(-.2, .2), -.35), .24)
        for s, k in ((1, "l"), (-1, "r")):
            for i in range(9):
                a = R.uniform(0, 2 * np.pi)
                b.vine("arm_" + k, (s * 2.7 + .85 * np.cos(a), 6.5 - R.uniform(0, .8), .1 + .9 * np.sin(a)), R.uniform(1.0, 2.3), leaf=.20)
            for i in range(7):
                a = R.uniform(0, 2 * np.pi)
                b.vine("fore_" + k, (s * 2.98 + .72 * np.cos(a), 3.5, .35 + .72 * np.sin(a)), R.uniform(.5, 1.2), leaf=.16)
        ivy = ((.10, .19, .07), (.25, .38, .13))
        for bone, c, r, n in (("mantle", (0, 7.55, -1.0), 1.25, 300), ("mantle", (1.4, 7.35, -.75), .85, 170), ("mantle", (-1.5, 7.3, -.8), .9, 180), ("arm_l", (2.6, 7.35, .05), .85, 170), ("arm_r", (-2.6, 7.35, .05), .85, 170), ("head", (0, 7.72, 1.3), .62, 130), ("fore_l", (3.2, 3.9, .1), .62, 90), ("fore_r", (-3.2, 3.9, .1), .62, 90), ("hips", (0, 4.1, -1.05), .8, 120)):
            b.leaves(bone, c, r, n, .24, ivy, .42)
        # In flower, unevenly, as hedges are.
        for bone, c, r, n, w in (("arm_l", (2.75, 7.62, .25), .75, 46, 0), ("mantle", (-1.2, 7.72, -.7), .8, 44, 1), ("head", (.25, 7.95, 1.25), .45, 26, 1), ("mantle", (1.0, 7.75, -1.1), .7, 34, 2), ("arm_r", (-2.8, 7.55, .3), .6, 26, 0), ("fore_r", (-3.2, 4.1, .4), .5, 20, 2), ("chest", (.9, 6.75, 1.05), .4, 18, 0)):
            b.leaves(bone, c, r, n, .17, BLOOM[w], .45)
        # The nest.
        for i in range(16):
            a = i * 2.4
            b.tube("arm_l", [(2.35 + .38 * np.cos(a), 7.88 + .04 * (i % 3), -.35 + .38 * np.sin(a)), (2.35 + .42 * np.cos(a + .8), 7.95 + .04 * (i % 3), -.35 + .42 * np.sin(a + .8)), (2.35 + .38 * np.cos(a + 1.6), 7.90 + .04 * (i % 4), -.35 + .38 * np.sin(a + 1.6))], [.035, .04, .025], 4, (.55, .42, .26), BARK, 0, knots=0)
        for x, z in ((2.28, -.40), (2.44, -.36), (2.35, -.25)):
            b.rock("arm_l", (x, 7.94, z), (.075, .095, .075), (0, 0, 0), (.62, .80, .82), PLASTER, 0, n=2, cuts=0)
        b.grass(70, ("chest", "mantle", "arm_l", "arm_r", "hips"), height=.42, blades=8)
        b.grass(40, ("foot_l", "foot_r", "hand_l", "hand_r", "fore_l", "fore_r"), height=.30, blades=7)
        b.grass(20, ("chest", "hips", "foot_l", "foot_r"), height=.34, blades=5, tints=((.55, .50, .30), (.96, .92, .80)), droop=.2)
        return b.mesh()

    def arms(o, p, l=(0, 0, 0), r=(0, 0, 0), wl=0., wr=0., rl=None, rr=None):
        for k, off, w, rot in (("l", l, wl, rl), ("r", r, wr, rr)):
            h = o.rig.head[o.rig.at["hand_" + k]]
            R, at = p.world("chest")
            c = o.rig.head[o.rig.at["chest"]]
            hang = (R @ (h - c) + at) * .55 + (h + (at[0] - c[0], (at[1] - c[1]) * .9, (at[2] - c[2]))) * .45
            aim = hang * (1 - w) + (h if w else hang) * w + T(off, float)
            p.ik("arm_" + k, "fore_" + k, "hand_" + k, aim, ((1 if k == "l" else -1) * .7, 0, -1), rot)

    def drape(o, p, a, k=1.):
        p.r("mantle", x=(2 + 3 * np.sin(a)) * k, z=2.2 * np.sin(a * .5 + .6) * k)

    def sway(o, p, u, drop):
        a = 2 * np.pi * u
        p.r("hips", y=4 * np.sin(a), x=5).r("waist", x=5 + 1.2 * drop).r("chest", x=6, y=-6 * np.sin(a), z=1.5 * np.sin(a)).r("head", x=-8 + 1.5 * drop, y=5 * np.sin(a))

    def walk(o, p, t, u, turning=0.):
        super().walk(p, t, u, turning)
        a = 2 * np.pi * u
        o.drape(p, a * 2)
        o.arms(p, (0, 0, -1.0 * np.sin(a + .3)), (0, 0, 1.0 * np.sin(a + .3)))

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=-.12 - .05 * np.sin(a)).r("waist", x=6).r("chest", x=8 + 1.1 * np.sin(a)).r("head", x=-10 + 1.5 * np.sin(a - .6), y=8 * np.sin(a), z=3 * np.sin(a + 1))
        o.drape(p, a)
        o.plant(p)
        o.arms(p, (.05 * np.sin(a), .06 * np.sin(a), .1), (0, .06 * np.sin(a + 1), .1))

    def look(o, p, t, u):
        """Finds you, tilts its head, and thinks about it."""
        y = ramp(t, (0, 0), (1.8, 14), (3.4, 14), (5.2, -12), (6, -12), (7, 0))
        q = ramp(t, (0, 0), (1.8, 1), (5.8, 1), (7, 0))
        p.m("hips", y=-.35 * q).r("waist", x=6 + 8 * q).r("chest", x=8 + 10 * q, y=y * .4).r("head", x=-10 + 14 * q, y=y, z=9 * np.sin(u * 5) * q)
        o.drape(p, u * 6)
        o.plant(p)
        o.arms(p)

    def asleep(o, p, d):
        """Down on one knee and both fists, face near the ground: this is also how it
        listens to small people."""
        p.m("hips", y=-1.75 * d, z=-.9 * d).r("hips", x=20 * d).r("waist", x=6 + 14 * d).r("chest", x=8 + 14 * d).r("head", x=-10 - 8 * d)
        o.drape(p, 0, 1)
        o.plant(p, {"foot_l": (.3 * d, 0, 1.1 * d), "foot_r": (-.2 * d, 0, -.8 * d)})
        o.arms(p, T([.3, -.75, 1.9]) * d, T([-.4, -.85, 1.2]) * d, d, d, turn(x=10 * d), turn(x=10 * d))

    def wake(o, p, t, u):
        d = float(ramp(u, (0, 1), (.15, .98), (.40, .75), (.50, .78), (.90, -.02), (1, 0)))
        o.asleep(p, d)
        p.r("head", y=10 * np.sin(u * 9) * (1 - u)).r("mantle", x=6 * np.sin(u * 12) * (1 - u))

    def attacks(o):
        """Not blows: what it does with its hands. Named here so that they are baked."""
        o.strikes = {}
        return {"kneel": (4.2, o.kneel), "rise": (4.2, o.rise), "tend": (9.0, o.tend), "point": (5.0, o.point)}

    def clips(o):
        out = super().clips()
        out["listen"] = bake(o.rig, o.listen, 5., 24, True)
        return out

    def kneel(o, p, t, u):
        o.asleep(p, float(ramp(u, (0, 0), (1, 1))))
        p.r("head", x=10 * np.sin(np.pi * u))

    def listen(o, p, t, u):
        a = 2 * np.pi * u
        o.asleep(p, 1. - .015 * (1 + np.sin(a)))
        p.r("head", z=8 * np.sin(a), x=4 * np.sin(a * 2), y=3 * np.sin(a))

    def rise(o, p, t, u):
        o.asleep(p, float(ramp(u, (0, 1), (1, 0))))

    def point(o, p, t, u):
        """One arm out, level, for as long as it takes to be understood."""
        k = float(ramp(t, (0, 0), (1.4, 1), (3.6, 1), (5, 0)))
        p.m("hips", y=-.12).r("waist", x=6, y=-10 * k).r("chest", x=8, y=-16 * k).r("head", x=-8 * (1 - k), y=-24 * k)
        o.drape(p, u * 6)
        o.plant(p)
        o.arms(p, (0, 0, 0), T([-1.4, 4.3, 3.2]) * k, 0, k, None, turn(x=-78 * k, y=-26 * k))
        p.r("fingers_r", x=-8 * k)

    def tend(o, p, t, u):
        """Presses something into the ground, firms it with two fingers, and looks at it."""
        k = float(ramp(t, (0, 0), (2.4, 1), (6.6, 1), (9, 0)))
        o.asleep(p, .82 * k)
        pat = max(0., np.sin((t - 2.8) * 4.2)) ** 2 * float(2.8 < t < 5.8)
        rr = k * .82
        o.arms(p, T([.3, -.75, 1.9]) * rr, T([.5, -.72 + .45 * pat, 2.0]) * rr, rr, rr, turn(x=10 * rr), turn(x=14 * rr + 12 * pat))
        p.r("fingers_r", x=20 * pat).r("head", z=8 * float(ramp(t, (5.6, 0), (6.2, 1), (6.8, 1), (7.6, 0))), y=-6 * k)

    def guard(o, p, t, u):
        o.idle(p, t, u)

    def charge(o, p, t, u):
        o.idle(p, t, u)

    def flinch(o, p, t, u):
        k = np.exp(-t * 3.5) * (1 - np.exp(-t * 26))
        p.m("hips", y=-.15 * k, z=-.3 * k).r("waist", x=6).r("chest", x=8 - 8 * k).r("head", x=-10 + 12 * k)
        o.plant(p)
        o.arms(p)

    def stagger(o, p, t, u):
        o.asleep(p, .6 * float(ramp(t, (0, 0), (.6, 1), (2, 1), (3, 0))))

    def fall(o, p, t, u):
        o.asleep(p, float(ramp(u, (0, 0), (.8, 1.05), (1, 1.05))))
