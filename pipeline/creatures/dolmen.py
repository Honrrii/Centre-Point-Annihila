"""A table of stones that goes for walks.

Four uprights and a capstone, as somebody once set them, and one short upright
that never reached and swings along underneath. It has no face. What it uses to
notice you is a row of cup marks along the front edge, which fill with light one
after another. Grass, thrift and a hawthorn live on top and are not consulted."""
from giants import *  # noqa: F403
from solid import *  # noqa: F403


class Dolmen(Giant):
    name = "dolmen"
    period, stride, lift, duty = 3.4, 1.7, .42, .74
    limbs = (("up_fl", "low_fl", "foot_fl", (.5, 0, 1), .0), ("up_hr", "low_hr", "foot_hr", (-.5, 0, -1), .25),
             ("up_fr", "low_fr", "foot_fr", (-.5, 0, 1), .5), ("up_hl", "low_hl", "foot_hl", (.5, 0, -1), .75))
    wake_s, fall_s = 4.4, 3.6
    turn_by = 26.
    sink = .25
    ember = (.62, .92, .70)
    FEET = {"fl": (1.55, 1.25), "fr": (-1.45, 1.4), "hl": (1.35, -1.35), "hr": (-1.6, -1.15)}

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("hips", "root", (0, 2.75, 0)), ("chest", "hips", (0, 3.05, 0)), ("bush", "chest", (-.9, 3.55, -.6)), ("short", "hips", (.1, 2.6, .1))]
        for k, (x, z) in o.FEET.items():
            rows += [("up_" + k, "hips", (x * .92, 2.65, z * .92)), ("low_" + k, "up_" + k, (x * 1.06, 1.35, z * 1.04)), ("foot_" + k, "low_" + k, (x, .22, z))]
        return rows

    def body(o):
        b = Body(o.rig, 41)
        R = b.R
        grey, warm, dark = (.70, .71, .70), (.76, .70, .60), (.48, .50, .50)
        # The capstone: one great slab, thicker behind, split at a corner.
        b.rock("chest", (.05, 3.02, -.05), (2.65, .52, 2.10), (-3, 8, 2), grey, moss=.6, n=4, cuts=9, rough=.09)
        b.rock("chest", (-1.55, 3.05, 1.05), (.95, .40, .80), (-4, 30, 5), warm, moss=.5, n=3)
        b.rock("chest", (1.2, 3.18, -1.05), (1.25, .46, .95), (4, -14, -4), dark, moss=.7, n=3)
        b.rock("hips", (0, 2.66, 0), (1.65, .22, 1.35), (0, 0, 0), dark, moss=.1, n=3)
        for i in range(9):  # cup marks along the front edge
            x = (i - 4) * .40
            b.rock("chest", (x, 3.02 + .05 * np.sin(i * 1.7), 1.93 - .055 * abs(i - 4) ** 1.4), (.085, .085, .06), (0, 0, 0), (.6, .9, .7), moss=0, n=1, cuts=0, glow=.98)
        for r in (.34, .52, .70):  # rings round a hollow, on the top
            q = np.linspace(.3, 5.9, 26)
            b.engrave("chest", np.c_[.55 + r * np.cos(q), q * 0 + 5, .35 + r * np.sin(q)], np.c_[.55 + r * np.cos(q), q * 0, .35 + r * np.sin(q)], .024)
        # Uprights: each its own stone, narrowing to where it was dug in.
        for i, (k, (x, z)) in enumerate(o.FEET.items()):
            tint = (warm, grey, dark, grey)[i]
            wide = (.56, .50, .62, .52)[i]
            b.rock("up_" + k, (x * 1.0, 2.02, z * .98), (wide, .82, wide * .72), (0, 40 * i, 0), tint, moss=.4, n=3)
            b.rock("low_" + k, (x * 1.04, .92, z * 1.02), (wide * .84, .66, wide * .66), (0, 40 * i + 15, 0), tint, moss=.5, n=3)
            b.rock("foot_" + k, (x, .22, z), (wide * .92, .26, wide * .84), (0, 25 * i, 0), dark, moss=.6, n=2)
            b.rock("up_" + k, (x * .94, 2.62, z * .94), (.30, .22, .28), (10, 20, 0), dark, moss=.1, n=2)  # packing stones
        b.rock("short", (.1, 1.95, .1), (.36, .72, .30), (0, 20, 5), warm, moss=.3, n=3)
        b.rock("short", (.1, 1.42, .1), (.24, .32, .22), (0, 0, 0), grey, moss=.2, n=2)
        # On top: turf, thrift, and a hawthorn bent by the wind of its own walking.
        b.tube("bush", [(-.95, 3.35, -.6), (-.85, 3.85, -.62), (-1.05, 4.35, -.80), (-1.45, 4.75, -1.05)], [.13, .11, .08, .04], 7, (.50, .42, .34), BARK, .3)
        b.tube("bush", [(-.9, 3.9, -.63), (-.55, 4.3, -.70), (-.5, 4.6, -.95)], [.07, .05, .02], 5, (.50, .42, .34), BARK, .2)
        thorn = ((.13, .22, .08), (.34, .45, .16))
        for c, r, n in (((-1.4, 4.75, -1.05), .62, 170), ((-.65, 4.62, -.95), .48, 120), ((-1.05, 4.98, -1.25), .42, 90)):
            b.leaves("bush", c, r, n, .17, thorn, .6)
        b.leaves("bush", (-1.1, 4.85, -1.05), .72, 60, .10, ((.80, .74, .66), (1., .97, .92)), .6)
        b.leaves("chest", (1.35, 3.72, -.9), .42, 70, .15, ((.12, .20, .08), (.30, .40, .14)), .5)
        b.grass(150, ("chest",), height=.34, blades=8)
        b.grass(34, ("chest",), height=.26, blades=6, tints=((.40, .30, .30), (.90, .52, .66)), droop=.15)
        for i in range(12):
            a = R.uniform(0, 2 * np.pi)
            b.vine("chest", (2.35 * np.cos(a), 2.92, 1.8 * np.sin(a)), R.uniform(.35, .95), leaf=.11)
        b.grass(24, ("foot_fl", "foot_fr", "foot_hl", "foot_hr"), height=.24, blades=6)
        return b.mesh()

    def swing(o, p, a, k=1.):
        p.r("short", x=9 * k * np.sin(a), z=6 * k * np.sin(a * .5 + 1)).r("bush", x=2.5 * k * np.sin(a - .6), z=3 * k * np.sin(a * .5))

    def sway(o, p, u, drop):
        a = 2 * np.pi * u
        p.r("chest", y=1.5 * np.sin(a), z=1.2 * np.sin(a * 2 + .6), x=1.4 * drop)
        o.swing(p, a * 2)

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=-.05 - .03 * np.sin(a)).r("hips", z=.8 * np.sin(a), x=.8 * np.sin(a + 1))
        o.swing(p, a, .5)
        o.plant(p)

    def look(o, p, t, u):
        """Tips its front edge up toward you, then the other corner, like a hat."""
        k = ramp(t, (0, 0), (1.5, 1), (3.2, 1), (4.2, .5), (5.6, .9), (7, 0))
        y = ramp(t, (0, 0), (1.6, 9), (3.2, 9), (5, -9), (6, -8), (7, 0))
        p.m("hips", y=.10 * k).r("hips", x=-11 * k, y=y, z=y * .3)
        o.swing(p, u * 12, .6)
        o.plant(p)

    def asleep(o, p, d):
        p.m("hips", y=-1.05 * d).r("hips", z=2.5 * d, x=-2 * d)
        o.plant(p, {"foot_" + k: (np.sign(x) * .38 * d, -.05 * d, np.sign(z) * .30 * d) for k, (x, z) in o.FEET.items()})
        p.r("short", x=70 * d)

    def wake(o, p, t, u):
        d = float(ramp(u, (0, 1), (.30, .80), (.42, .86), (.88, -.03), (1, 0)))
        o.asleep(p, d)
        p.r("chest", z=1.6 * np.sin(u * 34) * np.exp(-((u - .35) / .2) ** 2))
        o.swing(p, u * 18, 1 - d)

    def attacks(o):
        o.strikes = {"drop": dict(time=3.4, start=1.45, end=1.62, next=2.9), "swat": dict(time=2.6, start=1.0, end=1.4, next=2.1), "sit": dict(time=3.6, start=1.55, end=1.72, next=3.1)}
        return {k: (v["time"], getattr(o, k)) for k, v in o.strikes.items()}

    def drop(o, p, t, u):
        """Rears its front edge as high as the uprights let it, and lets go."""
        k = float(hit(t, (0, 0), (1.0, 1), (1.25, 1.05), (1.48, -.62, "in"), (2.3, -.58), (3.4, 0)))
        up, dn = max(k, 0), max(-k, 0)
        q = shiver(t, 1.48, 1., 3.5, 24)
        p.m("hips", y=.42 * up - .75 * dn + .06 * q, z=-.45 * up + .75 * dn).r("hips", x=-30 * up + 21 * dn + q)
        o.swing(p, t * 6, .5 + dn)
        moved = {"foot_fl": (0, 1.1 * up, .8 * up), "foot_fr": (0, 1.2 * up, .8 * up), "foot_hl": (.2 * up, 0, -.2 * up), "foot_hr": (-.2 * up, 0, -.2 * up)}
        o.plant(p, moved)

    def swat(o, p, t, u):
        """The whole top goes round, corner first."""
        a = float(hit(t, (0, 0), (.75, 1), (.95, 1.05), (1.4, -1, "in"), (1.7, -1.05), (2.6, 0)))
        w = float(ease(min(t / .5, (2.6 - t) / .8, 1)))
        p.m("hips", y=-.85 * w, z=.35 * w).r("hips", y=44 * a, z=-6 * a, x=9 * w)
        o.swing(p, t * 7, 1.4)
        o.plant(p, {"foot_" + k: (np.sign(x) * .3 * w, 0, np.sign(z) * .25 * w) for k, (x, z) in o.FEET.items()})

    def sit(o, p, t, u):
        """For whoever is underneath: the uprights part, and there is no underneath."""
        k = float(hit(t, (0, 0), (1.1, -1), (1.35, -1.08), (1.58, 1, "in"), (2.5, .95), (3.6, 0)))
        up, dn = max(-k, 0), max(k, 0)
        q = shiver(t, 1.58, 1., 3.5, 24)
        p.m("hips", y=.10 * up - 1.55 * dn + .05 * q).r("hips", z=2.5 * up * np.sin(t * 26) * .3 + q)
        p.r("short", x=80 * dn)
        o.plant(p, {"foot_" + k_: (np.sign(x) * .75 * dn, 0, np.sign(z) * .6 * dn) for k_, (x, z) in o.FEET.items()})

    def guard(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=-.55 + .03 * np.sin(a)).r("hips", x=10 + .8 * np.sin(a))
        o.swing(p, a, .4)
        o.plant(p, {"foot_" + k: (np.sign(x) * .25, 0, np.sign(z) * .2) for k, (x, z) in o.FEET.items()})

    def charge(o, p, t, u):
        o.idle(p, t, u)

    def flinch(o, p, t, u):
        k = np.exp(-t * 4) * (1 - np.exp(-t * 26))
        p.m("hips", y=-.12 * k, z=-.25 * k).r("hips", x=-5 * k, z=5 * k)
        o.plant(p)

    def stagger(o, p, t, u):
        k = float(hit(t, (0, 0), (.45, 1, "in"), (1.7, .9), (3.0, 0)))
        q = shiver(t, .45, 1., 3.5, 20)
        p.m("hips", y=-1.0 * k + .06 * q, x=.35 * k).r("hips", z=-15 * k + 2 * q, x=6 * k)
        o.swing(p, t * 8, k * 2)
        o.plant(p, {"foot_fl": (.5 * k, 0, .1 * k), "foot_hl": (.4 * k, 0, -.2 * k)})

    def fall(o, p, t, u):
        """One upright goes. Then it is a heap with a hawthorn on it."""
        a = float(hit(t, (0, 0), (.7, .35, "in"), (1.1, .33), (1.7, 1, "in"), (3.6, 1)))
        q = shiver(t, .7, 1, 4, 22) + 1.4 * shiver(t, 1.7, 1, 3, 20)
        p.m("hips", y=-2.0 * a + .06 * q, x=.35 * a).r("hips", z=-17 * a + q, x=8 * a)
        p.r("short", x=80 * a).r("bush", z=-10 * a)
        o.plant(p, {"foot_" + k: (np.sign(x) * 1.25 * a, 0, np.sign(z) * .9 * a) for k, (x, z) in o.FEET.items()}, {"foot_fl": turn(z=-60 * a), "foot_hr": turn(z=50 * a), "foot_fr": turn(x=40 * a)})
