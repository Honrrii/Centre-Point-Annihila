"""The other four-legged animals. Boar and hare are what they look like; the
rest are Annihila's own: the grazer that carries lamps, the tortoise-gaited
fernback, the rakes that hunt in line, and the thornback that hunts alone.
All names here are working titles until Honri gives them real ones."""
from quad import *  # noqa: F403


def by_bone(spots):
    out = {}
    for at, n, bone in spots:
        out.setdefault(bone, []).append((at, n))
    return out


class Boar(Quad):
    name = "boar"
    H, Hh, L = .82, .74, .72
    wf, wh = .125, .11
    chest, belly, rump = (.185, .27), (.175, .215), (.145, .20)
    neck = ((0, .90, .10), (0, .90, .22), (0, .86, .32))
    neck_r = (.20, .165, .125)
    skull, muzzle, nose_down = .105, (.24, .088, .046), .50
    legs = (.082, .050, .036, .026, .030)
    thigh = .11
    tail = ((-.03, .16), .012)
    walk_speed, run_speed, walk_s, run_s = 1.0, 6.8, .82, .46
    detail = (.014, 9500)
    run_style = "gallop"
    lift = .08
    lying = (.10, 20., -9.)
    hide, bristle = (.25, .18, .14), (.12, .09, .08)

    def shape(o, b):
        n = o.nose
        b.ball("head", tuple(n + o.face * .004), (.046, .046, .020), (np.degrees(o.nose_down) * .6, 0, 0), k=.012)
        b.ball("chest", (0, o.H * .96, .22), (.09, .12, .22), k=.08)

    def paint(o, P, N, on):
        y = P[:, 1] / o.H
        c = mix(o.hide, T(o.hide) * 1.7, sm(-.2, .9, fractal(P * 7, 3)))
        c = mix(c, o.bristle, sm(.2, .9, N[:, 1]) * .7)
        c = mix(c, T((.42, .33, .25)), on("head") * sm(.10, .20, np.linalg.norm(P - o.c, axis=1)) * .6)
        c = mix(c, (.10, .08, .08), sm(.42, .22, y))
        return mix(c, (.36, .22, .20), sm(.050, .038, np.linalg.norm(P - o.nose, axis=1)))

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .62 + up * s * .30 + (s * .70, 0, 0)), .015)
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e, e + T((.07, .13, .00)), .048, .5, (.3, -.1, 1), (.20, .14, .11), (.34, .24, .20))
        m = o.nose - f * .085 - up * .03
        for q in (1, -1):
            b.tube("jaw", [m + (q * .035, -.01, 0), m + (q * .070, .025, .018), m + (q * .072, .085, .0)], [.012, .010, .002], 6, (.86, .80, .66), HORN, 0, knots=0)
            b.rock("head", o.nose + f * .014 + (q * .017, 0, 0), (.009, .012, .005), (0, 0, 0), (.05, .03, .03), FUR, 0, n=1, cuts=0)
        ridge = b.spots(130, lambda P, N: (N[:, 1] > .75) & (P[:, 1] > o.H * .78) & (P[:, 2] > -.35) & (np.abs(P[:, 0]) < .06))
        for bone, places in by_bone(ridge).items():
            b.tuft(bone, [(a - n * .015, n + T((0, .2, -.7))) for a, n in places], .13, .007, o.bristle, (.30, .22, .17), droop=.1, count=4, spread=.3)
        t = o.rig.head[o.rig.at["tail3"]]
        b.tuft("tail3", [(t + (0, -.05, -.02), (0, -1, -.2))], .08, .006, o.bristle, count=6)

    def attacks(o):
        o.strikes = {"gore": dict(time=1.0, start=.52, end=.70, next=.85), "charge": dict(time=1.3, start=.50, end=1.0, next=1.1)}
        return {"gore": (1.0, lambda p, t, u: o.gore(p, t, u, 1.0)), "charge": (1.3, o.charge)}

    def charge(o, p, t, u):
        k = float(ramp(t, (0, 0), (.38, 1), (1.0, 1), (1.3, 0)))
        if .38 < t < 1.1:
            o.run(p, t, ((t - .38) / .40) % 1.)
        else:
            o.stance(p)
        p.r("neck", x=16 * k).r("head", x=14 * k - 30 * float(np.exp(-((t - .95) / .1) ** 2)))


class Hare(Quad):
    name = "hare"
    H, Hh, L = .20, .25, .19
    wf, wh = .032, .045
    chest, belly, rump = (.048, .066), (.056, .066), (.062, .078)
    neck = ((0, 1.02, .020), (0, 1.16, .045), (0, 1.32, .070))
    neck_r = (.046, .040, .034)
    lying = (.38, 22., -9.)
    skull, muzzle, nose_down = .036, (.040, .026, .017), .45
    legs = (.024, .015, .011, .009, .011)
    thigh = .040
    tail = ((-.012, -.03), .016)
    foot = "paw"
    claw = 0.
    toe_tint = (.40, .30, .22)
    walk_speed, run_speed, walk_s, run_s = .7, 7.5, .55, .40
    detail = (.0048, 5500)
    lift = .22
    soft = .022

    def paint(o, P, N, on):
        c = mix((.42, .30, .19), (.62, .48, .32), sm(-.3, .6, fractal(P * 24, 3)))
        c = mix(c, (.24, .17, .12), sm(.4, 1, N[:, 1]) * .5)
        c = mix(c, (.86, .80, .70), np.clip(sm(.0, -.6, N[:, 1]) + on("tail", "tail2", "tail3") * .9, 0, 1))
        return mix(c, (.20, .12, .10), sm(.009, .005, np.linalg.norm(P - o.nose, axis=1)))

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .42 + up * s * .22 + (s * .80, 0, 0)), .0092, (.10, .05, .02))
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e - (.006, .004, 0), e + (.030, .125, -.045), .017, .6, (.5, .1, 1), (.40, .29, .19), (.66, .48, .40))
        t = o.rig.head[o.rig.at["tail2"]]
        b.tuft("tail2", [(t, (0, .5, -1))], .035, .010, (.88, .84, .78), count=9, spread=1.)

    def walk(o, p, t, u):
        """Hops, back feet together."""
        a = 2 * np.pi * u
        hop = max(0, np.sin(a))
        p.m("hips", y=.030 * hop).r("hips", x=-9 * np.sin(a + .7)).r("chest", x=9 * np.sin(a)).r("neck", x=-5 * np.sin(a))
        o.gait(p, u, o.walk_speed * o.walk_s * .5, .5, (.30, .34, .0, .0), .045, 40)

    def run(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=.06 * np.sin(a + 1.4) + .02).r("hips", x=-20 * np.sin(a + .9)).r("spine", x=26 * np.sin(a)).r("chest", x=14 * np.sin(a - .4)).r("neck", x=24).r("head", x=-16)
        p.r("ear_l", x=-52).r("ear_r", x=-52)
        o.gait(p, u, o.run_speed * o.run_s * .16, .20, (.52, .42, .0, .03), .07, 70)

    def crouch(o, p, k=1.):
        """Haunches folded, back round: how a hare spends its day."""
        p.m("hips", y=-.075 * k, z=.02 * k).r("hips", x=-13 * k).r("spine", x=16 * k).r("chest", x=6 * k).r("neck", x=-7 * k)
        o.stance(p, {"hfoot_l": (.012, 0, .085 * k), "hfoot_r": (-.012, 0, .085 * k), "ffoot_l": (-.012, 0, .015 * k), "ffoot_r": (.012, 0, 0)}, None, {"hfoot_l": -62 * k, "hfoot_r": -62 * k})

    def idle(o, p, t, u):
        o.still(p, t, u)
        p.r("head", x=1.6 * np.sin(2 * np.pi * u * 18) * (np.sin(2 * np.pi * u * 2) > 0))
        o.crouch(p)

    def graze(o, p, t, u):
        a = 2 * np.pi * u
        p.r("neck", x=38 + 3 * np.sin(a * 2), y=8 * np.sin(a)).r("neck2", x=14).r("head", x=6 + 3 * np.sin(a * 9)).r("ear_l", x=-20).r("ear_r", x=-24)
        o.crouch(p, .85)

    def rest(o, p, t, u):
        p.m("hips", y=-.012 + .002 * np.sin(4 * np.pi * u)).r("neck", x=6).r("ear_l", x=-62).r("ear_r", x=-62)
        o.crouch(p)

    def alert(o, p, t, u):
        """Upright on its haunches."""
        a = 2 * np.pi * u
        p.m("hips", y=-.085, z=.02).r("hips", x=-58).r("chest", x=8).r("neck", x=26).r("head", x=20 + 2 * np.sin(a * 3))
        p.r("ear_l", y=14 * np.sin(a)).r("ear_r", y=-14 * np.sin(a * 2))
        h = o.home
        o.stance(p, {"ffoot_l": (0, .22, -.07), "ffoot_r": (0, .21, -.07), "hfoot_l": (.01, 0, .05), "hfoot_r": (-.01, 0, .05)}, {"ffoot_l": 60, "ffoot_r": 60}, {"ffoot_l": -30, "ffoot_r": -30, "hfoot_l": -52, "hfoot_r": -52})


class Lampback(Quad):
    """A tall, slow grazer. Fronds along its spine take in the day and give it
    back after dark, and the herd keeps in sight of one another by them."""
    name = "lampback"
    H, Hh, L = 2.35, 1.95, 1.35
    wf, wh = .24, .21
    chest, belly, rump = (.30, .46), (.31, .36), (.25, .36)
    neck = ((0, .90, .22), (0, 1.12, .55), (0, 1.30, .92))
    neck_r = (.24, .145, .115)
    skull, muzzle, nose_down = .125, (.34, .082, .060), .62
    legs = (.15, .085, .062, .044, .055)
    thigh = .185
    tail = ((-.10, .45), .055)
    walk_speed, run_speed, walk_s, run_s = 1.25, 6.2, 2.1, .95
    run_style = "trot"
    detail = (.024, 12000)
    lift = .10
    lying = (.75, 30., -9.)
    lantern = (.42, 1., .78)

    def shape(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.ball("head", tuple(o.nose - f * .07 - up * .01), (.074, .062, .10), (np.degrees(o.nose_down), 0, 0), k=.05)  # broad browsing lip
        b.limb("head", c + up * s * .5, c + up * s * 1.5 - f * s * 1.4, .055, .030, k=.06)   # a crest that sweeps back
        b.limb("neck", (0, o.H * .84, .90), (0, o.H * .98, 1.24), .075, .05, k=.10)            # dewlap

    def paint(o, P, N, on):
        y, z = P[:, 1] / o.H, P[:, 2]
        c = mix((.24, .30, .34), (.40, .45, .44), sm(-.4, .7, fractal(P * 2.6, 3)))
        band = sm(.25, .55, np.sin(z * 11 + noise(P * 2.2) * 1.6 + P[:, 1] * 2)) * sm(.45, .62, y)
        c = mix(c, (.13, .17, .22), band * on("spine", "chest", "hips", "neck", "neck2", "hupper_l", "hupper_r", "fupper_l", "fupper_r") * .8)
        c = mix(c, (.74, .70, .58), sm(.05, -.7, N[:, 1]) * .75)
        c = mix(c, (.10, .11, .13), sm(.34, .16, y))
        return mix(c, (.60, .56, .48), sm(.20, .10, np.linalg.norm(P - o.nose, axis=1)))

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .55 + up * s * .20 + (s * .80, 0, 0)), .027, (.06, .05, .04), lid=(.20, .24, .27))
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e, e + T((.26, -.03, -.10)), .065, .5, (.2, .6, 1), (.24, .29, .32), (.56, .50, .44))
        # Fronds, tallest over the shoulders.
        for i in range(19):
            u = i / 18
            z = .92 - u * 1.80
            bone = "neck" if z > .72 else "chest" if z > .32 else "spine" if z > -.30 else "hips"
            hit_ = o.top(b, z)
            if hit_ is None:
                continue
            L = .22 + .52 * np.sin(np.pi * min(u * 1.15 + .12, 1)) ** 1.2
            for q in (1, -1) if i % 2 else (0,):
                base = T([q * .05, hit_ - .03, z])
                tip = base + T([q * L * .42, L, -L * .42])
                b.leaf(bone, base, tip, L * .15, .3, (0, .4, 1), (.20, .46, .42), (.46, .80, .66), LIGHT, rows=8, glow=.55 + .45 * (i % 3 == 0), curl=-.22, pair=False)
        t = o.rig.head[o.rig.at["tail3"]] + T((0, -.30, -.10))
        b.tuft("tail3", [(t, (0, -1, -.15))], .34, .022, (.16, .20, .24), (.36, .70, .60), count=12, spread=.35)

    def top(o, b, z):
        y = np.linspace(o.H * 1.5, o.H * .5, 500)
        d = b.clay.at(np.c_[y * 0, y, y * 0 + z])
        i = np.argmax(d < 0)
        return y[i] if d[i] < 0 else None


class Fernback(Quad):
    """Knee-high, armoured and in no hurry: soil gathers in the dish of its shell
    and whatever seeds land there come up."""
    name = "fernback"
    H, Hh, L = .44, .42, .50
    wf, wh = .20, .19
    chest, belly, rump = (.19, .13), (.23, .15), (.19, .13)
    neck = ((0, .66, .10), (0, .72, .21), (0, .80, .32))
    neck_r = (.085, .070, .062)
    skull, muzzle, nose_down = .066, (.060, .050, .034), .30
    legs = (.070, .056, .050, .048, .056)
    thigh = .075
    tail = ((-.06, .10), .032)
    foot = "paw"
    claw = .5
    toe_tint = (.24, .22, .16)
    walk_speed, run_speed, walk_s, run_s = .32, .75, 1.9, 1.1
    run_style = "trot"
    detail = (.011, 6500)
    code = SKIN
    fluff = .1
    lift = .10

    def joints(o):
        j = super().joints()
        for f in "fh":  # legs come out sideways, as on anything that carries its house
            for part, x in (("upper", .72), ("lower", 1.0), ("cannon", 1.08), ("foot", 1.10)):
                q = j[f + part]
                j[f + part] = (q[0] * x, q[1], q[2])
        return j

    def paint(o, P, N, on):
        c = mix((.34, .33, .22), (.50, .46, .30), sm(-.3, .6, fractal(P * 9, 3)))
        c = mix(c, (.22, .24, .17), sm(.2, .7, noise(P * 26)) * .6)
        return mix(c, (.62, .56, .40), sm(.1, -.6, N[:, 1]) * .8)

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .55 + up * s * .28 + (s * .72, 0, 0)), .012, (.20, .12, .03), lid=(.30, .28, .20))
        # The shell: plates in rings round a dish of earth.
        R = b.R
        b.rock("spine", (0, .42, 0), (.27, .13, .36), (0, 0, 0), (.36, .30, .20), HORN, 0, n=3, cuts=3, rough=.05)
        for ring, (n, r, y, h) in enumerate(((11, .98, .385, .085), (9, .80, .465, .085), (6, .52, .525, .07))):
            for i in range(n):
                q = (i + .5 * (ring % 2)) * 2 * np.pi / n
                at = T([np.sin(q) * .27 * r, y, np.cos(q) * .36 * r])
                w = 2 * np.pi * .30 * r / n * .56
                b.rock("spine", at, (w, h * .85, w * .95), (np.cos(q) * 34 * r, np.degrees(q) * 0, -np.sin(q) * 34 * r), T((.40, .34, .22)) * R.uniform(.75, 1.25), HORN, 0, n=2, cuts=7, rough=.04)
        b.rock("spine", (0, .545, 0), (.15, .035, .20), (0, 0, 0), (.16, .11, .07), FUR, .2, n=2, cuts=2)
        places = [(T([R.normal() * .07, .565, R.normal() * .10]), (R.normal() * .3, 1, R.normal() * .3)) for _ in range(20)]
        b.tuft("spine", places, .17, .016, (.18, .28, .10), (.42, .52, .20), droop=1.3, count=6, spread=1.2)
        for i in range(5):
            at = T([R.normal() * .06, .57, R.normal() * .09])
            b.tube("spine", [at, at + (0, .06, 0), at + (.01, .10, 0)], [.006, .005, .004], 5, (.70, .66, .52), HORN, 0, knots=0)
            b.lathe("spine", at + (.01, .095, 0), [(.030, 0), (.026, .012), (0, .026)], 9, tint=(.62, .30, .18), code=SKIN, moss=.2)

    def alert(o, p, t, u):
        """Draws in, and waits for the world to be sensible again."""
        s = .015 * np.sin(2 * np.pi * u)
        p.m("hips", y=-.11).m("neck", z=-.09 + s).r("neck", x=8).r("head", x=6)
        o.stance(p, {f + "foot_" + k: ((-.05 if k == "l" else .05), 0, 0) for f, k in LEGS})

    def rest(o, p, t, u):
        o.still(p, t, u, .4)
        p.m("hips", y=-.125).r("neck", x=14)
        o.stance(p, {f + "foot_" + k: ((.03 if k == "l" else -.03), 0, .03 if f == "f" else -.03) for f, k in LEGS})


class Rake(Quad):
    """Hunts in lines of three or four. High shoulders, a long low neck, a jaw
    that opens too far, and quills down the back that lie flat until they mean it."""
    name = "rake"
    H, Hh, L = .92, .74, .78
    wf, wh = .105, .095
    chest, belly, rump = (.125, .20), (.098, .125), (.10, .145)
    neck = ((0, .88, .12), (0, .93, .32), (0, .98, .52))
    neck_r = (.115, .078, .066)
    skull, muzzle, nose_down = .078, (.215, .050, .030), .22
    legs = (.066, .040, .029, .022, .040)
    thigh = .088
    tail = ((-.16, .16), .026)
    foot = "paw"
    claw = .9
    toe_tint = (.14, .12, .12)
    walk_speed, run_speed, walk_s, run_s = 1.35, 7.2, .86, .46
    detail = (.0125, 9500)
    grazes = False
    lying = (.10, 12., -9.)
    lantern = (1., .72, .25)

    def shape(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.both("head", tuple(c + f * s * .60 + up * s * .42 + (s * .40, 0, 0)), (.030, .018, .05), k=.03, rot=(20, 0, 0))
        b.limb("chest", (0, o.H * .84, .20), (0, o.H * .96, .36), .07, .05, k=.08)

    def paint(o, P, N, on):
        y, z = P[:, 1] / o.H, P[:, 2]
        c = mix((.38, .35, .31), (.54, .50, .43), sm(-.4, .6, fractal(P * 6, 3)))
        stripe = sm(.35, .75, np.sin(z * 21 + noise(P * 5) * 2.2)) * sm(.50, .72, y) * on("spine", "hips", "chest", "hupper_l", "hupper_r")
        c = mix(c, (.13, .11, .12), stripe * .85)
        c = mix(c, (.12, .10, .11), sm(.44, .25, y) * .9)
        c = mix(c, (.76, .70, .60), sm(0, -.7, N[:, 1]) * sm(.35, .5, y) * .7)
        face = on("head", "jaw")
        c = mix(c, (.10, .08, .09), face * sm(-.02, .05, (P - o.c) @ o.face) * .85)
        return mix(c, (.80, .74, .62), face * sm(.02, .0, np.abs(P[:, 0])) * sm(.0, .5, N @ o.up) * .8)

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .74 + up * s * .20 + (s * .62, 0, 0)), .0135, (.90, .62, .12), lid=(.08, .06, .07), slit=.35, shine=.5)
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e, e + T((.055, .10, -.085)), .034, .5, (.3, .1, 1), (.20, .17, .17), (.46, .36, .32))
        for q in (1, -1):
            for i in range(5):
                a = c + f * (s * .55 + .055 + i * .034) - up * (s * .36 + .010) + (q * (.040 - i * .0035), 0, 0)
                b.tube("head", [a, a - up * (.030 if i != 3 else .050) + f * .004], [.0062, .0012], 5, (.86, .80, .68), HORN, 0, knots=0)
                b.tube("jaw", [a - up * .040 + f * .014, a - up * .012 + f * .016], [.0055, .0012], 5, (.86, .80, .68), HORN, 0, knots=0)
        line = b.spots(120, lambda P, N: (N[:, 1] > .72) & (np.abs(P[:, 0]) < .045) & (P[:, 2] > -.40) & (P[:, 2] < .74) & (P[:, 1] > .60))
        for bone, places in by_bone(line).items():
            b.tuft(bone, [(a - n * .012, n * .55 + T((0, .1, -1))) for a, n in places], .19, .0065, (.10, .08, .09), (.78, .70, .56), droop=-.1, count=2, spread=.22, code=HORN, fluff=0)
        t = o.rig.head[o.rig.at["tail3"]] + T((0, -.07, -.10))
        b.tuft("tail3", [(t, (0, -.7, -1))], .16, .009, (.12, .10, .10), (.70, .62, .50), count=12, spread=.4)

    def attacks(o):
        o.strikes = {"bite": dict(time=.90, start=.38, end=.52, next=.75), "leap": dict(time=1.25, start=.50, end=.82, next=1.1)}
        return {"bite": (.90, lambda p, t, u: o.bite(p, t, u, .90, .40)), "leap": (1.25, o.leap)}

    def leap(o, p, t, u):
        """Gathers, and arrives with its front feet first."""
        g = float(ramp(t, (0, 0), (.34, 1), (.48, 0)))
        a = float(np.clip((t - .42) / .42, 0, 1))
        up = np.sin(np.pi * a)
        h = o.H
        p.m("hips", y=(-.20 * g + .42 * up) * h, z=-.12 * g * h).r("hips", x=6 * g - 26 * np.cos(np.pi * a) * (0 < a < 1)).r("neck", x=-14 * up).r("jaw", x=34 * up).r("head", x=8 * up)
        r = .30 * up
        o.stance(p, {"ffoot_l": (0, .62 * up * h, .34 * up * h), "ffoot_r": (0, .55 * up * h, .42 * up * h), "hfoot_l": (0, .34 * up * h, -.30 * up * h), "hfoot_r": (0, .30 * up * h, -.36 * up * h)}, None, {"ffoot_l": -34 * up, "ffoot_r": -34 * up, "hfoot_l": 40 * up, "hfoot_r": 40 * up})

    def threaten(o, p, t, u):
        k = float(ramp(t, (0, 0), (.35, 1), (1.6, 1), (2, 0)))
        p.m("hips", y=-.09 * o.H * k).r("neck", x=10 * k + np.sin(t * 38) * k).r("head", x=-6 * k).r("jaw", x=26 * k).r("ear_l", x=-40 * k).r("ear_r", x=-40 * k).r("tail", x=-30 * k)
        o.stance(p, {"ffoot_l": (.03, 0, .08), "ffoot_r": (-.03, 0, .02)})


class Thornback(Quad):
    """One to a valley. As heavy as a cart, bark-hided, with a hedge of thorn over
    the shoulders in which small birds nest quite safely."""
    name = "thornback"
    H, Hh, L = 1.62, 1.28, 1.28
    wf, wh = .30, .25
    chest, belly, rump = (.36, .47), (.35, .38), (.28, .34)
    neck = ((0, .82, .18), (0, .80, .40), (0, .76, .60))
    neck_r = (.31, .235, .185)
    skull, muzzle, nose_down = .165, (.27, .125, .080), .38
    legs = (.185, .135, .105, .082, .125)
    thigh = .215
    tail = ((-.10, .18), .06)
    foot = "paw"
    claw = 1.0
    toe_tint = (.16, .13, .11)
    walk_speed, run_speed, walk_s, run_s = 1.15, 6.0, 1.45, .74
    detail = (.022, 12500)
    grazes = False
    low = .04
    lying = (.09, 18., -9.)
    lift = .09
    hide = (.27, .20, .15)

    def shape(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.ball("chest", (0, o.H * .93, .30), (.30, .22, .36), k=.16)
        b.both("head", tuple(c + f * s * .7 + up * s * .52 + (s * .42, 0, 0)), (.060, .036, .085), k=.05, rot=(24, 0, 0))
        b.both("jaw", tuple(c + f * s * .9 - up * s * .75 + (s * .34, 0, 0)), (.06, .05, .11), k=.05, rot=(20, 0, 0))

    def paint(o, P, N, on):
        y = P[:, 1] / o.H
        c = mix(o.hide, T(o.hide) * 1.65, sm(-.4, .7, fractal(P * 3.6, 3)))
        c = mix(c, (.13, .16, .09), sm(.15, .5, fractal(P * 2.2 + 9, 3)) * sm(.1, .8, N[:, 1]) * .75)
        c = mix(c, (.12, .09, .08), sm(.42, .18, y) * .85)
        c = mix(c, (.46, .36, .27), on("head", "jaw") * sm(.0, .25, (P - o.c) @ o.face) * .7)
        return mix(c, (.07, .05, .05), sm(.085, .060, np.linalg.norm(P - o.nose, axis=1)))

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .95 + up * s * .30 + (s * .58, 0, 0)), .021, (.52, .28, .06), lid=(.12, .09, .07), slit=.4)
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e, e + T((.10, .10, -.02)), .075, .6, (.3, .0, 1), T(o.hide) * .8, (.42, .30, .24), point=3)
        for q in (1, -1):
            a = c + f * (s * .6 + .24) - up * s * .62 + (q * .085, 0, 0)
            b.tube("jaw", [a, a + up * .10 + f * .05 + (q * .045, 0, 0), a + up * .22 + f * .03 + (q * .050, 0, 0)], [.026, .021, .004], 8, (.80, .72, .56), HORN, 0, knots=.04)
            for i in range(3):
                w = c + f * (s * .6 + .10 + i * .065) - up * (s * .38) + (q * .075, 0, 0)
                b.tube("head", [w, w - up * .05], [.012, .002], 5, (.80, .72, .56), HORN, 0, knots=0)
        R = b.R
        back = b.spots(105, lambda P, N: (N[:, 1] > .35) & (P[:, 1] > o.H * .72) & (P[:, 2] > -.45) & (P[:, 2] < .86))
        for at, n, bone in back:
            L = R.uniform(.16, .46) * (1.15 - abs(at[2] - .30) * .7)
            d = unit(n + T((0, .35, -.75)) + R.normal(size=3) * .22)
            m = at + d * L * .55 + T((0, .02, 0))
            b.tube(bone, [at - n * .05, m, m + d * L * .5 + T((0, -.02, -.06))], [.024 * (L + .55), .016 * (L + .55), .002], 5, (.24, .17, .11), HORN, 0, knots=.12)
        shag = b.spots(120, lambda P, N: (P[:, 1] > o.H * .40) & (P[:, 1] < o.H * .85) & (N[:, 1] < .5) & (P[:, 2] > -.7))
        for bone, places in by_bone(shag).items():
            if bone[:5] in ("chest", "spine", "neck", "neck2", "hips", "fuppe", "huppe"):
                b.tuft(bone, [(a - n * .02, n * .5 + T((0, -1, -.35))) for a, n in places], .19, .016, T(o.hide) * .75, T(o.hide) * 1.6, count=3, spread=.35)
        mossy = b.spots(30, lambda P, N: (N[:, 1] > .7) & (P[:, 1] > o.H * .85))
        for bone, places in by_bone(mossy).items():
            b.tuft(bone, places, .13, .014, (.20, .27, .10), (.40, .46, .18), count=5, droop=.8, spread=.9)

    def attacks(o):
        o.strikes = {"maul": dict(time=1.5, start=.68, end=.92, next=1.25), "bite": dict(time=1.15, start=.46, end=.64, next=.95), "slam": dict(time=2.1, start=1.18, end=1.32, next=1.8), "charge": dict(time=1.7, start=.68, end=1.35, next=1.5)}
        return {"maul": (1.5, o.maul), "bite": (1.15, lambda p, t, u: o.bite(p, t, u, 1.15, .22)), "slam": (2.1, o.slam), "charge": (1.7, o.charge)}

    def maul(o, p, t, u):
        """A forepaw, from out wide."""
        k = float(hit(t, (0, 0), (.55, -1), (.66, -1.02), (.90, 1, "in"), (1.05, .95), (1.5, 0)))
        w = float(ease(min(t / .35, (1.5 - t) / .4, 1)))
        h = o.H
        p.m("hips", y=-.04 * h * w).r("hips", x=-9 * w).r("chest", y=-15 * k, z=7 * w).r("neck", y=12 * k, x=-6 * w).r("jaw", x=20 * w)
        o.stance(p, {"ffoot_l": ((-.26 * k + .20 * w * (k < 0)) * h, .58 * h * w * (1 - .45 * max(k, 0)), (.24 + .18 * max(k, 0)) * h * w), "ffoot_r": (0, 0, .06 * h * w)}, None, {"ffoot_l": -58 * w})

    def slam(o, p, t, u):
        r = float(hit(t, (0, 0), (.85, 1), (1.05, 1.02), (1.22, 0, "in"), (2.1, 0)))
        h = o.H
        p.m("hips", y=(-.05 * r - .05 * float(np.exp(-((t - 1.3) / .12) ** 2))) * h).r("hips", x=-52 * r).r("neck", x=20 * r).r("head", x=14 * r).r("jaw", x=26 * r)
        o.stance(p, {"ffoot_l": (.05 * h * r, .96 * h * r, .12 * h * r), "ffoot_r": (-.05 * h * r, .90 * h * r, .16 * h * r), "hfoot_l": (.04 * h * r, 0, .22 * h * r), "hfoot_r": (-.04 * h * r, 0, .18 * h * r)}, None, {"ffoot_l": -20 * r, "ffoot_r": -20 * r})

    def charge(o, p, t, u):
        k = float(ramp(t, (0, 0), (.5, 1), (1.35, 1), (1.7, 0)))
        if .5 < t < 1.4:
            o.run(p, t, ((t - .5) / .6) % 1.)
        else:
            o.stance(p)
        p.r("neck", x=10 * k).r("head", x=12 * k - 20 * float(np.exp(-((t - 1.25) / .1) ** 2)))


class Hedgehog(Quad):
    name = "hedgehog"
    H, Hh, L = .10, .10, .115
    wf, wh = .035, .035
    chest, belly, rump = (.052, .050), (.062, .058), (.054, .052)
    neck = ((0, .70, .010), (0, .68, .030), (0, .66, .048))
    neck_r = (.042, .036, .028)
    skull, muzzle, nose_down = .025, (.030, .015, .006), .15
    legs = (.014, .011, .009, .008, .010)
    thigh = .016
    tail = ((-.004, .01), .005)
    foot = "paw"
    claw = .5
    toe_tint = (.30, .22, .18)
    walk_speed, run_speed, walk_s, run_s = .22, .9, .55, .28
    run_style = "trot"
    detail = (.0040, 3200)
    lift = .18
    soft = .016
    lying = (.15, 20., -9.)

    def paint(o, P, N, on):
        c = mix((.30, .22, .16), (.46, .36, .27), sm(-.3, .6, fractal(P * 40, 3)))
        c = mix(c, (.62, .52, .40), on("head", "jaw") * .7)
        return mix(c, (.05, .04, .04), sm(.010, .007, np.linalg.norm(P - o.nose, axis=1)))

    def extra(o, b):
        c, s = o.c, o.skull
        b.eye(tuple(c + o.face * s * .7 + o.up * s * .35 + (s * .62, 0, 0)), .0042)
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e - (0, .006, 0), e + (.010, .012, 0), .008, .5, (.2, 0, 1), (.36, .27, .21))
        spines = b.spots(330, lambda P, N: (N[:, 1] > -.15) & (P[:, 1] > .052) & (P[:, 2] < .078))
        for bone, places in by_bone(spines).items():
            b.tuft(bone, [(a, n + T((0, .1, -.55))) for a, n in places], .030, .0014, (.20, .14, .10), (.80, .70, .54), droop=0., count=3, spread=.5, code=HORN, fluff=0)

    def alert(o, p, t, u):
        """A ball, more or less."""
        p.m("hips", y=-.030, z=.030).r("chest", x=34).r("neck", x=52).r("head", x=40)
        o.stance(p, {"ffoot_l": (0, 0, -.05), "ffoot_r": (0, 0, -.05), "hfoot_l": (0, 0, .03), "hfoot_r": (0, 0, .03)})
