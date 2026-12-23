"""The mountain guardian: a hill that learned to walk on its knuckles.

It has no head. A lintel of rock shades a hollow in the chest, and what looks
out from there are a few small lights that never sit in the same places twice.
Basalt columns make the forearms; the back carries turf, standing stones and
one wind-bent pine, all leaning the way the wind blew where it slept.
"""
from giants import *  # noqa: F403
from solid import *  # noqa: F403


class TorWarden(Giant):
    name = "tor_warden"
    period, stride, lift = 4.6, 3.1, .95
    limbs = (("arm_l", "fore_l", "hand_l", (.5, 0, -1), .0), ("thigh_r", "shin_r", "foot_r", (0, .2, 1), .22),
             ("arm_r", "fore_r", "hand_r", (-.5, 0, -1), .5), ("thigh_l", "shin_l", "foot_l", (0, .2, 1), .72))
    wake_s, fall_s = 6.5, 4.8

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("hips", "root", (0, 4.3, -1.5)), ("chest", "hips", (0, 5.4, .1)), ("hill", "chest", (0, 7.2, -.6)),
                ("brow", "chest", (0, 6.5, 2.0)), ("gaze", "chest", (0, 5.5, 1.9)), ("jaw", "chest", (0, 4.5, 1.6))]
        for s, k in ((1, "l"), (-1, "r")):
            rows += [("shoulder_" + k, "chest", (s * 2.3, 6.9, .5)), ("arm_" + k, "shoulder_" + k, (s * 3.1, 6.6, .7)), ("fore_" + k, "arm_" + k, (s * 4.0, 3.9, .3)), ("hand_" + k, "fore_" + k, (s * 3.6, .95, 1.9)),
                     ("thigh_" + k, "hips", (s * 1.35, 3.9, -1.7)), ("shin_" + k, "thigh_" + k, (s * 1.9, 2.2, -1.0)), ("foot_" + k, "shin_" + k, (s * 1.75, .6, -2.2))]
        return rows

    def body(o):
        b = Body(o.rig, 7)
        grey, warm, dark = (.70, .71, .72), (.78, .72, .62), (.46, .47, .52)
        # Trunk: tilted beds of rock, each a little out of line with the last.
        b.rock("hips", (0, 4.1, -1.6), (1.9, 1.35, 1.5), (8, 0, 4), grey, n=4)
        b.rock("hips", (.9, 4.9, -2.1), (1.2, .8, 1.0), (0, 20, -14), warm)
        b.rock("hips", (-1.0, 4.7, -2.2), (1.1, .9, .9), (10, -30, 12), dark)
        for i, (y, w, d, tone) in enumerate([(5.0, 2.0, 1.5, dark), (5.7, 2.5, 1.75, grey), (6.35, 2.8, 1.9, warm), (7.0, 2.9, 2.0, grey)]):
            b.rock("chest", (.12 * (-1) ** i, y, -.25 - .05 * i), (w, .50, d), (-7 + i, 9 * (-1) ** i, 5), tone, cuts=9, rough=.06)
        b.rock("jaw", (0, 4.55, 1.35), (1.5, .55, .75), (14, 0, -4), warm)
        b.rock("jaw", (.95, 4.95, 1.5), (.5, .55, .5), (0, 0, 20), grey)
        b.rock("jaw", (-.95, 4.9, 1.55), (.5, .6, .45), (0, 0, -20), dark)
        # The hollow and what looks out of it.
        b.rock("chest", (0, 5.55, .95), (1.35, .8, .5), (0, 0, 0), (.05, .05, .07), moss=0)
        for x, y, r in [(-.42, 5.64, .10), (.36, 5.52, .12), (.02, 5.80, .05), (.66, 5.72, .045), (-.72, 5.48, .04)]:
            b.rock("gaze", (x, y, 1.62), r, (0, 0, 0), (.9, .7, .4), moss=0, n=2, glow=1.)
        # The lintel, one long stone, cracked at a third.
        b.rock("brow", (.45, 6.45, 1.75), (1.65, .42, .72), (12, -5, -5), grey)
        b.rock("brow", (-1.35, 6.38, 1.65), (.78, .44, .70), (10, 14, 7), warm)
        b.engrave("brow", [(x, 6.42 + .05 * np.sin(x * 4), 4) for x in np.linspace(-1.8, 1.9, 22)], [(x * .8, 6.42, 1.5) for x in np.linspace(-1.8, 1.9, 22)], .03)
        # The hill it carries, steeper on one side.
        b.rock("hill", (.4, 7.9, -.7), (2.6, .75, 1.95), (-6, 10, 10), grey)
        b.rock("hill", (.8, 8.6, -.9), (1.9, .7, 1.5), (-4, 40, 14), warm)
        b.rock("hill", (1.15, 9.3, -1.0), (1.15, .75, .95), (0, 20, 18), grey)
        b.rock("hill", (-1.3, 8.1, -.8), (1.2, .6, 1.2), (0, 10, -12), dark)
        for x, z, h, a in [(-1.5, -.4, 1.5, 9), (-.9, -1.5, 1.9, -6), (-2.0, -1.4, 1.1, 14)]:
            b.rock("hill", (x, 8.45 + h * .45, z), (.30, h * .62, .20), (4, 30 * a, a), (.66, .67, .70), cuts=6)
        b.tube("hill", [(1.2, 9.6, -1.1), (1.0, 10.5, -1.2), (.45, 11.2, -1.5), (-.4, 11.7, -1.9)], [.20, .15, .11, .05], 7, (.66, .5, .38), BARK, .2)
        b.tube("hill", [(1.0, 10.4, -1.2), (1.5, 10.9, -1.0), (1.6, 11.3, -1.1)], [.09, .06, .03], 5, (.66, .5, .38), BARK, .2)
        pine = ((.09, .16, .08), (.22, .32, .12))
        for c, r, k in [((-.55, 11.8, -1.95), .85, 220), ((.35, 11.45, -1.5), .7, 170), ((1.6, 11.45, -1.1), .6, 130), ((-1.2, 11.6, -2.3), .55, 110)]:
            b.leaves("hill", c, r, k, .34, pine, .42)
        # Arms: a boulder for the shoulder, columns below, a fist of cracked blocks.
        for s, k in ((1, "l"), (-1, "r")):
            big = 1.12 if s > 0 else 1.
            b.rock("shoulder_" + k, (s * 2.75, 7.1, .35), (1.15 * big, 1.05 * big, 1.15), (0, s * 20, -s * 14), warm if s > 0 else grey)
            b.rock("arm_" + k, (s * 3.45, 5.9, .6), (.86, 1.25, .86), (0, 30, s * 14), grey)
            b.rock("arm_" + k, (s * 3.8, 4.7, .4), (.70, .75, .72), (0, 0, s * 10), dark)
            b.rock("fore_" + k, (s * 4.0, 3.95, .35), (.80, .55, .80), (0, 50, 0), warm)
            a, c = np.array((s * 4.0, 3.9, .4)), np.array((s * 3.6, 1.0, 1.8))
            d = unit(c - a)
            x = unit(np.cross(d, (0, 0, 1)))
            y = np.cross(d, x)
            for i, (px, py) in enumerate([(0, 0), (.55, 0), (-.55, 0), (.28, .48), (-.28, .48), (.28, -.48), (-.28, -.48)]):
                j = x * px + y * py
                b.prism("fore_" + k, a + j + d * b.R.uniform(-.15, .5), c + j * 1.12 - d * b.R.uniform(-.1, .55), .31, .33, 6, tint=np.array(dark) * b.R.uniform(.9, 1.25), wobble=.3, rings=4, moss=.35)
            b.rock("hand_" + k, (s * 3.6, .85, 1.95), (1.02, .78, .95), (0, 15, 0), grey)
            for i in range(4):
                b.rock("hand_" + k, (s * 3.6 + (i - 1.5) * .50, .50, 2.72), (.29, .48, .36), (12, 0, (i - 1.5) * -5), warm if i % 2 else grey)
            b.rock("hand_" + k, (s * 2.75, .62, 2.05), (.34, .52, .46), (0, 0, s * 22), dark)
            b.rock("thigh_" + k, (s * 1.65, 3.2, -1.4), (.92, 1.15, .95), (-20, 0, s * 12), warm)
            b.rock("shin_" + k, (s * 1.85, 1.6, -1.6), (.72, 1.0, .74), (30, 0, 0), dark)
            b.rock("foot_" + k, (s * 1.78, .48, -1.95), (.92, .50, 1.15), (0, s * 10, 0), grey)
            # Lines cut by hands long gone, one round each upper arm.
            for h in (0, .34):
                q = np.linspace(-1.5, 1.9, 26)
                b.engrave("arm_" + k, np.c_[s * 3.45 + 3 * np.sin(q), 5.75 + h + .05 * np.sin(q * 6), .6 + 3 * np.cos(q)], np.c_[q * 0 + s * 3.45, 5.75 + h + .05 * np.sin(q * 6), q * 0 + .6], .03)
            for i in range(3):
                b.vine("shoulder_" + k, (s * (2.6 + .4 * i), 6.4, 1.25 - .5 * i), b.R.uniform(1.0, 1.9))
            b.rock("arm_" + k, (s * 3.2, 6.9, -.3), (.5, .4, .5), (0, 0, 20), grey)
        for x, y, z, l in [(-1.7, 6.2, 1.9, 1.1), (1.5, 6.2, 2.2, .8), (2.0, 6.25, 2.1, 1.3), (-.9, 7.2, -2.6, 2.2), (.8, 7.4, -2.6, 2.6)]:
            b.vine("brow" if z > 0 else "chest", (x, y, z), l)
        b.grass(110, ("hill", "chest"), height=.50, blades=9)
        b.grass(50, ("shoulder_l", "shoulder_r", "brow", "hand_l", "hand_r", "hips"), height=.36, blades=8)
        b.grass(26, ("hill",), height=.42, blades=5, tints=((.36, .26, .42), (.62, .42, .66)), droop=.25)
        return b.mesh()

    # --- movement
    def sway(o, p, u, drop):
        a = 2 * np.pi * u
        p.r("chest", y=5 * np.sin(a), x=1.6 * drop).r("hill", z=1.2 * np.sin(a - .5), x=1.2 * drop).r("brow", x=2 * drop)

    def idle(o, p, t, u):
        o.breathe(p, t, 1.)
        p.r("hill", x=.6 * np.sin(2 * np.pi * u - .8)).r("brow", x=1.4 * np.sin(2 * np.pi * u - 1.4))
        p.m("gaze", x=.10 * np.sin(2 * np.pi * u))
        o.plant(p)

    def look(o, p, t, u):
        """Turns what serves it as a face, holds, and turns the other way."""
        y = ramp(t, (0, 0), (1.8, 20), (3.2, 22), (5.2, -16), (5.9, -16), (7, 0))
        p.m("hips", y=-.12).r("chest", y=y, x=ramp(t, (0, 0), (2, 7), (6, 5), (7, 0))).r("brow", x=ramp(t, (0, 0), (2.4, -9), (5.8, -7), (7, 0))).m("gaze", x=y * .012)
        o.plant(p)

    def asleep(o, p, d):
        """Down on its own arms, a heap with grass on top. d: how far down."""
        p.m("hips", y=-2.75 * d, z=-.2 * d).r("hips", x=6 * d).r("chest", x=17 * d).r("brow", x=16 * d).m("brow", y=-.25 * d, z=-.12 * d).m("gaze", z=-.45 * d)
        for s, k in ((1, "l"), (-1, "r")):
            p.m("shoulder_" + k, y=-.35 * d)
        o.plant(p, {"hand_l": (.3 * d, -.1 * d, .5 * d), "hand_r": (-.2 * d, -.1 * d, .2 * d), "foot_l": (.5 * d, 0, .4 * d), "foot_r": (-.5 * d, 0, .3 * d)})

    def wake(o, p, t, u):
        """The brow lifts first, then one arm finds the ground, then the hill rises."""
        d = float(ramp(u, (0, 1), (.22, .97), (.45, .62), (.55, .66), (.92, -.02), (1, 0)))
        o.asleep(p, d)
        k = float(ramp(u, (.05, 0), (.2, 1), (.5, .3), (1, 0)))
        p.r("brow", x=-14 * k).r("chest", z=6 * np.sin(np.pi * np.clip((u - .3) / .6, 0, 1)), x=1.2 * shiver(t, .5 * o.wake_s, 1, 2., 14))
        p.r("hill", x=1.0 * np.sin(u * 40) * np.exp(-((u - .5) / .2) ** 2))
        o.plant(p, {"hand_l": (.3 * d, -.1 * d + 1.1 * np.exp(-((u - .33) / .07) ** 2), .5 * d), "hand_r": (-.2 * d, -.1 * d + .6 * np.exp(-((u - .62) / .06) ** 2), .2 * d), "foot_l": (.5 * d, 0, .4 * d), "foot_r": (-.5 * d, 0, .3 * d)})

    def attacks(o):
        o.strikes = {"sweep": dict(time=3.6, start=1.45, end=2.0, next=3.0), "slam": dict(time=4.0, start=1.95, end=2.15, next=3.4), "stomp": dict(time=2.6, start=1.12, end=1.3, next=2.2)}
        return {"sweep": (3.6, o.sweep), "slam": (4.0, o.slam), "stomp": (2.6, o.stomp)}

    def sweep(o, p, t, u):
        """One arm drawn far back, then across the whole front, low."""
        a = hit(t, (0, 0), (1.05, 1), (1.4, 1.05), (2.05, -1, "in"), (2.6, -1.08, "out"), (3.6, 0))
        rise = hit(t, (0, 0), (1.0, 1), (1.45, .75), (1.7, .12, "in"), (2.05, .3), (2.6, .5), (3.6, 0))
        p.m("hips", y=-.5 * np.exp(-((t - 1.8) / .7) ** 2), x=.5 * a, z=-.3 * a).r("hips", y=-9 * a).r("chest", y=-24 * a, x=8 * (1 - rise), z=-5 * a).r("brow", x=-4)
        h = turn(y=-62 * a) @ np.array([3.4, 0, 3.4]) + (0, 0, 0)
        reach = o.home["hand_l"]
        w = float(np.clip(min(t / .5, (3.6 - t) / .7), 0, 1))
        w = float(ease(w))
        want = np.array([h[0] * 1.15 if a > 0 else h[0], .75 + 3.0 * rise, h[2] + .8])
        o.plant(p, {"hand_l": (want - reach) * w}, {"hand_l": turn(y=-50 * a * w, x=-25 * w)})

    def slam(o, p, t, u):
        """Rises onto its legs with both fists up, and comes down whole."""
        r = float(hit(t, (0, 0), (1.45, 1), (1.75, 1.03), (2.0, -.12, "in"), (2.5, -.06), (4, 0)))
        q = shiver(t, 2.0, 1., 3.2, 22)
        p.m("hips", y=.55 * r + .10 * q - (.5 if False else 0), z=-.75 * max(r, 0)).r("hips", x=-20 * r).r("chest", x=-16 * r + 2 * q).r("hill", x=6 * r + 3 * q).r("brow", x=-8 * r + 4 * q)
        up = max(r, 0)
        o.plant(p, {"hand_l": (-1.5 * up - .9 * (t > 1.9) * np.clip((4 - t) / 2, 0, 1), 7.6 * up, 1.2 * np.sin(np.pi * min(up, 1)) + .8 * up), "hand_r": (1.5 * up + .9 * (t > 1.9) * np.clip((4 - t) / 2, 0, 1), 7.6 * up, 1.2 * np.sin(np.pi * min(up, 1)) + .8 * up)},
                {"hand_l": turn(x=-60 * up), "hand_r": turn(x=-60 * up)})

    def stomp(o, p, t, u):
        """For somebody who got underneath: a knuckle straight down."""
        r = float(hit(t, (0, 0), (.85, 1), (1.0, 1), (1.18, 0, "in"), (2.6, 0)))
        q = shiver(t, 1.18, 1., 4., 24)
        p.m("hips", x=.5 * r, y=-.2 + .2 * r + .08 * q).r("chest", z=7 * r + q, x=5)
        w = ease(min(t / .6, (2.6 - t) / .8, 1))
        o.plant(p, {"hand_r": (1.7 * w, 3.0 * r, .5 * w)}, {"hand_r": turn(x=-15 * r)})

    def guard(o, p, t, u):
        """Both forearms brought together before the hollow."""
        s = np.sin(2 * np.pi * u)
        p.m("hips", y=-.9 + .05 * s).r("chest", x=12 + .6 * s).r("brow", x=14).m("gaze", z=-.3)
        o.plant(p, {"hand_l": (-2.35, 1.7, 2.0), "hand_r": (2.35, 1.4, 2.2)}, {"hand_l": turn(x=-35, z=10), "hand_r": turn(x=-35, z=-10)})

    def charge(o, p, t, u):
        """Leans down over its own light while it gathers."""
        k = float(ramp(t, (0, 0), (1.3, 1), (2.0, 1), (2.6, 0)))
        q = np.sin(t * 34) * .6 * k
        p.m("hips", y=-.7 * k).r("chest", x=15 * k + q).r("brow", x=-16 * k).r("hill", z=q).m("gaze", z=.25 * k)
        o.plant(p, {"hand_l": (.5 * k, 0, .5 * k), "hand_r": (-.5 * k, 0, .5 * k)})

    def flinch(o, p, t, u):
        k = np.exp(-t * 3.5) * (1 - np.exp(-t * 26))
        p.m("hips", y=-.15 * k, z=-.45 * k).r("chest", x=-9 * k, y=7 * k).r("brow", x=8 * k).r("hill", x=5 * k + 2 * shiver(t, 0, 1, 5, 28))
        o.plant(p)

    def stagger(o, p, t, u):
        """A knee gives, a fist catches it, and it pushes itself back up."""
        k = float(hit(t, (0, 0), (.55, 1, "in"), (1.6, .92), (3, 0)))
        q = shiver(t, .55, 1., 3.5, 20)
        p.m("hips", y=-1.7 * k + .1 * q, x=-.6 * k).r("hips", z=9 * k).r("chest", x=13 * k + 2 * q, y=-12 * k, z=6 * k).r("brow", x=12 * k).r("hill", z=-6 * k + 3 * q)
        o.plant(p, {"hand_r": (-1.0 * k, 0, 1.0 * k), "foot_r": (-.4 * k, 0, -.6 * k), "hand_l": (.4 * k, .5 * np.sin(np.pi * u), .3 * k)})

    def fall(o, p, t, u):
        """The light goes first. Then what it held up comes down, a piece at a time."""
        a = float(hit(t, (0, 0), (.9, .18), (1.7, .55, "in"), (2.0, .52), (2.7, 1, "in"), (4.8, 1)))
        q = shiver(t, 1.7, 1, 4, 22) + 1.4 * shiver(t, 2.7, 1, 3, 20)
        p.m("hips", y=-3.1 * a + .1 * q, z=.5 * a).r("hips", x=8 * a, z=-5 * a).r("chest", x=20 * a + q, z=-9 * a).m("brow", y=-1.1 * max(a - .5, 0), z=.7 * max(a - .5, 0)).r("brow", x=45 * a, z=-20 * a)
        p.r("hill", z=16 * a + q, x=10 * a).m("hill", y=-.8 * a, x=.5 * a).m("gaze", z=-.8 * a).m("shoulder_l", y=-.9 * a, x=.5 * a).m("shoulder_r", y=-1.2 * a, x=-.4 * a)
        o.plant(p, {"hand_l": (1.6 * a, -.15 * a, .6 * a), "hand_r": (-1.9 * a, -.2 * a, -.7 * a), "foot_l": (.9 * a, -.1 * a, .5 * a), "foot_r": (-.8 * a, -.1 * a, .7 * a)},
                {"hand_l": turn(z=-30 * a, y=30 * a), "hand_r": turn(z=36 * a, x=-20 * a)})
