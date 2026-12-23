"""Four-legged animals from one table of measures: skeleton, flesh, gaits.

A species gives numbers and paint; what it needs beyond that (antlers, a mane,
tusks, light) it adds itself in extra(). Heights and lengths are in metres."""
from flesh import *  # noqa: F403
from giants import shiver
from rig import *  # noqa: F403

T = np.array
LEGS = (("f", "l"), ("f", "r"), ("h", "l"), ("h", "r"))


class Quad:
    name = ""
    H, Hh, L = 1.0, 1.0, .75           # shoulder and hip height, distance between
    wf, wh = .11, .11                  # half the stance, front and hind
    chest, belly, rump = (.15, .24), (.17, .19), (.15, .20)   # half width, half height
    legs = (.075, .045, .032, .024, .026)  # radii: upper, elbow, knee, cannon, foot
    thigh = .10
    neck = ((.0, .95, .10), (.0, 1.14, .24), (.0, 1.32, .30))  # from the shoulder: base, middle, skull; y in heights
    neck_r = (.13, .085, .075)
    skull = .075
    muzzle = (.20, .05, .035)          # length, radius at the skull, at the nose
    nose_down = .35                    # how steeply the face falls
    tail = ((-.05, .14), .03)          # a step back and its fall, thickness
    foot = "hoof"
    low = 0.                           # how much it stoops: chest hangs below the shoulders
    detail = (.016, 9000)
    soft = .03
    walk_speed, run_speed = 1.1, 7.
    walk_s, run_s = 1.0, .52
    lift = .10
    run_style = "gallop"
    fluff = .8
    grazes = True
    lying = (.42, 25., -9.)            # lying down: nose height, fall of the face
    code = FUR
    lantern = (.5, 1., .85)

    def __init__(o):
        o.rig = Rig(o.bones())
        o.strikes, o._bows = {}, {}
        o.home = {f + "foot_" + s: o.rig.head[o.rig.at[f + "foot_" + s]].copy() for f, s in LEGS}

    # --- skeleton
    def joints(o):
        zf, zh, H, Hh = o.L / 2, -o.L / 2, o.H, o.Hh
        return {"fupper": (o.wf, H * .78, zf + .05 * H), "flower": (o.wf, H * .54, zf - .06 * H), "fcannon": (o.wf, H * .29, zf + .01 * H), "ffoot": (o.wf, H * .075, zf + .005 * H),
                "hupper": (o.wh, Hh * .82, zh + .05 * Hh), "hlower": (o.wh, Hh * .57, zh + .17 * Hh), "hcannon": (o.wh, Hh * .33, zh - .13 * Hh), "hfoot": (o.wh, Hh * .075, zh - .08 * Hh)}

    def bones(o):
        zf, zh = o.L / 2, -o.L / 2
        n = [np.array((0, o.H * y, zf + z)) for _, y, z in o.neck]
        face = T([0, -np.sin(o.nose_down), np.cos(o.nose_down)])
        o.face, o.crown = face, n[2]
        rows = [("root", None, (0, 0, 0)), ("hips", "root", (0, o.Hh * .86, zh)), ("spine", "hips", (0, (o.H + o.Hh) * .43, 0)), ("chest", "spine", (0, o.H * .84, zf - .12 * o.H)),
                ("neck", "chest", n[0]), ("neck2", "neck", n[1]), ("head", "neck2", n[2]), ("jaw", "head", n[2] + face * o.skull * .5 + (0, -o.skull * .55, 0)), ("ear_l", "head", n[2] + (o.skull * .7, o.skull * .6, -.01)), ("ear_r", "head", n[2] + (-o.skull * .7, o.skull * .6, -.01))]
        (back, fall), r = o.tail
        t = T([0, o.Hh * .93, zh - .13 * o.Hh])
        rows += [("tail", "hips", t), ("tail2", "tail", t + (0, -fall * .4, back * .9)), ("tail3", "tail2", t + (0, -fall * .8, back * 1.5))]
        j = o.joints()
        for f in "fh":
            for s, k in ((1, "l"), (-1, "r")):
                last = "chest" if f == "f" else "hips"
                for part in ("upper", "lower", "cannon", "foot"):
                    x, y, z = j[f + part]
                    rows.append((f + part + "_" + k, last, (s * x, y, z)))
                    last = f + part + "_" + k
        return rows

    # --- flesh
    def body(o):
        b = Beast(o.rig, sum(map(ord, o.name)))
        H, Hh, zf, zh = o.H, o.Hh, o.L / 2, -o.L / 2
        k = .10 * H
        cy, by, ry = H * (.76 - o.low), (H + Hh) * .5 * (.75 - o.low), Hh * .78
        b.ball("chest", (0, cy, zf - .10 * H), (o.chest[0], o.chest[1], .26 * H), k=k)
        b.ball("spine", (0, by, .02), (o.belly[0], o.belly[1], o.L * .42), k=k)
        b.limb("spine", (0, cy + o.chest[1] * .62, zf - .24 * H), (0, ry + o.rump[1] * .55, zh + .10 * H), min(o.chest[0], .10 * H), min(o.rump[0], .10 * H), k=k)
        b.ball("hips", (0, ry, zh - .01 * H), (o.rump[0], o.rump[1], .20 * Hh), k=k)
        n = [T((0, H * y, zf + z)) for _, y, z in o.neck]
        b.limb("chest", (0, cy + o.chest[1] * .55, zf - .20 * H), n[0] - (0, .03 * H, .02 * H), .10 * H, o.neck_r[0] * .9, k=k)
        b.limb("neck", n[0] - (0, .05 * H, 0), n[1], o.neck_r[0], o.neck_r[1], k=k * .8)
        b.limb("neck2", n[1], n[2], o.neck_r[1], o.neck_r[2], k=k * .6)
        s, f = o.skull, o.face
        up = T([0, np.cos(o.nose_down), np.sin(o.nose_down)])
        ml, r0, r1 = o.muzzle
        c = n[2] + f * s * .35
        b.ball("head", c, (s * .92, s, s * 1.15), (np.degrees(o.nose_down), 0, 0), k=s * .5)
        b.limb("head", c + f * s * .4 - up * s * .15, c + f * (s * .5 + ml) - up * s * .30, r0, r1, k=s * .6)
        b.both("head", tuple(c + f * s * .35 - up * s * .35 + (s * .48, 0, 0)), s * .52, k=s * .4)
        b.limb("jaw", c - up * s * .62 + f * s * .1, c + f * (s * .35 + ml * .86) - up * (s * .42 + r1 * .75), r0 * .62, r1 * .62, k=s * .25)
        o.nose = c + f * (s * .5 + ml + r1 * .7) - up * s * .28
        o.up, o.c = up, c
        j = o.joints()
        a, e, q, m, w = o.legs
        b.ball("fupper_l", (o.wf * .92, H * .72, zf - .01 * H), (a * .85, .17 * H, .13 * H), k=k * .8)
        b.limb("fupper_l", j["fupper"], j["flower"], a, e * 1.25, k=k * .6)
        b.limb("flower_l", j["flower"], j["fcannon"], e * 1.15, q, k=k * .3)
        b.ball("fcannon_l", j["fcannon"], q * 1.12, k=.01)
        b.limb("fcannon_l", j["fcannon"], j["ffoot"], q * .9, m, k=k * .15)
        b.ball("hupper_l", (o.wh * .95, Hh * .70, zh + .04 * Hh), (o.thigh * .82, .19 * Hh, .16 * Hh), (18, 0, 0), k=k * .8)
        b.limb("hupper_l", j["hupper"], j["hlower"], o.thigh, o.thigh * .72, k=k * .6)
        b.limb("hlower_l", j["hlower"], j["hcannon"], o.thigh * .66, q * .95, k=k * .35)
        b.ball("hcannon_l", T(j["hcannon"]) - (0, 0, q * .3), q * 1.15, k=.01)
        b.limb("hcannon_l", j["hcannon"], j["hfoot"], q * .9, m, k=k * .15)
        for f_ in "fh":
            p = T(j[f_ + "foot"])
            y = p[1]
            if o.foot == "hoof":
                b.limb(f_ + "foot_l", p, p + (0, -y * .5, w * .5), m * 1.12, w, k=.01)
            else:
                b.ball(f_ + "foot_l", (p[0], w * .72, p[2] + w * .9), (w * 1.02, w * .72, w * 1.55), k=w * .6)
                b.limb(f_ + "foot_l", p, (p[0], w * .8, p[2] + w * .3), m, w * .75, k=w * .5)
        (back, fall), r = o.tail
        t = [o.rig.head[o.rig.at[x]] for x in ("tail", "tail2", "tail3")]
        b.limb("tail", t[0], t[1], r, r * .9, k=k * .3)
        b.limb("tail2", t[1], t[2], r * .9, r * .7, k=.02)
        b.limb("tail3", t[2], t[2] + (t[2] - t[1]) * .9, r * .7, r * .35, k=.02)
        o.shape(b)
        b.skin(o.detail[0], o.detail[1], lambda P, N, on: o.paint(P, N, on), o.soft * max(o.H, .35), o.fluff, o.code)
        o.feet(b)
        o.extra(b)
        return b.finish()

    def shape(o, b):
        pass

    def extra(o, b):
        pass

    def feet(o, b):
        j = o.joints()
        w = o.legs[4]
        for f in "fh":
            for s, k in ((1, "l"), (-1, "r")):
                x, y, z = j[f + "foot"]
                bone = f + "foot_" + k
                if o.foot == "hoof":
                    for c in (-1, 1):  # cloven
                        b.prism(bone, (s * x + c * w * .48, 0, z + w * .95), (s * x + c * w * .42, y * .62, z + w * .45), w * .66, w * .56, 7, tint=(.10, .08, .07), code=HORN, moss=0, bevel=.1)
                else:
                    for i in range(4):
                        c = (i - 1.5) * w * .50
                        b.rock(bone, (s * x + c, w * .36, z + w * (2.15 - abs(i - 1.5) * .22)), (w * .27, w * .34, w * .5), (0, 0, 0), o.toe_tint, FUR, .6, n=1, cuts=1)
                        if o.claw:
                            b.tube(bone, [(s * x + c, w * .52, z + w * 2.35), (s * x + c, w * .55, z + w * (2.5 + o.claw * .5)), (s * x + c, w * .12, z + w * (2.6 + o.claw))], [w * .17, w * .13, w * .02], 5, (.16, .13, .11), HORN, 0, knots=0)

    claw = .6
    toe_tint = (.2, .16, .12)

    # --- posing
    def stance(o, p, moved=None, turned=None, bend=None):
        """moved: foot -> offset; bend: foot -> degrees the cannon leans back."""
        for f, s in LEGS:
            foot = f + "foot_" + s
            at = o.home[foot] + (T(moved[foot], float) if moved and foot in moved else 0)
            h = o.rig.head
            can = h[o.rig.at[f + "cannon_" + s]] - h[o.rig.at[foot]]
            lean = (bend or {}).get(foot, 0.)
            R = turn(x=lean)
            p.ik(f + "upper_" + s, f + "lower_" + s, f + "cannon_" + s, at + R @ can, (0, 0, -1) if f == "f" else (0, 0, 1), R)
            p.face(foot, turn(x=(turned or {}).get(foot, 0.)))

    def gait(o, p, u, stride, duty, phases, lift, tuck=60., bob=.0, pitch=0., fold=1.):
        moved, bend, turned = {}, {}, {}
        for (f, s), ph in zip(LEGS, phases):
            foot = f + "foot_" + s
            z, y, sw = step(u + ph, duty, stride, lift)
            moved[foot] = (0, y, z)
            if sw < 0:
                g = z / stride  # .5 ahead .. -.5 behind
                bend[foot] = -g * 34 * fold * (1 if f == "f" else .8)
                turned[foot] = 38 * np.clip(-g * 2 - .55, 0, 1)
            else:
                bend[foot] = (17 * fold + (tuck if f == "f" else tuck * .55) * np.sin(np.pi * sw) ** .9) * (1 - sw) - 17 * fold * sw
                turned[foot] = 46 * np.sin(np.pi * sw) * (1 - sw * .8) + 17 * (1 - sw)
        o.stance(p, moved, turned, bend)

    def still(o, p, t, u, much=1.):
        a = 2 * np.pi * u
        s = np.sin(a * 2)
        p.m("hips", y=.004 * o.H * s * much).r("chest", x=.5 * s * much).r("neck", x=1.2 * np.sin(a) * much).r("head", x=1.5 * np.sin(a + 1) * much)
        tw = max(0, np.sin(a * 3 + 1)) ** 8
        p.r("ear_l", y=26 * tw).r("ear_r", y=-18 * max(0, np.sin(a * 4 + 3)) ** 10).r("tail", z=9 * np.sin(a * 3) * much).r("tail2", z=12 * np.sin(a * 3 - .7) * much).r("tail3", z=12 * np.sin(a * 3 - 1.4) * much)

    def bow(o, height, pitch, ahead=.12, drop=.05, lean=15.):
        """Angles (chest, neck, neck2, head) that put the nose at a height, ahead of
        the forefeet, with the face falling at `pitch` degrees, bending as little
        as they can."""
        key = (height, pitch, ahead, drop, lean)
        if key not in o._bows:
            from scipy.optimize import minimize
            limits = T([25., 80., 70., 60.])
            front = o.L / 2 + ahead * o.H

            def cost(a):
                p = Pose(o.rig)
                p.m("hips", y=-drop * o.H).r("chest", x=a[0]).r("neck", x=a[1]).r("neck2", x=a[2]).r("head", x=a[3])
                R, at = p.world("head")
                n = R @ (o.nose - o.crown) + at
                f = R @ o.face
                over = np.maximum(np.abs(a) - limits, 0)
                return (((n[1] - height * o.H) / o.H * 9) ** 2 * 4 + (np.degrees(np.arctan2(-f[1], f[2])) - pitch) ** 2 * .0006 + max(front - n[2], 0) ** 2 / o.H ** 2 * 60
                        + (max(o.skull * .9 - at[1], 0) / o.H * 12) ** 2 + (over ** 2).sum() * .01 + ((a - (lean, 0, 0, 0)) ** 2 / limits ** 2).sum() * .08)
            o._bows[key] = minimize(cost, (lean, 40. if height < .3 else 0., 20. if height < .3 else 0., 0.), method="Nelder-Mead", options=dict(maxiter=900, xatol=.05, fatol=1e-6)).x
        return o._bows[key]

    def nod(o, p, bow, k=1.):
        p.r("chest", x=bow[0] * k).r("neck", x=bow[1] * k).r("neck2", x=bow[2] * k).r("head", x=bow[3] * k)

    def head_down(o, p, k):
        p.m("hips", y=-.05 * o.H * k)
        o.nod(p, o.bow(.03, 62.), k)

    # --- clips
    def clips(o):
        rows = {"idle": (6., o.idle, True), "walk": (o.walk_s, o.walk, True), "run": (o.run_s, o.run, True), "graze": (5., o.graze, True), "look": (5., o.alert, True), "lie": (6., o.rest, True),
                "flinch": (.55, o.flinch, False), "stagger": (1.35, o.stagger, False), "die": (1.7, o.fall, False), "threaten": (2.0, o.threaten, False)}
        for clip, (s, fn) in o.attacks().items():
            rows[clip] = (s, fn, False)
        return {k: bake(o.rig, fn, s, 30, loop) for k, (s, fn, loop) in rows.items()}

    def idle(o, p, t, u):
        o.still(p, t, u)
        p.r("neck", y=7 * np.sin(2 * np.pi * u))
        o.stance(p, {"hfoot_l": (0, 0, .05 * o.H)})

    def walk(o, p, t, u):
        a = 2 * np.pi * u
        stride = o.walk_speed * o.walk_s * .62
        p.m("hips", y=.010 * o.H * np.sin(a * 2) - .012 * o.H, x=.010 * np.sin(a)).r("hips", z=2 * np.sin(a), y=2 * np.sin(a + .6)).r("chest", z=-2.6 * np.sin(a), y=-3 * np.sin(a + .6)).r("neck", x=4 + 3 * np.sin(a * 2 + .8)).r("head", x=-2 - 2.4 * np.sin(a * 2 + .4))
        p.r("tail", z=6 * np.sin(a)).r("tail2", z=8 * np.sin(a - .7)).r("tail3", z=9 * np.sin(a - 1.4))
        o.gait(p, u, stride, .62, (.75, .25, .0, .5), o.lift * o.H)

    def run(o, p, t, u):
        a = 2 * np.pi * u
        duty = .30
        stride = o.run_speed * o.run_s * duty
        if o.run_style == "trot":
            duty = .42
            stride = o.run_speed * o.run_s * duty
            p.m("hips", y=.03 * o.H * np.sin(a * 2 + 1)).r("neck", x=5 + 2 * np.sin(a * 2)).r("chest", z=1.5 * np.sin(a))
            o.gait(p, u, stride, duty, (.0, .5, .5, .0), o.lift * 1.5 * o.H, 75)
            return
        flex = np.sin(a)
        p.m("hips", y=(.045 * np.sin(a + 2.2) + .015) * o.H).r("hips", x=-6 * np.sin(a + .9)).r("spine", x=8 * flex).r("chest", x=7 * np.sin(a - .4)).r("neck", x=16 + 7 * np.sin(a + 2.4)).r("neck2", x=6 * np.sin(a + 2.)).r("head", x=-13 - 7 * np.sin(a + 2.1))
        p.r("ear_l", x=-34).r("ear_r", x=-34).r("tail", x=26 + 12 * np.sin(a)).r("tail2", x=10 * np.sin(a - .8)).r("tail3", x=10 * np.sin(a - 1.5))
        o.gait(p, u, stride, duty, (.50, .38, .0, .12), o.lift * 1.9 * o.H, 85)

    def graze(o, p, t, u):
        a = 2 * np.pi * u
        o.still(p, t, u, .5)
        o.head_down(p, 1 - .06 * (1 + np.sin(a * 2)) / 2)
        p.r("neck", y=9 * np.sin(a)).r("jaw", x=6 * max(0, np.sin(a * 6))).r("head", x=3 * np.sin(a * 6), y=4 * np.sin(a * 2))
        o.stance(p, {"ffoot_l": (0, 0, .10 * o.H), "ffoot_r": (0, 0, -.06 * o.H)})

    def alert(o, p, t, u):
        """Head high, both ears at one place."""
        a = 2 * np.pi * u
        p.r("neck", x=-12).r("neck2", x=-7).r("head", x=17 + .8 * np.sin(a * 2)).m("hips", y=.01 * o.H)
        p.r("ear_l", y=12 + 8 * np.sin(a * 2), x=10).r("ear_r", y=-12 + 6 * np.sin(a * 3), x=10).r("tail", x=8 * max(0, np.sin(a * 4)))
        o.stance(p, {"ffoot_r": (0, 0, .04 * o.H)})

    def rest(o, p, t, u):
        """Down, legs folded under."""
        a = 2 * np.pi * u
        d = o.H * (.70 - o.low) - o.chest[1] * .95
        o.still(p, t, u, .6)
        p.m("hips", y=-d).r("hips", z=4).r("neck", y=10 * np.sin(a * .5) ** 2)
        o.nod(p, o.bow(*o.lying, drop=d / o.H, lean=0.))
        m, b, r = {}, {}, {}
        for f, s in LEGS:
            k = f + "foot_" + s
            q = 1 if s == "l" else -1
            m[k] = (q * .03 * o.H, .02 * o.H, -.30 * o.H if f == "f" else .30 * o.H)
            b[k] = 88 if f == "f" else -70
            r[k] = 80 if f == "f" else -20
        o.stance(p, m, r, b)

    def threaten(o, p, t, u):
        k = float(ramp(t, (0, 0), (.4, 1), (1.6, 1), (2, 0)))
        paw = np.sin(np.clip((t - .5) * 6, 0, 2 * np.pi)) ** 2
        o.head_down(p, .45 * k)
        p.r("ear_l", x=-30 * k).r("ear_r", x=-30 * k).r("jaw", x=12 * k)
        o.stance(p, {"ffoot_r": (0, .13 * o.H * paw, -.12 * o.H * k * np.cos((t - .5) * 6))}, None, {"ffoot_r": 40 * paw})

    def flinch(o, p, t, u):
        k = np.exp(-t * 7) * (1 - np.exp(-t * 60))
        p.m("hips", y=-.05 * o.H * k, z=-.10 * o.H * k).r("chest", y=9 * k, x=-6 * k).r("neck", y=22 * k, x=-14 * k).r("head", x=14 * k).r("ear_l", x=-30 * k).r("ear_r", x=-30 * k)
        o.stance(p)

    def stagger(o, p, t, u):
        k = float(hit(t, (0, 0), (.28, 1, "in"), (.7, .9), (1.35, 0)))
        p.m("hips", y=-.16 * o.H * k, x=.10 * o.H * k).r("hips", z=-9 * k).r("chest", x=12 * k, z=-8 * k).r("neck", x=26 * k, y=-16 * k).r("jaw", x=14 * k)
        o.stance(p, {"ffoot_l": (.10 * o.H * k, 0, .12 * o.H * k), "ffoot_r": (-.04 * o.H * k, 0, -.10 * o.H * k), "hfoot_l": (.10 * o.H * k, 0, 0)})

    def fall(o, p, t, u):
        """The front goes, then it rolls onto its side and is still."""
        a = float(hit(t, (0, 0), (.45, 1, "in"), (1.7, 1)))
        s = float(hit(t, (.25, 0), (.85, 1, "in"), (1.0, .93, "out"), (1.15, 1, "in"), (1.7, 1)))
        w = o.chest[0]
        p.m("root", y=(w * 1.02) * s - .0 * a).r("root", z=-88 * s)
        p.pos[o.rig.at["root"]][0] += o.H * .30 * s
        p.m("hips", y=-.28 * o.H * a * (1 - s) - .0 * s)
        p.r("chest", x=8 * a * (1 - s)).r("neck", x=20 * a - 14 * s, z=-14 * s).r("neck2", z=-8 * s).r("head", z=-10 * s, x=8 * s).r("jaw", x=7 * s)
        if s < .02:
            o.stance(p)
            return
        q = Pose(o.rig)
        q.m("hips", y=-.28 * o.H * a)
        o.stance(q)
        for f, k in LEGS:  # let go of the ground, and hang
            for part, x in (("upper", 14 if f == "f" else -10), ("lower", -34 if f == "f" else 30), ("cannon", 34 if f == "f" else -26), ("foot", 24)):
                i = o.rig.at[f + part + "_" + k]
                p.rot[i] = turn(x=x * s * (1 if k == "l" else .7)) if s > .6 else q.rot[i] @ turn(x=x * s * .6)

    def attacks(o):
        return {}

    # Blows some of them share.
    def bite(o, p, t, u, s=.9, far=.30):
        k = float(hit(t, (0, 0), (.36 * s, -1), (.50 * s, 1.05, "in"), (.62 * s, .9), (s, 0)))
        b, f = max(-k, 0), max(k, 0)
        p.m("hips", z=(-.10 * b + far * .7 * f) * o.H, y=(-.10 * b - .04 * f) * o.H).r("chest", x=6 * b - 4 * f).r("neck", x=-22 * b + 20 * f).r("neck2", x=-16 * b + 12 * f).r("head", x=26 * b - 24 * f).r("jaw", x=(34 * float(ramp(t, (0, 0), (.36 * s, 1), (.50 * s, 1), (.55 * s, 0)))))
        p.r("ear_l", x=-34 * (b + f)).r("ear_r", x=-34 * (b + f)).r("tail", x=-10 * f)
        o.stance(p, {"ffoot_l": (0, .10 * o.H * f * (1 - f) * 4, .30 * o.H * f), "ffoot_r": (0, 0, .12 * o.H * f)})

    def gore(o, p, t, u, s=1.1):
        """Head low, then up through the target."""
        k = float(hit(t, (0, 0), (.45 * s, 1), (.52 * s, 1), (.66 * s, -1, "in"), (.78 * s, -.9), (s, 0)))
        lo, hi = max(k, 0), max(-k, 0)
        o.head_down(p, .72 * lo)
        p.m("hips", z=(-.14 * lo + .24 * hi) * o.H, y=-.07 * o.H * lo).r("chest", x=-8 * hi).r("neck", x=-30 * hi).r("neck2", x=-12 * hi).r("head", x=18 * lo - 18 * hi, z=12 * hi)
        o.stance(p, {"ffoot_l": (0, 0, .24 * o.H * hi), "ffoot_r": (0, 0, .10 * o.H * hi), "hfoot_l": (0, 0, -.06 * o.H)})

    def facts(o):
        return {"walk": o.walk_speed, "run": o.run_speed, "strikes": o.strikes, "size": max(o.H, .1), "lantern": o.lantern, "nose": [float(x) for x in getattr(o, "nose", (0, o.H, o.L / 2))]}
