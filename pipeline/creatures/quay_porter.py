"""The harbor's own hands: a glazed jar on four short legs, with a crane for an
opinion.

Built to carry, by people who glaze everything. The body is one great sea-green
jar with a lid; the boom is ash wood, bound in bronze, with a real rope and a
real hook. The lamp in its collar is what looks at you. It lifts its lid to
anybody it knows, and by now it knows everybody."""
from giants import *  # noqa: F403
from solid import *  # noqa: F403


class QuayPorter(Giant):
    name = "quay_porter"
    period, stride, lift, duty = 1.7, .72, .16, .64
    limbs = (("thigh_fl", "shin_fl", "foot_fl", (.3, 0, 1), .0), ("thigh_hr", "shin_hr", "foot_hr", (-.3, 0, -1), .06),
             ("thigh_fr", "shin_fr", "foot_fr", (-.3, 0, 1), .5), ("thigh_hl", "shin_hl", "foot_hl", (.3, 0, -1), .56))
    wake_s, fall_s = 2.4, 2.4
    turn_by = 34.
    sink = .08
    ember = (1., .72, .34)
    SPOTS = {"fl": (.55, .48), "fr": (-.55, .48), "hl": (.52, -.52), "hr": (-.52, -.52)}

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("hips", "root", (0, .85, 0)), ("chest", "hips", (0, 1.25, 0)), ("lid", "chest", (0, 2.08, -.32)), ("eye", "chest", (0, 1.80, .55)),
                ("mast", "chest", (0, 1.95, -.05)), ("boom", "mast", (0, 2.55, -.05)), ("jib", "boom", (0, 3.35, .55)), ("rope", "jib", (0, 3.15, 1.55)), ("load", "rope", (0, 2.05, 1.55)),
                ("arm_l", "chest", (.72, 1.55, .25)), ("hand_l", "arm_l", (.98, 1.05, .45)), ("arm_r", "chest", (-.72, 1.55, .25)), ("hand_r", "arm_r", (-.98, 1.05, .45))]
        for k, (x, z) in o.SPOTS.items():
            rows += [("thigh_" + k, "hips", (x * .8, .82, z * .8)), ("shin_" + k, "thigh_" + k, (x * 1.02, .48, z * 1.02)), ("foot_" + k, "shin_" + k, (x, .10, z))]
        return rows

    def body(o):
        b = Body(o.rig, 61)
        R = b.R
        glaze, cream, bronze, wood, rope = (.34, .62, .60), (.86, .80, .68), (.62, .48, .32), (.72, .56, .38), (.76, .64, .44)
        # The jar, thrown in one piece by somebody with long arms.
        b.lathe("chest", (0, .72, 0), [(.0, 0), (.42, .0), (.60, .10), (.76, .32), (.82, .58), (.79, .82), (.66, 1.04), (.52, 1.16), (.50, 1.24), (.57, 1.30), (.55, 1.34), (.44, 1.33), (.0, 1.30)], 32, (0, 0, 0), glaze, PLASTER, .08, crease=60)
        b.lathe("chest", (0, .72, 0), [(.775, .33), (.80, .35), (.835, .44), (.80, .46)], 32, (0, 0, 0), cream, PLASTER, 0)
        b.lathe("chest", (0, .72, 0), [(.80, .74), (.825, .76), (.80, .86), (.77, .86)], 32, (0, 0, 0), cream, PLASTER, 0)
        for i in range(12):  # painted waves, laid on thick
            a = i * np.pi / 6
            q = np.linspace(-.22, .22, 7)
            pts = [(.838 * np.sin(a + w), 1.32 + .045 * np.sin(w * 14 + i), .838 * np.cos(a + w)) for w in q]
            b.tube("chest", pts, [.006] + [.017] * 5 + [.006], 5, cream, PLASTER, 0, knots=0)
        b.lathe("chest", (0, 1.60, 0), [(.735, -.05), (.79, -.05), (.80, .0), (.77, .05), (.715, .05)], 32, (0, 0, 0), bronze, METAL, .1)
        for i in range(10):
            a = (i + .5) * np.pi / 5
            b.rock("chest", (.80 * np.sin(a), 1.60, .80 * np.cos(a)), .030, (0, 0, 0), bronze, METAL, 0, n=1, cuts=0)
        b.lathe("hips", (0, .60, 0), [(.0, .0), (.40, .0), (.56, .08), (.60, .20), (.50, .26), (.0, .26)], 24, (0, 0, 0), T(bronze) * .8, METAL, .1)
        # Lid: two leaves, so that the mast can stand between them.
        b.lathe("lid", (0, 2.02, 0), [(.60, .0), (.63, .03), (.60, .09), (.40, .22), (.16, .30), (.10, .31)], 28, (0, 0, 0), glaze, PLASTER, .05, crease=60)
        b.lathe("lid", (0, 2.02, 0), [(.59, .075), (.52, .13), (.50, .125)], 28, (0, 0, 0), cream, PLASTER, 0)
        # The lamp it sees by, in a bronze collar with a brow.
        b.lathe("eye", (0, 1.80, .60), [(.10, .0), (.17, .0), (.185, .08), (.17, .15), (.13, .15)], 18, (90, 0, 0), bronze, METAL, 0)
        b.rock("eye", (0, 1.80, .68), (.125, .125, .06), (0, 0, 0), (1., .85, .6), PLASTER, 0, n=2, cuts=0, glow=.99)
        b.lathe("eye", (0, 1.80, .72), [(.19, -.10), (.205, .06), (.19, .06), (.175, -.10)], 14, (0, -90, 0), T(glaze) * .8, PLASTER, 0, arc=180)
        # Mast, boom, jib: ash, bound where it takes the strain.
        b.lathe("mast", (0, 1.92, -.05), [(.16, .0), (.17, .10), (.13, .14), (.12, .52), (.15, .56), (.15, .70), (.0, .72)], 14, (0, 0, 0), bronze, METAL, .1)
        b.tube("boom", [(0, 2.45, -.32), (0, 2.65, -.02), (0, 3.02, .28), (0, 3.38, .58)], [.075, .10, .085, .07], 8, wood, TIMBER, 0, knots=.03)
        b.box("boom", (0, 2.42, -.42), (.30, .30, .26), (40, 0, 0), T(cream) * .8, ASHLAR, .1)  # counterweight
        b.tube("jib", [(0, 3.30, .50), (0, 3.40, .85), (0, 3.36, 1.25), (0, 3.20, 1.62)], [.07, .066, .055, .045], 8, wood, TIMBER, 0, knots=.03)
        for bone, at, rot in (("boom", (0, 2.86, .15), (50, 0, 0)), ("jib", (0, 3.36, .60), (80, 0, 0)), ("jib", (0, 3.38, 1.18), (96, 0, 0))):
            b.lathe(bone, at, [(.06, -.05), (.10, -.05), (.10, .05), (.06, .05)], 12, rot, bronze, METAL, 0)
        b.lathe("jib", (.05, 3.18, 1.58), [(.02, -.04), (.10, -.04), (.07, 0), (.10, .04), (.02, .04)], 14, (0, 0, 90), bronze, METAL, 0)
        b.tube("boom", [(0, 2.35, -.55), (0, 2.9, -.1), (0, 3.42, .52)], [.012, .012, .012], 4, rope, BARK, 0, knots=0)
        b.tube("rope", [(0, 3.15, 1.60), (0, 2.6, 1.58), (0, 2.12, 1.56)], [.016, .016, .016], 5, rope, BARK, 0, knots=0)
        b.tube("load", [(0, 2.12, 1.56), (0, 2.02, 1.56), (.07, 1.95, 1.56), (.05, 1.86, 1.56), (-.04, 1.87, 1.56)], [.03, .028, .026, .022, .01], 7, bronze, METAL, 0, knots=0)
        # What it is carrying: a crate, a net round it, and somebody's melons.
        b.box("load", (0, 1.42, 1.56), (.62, .46, .56), (0, 8, 0), wood, TIMBER, 0, .03)
        for x in (-.24, .24):
            b.box("load", (x, 1.42, 1.56), (.07, .50, .60), (0, 8, 0), T(wood) * .7, TIMBER, 0, .02)
        for x, z in ((-.15, 1.48), (.12, 1.62), (.02, 1.40), (-.10, 1.70), (.20, 1.45)):
            b.rock("load", (x, 1.70, z), (.12, .11, .12), (0, 0, 0), (.62, .72, .30), PLASTER, 0, n=2, cuts=0, rough=.03)
        for x, z in ((.30, 1.26), (-.30, 1.26), (.30, 1.86), (-.30, 1.86)):
            b.tube("load", [(x, 1.18, z), (x * 1.02, 1.62, 1.56 + (z - 1.56) * 1.02), (x * .3, 1.86, 1.56 + (z - 1.56) * .3), (0, 1.92, 1.56)], [.012] * 4, 4, rope, BARK, 0, knots=0)
        # Arms are for the fiddly things: mooring lines, small coins, waving.
        for s, k in ((1, "l"), (-1, "r")):
            b.rock("arm_" + k, (s * .77, 1.56, .25), (.13, .13, .13), (0, 0, 0), bronze, METAL, 0, n=2, cuts=0)
            b.tube("arm_" + k, [(s * .80, 1.55, .25), (s * .98, 1.36, .28), (s * .99, 1.08, .44)], [.055, .060, .045], 8, wood, TIMBER, 0, knots=.03)
            b.rock("hand_" + k, (s * .98, 1.03, .46), (.095, .085, .095), (0, 0, 0), glaze, PLASTER, 0, n=2, cuts=0)
            for i in (-1, 0, 1):
                b.tube("hand_" + k, [(s * .98 + i * .05, 1.0, .50), (s * .98 + i * .07, .90, .57), (s * .98 + i * .045, .82, .55)], [.026, .024, .012], 6, bronze, METAL, 0, knots=0)
        for k, (x, z) in o.SPOTS.items():
            b.rock("thigh_" + k, (x * .84, .78, z * .84), (.17, .16, .17), (0, 0, 0), bronze, METAL, .1, n=2, cuts=0)
            b.lathe("thigh_" + k, (x * .94, .48, z * .94), [(.10, .0), (.13, .02), (.15, .16), (.12, .30), (.08, .32)], 14, (0, 0, 0), glaze, PLASTER, .05, crease=60)
            b.rock("shin_" + k, (x * 1.02, .47, z * 1.02), .105, (0, 0, 0), bronze, METAL, .1, n=2, cuts=0)
            b.lathe("shin_" + k, (x * 1.01, .12, z * 1.01), [(.09, .0), (.13, .04), (.11, .22), (.08, .32)], 14, (0, 0, 0), cream, PLASTER, .1, crease=60)
            b.lathe("foot_" + k, (x, .0, z), [(.0, .0), (.17, .0), (.19, .04), (.16, .11), (.09, .16), (.0, .16)], 16, (0, 0, 0), T(bronze) * .85, METAL, .2)
        # Barnacles, below where the tide reaches when it wades.
        for i in range(26):
            k = list(o.SPOTS)[i % 4]
            x, z = o.SPOTS[k]
            a = R.uniform(0, 6.28)
            b.rock("shin_" + k, (x * 1.01 + .12 * np.cos(a), R.uniform(.14, .32), z * 1.01 + .12 * np.sin(a)), R.uniform(.012, .026), (0, 0, 0), (.82, .80, .74), PLASTER, 0, n=1, cuts=3)
        return b.mesh(ao=.8)

    def hang(o, p, a, k=1.):
        """The load is always a little late."""
        p.r("rope", x=5 * k * np.sin(a), z=4 * k * np.sin(a * .5 + .6)).r("load", y=14 * k * np.sin(a * .5), x=2 * k * np.sin(a - .8))

    def tools(o, p, a, k=1.):
        p.r("arm_l", x=6 * k * np.sin(a)).r("arm_r", x=-6 * k * np.sin(a))

    def sway(o, p, u, drop):
        a = 2 * np.pi * u
        p.r("chest", z=3 * np.sin(a), y=3 * np.sin(a)).r("mast", y=-3 * np.sin(a)).r("eye", y=-3 * np.sin(a)).r("lid", x=-2 - 3 * max(0, np.sin(a * 2)))
        p.m("hips", y=.10 + .03 * np.sin(a * 2 + .5))
        o.hang(p, a * 2)
        o.tools(p, a, 2.4)

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=.01 * np.sin(a * 2)).r("eye", y=16 * np.sin(a), x=4 * np.sin(a * 2)).r("mast", y=6 * np.sin(a - .5)).r("lid", x=-2 * max(0, np.sin(a * 3)))
        o.hang(p, a * 2, .6)
        o.tools(p, a * 2)
        o.plant(p)

    def look(o, p, t, u):
        """Lifts its lid."""
        k = float(ramp(t, (0, 0), (.7, 1), (1.6, 1), (2.2, .1), (2.6, .7), (3.2, 0)))
        q = float(ramp(t, (0, 0), (.6, 1), (5.6, 1), (7, 0)))
        p.r("hips", x=5 * k).r("lid", x=-46 * k).r("eye", x=-10 * q, y=6 * np.sin(t * 1.4) * q)
        w = float(ramp(t, (3.2, 0), (3.8, 1), (5.4, 1), (6.2, 0)))
        p.r("arm_r", x=-120 * w, z=-18 * w).r("hand_r", z=(26 * np.sin(t * 9)) * w)
        o.hang(p, t * 2.4, .7)
        o.plant(p)

    def asleep(o, p, d):
        p.m("hips", y=-.34 * d).r("boom", x=36 * d).r("jib", x=40 * d).r("eye", x=20 * d).r("arm_l", x=20 * d).r("arm_r", x=20 * d)
        p.r("rope", x=-76 * d).m("load", y=.55 * d)
        o.plant(p, {"foot_" + k: (np.sign(x) * .12 * d, 0, np.sign(z) * .10 * d) for k, (x, z) in o.SPOTS.items()})

    def wake(o, p, t, u):
        o.asleep(p, float(ramp(u, (0, 1), (.3, .9), (.9, -.02), (1, 0))))
        p.r("lid", x=-14 * np.sin(np.pi * u) ** 2)

    def attacks(o):
        o.strikes = {}
        return {"hoist": (8.0, o.hoist), "kneel": (1.6, o.kneel), "rise": (1.6, o.rise), "point": (4.0, o.point)}

    def clips(o):
        out = super().clips()
        out["listen"] = bake(o.rig, o.listen, 4., 24, True)
        return out

    def hoist(o, p, t, u):
        """Swings the boom out, lowers away, thinks, and takes it up again."""
        s = float(ramp(t, (0, 0), (1.6, 1), (6.0, 1), (7.6, 0)))
        d = float(ramp(t, (1.4, 0), (3.2, 1), (4.6, 1), (6.2, 0)))
        p.r("mast", y=48 * s).r("eye", y=40 * s, x=22 * d).r("boom", x=16 * d).r("jib", x=14 * d)
        p.m("load", y=-.42 * d).r("rope", x=-30 * d + 3 * np.sin(t * 3), z=3 * np.sin(t * 2.3))
        p.r("chest", z=-4 * s).r("lid", x=-10 * float(ramp(t, (3.2, 0), (3.4, 1), (3.6, 0))))
        p.r("arm_l", x=-50 * d).r("arm_r", x=10 * s)
        o.plant(p)

    def kneel(o, p, t, u):
        k = float(ease(u))
        p.m("hips", y=-.16 * k).r("hips", x=9 * k).r("lid", x=-34 * k).r("eye", x=-14 * k)
        o.plant(p)

    def listen(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=-.16 + .01 * np.sin(a)).r("hips", x=9, z=3 * np.sin(a)).r("lid", x=-34 + 5 * np.sin(a * 2)).r("eye", x=-14 + 4 * np.sin(a), y=5 * np.sin(a))
        o.hang(p, a, .5)
        o.plant(p)

    def rise(o, p, t, u):
        o.kneel(p, 0, 1 - u)

    def point(o, p, t, u):
        k = float(ramp(t, (0, 0), (.9, 1), (3.0, 1), (4, 0)))
        p.r("mast", y=-40 * k).r("boom", x=20 * k).r("jib", x=-14 * k).r("eye", y=-34 * k).r("arm_r", x=-88 * k, y=-30 * k)
        o.hang(p, t * 3, .8)
        o.plant(p)

    def guard(o, p, t, u):
        o.idle(p, t, u)

    charge = guard

    def flinch(o, p, t, u):
        k = np.exp(-t * 5) * (1 - np.exp(-t * 40))
        p.m("hips", y=-.06 * k, z=-.12 * k).r("hips", x=-8 * k).r("lid", x=-24 * k)
        o.hang(p, t * 9, 3 * k)
        o.plant(p)

    def stagger(o, p, t, u):
        o.asleep(p, .5 * float(ramp(t, (0, 0), (.4, 1), (2, 1), (3, 0))))

    def fall(o, p, t, u):
        o.asleep(p, float(ease(u * 1.5)))
