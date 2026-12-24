"""The keeper of the broken ring: a gatehouse that burned, and did not go out.

A block-shouldered body of dark ashlar round a furnace nobody has banked. One
arm ends in the drum of a fallen tower. The other lost its elbow long ago and
the forearm follows on heat alone. Pieces of its own battlements never quite
came down. Plates, forearm and floating pieces are moved by the game
(constructs/castellan_body.gd), because how they hang depends on the fight."""
from giants import *  # noqa: F403
from solid import *  # noqa: F403

SHARDS = [(a, r, y) for a, r, y in ((20, 4.3, 9.6), (68, 4.9, 8.2), (112, 4.2, 10.6), (155, 5.0, 9.0), (205, 4.4, 10.9), (248, 5.1, 8.4), (290, 4.3, 10.1), (335, 4.8, 7.7))]


class Castellan(Giant):
    name = "castellan"
    period, stride, lift, duty = 3.6, 2.9, .75, .66
    limbs = (("thigh_l", "shin_l", "foot_l", (.35, 0, 1), .0), ("thigh_r", "shin_r", "foot_r", (-.35, 0, 1), .5))
    wake_s, fall_s = 8.0, 6.0
    sink = .35
    ember = (1., .26, .035)

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("hips", "root", (0, 4.3, 0)), ("waist", "hips", (0, 5.0, 0)), ("chest", "waist", (0, 6.1, 0)), ("core", "chest", (0, 7.0, .75)),
                ("plate_l", "chest", (1.15, 7.0, 1.55)), ("plate_r", "chest", (-1.15, 7.0, 1.55)), ("head", "chest", (0, 8.9, .75))]
        for s, k in ((1, "l"), (-1, "r")):
            rows += [("thigh_" + k, "hips", (s * 1.25, 4.0, 0)), ("shin_" + k, "thigh_" + k, (s * 1.65, 2.3, .35)), ("foot_" + k, "shin_" + k, (s * 1.6, .65, -.05)),
                     ("arm_" + k, "chest", (s * 2.75, 8.0, .1)), ("fore_" + k, "arm_" + k, (s * 3.7, 5.7, -.1)), ("hand_" + k, "fore_" + k, (s * 3.75, 3.1, .7))]
        for i, (a, r, y) in enumerate(SHARDS):
            q = np.radians(a)
            rows.append(("shard%d" % i, "root", (r * np.sin(q), y, r * np.cos(q))))
        return rows

    def body(o):
        b = Body(o.rig, 19)
        # Burnt stone: darkest where the fire was, ashen above.
        ash, soot, burnt, pale = (.50, .48, .52), (.28, .27, .32), (.44, .35, .33), (.70, .66, .65)
        R = b.R

        def cut(bone, at, size, rot=(0, 0, 0), tint=ash, code=ROCK, moss=.1, wear=.17):
            """A block the fire has been at: split, spalled, no longer square."""
            b.box(bone, at, T(size) * R.uniform(.90, .97, 3), T(rot) + R.uniform(-3.5, 3.5, 3), tint, code, moss, wear)

        def heat(bone, at, size, rot=(0, 0, 0), glow=.62):
            """What is behind the stones: seen only where they have parted."""
            b.rock(bone, at, size, rot, (1., .6, .3), moss=0, n=2, cuts=8, glow=glow)

        heat("hips", (0, 4.3, 0), (.95, .50, .62))
        heat("chest", (0, 7.2, -.15), (1.75, 1.45, .72))
        for s in (1, -1):
            heat("chest", (s * 1.75, 7.2, .35), (.42, 1.25, .80))
            heat("chest", (s * 2.3, 8.4, 0), (.60, .45, .80))
            heat("thigh_" + "lr"[s < 0], (s * 1.45, 3.35, .15), (.42, .78, .46))
            heat("shin_" + "lr"[s < 0], (s * 1.64, 1.7, .2), (.46, .74, .46))
            heat("foot_" + "lr"[s < 0], (s * 1.62, .45, .30), (.70, .22, .90))
        heat("fore_r", (-3.72, 4.65, .2), (.46, 1.05, .46), (-15, 0, 0))
        heat("hand_l", (3.75, 2.95, .85), (.50, .40, .50))
        # Hips: a cracked keystone between two blocks.
        cut("hips", (0, 4.25, 0), (1.5, 1.5, 1.9), (0, 0, 4), soot, moss=.05)
        for s in (1, -1):
            cut("hips", (s * 1.12, 4.35, 0), (1.15, 1.25, 1.8), (0, 0, s * -13), ash, moss=.1)
            b.rock("hips", (s * .7, 3.75, .75), (.65, .5, .45), (0, 0, s * 20), burnt, moss=0)
        # Waist: the core shows between courses that no longer touch.
        for i, (y, w, d) in enumerate([(5.0, 2.2, 1.7), (5.55, 2.7, 1.9)]):
            for j in range(5):
                a = j * 2 * np.pi / 5 + i * .6
                cut("waist", (np.sin(a) * w * .33, y, np.cos(a) * d * .33), (w * .46, .42, d * .50), (0, np.degrees(a), R.uniform(-6, 6)), soot if (i + j) % 2 else burnt, moss=0)
        b.rock("waist", (0, 5.3, 0), (.62, .75, .55), (0, 0, 0), (1., .6, .3), moss=0, n=2, glow=.8)
        # The chest is a gatehouse: jambs, a lintel, a back wall, and no gate.
        for s in (1, -1):
            for i, y in enumerate((6.15, 6.85, 7.55, 8.2)):
                cut("chest", (s * (1.62 + .05 * (i % 2)), y, .35), (1.15 + .1 * (i % 2), .66, 2.15 - .1 * i), (0, s * R.uniform(-3, 6), R.uniform(-3, 3)), (ash, burnt, pale, ash)[(i + (s > 0)) % 4], moss=.12)
            cut("chest", (s * 2.25, 8.35, -.05), (1.5, 1.25, 2.1), (0, 0, s * -16), ash if s > 0 else pale, moss=.25)
            b.rock("chest", (s * 2.5, 9.05, -.25), (.95, .45, 1.0), (0, 20, s * -18), soot, moss=.2)
        cut("chest", (.25, 8.5, .95), (2.5, .62, 1.15), (6, 0, -5), pale, moss=.2)
        cut("chest", (-1.35, 8.35, .95), (.95, .60, 1.05), (4, 0, 14), ash, moss=.2)
        for i, y in enumerate((6.2, 7.0, 7.8)):
            for x in (-.85, .85):
                cut("chest", (x + .3 * (i % 2 - .5), y, -.80), (1.65, .78, .95), (R.uniform(-4, 4), R.uniform(-5, 5), 0), (soot, ash, burnt)[i], moss=.15)
        cut("chest", (0, 5.95, .75), (2.3, .5, 1.3), (-8, 0, 3), burnt, moss=0)
        # Merlons on the back wall; two are gone, and circle it.
        for x, h in ((-1.55, 1.1), (-.5, .75), (1.35, 1.25)):
            cut("chest", (x, 8.75 + h * .5, -.95), (.72, h, .62), (-6, 0, R.uniform(-7, 7)), pale if x < 0 else ash, ASHLAR, .3, .08)
        # The fire: a hot heart with crust on it.
        b.rock("core", (0, 7.0, .55), (.98, 1.02, .72), (0, 0, 0), (1., .62, .28), moss=0, n=4, cuts=14, rough=.10, glow=1.)
        for i in range(9):
            a = i * 2.4
            r = .78 * np.sqrt((i + .5) / 9)
            b.rock("core", (np.cos(a) * r, 7.0 + np.sin(a) * r, 1.12 - r * .32), (.25, .19, .11), (0, 0, 40 * i), (.10, .07, .07), moss=0, n=2, cuts=6)
        # What used to be the two leaves of the gate.
        for s, k in ((1, "l"), (-1, "r")):
            cut("plate_" + k, (s * .60, 7.42, 1.55), (1.12, .78, .42), (0, s * 14, s * 4), ash, moss=.05)
            cut("plate_" + k, (s * .55, 6.62, 1.55), (1.04, .80, .40), (0, s * 14, s * -5), soot, moss=.05)
            cut("plate_" + k, (s * .72, 7.02, 1.80), (.95, .16, .12), (0, s * 14, 0), (.42, .34, .28), METAL, moss=.1)
            cut("plate_" + k, (s * .78, 6.45, 1.77), (.85, .14, .12), (0, s * 14, 0), (.42, .34, .28), METAL, moss=.1)
        # Head: the wedge of a corner turret, sunk between the shoulders.
        cut("head", (0, 9.15, .85), (1.25, .72, 1.25), (6, 0, 0), soot, moss=0)
        cut("head", (0, 9.72, .72), (1.42, .50, 1.35), (4, 0, 3), ash, moss=.2)
        cut("head", (-.12, 8.85, 1.28), (.95, .42, .60), (16, 0, -3), burnt, moss=0)
        for x, h in ((-.52, .42), (.06, .52), (.56, .26)):
            cut("head", (x, 9.95 + h * .5, .85), (.34, h, .9), (0, 0, x * 8), T(pale) * .75, ASHLAR, .2, .08)
        for s, r in ((1, .13), (-1, .16)):
            b.rock("head", (s * .30, 9.27, 1.47), (r * 1.5, r * .62, .07), (0, s * 14, s * -14), (1., .7, .35), moss=0, n=2, glow=1.)
        # Legs: stubby, bastioned, each foot a doorstep.
        for s, k in ((1, "l"), (-1, "r")):
            cut("thigh_" + k, (s * 1.45, 3.35, .15), (1.35, 1.65, 1.45), (-10, s * 8, s * 10), ash if s > 0 else burnt, moss=.1)
            b.rock("thigh_" + k, (s * 2.0, 3.55, .15), (.45, .75, .65), (0, 0, s * 8), soot, moss=.1)
            cut("shin_" + k, (s * 1.65, 1.85, .32), (1.45, .72, 1.45), (0, s * -7, 0), soot, moss=.05)
            cut("shin_" + k, (s * 1.62, 1.18, .10), (1.62, .74, 1.62), (0, s * 6, 0), pale if s > 0 else ash, moss=.15)
            cut("shin_" + k, (s * 1.66, 2.35, .78), (.85, .75, .40), (-14, 0, 0), burnt, moss=.05)
            cut("foot_" + k, (s * 1.62, .40, .20), (1.95, .80, 2.35), (0, s * 7, 0), ash, moss=.2)
            for i in range(3):
                cut("foot_" + k, (s * 1.62 + (i - 1) * .62, .27, 1.52), (.56, .54, .60), (0, (i - 1) * 7, 0), soot if i == 1 else burnt, moss=.1)
        # Right arm: whole, and ends in the drum of a tower, lying as a hammer does.
        cut("arm_r", (-3.1, 7.15, 0), (1.15, 1.9, 1.25), (0, 0, -18), ash, moss=.15)
        b.rock("arm_r", (-3.6, 6.0, -.05), (.68, .55, .66), (0, 30, 0), soot, moss=0)
        for i, y in enumerate((5.3, 4.65, 4.0)):
            cut("fore_r", (-3.72, y, .02 + .20 * i), (1.12 + .12 * i, .64, 1.12 + .12 * i), (-15, 10 * (-1) ** i, 0), (burnt, ash, soot)[i], moss=.1)
        b.lathe("hand_r", (-3.75, 1.35, .95), [(0, 0), (1.05, 0), (1.18, .12), (1.18, .55), (1.10, .60), (1.10, 1.15), (1.18, 1.22), (1.20, 1.75), (1.05, 1.95), (0, 2.02)], 14, (-6, 0, 0), T(ash) * .72, ASHLAR, .15)
        for i in range(7):
            a = i * 2 * np.pi / 7
            cut("hand_r", (-3.75 + 1.02 * np.sin(a), 1.12, .95 + 1.02 * np.cos(a)), (.52, .55, .36), (0, np.degrees(a), 0), pale if i % 2 else burnt, moss=.1)
        # Left arm: shoulder and upper arm, a gap full of heat, and a fist.
        cut("arm_l", (3.05, 7.2, 0), (1.05, 1.55, 1.15), (0, 0, 18), burnt, moss=.1)
        b.rock("arm_l", (3.45, 6.35, -.05), (.50, .30, .50), (0, 0, 0), (1., .6, .3), moss=0, n=2, glow=.75)
        cut("fore_l", (3.72, 5.15, .10), (1.15, .85, 1.15), (-12, 20, 0), soot, moss=0)
        b.rock("fore_l", (3.70, 5.62, 0), (.44, .22, .44), (0, 0, 0), (1., .6, .3), moss=0, n=2, glow=.75)
        cut("fore_l", (3.74, 4.25, .34), (1.32, .95, 1.30), (-15, -8, 0), ash, moss=.1)
        cut("hand_l", (3.75, 2.95, .72), (1.55, 1.15, 1.45), (-8, 0, 0), burnt, moss=.05)
        for i in range(4):
            x = 3.75 + (i - 1.5) * .40
            cut("hand_l", (x, 2.35, 1.35), (.36, .85, .55), (18, 0, (i - 1.5) * -4), (soot, ash)[i % 2], moss=0)
        cut("hand_l", (2.92, 2.75, 1.05), (.42, .85, .50), (10, 0, 16), ash, moss=0)
        # Fissures: they run from the fire outward, and dim with distance.
        def crack(bone, pts, toward, w=.05):
            P = T(pts, float)
            q = np.concatenate([np.linspace(P[i], P[i + 1], 7)[:-1] for i in range(len(P) - 1)] + [P[-1:]])
            q[1:-1] += R.normal(size=(len(q) - 2, 3)) * .07
            b.engrave(bone, q, toward, w, tint=(1., .6, .25))
        for s, k in ((1, "l"), (-1, "r")):
            crack("chest", [(s * 1.2, 6.9, 4), (s * 1.9, 7.4, 4), (s * 1.75, 8.2, 4), (s * 2.5, 8.8, 4)], (s * 1.6, 7.5, 0))
            crack("chest", [(s * 1.3, 6.5, 4), (s * 2.0, 6.2, 3)], (s * 1.5, 6.4, 0), .04)
            crack("chest", [(s * .3, 8.1, -4), (s * 1.0, 7.3, -4), (s * .6, 6.4, -4)], (s * .6, 7.2, 0), .05)
            crack("thigh_" + k, [(s * 1.2, 4.0, 4), (s * 1.6, 3.4, 4), (s * 1.4, 2.8, 4)], (s * 1.45, 3.3, 0), .04)
            crack("foot_" + k, [(s * 1.1, 2.5, .9), (s * 1.7, 2.5, .3), (s * 2.2, 2.5, .6)], (s * 1.6, 0, .4), .04)
        crack("arm_r", [(-2.9, 8.0, 4), (-3.3, 7.2, 4), (-3.1, 6.6, 4)], (-3.1, 7.1, 0))
        crack("hand_r", [(-4.4, 3.0, 4), (-3.8, 2.3, 4), (-4.0, 1.5, 4)], (-3.75, 2.2, .9), .055)
        crack("fore_l", [(3.4, 4.6, 4), (3.9, 4.2, 4), (3.7, 3.9, 4)], (3.7, 4.2, 0), .05)
        crack("hand_l", [(3.3, 3.4, 4), (3.9, 3.0, 4), (4.2, 2.7, 4)], (3.75, 2.9, .5), .05)
        crack("head", [(-.5, 9.9, 4), (-.2, 9.6, 4), (-.35, 9.4, 4)], (-.1, 9.5, .6), .03)
        # What circles it.
        for i, (a, r, y) in enumerate(SHARDS):
            q = np.radians(a)
            c = T((r * np.sin(q), y, r * np.cos(q)))
            n = "shard%d" % i
            tone = (ash, burnt, pale, soot)[i % 4]
            if i % 3 == 0:
                cut(n, c, (.80, 1.15, .62), (20 * i, 35 * i, 15), T(tone) * .8, ASHLAR if i else ROCK, .2)
            else:
                b.rock(n, c, (.62, .48, .50) if i % 2 else (.42, .70, .38), (30 * i, 50 * i, 0), tone, moss=.1)
            b.rock(n, c - (0, .30, 0), (.26, .20, .24), (0, 0, 0), (1., .6, .3), moss=0, n=2, glow=.7)
        # Its back has split along the grain: long shards stand where it did.
        for x, y, z, l, r, lean, tip in ((2.6, 9.0, -.5, 1.9, .34, 24, -14), (2.1, 9.1, -.9, 1.4, .27, 10, -22), (3.1, 8.7, -.3, 1.2, .25, 40, -6), (-2.5, 9.0, -.6, 1.5, .33, -20, -16), (-3.0, 8.8, -.2, 1.0, .24, -38, -8), (-2.0, 9.1, -1.0, 1.1, .22, -6, -26), (.5, 8.9, -1.2, 1.3, .26, 6, -34)):
            up = turn(x=tip, z=-lean) @ T([0, 1., 0])
            b.prism("chest", T((x, y, z)) - up * .5, T((x, y, z)) + up * l, r, r * .5, 5, .45, T(soot) * R.uniform(.9, 1.5), ROCK, .1, wobble=.5)
        # Rubble that has settled in the joints and stayed.
        for bone, c, sp, n in (("chest", (0, 6.1, .9), (1.6, .15, .5), 8), ("hips", (0, 4.9, .5), (.9, .1, .5), 6), ("chest", (2.4, 9.15, .2), (.7, .1, .7), 5), ("chest", (-2.4, 9.15, .2), (.7, .1, .7), 5)):
            for _ in range(n):
                b.rock(bone, T(c) + R.uniform(-1, 1, 3) * sp, R.uniform(.12, .30, 3), R.uniform(0, 90, 3), T(soot) * R.uniform(.8, 1.7), moss=0, n=1, cuts=5)
        b.grass(16, ("chest",), height=.30, blades=6, tints=((.24, .22, .16), (.42, .36, .22)))
        return b.mesh()

    # --- posing: its own weight, and arms that hang from it
    REST = {"l": T([0., 0, 0]), "r": T([0., 0, 0])}

    def arms(o, p, l=(0, 0, 0), r=(0, 0, 0), wl=0., wr=0., rl=None, rr=None, world=False):
        """Hands held near where they hang from the chest: offsets in the chest's
        own frame, or in the world by `wl`/`wr` share with a place given."""
        for k, off, w, rot in (("l", l, wl, rl), ("r", r, wr, rr)):
            h = o.rig.head[o.rig.at["hand_" + k]]
            R, at = p.world("chest")
            c = o.rig.head[o.rig.at["chest"]]
            hang = R @ (h - c) + at
            hang = hang * .6 + h * .4 + (0, at[1] - c[1], 0) * T([0, .4, 0])
            aim = (h + T(off, float)) if w else hang + T(off, float)
            if w and w < 1:
                aim = hang * (1 - w) + aim * w
            aim = T([aim[0], max(aim[1], .9 if rot is None else -9), aim[2]])
            p.ik("arm_" + k, "fore_" + k, "hand_" + k, aim, ((1 if k == "l" else -1) * .8, 0, -1), rot)

    def sway(o, p, u, drop):
        a = 2 * np.pi * u
        p.r("hips", y=5 * np.sin(a)).r("waist", y=-5 * np.sin(a), x=3 + 1.5 * drop).r("chest", y=-5 * np.sin(a), z=2 * np.sin(a)).r("head", y=6 * np.sin(a), x=2 * drop)

    def walk(o, p, t, u, turning=0.):
        super().walk(p, t, u, turning)
        a = 2 * np.pi * u
        o.arms(p, (0, 0, -1.0 * np.sin(a + .3)), (0, .1, 1.0 * np.sin(a + .1)))

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=-.10 - .05 * np.sin(a)).r("chest", x=3 + 1.2 * np.sin(a), z=.6 * np.sin(a + 1)).r("head", y=7 * np.sin(a), x=2)
        o.plant(p)
        o.arms(p, (.1, .1 * np.sin(a), .2), (-.1, -.08 * np.sin(a - .5), .2))

    def look(o, p, t, u):
        y = ramp(t, (0, 0), (1.6, 24), (3.0, 26), (5.0, -22), (5.8, -22), (7, 0))
        p.m("hips", y=-.12).r("waist", y=y * .3).r("chest", y=y * .4, x=5).r("head", y=y * .7, x=6)
        o.plant(p)
        o.arms(p)

    def asleep(o, p, d):
        """Knelt on its own hammer, fire banked, head down: the last wall standing."""
        p.m("hips", y=-1.95 * d, z=-.7 * d).r("hips", x=14 * d).r("waist", x=14 * d).r("chest", x=16 * d).r("head", x=26 * d).m("head", y=-.2 * d)
        o.plant(p, {"foot_l": (.5 * d, 0, 1.0 * d), "foot_r": (-.3 * d, 0, -.9 * d)})
        o.arms(p, (.2 * d, -2.25 * d, 1.2 * d), (.7 * d, -2.0 * d, 1.9 * d), d, d, turn(x=10 * d), turn(x=4 * d))

    def wake(o, p, t, u):
        """Fire first. Then the head. Then it leans on the hammer and gets up."""
        d = float(ramp(u, (0, 1), (.34, .96), (.52, .70), (.60, .74), (.90, -.03), (1, 0)))
        o_ = float(ramp(u, (.16, 0), (.30, 1), (.62, .5), (1, 0)))
        o.asleep(p, d)
        p.r("head", x=-30 * o_, y=8 * np.sin(u * 14) * o_).r("chest", x=-6 * o_ + shiver(t, 2.6, 2.4, 1.2, 16))
        r = float(ramp(u, (.86, 0), (.93, 1), (1, 0)))
        p.r("chest", x=-10 * r)

    # --- blows
    def attacks(o):
        o.strikes = {"hammer": dict(time=4.2, start=1.72, end=1.95, next=3.5), "sweep": dict(time=3.4, start=1.35, end=1.95, next=2.8), "stomp": dict(time=2.4, start=1.0, end=1.18, next=2.0),
                     "backhand": dict(time=2.6, start=1.0, end=1.45, next=2.15), "hail": dict(time=3.6, start=1.6, end=1.8, next=3.0), "cast": dict(time=3.0, start=1.25, end=1.65, next=2.6), "erupt": dict(time=5.0, start=2.5, end=2.75, next=4.4), "unbank": dict(time=5.0, start=2.9, end=3.1, next=4.8)}
        return {k: (v["time"], getattr(o, k)) for k, v in o.strikes.items()}

    def hammer(o, p, t, u):
        """The tower goes up over the shoulder, stays there, and comes down in front.
        Then it has to be pulled out again."""
        r = float(hit(t, (0, 0), (1.05, 1), (1.45, 1.06), (1.74, -1, "in"), (2.9, -1), (4.2, 0)))
        up, dn = max(r, 0), max(-r, 0)
        q = shiver(t, 1.74, 1., 3., 22)
        tug = float(ramp(t, (2.3, 0), (2.7, 1), (2.9, .2), (3.1, 0)))
        p.m("hips", y=-.25 * up - .95 * dn + .08 * q, z=-.5 * up + .7 * dn).r("hips", y=-10 * up + 12 * dn).r("waist", x=-10 * up + 16 * dn, y=-12 * up + 10 * dn).r("chest", x=-12 * up + 22 * dn - 5 * tug + 2 * q, y=-16 * up + 12 * dn, z=5 * up).r("head", x=6 * up - 22 * dn, y=20 * up - 16 * dn)
        o.plant(p, {"foot_l": (0, 0, .9 * dn), "foot_r": (0, 0, -.5 * (up + dn))})
        w = float(ease(min(t / .8, (4.2 - t) / .9, 1)))
        at = np.array([.9, 9.2, -1.6]) * up + np.array([2.6, -1.95 + .45 * tug, 4.9]) * dn
        o.arms(p, (.5 * up, .6 * up, 1.0 * up - .6 * dn), at, 0., w, None, turn(x=-150 * up + 84 * dn, z=-10 * up))

    def sweep(o, p, t, u):
        """The drum low from right to left, the whole house turning behind it."""
        a = float(hit(t, (0, 0), (.95, 1), (1.3, 1.05), (2.0, -1, "in"), (2.4, -1.1, "out"), (3.4, 0)))
        w = float(ease(min(t / .6, (3.4 - t) / .9, 1)))
        p.m("hips", y=-.75 * np.exp(-((t - 1.6) / .7) ** 2), x=-.35 * a).r("hips", y=-12 * a).r("waist", y=-18 * a, x=8).r("chest", y=-26 * a, x=10 * (1 - abs(a)) + 6, z=5 * a).r("head", y=30 * a, x=-6)
        o.plant(p, {"foot_l": (.3 * w, 0, .5 * w), "foot_r": (-.3 * w, 0, -.3 * w)})
        h = turn(y=-78 * a) @ T([0, 0, 5.6])
        o.arms(p, (.4, .6 * w, -.6 * w), T([h[0] + 3.75, -1.3 + 1.4 * abs(a) ** 2, h[2] - .7]), 0., w, None, turn(x=-20 * w, y=-78 * a * w, z=-60 * w * (1 - abs(a) * .4)))

    def backhand(o, p, t, u):
        """The loose forearm snaps out to the left and across. Quick, for its size."""
        a = float(hit(t, (0, 0), (.75, 1), (.95, 1.04), (1.45, -1, "in"), (1.8, -1.05), (2.6, 0)))
        w = float(ease(min(t / .5, (2.6 - t) / .8, 1)))
        p.m("hips", y=-.45 * w, x=.2 * a).r("waist", y=14 * a, x=5 * w).r("chest", y=22 * a, x=8 * w).r("head", y=-24 * a)
        o.plant(p, {"foot_r": (-.2 * w, 0, .4 * w)})
        h = turn(y=80 * a) @ T([0, 0, 5.2])
        o.arms(p, T([h[0] - 3.75, -1.5 + 1.2 * abs(a), h[2] - .5]), (-.3, .3, -.5 * w), w, 0., turn(y=80 * a * w, x=-50 * w))

    def stomp(o, p, t, u):
        r = float(hit(t, (0, 0), (.75, 1), (.90, 1.05), (1.04, 0, "in"), (2.4, 0)))
        q = shiver(t, 1.04, 1., 4., 24)
        p.m("hips", x=.75 * min(r * 1.2, 1), y=-.25 + .25 * r + .09 * q).r("hips", z=6 * r).r("chest", z=-8 * r + q, x=8 + 3 * q).r("head", x=14)
        w = float(ease(min(t / .5, (2.4 - t) / .7, 1)))
        o.plant(p, {"foot_r": (.35 * w, 2.3 * max(r, 0), 1.3 * w)}, {"foot_r": turn(x=-14 * r)})
        o.arms(p, (.6 * r, .5 * r, 0), (-.6 * r, .4 * r, -.3))

    def hail(o, p, t, u):
        """Both arms rise, everything that hangs round it climbs, and it lets go."""
        k = float(hit(t, (0, 0), (1.2, 1), (1.5, 1.04), (1.72, -.25, "in"), (2.5, -.2), (3.6, 0)))
        up = max(k, 0)
        p.m("hips", y=-.35 * up).r("waist", x=-8 * k).r("chest", x=-16 * k + 1.2 * np.sin(t * 34) * up).r("head", x=-14 * k)
        o.plant(p)
        o.arms(p, (.9 * up, 5.2 * up, 1.6 * up), (-.7 * up, 4.4 * up, 1.4 * up), up, up, turn(x=-120 * up), turn(x=-110 * up))

    def cast(o, p, t, u):
        """Points the loose arm at you. The game sends the fist the rest of the way."""
        k = float(hit(t, (0, 0), (.95, -1), (1.15, -1.05), (1.35, 1, "in"), (2.1, .95), (3.0, 0)))
        b, f = max(-k, 0), max(k, 0)
        p.m("hips", y=-.35 * (b + f), z=-.3 * b + .35 * f).r("waist", y=14 * b - 14 * f).r("chest", y=22 * b - 26 * f, x=6 * f).r("head", y=-24 * b + 26 * f)
        o.plant(p, {"foot_l": (0, 0, .8 * f), "foot_r": (0, 0, -.4 * (f + b))})
        o.arms(p, T([.9, 2.6, -1.6]) * b + T([-2.2, 1.6, 4.4]) * f, (0, .2, -.4), max(b, f), 0., turn(x=-88 * max(b, f)))

    def erupt(o, p, t, u):
        """Gathers itself down round its fire, and then does not hold it."""
        k = float(hit(t, (0, 0), (1.6, 1), (2.3, 1.08), (2.55, -1, "in"), (3.4, -.9), (5.0, 0)))
        d, f = max(k, 0), max(-k, 0)
        s = np.sin(t * 38) * d
        p.m("hips", y=-1.5 * d + .1 * f).r("waist", x=12 * d - 6 * f).r("chest", x=22 * d - 22 * f + s, z=.7 * s).r("head", x=20 * d - 34 * f)
        o.plant(p, {"foot_l": (.3 * (d + f), 0, .3 * d), "foot_r": (-.3 * (d + f), 0, -.2 * d)})
        o.arms(p, T([-2.6, 1.8, 2.2]) * d + T([1.8, 3.4, -.8]) * f, T([2.3, 1.6, 2.0]) * d + T([-1.8, 3.0, -.6]) * f, max(d, f), max(d, f), turn(x=-60 * d, z=60 * f), turn(x=-50 * d, z=-60 * f))

    def unbank(o, p, t, u):
        """Between one part of the fight and the next: it tears its own gate open."""
        k = float(ramp(t, (0, 0), (1.2, 1), (2.6, 1), (3.0, 0), (5.0, 0)))
        f = float(hit(t, (2.6, 0), (3.0, 1, "in"), (4.0, .9), (5.0, 0)))
        s = np.sin(t * 40) * k
        p.m("hips", y=-.8 * k).r("waist", x=8 * k - 8 * f).r("chest", x=16 * k - 26 * f + .7 * s).r("head", x=22 * k - 42 * f + s)
        o.plant(p, {"foot_l": (.4 * max(k, f), 0, 0), "foot_r": (-.4 * max(k, f), 0, 0)})
        o.arms(p, T([-2.5, 3.6, 2.2]) * k + T([2.0, 3.4, .4]) * f, T([1.9, 3.2, 2.6]) * k + T([-2.0, 3.0, .4]) * f, max(k, f), max(k, f), turn(x=-70 * k, z=50 * f), turn(x=-70 * k, z=-50 * f))

    def guard(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=-.45 + .05 * np.sin(a)).r("waist", x=7).r("chest", x=8 + .8 * np.sin(a), y=-8).r("head", x=2, y=8)
        o.plant(p, {"foot_l": (.2, 0, .6), "foot_r": (-.2, 0, -.4)})
        o.arms(p, (-.6, 1.2 + .1 * np.sin(a), 1.9), (-.2, .5 + .1 * np.sin(a - 1), .4))

    def charge(o, p, t, u):
        o.erupt(p, t * .8, u)

    def flinch(o, p, t, u):
        k = np.exp(-t * 3.5) * (1 - np.exp(-t * 26))
        p.m("hips", y=-.15 * k, z=-.4 * k).r("chest", x=-10 * k, y=8 * k).r("head", x=10 * k)
        o.plant(p)
        o.arms(p)

    def stagger(o, p, t, u):
        """Down on one knee, and the fire within reach."""
        k = float(hit(t, (0, 0), (.6, 1, "in"), (2.2, .95), (3.0, 0)))
        q = shiver(t, .6, 1., 3.5, 20)
        p.m("hips", y=-2.0 * k + .1 * q, z=-.3 * k).r("hips", x=8 * k).r("waist", x=12 * k).r("chest", x=20 * k + 2 * q, z=6 * k).r("head", x=16 * k)
        o.plant(p, {"foot_l": (.4 * k, 0, 1.1 * k), "foot_r": (-.3 * k, 0, -1.0 * k)})
        o.arms(p, T([.3, -2.1, .8]) * k, T([-.2, -1.6, 1.4]) * k, k, k, turn(x=8 * k), turn(x=4 * k))

    def fall(o, p, t, u):
        """It looks at its own hands. Then the courses let go of each other."""
        g = float(ramp(t, (0, 0), (1.2, 1), (2.3, 1), (3.0, 0)))
        a = float(hit(t, (1.9, 0), (2.9, .5, "in"), (3.2, .47), (4.0, 1, "in"), (6, 1)))
        q = shiver(t, 2.9, 1, 4, 22) + 1.4 * shiver(t, 4.0, 1, 3, 20)
        p.m("hips", y=-.5 * g - 3.35 * a + .1 * q, z=-.6 * a).r("hips", x=10 * a, z=-5 * a).r("waist", x=8 * g + 16 * a).r("chest", x=10 * g + 34 * a + q, z=-10 * a).m("chest", y=-.55 * a)
        p.r("head", x=26 * g + 40 * a, z=-16 * a).m("head", y=-.6 * a, z=.5 * a)
        o.plant(p, {"foot_l": (1.0 * a, 0, .9 * a), "foot_r": (-.9 * a, 0, -.7 * a)}, {"foot_l": turn(z=-12 * a, y=20 * a)})
        o.arms(p, T([-1.9, 2.2, 1.9]) * g * (1 - a) + T([1.4, -2.2, 1.6]) * a, T([1.7, 1.9, 2.1]) * g * (1 - a) + T([-1.2, -1.9, 1.5]) * a, max(g, a), max(g, a), turn(x=-60 * g * (1 - a), z=-30 * a), turn(x=-60 * g * (1 - a), z=80 * a))
