"""Four-legged animals of the lands beyond Bellhaven, and Bellhaven's own
Campanella. Campanella, Korrum, Pip's kind and Rhoswen are from the project's
field guide, drawn here to our own designs; the other names are working titles."""
from beasts import by_bone
from deer import Stag
from quad import *  # noqa: F403

FIRE = (1., .42, .10)


class CliffGoat(Quad):
    """Stands where nothing should. Lyre horns, a beard, and knees of leather."""
    name = "cliff_goat"
    H, Hh, L = .78, .80, .58
    wf, wh = .085, .085
    chest, belly, rump = (.125, .20), (.145, .185), (.115, .165)
    neck = ((0, .92, .08), (0, 1.10, .19), (0, 1.27, .26))
    neck_r = (.105, .078, .064)
    skull, muzzle, nose_down = .070, (.145, .046, .030), .55
    legs = (.066, .040, .030, .023, .030)
    thigh = .085
    tail = ((-.02, -.07), .020)
    walk_speed, run_speed, walk_s, run_s = .95, 6.2, .80, .44
    detail = (.0115, 8500)
    lift = .13

    def paint(o, P, N, on):
        y, z = P[:, 1] / o.H, P[:, 2]
        c = mix((.80, .74, .64), (.93, .88, .80), sm(-.4, .6, fractal(P * 7, 3)))
        saddle = sm(-.02, .06, z + .06 + .05 * noise(P * 6)) * (1 - on("neck2", "head", "jaw")) * sm(.42, .52, y)
        c = mix(c, (.34, .22, .15), saddle * .92)
        c = mix(c, (.20, .14, .11), sm(.42, .22, y) * .85)
        face = on("head", "jaw")
        c = mix(c, (.36, .24, .17), face * sm(.018, .034, np.abs(P[:, 0])) * .8)
        return mix(c, (.25, .16, .14), face * sm(.045, .025, np.linalg.norm(P - o.nose, axis=1)))

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .55 + up * s * .30 + (s * .74, 0, 0)), .0145, (.78, .56, .18), lid=(.3, .2, .15), slit=.3)
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e, e + T((.13, -.01, -.01)), .030, .5, (.1, -.2, 1), (.36, .24, .17), (.74, .58, .50))
        base = c - f * s * .1 + up * s * .82
        for q in (1, -1):
            x = T([q, 1, 1])
            pts = [base + T(v) * x for v in ((.030, 0, 0), (.055, .13, -.07), (.13, .25, -.13), (.20, .34, -.12), (.21, .44, -.06), (.17, .50, -.02))]
            b.tube("head", pts, [.027, .025, .021, .016, .010, .003], 8, (.40, .34, .28), HORN, 0, knots=.16)
        b.tuft("jaw", [(o.nose - f * .07 - up * .055, (0, -1, -.15))], .17, .008, (.72, .66, .56), (.92, .88, .80), count=16, spread=.35)
        for bone, places in by_bone(b.spots(150, lambda P, N: (N[:, 1] < .1) & (P[:, 1] > o.H * .46) & (P[:, 1] < o.H * .64) & (np.abs(P[:, 2]) < .34))).items():
            b.tuft(bone, [(a - n * .012, n * .3 + T((0, -1, -.1))) for a, n in places], .11, .010, (.44, .32, .22), (.86, .80, .70), count=3, spread=.3)

    def threaten(o, p, t, u):
        """Up on its hind legs, considering a debt."""
        k = float(ramp(t, (0, 0), (.6, 1), (1.3, 1), (1.7, 0), (2, 0)))
        p.m("hips", y=-.10 * o.H * k, z=-.10 * k).r("hips", x=-46 * k).r("neck", x=30 * k).r("head", x=34 * k)
        o.stance(p, {"ffoot_l": (0, .78 * o.H * k, .02 * k), "ffoot_r": (0, .72 * o.H * k, -.05 * k)}, None, {"ffoot_l": 60 * k, "ffoot_r": 70 * k})


class CrownElk(Stag):
    """The forest's tallest grazer. Its antlers are taken for branches by birds,
    lichen, and, once a year, by itself."""
    name = "crown_elk"
    H, Hh, L = 1.92, 1.80, 1.45
    wf, wh = .20, .185
    chest, belly, rump = (.30, .48), (.31, .37), (.26, .35)
    neck = ((0, .92, .20), (0, 1.08, .46), (0, 1.27, .64))
    neck_r = (.30, .215, .155)
    skull, muzzle, nose_down = .145, (.33, .098, .070), .46
    legs = (.145, .083, .058, .040, .050)
    thigh = .195
    tail = ((-.05, .20), .04)
    walk_speed, run_speed, walk_s, run_s = 1.45, 8.6, 1.55, .78
    detail = (.024, 11500)
    lift = .085
    red, dark = (.40, .35, .27), (.17, .14, .11)

    def paint(o, P, N, on):
        c = super().paint(P, N, on)
        c = mix(c, (.62, .60, .50), on("neck", "neck2") * sm(.0, .6, N[:, 1]) * .5)
        moss = sm(.15, .5, fractal(P * 4.5, 3)) * sm(.55, .95, N[:, 1]) * on("chest", "spine", "neck")
        return mix(c, (.30, .38, .16), moss * .85)

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .62 + up * s * .18 + (s * .78, 0, 0)), s * .21, lid=(.24, .20, .15))
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e, e + T((.24, .13, -.05)), .075, .55, (.25, -.1, 1), T(o.red) * .8, (.70, .60, .50))
        # Palms, like open hands, each finger a branch.
        base = c - f * s * .1 + up * s * .80
        wood, lichen = (.44, .36, .26), (.62, .68, .46)
        for q in (1, -1):
            x = T([q, 1, 1])
            w = lambda *v: base + T(v, float) * x  # noqa: E731
            b.tube("head", [w(.06, 0, 0), w(.24, .16, -.05), w(.46, .30, -.10), w(.70, .50, -.10), w(.86, .78, -.02)], [.050, .048, .060, .066, .050], 8, wood, HORN, 0, knots=.14)
            b.tube("head", [w(.46, .30, -.10), w(.72, .36, -.22), w(1.00, .52, -.30), w(1.18, .80, -.26)], [.045, .056, .046, .010], 7, wood, HORN, 0, knots=.14)
            for a, m, e_ in (((.28, .18, -.05), (.34, .26, .20), (.30, .44, .36)), ((.50, .34, -.10), (.56, .50, .10), (.52, .72, .16)), ((.70, .52, -.10), (.66, .78, .02), (.56, 1.02, .02)), ((.86, .78, -.02), (.88, 1.00, .06), (.80, 1.20, .08)), ((.86, .70, -.04), (1.02, .92, .06), (1.04, 1.14, .10)), ((1.00, .54, -.28), (1.20, .60, -.24), (1.36, .78, -.16)), ((.74, .38, -.22), (.80, .42, -.44), (.86, .60, -.58))):
                b.tube("head", [w(*a), w(*m), w(*e_)], [.034, .024, .004], 6, T(wood) * 1.12, HORN, 0, knots=.12)
            hang = [(w(.35 + .11 * i, .22 + .085 * i, -.08), (0, -1, 0)) for i in range(5)] + [(w(.95, .50, -.29), (0, -1, 0)), (w(1.2, .62, -.23), (0, -1, 0))]
            b.tuft("head", hang, .30, .012, lichen, (.78, .82, .60), count=5, spread=.25, droop=.1)
            for i in range(5):
                b.leaf("head", w(.5 + .12 * i, .38 + .11 * i, -.02), w(.52 + .12 * i, .50 + .11 * i, .07), .030, .3, (0, .2, 1), (.30, .42, .16), pair=False)
        ruff = b.spots(170, lambda P, N: (P[:, 2] > o.L * .5 + .02) & (P[:, 1] > o.H * .62) & (P[:, 1] < o.H * 1.20) & (N[:, 1] < .25))
        for bone, places in by_bone(ruff).items():
            if bone in ("neck", "neck2", "chest"):
                b.tuft(bone, [(at - n * .03, n * .5 + T((0, -1, -.1))) for at, n in places], .30, .026, o.dark, (.46, .42, .33), count=3, spread=.35)
        t = o.rig.head[o.rig.at["tail2"]]
        b.tuft("tail2", [(t, (0, -1, -.4))], .20, .024, (.70, .64, .52), count=9)


class Rhoswen(Quad):
    """Wolf-sized, and nobody's wolf: roses root in her coat and flower when they
    like. Seen at the edge of clearings, seldom twice in one year."""
    name = "rhoswen"
    H, Hh, L = .96, .90, .80
    wf, wh = .10, .095
    chest, belly, rump = (.145, .225), (.125, .165), (.115, .165)
    neck = ((0, .92, .11), (0, 1.05, .27), (0, 1.17, .41))
    neck_r = (.155, .125, .092)
    skull, muzzle, nose_down = .098, (.175, .064, .044), .24
    legs = (.066, .041, .031, .024, .038)
    thigh = .092
    tail = ((-.20, .30), .052)
    foot, claw, toe_tint = "paw", .35, (.70, .64, .58)
    walk_speed, run_speed, walk_s, run_s = 1.2, 7.6, .92, .50
    detail = (.0125, 9500)
    lying = (.24, 12., -9.)
    grazes = False
    lantern = (1., .62, .66)

    def shape(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.both("head", tuple(c - up * s * .25 - f * s * .1 + (s * .75, 0, 0)), s * .55, k=.03)  # full cheeks

    def paint(o, P, N, on):
        y = P[:, 1] / o.H
        c = mix((.70, .66, .60), (.90, .87, .82), sm(-.4, .6, fractal(P * 5, 3)))
        c = mix(c, (.46, .50, .36), sm(.35, .9, N[:, 1]) * sm(.7, .9, y) * (1 - on("head", "jaw")) * .75)
        c = mix(c, (.95, .92, .87), sm(.1, -.6, N[:, 1]) * .7)
        c = mix(c, (.50, .40, .36), sm(.35, .12, y) * .6)
        return mix(c, (.42, .20, .22), on("head", "jaw") * sm(.036, .022, np.linalg.norm(P - o.nose, axis=1)))

    def rose(o, b, bone, at, n, r):
        n = unit(n)
        x = unit(np.cross(n, (.3, .1, 1)))
        y = np.cross(n, x)
        deep, light = [((.52, .08, .16), (.86, .34, .40)), ((.80, .42, .46), (.98, .78, .76)), ((.88, .80, .70), (1., .96, .90))][int(b.R.integers(3))]
        for ring, (k, lean, big) in enumerate(((5, .95, 1.), (4, .55, .78), (3, .2, .55))):
            for i in range(k):
                a = i * 2 * np.pi / k + ring * .6
                d = unit((x * np.cos(a) + y * np.sin(a)) * lean + n * (1.05 - lean * .6))
                b.leaf(bone, at + n * r * .1 * ring, at + d * r * big, r * .52 * big, .5, n, mix(deep, light, ring * .3 + .1), light, code=PLUME, rows=3, pair=False)

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .76 + up * s * .20 + (s * .62, 0, 0)), .0185, (.16, .30, .12), lid=(.40, .33, .30))
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e, e + T((.050, .098, -.02)), .046, .5, (.2, 0, 1), (.72, .66, .60), (.90, .72, .68))
        coat = b.spots(260, lambda P, N: (P[:, 1] > o.H * .60) & (P[:, 2] < o.L * .5 + .46) & (N[:, 1] > -.5)) + b.spots(170, lambda P, N: (P[:, 1] > o.H * .78) & (P[:, 2] > o.L * .5 - .06) & (P[:, 2] < o.L * .5 + .30))
        for bone, places in by_bone(coat).items():
            if bone not in ("head", "jaw"):
                b.tuft(bone, [(a - n * .015, n * .5 + T((0, -.3, -.9))) for a, n in places], .12, .013, (.72, .68, .62), (.95, .92, .87), count=3, spread=.3)
        # Briar first, laid along the back and round the ruff; then what it carries.
        for i in range(5):
            x = (i - 2) * .055
            pts = [T((x + .03 * np.sin(k * 1.3 + i), 0, z)) for k, z in enumerate((.36, .16, -.06, -.28, -.46))]
            for a_, b_ in zip(pts, pts[1:]):
                bone = "chest" if a_[2] > .12 else "spine" if a_[2] > -.2 else "hips"
                y0 = o.H * (.930 - .5 * abs(x))
                b.tube(bone, [a_ + (0, y0, 0), (a_ + b_) / 2 + (0, y0 + .022, 0), b_ + (0, y0, 0)], [.009, .008, .007], 5, (.30, .26, .16), HORN, 0, knots=0)
        beds = b.spots(46, lambda P, N: (N[:, 1] > .25) & (P[:, 1] > o.H * .80) & (P[:, 2] < o.L * .5 + .20) & (P[:, 2] > -.62))
        for i, (a, n, bone) in enumerate(beds):
            if bone in ("head", "jaw"):
                continue
            if i % 2:
                o.rose(b, bone, a + n * .02, n, b.R.uniform(.045, .078))
            else:
                for q in range(3):
                    d = unit(n + b.R.normal(size=3) * .8)
                    b.leaf(bone, a, a + d * .085, .026, .3, n, (.17, .30, .12), (.36, .48, .22), code=PLUME, rows=3, pair=False)
        t2, t3 = o.rig.head[o.rig.at["tail2"]], o.rig.head[o.rig.at["tail3"]]
        b.tuft("tail2", [(t2 * (1 - u) + t3 * u, (0, -.7, -1)) for u in (0, .3, .6, .9)], .20, .018, (.74, .70, .64), (.96, .93, .88), count=9, spread=.6)
        b.tuft("tail3", [(t3, (0, -.7, -1)), (t3 + (0, -.08, -.07), (0, -.7, -1))], .22, .018, (.78, .74, .68), (.97, .94, .90), count=11, spread=.5)
        for i in range(3):
            o.rose(b, "tail2" if i < 2 else "tail3", t2 * (1 - i * .4) + t3 * i * .4 + (0, .04, -.02), (0, 1, -.3), .055)


class Campanella(Quad):
    """As tall as a belfry, and carrying one. Each herd bears the bells of places
    nobody lives in now; the matriarch wears the largest. They walk slowly so as
    not to ring them, and stop at dusk, and then they do."""
    name = "campanella"
    H, Hh, L = 4.3, 3.7, 3.0
    wf, wh = .62, .54
    chest, belly, rump = (.86, 1.20), (.90, 1.02), (.72, .92)
    neck = ((0, .84, .50), (0, .84, 1.15), (0, .80, 1.75))
    neck_r = (.78, .62, .48)
    skull, muzzle, nose_down = .40, (.62, .30, .21), .85
    legs = (.40, .28, .225, .19, .26)
    thigh = .50
    tail = ((-.10, 1.1), .09)
    walk_speed, run_speed, walk_s, run_s = 1.15, 3.6, 2.9, 1.35
    run_style = "trot"
    detail = (.055, 13000)
    lift = .065
    fluff = 1.
    lying = (.16, 40., -6.)
    lantern = (1., .78, .42)
    big, bells = 1., 1

    def paint(o, P, N, on):
        y = P[:, 1] / o.H
        c = mix((.40, .29, .20), (.62, .48, .33), sm(-.4, .6, fractal(P * 1.4, 3)))
        c = mix(c, (.24, .17, .13), sm(.50, .30, y) * .8)
        c = mix(c, (.72, .62, .46), sm(.5, 1., N[:, 1]) * sm(.8, .98, y) * .6)
        moss = sm(.1, .5, fractal(P * 1.1 + 7, 3)) * sm(.5, .9, N[:, 1]) * on("spine", "hips", "chest")
        c = mix(c, (.34, .40, .18), moss * .8)
        face = on("head", "jaw")
        c = mix(c, (.78, .70, .56), face * sm(.22, .06, np.abs(P[:, 0])) * .8)
        return mix(c, (.22, .15, .13), face * sm(.30, .20, np.linalg.norm(P - o.nose, axis=1)))

    def bell(o, b, bone, at, r, tint=(.62, .46, .24)):
        at = T(at, float)
        b.lathe(bone, at - (0, r * 1.75, 0), [(r, 0), (r * 1.06, .06 * r), (r * .84, .42 * r), (r * .62, 1.0 * r), (r * .52, 1.42 * r), (r * .30, 1.66 * r), (0, 1.72 * r)], 16, (0, 0, 0), tint, HORN, 0, crease=60)
        b.lathe(bone, at - (0, r * 1.75, 0), [(r * .92, .02 * r), (r * .74, .42 * r), (r * .5, 1.0 * r), (0, 1.3 * r)][::-1], 12, (0, 0, 0), T(tint) * .35, HORN, 0, crease=60)
        b.rock(bone, at - (0, r * 1.72, 0), (r * .19, r * .24, r * .19), (0, 0, 0), (.22, .18, .15), HORN, 0, n=1, cuts=0)
        b.tube(bone, [at - (0, r * 1.7, 0), at - (0, r * .9, 0)], [r * .05, r * .05], 4, (.22, .18, .15), HORN, 0, knots=0)
        b.tube(bone, [at - (0, r * .08, 0), at + (0, r * .32, 0)], [r * .12, r * .10], 5, (.40, .30, .20), HORN, 0, knots=0)
        for k in (.18, .95):
            b.lathe(bone, at - (0, r * 1.75, 0), [(r * (1.0 - .42 * k), k * r - .03 * r), (r * (1.07 - .42 * k), k * r), (r * (1.0 - .42 * k), k * r + .04 * r)], 16, (0, 0, 0), T(tint) * 1.3, HORN, 0)

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .50 + up * s * .20 + (s * .82, 0, 0)), .062, (.20, .11, .05), lid=(.42, .31, .22))
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e + (.08, -.14, 0), e + T((.50, -.42, -.06)), .16, .5, (.2, -.2, 1), (.38, .28, .20), (.62, .46, .36))
        horn, wood, slate = (.66, .58, .44), (.46, .35, .24), (.36, .36, .42)
        # Horns like a yoke: out, along, and up at the ends. Bells hang where a pail would.
        base = c + up * s * .55
        for q in (1, -1):
            x = T([q, 1, 1])
            w = lambda *v: base + T(v, float) * x  # noqa: E731
            pts = [w(.18, 0, 0), w(.62, .16, -.10), w(1.15, .10, -.02), w(1.62, .22, .14), w(1.86, .62, .22), w(1.80, .98, .18)]
            b.tube("head", pts, [.19, .175, .15, .12, .075, .015], 10, horn, HORN, 0, knots=.09)
            for i, (u, r) in enumerate(((.80, .21), (1.22, .27 if q > 0 else .20), (1.56, .17))[:3 if o.bells else 1]):
                o.bell(b, "head", w(u, .02 + .04 * i, -.04), r * (1. if o.bells else .7))
        # Forelock and skirts.
        b.tuft("head", [(c + up * s * .85 + (x_, 0, .1), f * .7 + T((0, -.5, .2))) for x_ in np.linspace(-.24, .24, 7)], .62, .045, (.36, .26, .18), (.66, .52, .36), count=5, spread=.3)
        skirt = b.spots(300, lambda P, N: (N[:, 1] < .15) & (P[:, 1] > o.H * .34) & (P[:, 1] < o.H * .62) & (P[:, 2] < 2.3) & (P[:, 2] > -2.1))
        for bone, places in by_bone(skirt).items():
            if not bone.startswith(("flower", "hlower", "fcannon", "hcannon")):
                b.tuft(bone, [(a - n * .08, n * .30 + T((0, -1, 0))) for a, n in places], .95, .075, (.28, .20, .15), (.58, .44, .31), count=3, spread=.22)
        mane = b.spots(150, lambda P, N: (P[:, 1] > o.H * .66) & (P[:, 2] > .9) & (P[:, 2] < 3.0) & (N[:, 1] < .5))
        for bone, places in by_bone(mane).items():
            if bone != "head" and bone != "jaw":
                b.tuft(bone, [(a - n * .08, n * .35 + T((0, -1, .1))) for a, n in places], .85, .07, (.30, .21, .15), (.62, .47, .32), count=3, spread=.25)
        for f_ in "fh":
            for k in "lr":
                at = o.rig.head[o.rig.at[f_ + "cannon_" + k]]
                b.tuft(f_ + "cannon_" + k, [(at + (.2 * np.cos(a), -.25, .2 * np.sin(a)), (np.cos(a) * .4, -1, np.sin(a) * .4)) for a in np.linspace(0, 5.6, 8)], .62, .06, (.26, .19, .14), (.52, .40, .28), count=3, spread=.2)
        t = o.rig.head[o.rig.at["tail3"]]
        b.tuft("tail3", [(t, (0, -1, -.1))], .75, .05, (.26, .19, .14), (.50, .38, .27), count=14, spread=.3)
        # The belfry: four posts, a crossbeam, a shingled cap, and the great bell.
        top = o.H * 1.03
        z0 = .35
        b.rock("spine", (0, top - .22, z0), (1.02, .24, .95), (0, 0, 0), (.40, .32, .22), FUR, .8, n=3, cuts=6)  # a pad of felted moss
        for x_ in (-.66, .66):
            for z_ in (-.58, .58):
                b.tube("spine", [(x_ * 1.12, top - .25, z0 + z_ * 1.12), (x_, top + 1.45, z0 + z_)], [.095, .080], 6, wood, HORN, 0, knots=.04)
            b.tube("spine", [(x_ * 1.05, top + .45, z0 - .70), (x_ * 1.05, top + .45, z0 + .70)], [.06, .06], 5, wood, HORN, 0, knots=.03)
        for z_ in (-.62, .62):
            b.tube("spine", [(-.86, top + 1.38, z0 + z_), (.86, top + 1.38, z0 + z_)], [.08, .08], 6, wood, HORN, 0, knots=.03)
        b.tube("spine", [(0, top + 1.42, z0 - .80), (0, top + 1.42, z0 + .80)], [.10, .10], 6, T(wood) * .85, HORN, 0, knots=.03)
        for r in range(5):
            u = r / 5
            for side in range(4):
                for i in range(5 - r // 2):
                    n_ = 5 - r // 2
                    w_ = (1.12 - u * .98)
                    d = ((i + .5) / n_ - .5) * 2 * w_
                    p_ = T([d, 0, w_]) if side % 2 == 0 else T([w_, 0, -d])
                    p_ = p_ * (1 if side < 2 else -1)
                    b.box("spine", (p_[0], top + 1.50 + u * 1.05, z0 + p_[2]), (2.15 * w_ / n_ if side % 2 == 0 else .07, .34, .07 if side % 2 == 0 else 2.15 * w_ / n_), ((-46 if side == 0 else 46) if side % 2 == 0 else 0, 0, (46 if side == 1 else -46) if side % 2 else 0), T(slate) * b.R.uniform(.75, 1.25), HORN, 0, .04)
        b.tube("spine", [(0, top + 2.35, z0), (0, top + 2.95, z0)], [.07, .012], 6, (.62, .46, .24), HORN, 0, knots=0)
        o.bell(b, "spine", (0, top + 1.34, z0), .46)
        for q in (1, -1):  # smaller ones, strung along its flanks
            for i, z_ in enumerate((-1.25, -.75, 1.35)):
                y_ = o.H * (.80 - .03 * i)
                b.tube("spine" if z_ < 1 else "chest", [(q * .30, o.H * .955, z_), (q * .80, y_ + .30, z_), (q * .99, y_, z_)], [.03, .03, .03], 4, (.50, .40, .26), HORN, 0, knots=0)
                o.bell(b, "spine" if z_ < 1 else "chest", (q * 1.02, y_, z_), .15 + .04 * i)

    def rest(o, p, t, u):
        super().rest(p, t, u)

    def alert(o, p, t, u):
        a = 2 * np.pi * u
        p.r("neck", x=-9).r("neck2", x=-9).r("head", x=8 + 1.5 * np.sin(a * 2), y=9 * np.sin(a)).r("ear_l", y=14 * np.sin(a * 2)).r("ear_r", y=12 * np.sin(a * 3))
        o.stance(p)

    def threaten(o, p, t, u):
        """Swings its head once, and every bell on it speaks."""
        k = float(ramp(t, (0, 0), (.5, 1), (1.6, 1), (2, 0)))
        p.r("neck", y=16 * np.sin(t * 5) * k).r("head", z=14 * np.sin(t * 5 + .6) * k, x=10 * k)
        o.stance(p)


class CampanellaCalf(Campanella):
    """Has one small bell, and has not learned to walk quietly yet."""
    name = "campanella_calf"
    H, Hh, L = 1.9, 1.75, 1.25
    wf, wh = .26, .24
    chest, belly, rump = (.34, .48), (.36, .42), (.30, .39)
    neck = ((0, .88, .20), (0, .94, .44), (0, .98, .66))
    neck_r = (.31, .25, .21)
    skull, muzzle, nose_down = .22, (.24, .15, .11), .75
    legs = (.18, .13, .108, .092, .125)
    thigh = .23
    tail = ((-.05, .5), .04)
    walk_speed, run_speed, walk_s, run_s = 1.15, 4.6, 1.5, .72
    detail = (.027, 8000)
    lift = .09

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .50 + up * s * .20 + (s * .82, 0, 0)), .042, (.20, .11, .05), lid=(.42, .31, .22))
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e + (.04, -.06, 0), e + T((.27, -.18, -.03)), .085, .5, (.2, -.2, 1), (.42, .31, .22), (.66, .50, .40))
        for q in (1, -1):
            b.tube("head", [c + up * s * .6 + (q * .10, 0, 0), c + up * s * .72 + (q * .24, .02, 0), c + up * s * .95 + (q * .32, .06, .02)], [.055, .045, .012], 7, (.66, .58, .44), HORN, 0, knots=.06)
        fur = b.spots(420, lambda P, N: (P[:, 1] > o.H * .36) & (P[:, 2] < .95))
        for bone, places in by_bone(fur).items():
            if not bone.startswith(("flower", "hlower", "fcannon", "hcannon", "head", "jaw")):
                b.tuft(bone, [(a - n * .03, n * .55 + T((0, -1, -.1))) for a, n in places], .26, .030, (.38, .28, .19), (.68, .53, .36), count=3, spread=.4)
        n0 = o.rig.head[o.rig.at["neck2"]]
        for i in range(12):
            a, a2 = i * np.pi / 6, (i + 1) * np.pi / 6
            ring = lambda q: n0 + (0, -.02, .02) + T((.34 * np.sin(q), .33 * np.cos(q) + .01, .10 * np.cos(q)))  # noqa: E731
            b.tube("neck2", [ring(a), ring(a2)], [.024, .024], 4, (.62, .20, .16), HORN, 0, knots=0)
        o.bell(b, "neck2", n0 + (0, -.36, .0), .12)


class Korrum(Quad):
    """The Walking Kiln. A reptile the size of a house, with a fire in it that it
    keeps for one purpose: three eggs, bedded in the hollow of its back, which
    must never cool. It has nothing against anybody. It is, however, a mother."""
    name = "korrum"
    H, Hh, L = 2.7, 2.5, 3.1
    wf, wh = .98, .92
    chest, belly, rump = (1.00, .84), (1.28, .98), (.92, .80)
    neck = ((0, .74, .55), (0, .70, 1.15), (0, .72, 1.70))
    neck_r = (.66, .52, .44)
    skull, muzzle, nose_down = .44, (.70, .36, .25), .16
    legs = (.42, .33, .29, .27, .34)
    thigh = .50
    tail = ((-1.15, 1.0), .42)
    foot, claw, toe_tint = "paw", .5, (.24, .20, .19)
    walk_speed, run_speed, walk_s, run_s = .95, 2.9, 2.6, 1.2
    run_style = "trot"
    detail = (.052, 13000)
    low = .02
    lift = .07
    soft = .05
    fluff = .1
    code = SKIN
    lying = (.18, 14., -6.)
    lantern = FIRE

    def shape(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.both("head", tuple(c + f * s * .5 + up * s * .55 + (s * .55, 0, 0)), s * .36, k=.15)
        b.ball("head", tuple(o.nose - f * .18 - up * .02), (.36, .13, .30), (np.degrees(o.nose_down), 0, 0), k=.12)
        b.ball("jaw", tuple(o.nose - f * .30 - up * .36), (.33, .10, .42), (np.degrees(o.nose_down), 0, 0), k=.08)
        b.ball("spine", (0, 1.95, -.15), (1.12, .62, 1.35), k=.4)

    def paint(o, P, N, on):
        y = P[:, 1] / o.H
        c = mix((.30, .25, .24), (.46, .38, .33), sm(-.4, .6, fractal(P * 2., 3)))
        plates = np.abs(noise(P * 3.4))
        c = mix(c, (.14, .12, .13), sm(.10, .02, plates) * .8)
        c = mix(c, (.62, .40, .25), sm(.1, -.7, N[:, 1]) * .8)
        c = mix(c, (.74, .30, .12), sm(.55, .75, fractal(P * 3 + 9, 2) * .5 + .5) * on("neck", "neck2", "tail", "tail2") * .5)
        return mix(c, (.13, .11, .12), on("head") * sm(.2, .8, N[:, 1]) * .7)

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        R = b.R
        b.eye(tuple(c + f * s * .72 + up * s * .36 + (s * .80, 0, 0)), .075, (1., .62, .14), lid=(.20, .16, .16), slit=.28, shine=.6)
        slag, brick, hot = (.17, .15, .165), (.44, .27, .20), (1., .55, .2)
        # A beak for turning stones, and a brow like a hearthstone.
        b.rock("head", o.nose + f * .06 - up * .10, (.27, .13, .20), (np.degrees(o.nose_down) + 14, 0, 0), (.24, .20, .18), HORN, 0, n=3, cuts=3)
        for i, (z_, w_) in enumerate(((.05, .20), (.30, .26), (.55, .30))):
            for q in (1, 0, -1):
                b.rock("head", o.nose - f * z_ + up * (.13 + .10 * i - .06 * abs(q)) + (q * w_ * .8, 0, 0), (w_ * .44, .045, .15), (np.degrees(o.nose_down) - 6, 0, -q * 26), T(slag) * R.uniform(1., 1.7), HORN, 0, n=1, cuts=5)
        for bone, z0_, n_ in (("neck2", .10, 2), ("neck", .10, 3)):
            for i in range(n_):
                h_ = o.rig.head[o.rig.at[bone]]
                for q in (1, 0, -1):
                    b.rock(bone, h_ + (q * .36, .44 - .16 * abs(q), z0_ + i * .22), (.20, .07, .17), (-16, 0, -q * 38), T(slag) * R.uniform(.9, 1.6), HORN, 0, n=1, cuts=5)
        b.rock("jaw", o.nose - f * .02 - up * .36, (.24, .08, .22), (8, 0, 0), (.24, .20, .18), HORN, 0, n=2, cuts=5)
        for q in (1, -1):
            b.rock("head", c + f * s * .40 + up * s * .92 + (q * s * .62, 0, 0), (.16, .09, .28), (np.degrees(o.nose_down) - 8, q * 10, q * 14), slag, HORN, 0, n=2, cuts=6)
            for i in range(3):
                a = c - f * s * (.2 + .28 * i) + up * s * (.75 - .1 * i) + (q * s * (.75 + .08 * i), 0, 0)
                b.tube("head", [a, a + T((q * .16, .10, -.20)), a + T((q * .22, .26, -.42))], [.075 - .012 * i, .055, .008], 7, (.30, .25, .23), HORN, 0, knots=.08)
        # The kiln: courses of fired scale, leaning in, round a bed of coals.
        mid = T((0, 2.32, -.15))
        for ring, (r, y, n, h) in enumerate(((1.12, .0, 15, .34), (1.05, .24, 14, .34), (.93, .47, 12, .32), (.80, .67, 11, .26))):
            for i in range(n):
                a = (i + .5 * (ring % 2)) * 2 * np.pi / n
                if ring == 3 and i % 4 == 0:
                    continue
                at = mid + (np.sin(a) * r, y, np.cos(a) * r * 1.16)
                b.box("spine", at, (2 * np.pi * r / n * .94, h, .24), (-14 - 7 * ring, np.degrees(a), R.uniform(-3, 3)), T(brick if (i * 7 + ring) % 3 else slag) * R.uniform(.8, 1.25), HORN, 0, .10)
        b.rock("spine", mid + (0, .20, 0), (.95, .34, 1.10), (0, 0, 0), (.72, .20, .05), LIGHT, 0, n=3, cuts=5, rough=.16, glow=.7)
        for i, (x_, z_) in enumerate(((-.28, .22), (.30, .10), (-.02, -.34))):  # the eggs
            b.rock("spine", mid + (x_, .60, z_), (.25, .34, .25), (R.uniform(-14, 14), 0, R.uniform(-14, 14)), ((.95, .42, .12), (.88, .30, .08), (.98, .52, .18))[i], LIGHT, 0, n=3, cuts=0, rough=.02, glow=.7)
        for i in range(26):
            a = R.uniform(0, 6.28)
            b.rock("spine", mid + (np.sin(a) * R.uniform(.2, .75), .50, np.cos(a) * R.uniform(.2, .9)), R.uniform(.05, .12, 3), R.uniform(0, 90, 3), (.10, .08, .09), HORN, 0, n=1, cuts=4)
        # Vents down its flanks and tail plates like cooled lava.
        for q in (1, -1):
            for i in range(5):
                z_ = .95 - i * .46
                b.rock("spine" if abs(z_) < 1 else "chest", (q * (1.235 - .04 * abs(i - 2)), 1.72 + .05 * (i % 2), z_), (.05, .15, .055), (0, 0, q * 14), hot, LIGHT, 0, n=2, cuts=3, glow=1.)
        t = [o.rig.head[o.rig.at[x]] for x in ("tail", "tail2", "tail3")]
        t.append(t[2] + (t[2] - t[1]) * .9)
        for j, bone in enumerate(("tail", "tail2", "tail3")):
            for i in range(3):
                u = (i + .5) / 3
                at = t[j] * (1 - u) + t[j + 1] * u
                r = .40 * (1 - (j + u) * .27)
                b.rock(bone, at + (0, r * .72, 0), (r * .95, r * .42, r * .95), (-24, 0, 0), T(slag) * R.uniform(.9, 1.5), HORN, 0, n=2, cuts=6)
                for q in (1, -1):
                    b.rock(bone, at + (q * r * .85, r * .2, 0), (r * .28, r * .30, r * .40), (0, q * 20, q * -40), T(slag) * R.uniform(.9, 1.5), HORN, 0, n=1, cuts=5)
        b.rock("tail3", t[3], (.36, .30, .44), (0, 0, 0), slag, HORN, 0, n=3, cuts=9)
        for k in "lr":
            for part, r in (("fupper_", .40), ("hupper_", .46)):
                at = o.rig.head[o.rig.at[part + k]]
                q = 1 if k == "l" else -1
                for i in range(4):
                    b.rock(part + k, at + (q * (r * .82), .20 - .24 * i, .10 * (i % 2)), (.13, .22, .28), (0, q * 14, q * 10), T(slag) * R.uniform(.9, 1.6), HORN, 0, n=1, cuts=6)

    def attacks(o):
        o.strikes = {"bite": dict(time=1.7, start=.70, end=.92, next=1.4), "tail": dict(time=3.0, start=1.05, end=1.85, next=2.6), "vent": dict(time=3.6, start=1.7, end=1.9, next=3.1)}
        return {"bite": (1.7, lambda p, t, u: o.bite(p, t, u, 1.78, .22)), "tail": (3.0, o.tail_sweep), "vent": (3.6, o.vent)}

    def tail_sweep(o, p, t, u):
        """Leans away from you, and then goes right round, tail last."""
        turned = float(hit(t, (0, 0), (.95, -.10), (1.95, 1.04), (2.4, 1), (3.0, 1)))
        a = np.radians(-360 * turned)
        k = float(ramp(t, (0, 0), (.7, 1), (2.0, 1), (2.8, 0)))
        R = turn(y=np.degrees(a))
        p.r("root", y=np.degrees(a))
        p.m("hips", y=-.10 * o.H * k).r("tail", y=-34 * k, x=9 * k).r("tail2", y=-26 * k).r("tail3", y=-24 * k).r("neck", y=22 * k).r("head", y=12 * k, x=-6 * k).r("jaw", x=16 * k)
        moved, turned_ = {}, {}
        for i, (f_, s_) in enumerate(LEGS):
            foot = f_ + "foot_" + s_
            up = max(0, np.sin(t * 12 + i * np.pi / 2)) * k * (.95 < t < 2.0)
            moved[foot] = R @ o.home[foot] - o.home[foot] + (0, .16 * o.H * up, 0)
        o.stance(p, moved)
        for f_, s_ in LEGS:
            p.face(f_ + "foot_" + s_, R)

    def vent(o, p, t, u):
        """Settles over its eggs, shuts every plate, and lets the ground have the heat."""
        k = float(hit(t, (0, 0), (1.3, 1), (1.6, 1.06), (1.8, .4, "in"), (2.6, .5), (3.6, 0)))
        p.m("hips", y=-.30 * o.H * k + .012 * np.sin(t * 40) * k).r("neck", x=14 * k).r("head", x=-26 * float(ramp(t, (1.6, 0), (1.85, 1), (2.6, 1), (3.4, 0)))).r("jaw", x=30 * float(ramp(t, (1.6, 0), (1.8, 1), (2.6, 1), (3.2, 0))))
        o.stance(p, {f_ + "foot_" + s_: ((1 if s_ == "l" else -1) * .22 * k, 0, 0) for f_, s_ in LEGS})

    def threaten(o, p, t, u):
        k = float(ramp(t, (0, 0), (.6, 1), (1.6, 1), (2, 0)))
        p.r("chest", x=-6 * k).r("neck", x=-12 * k).r("head", x=8 * k).r("jaw", x=32 * k)
        p.r("tail", y=20 * np.sin(t * 5) * k).r("tail2", y=22 * np.sin(t * 5 - .7) * k)
        o.stance(p, {"ffoot_r": (0, .22 * o.H * max(0, np.sin(t * 6.3)) * k, 0)})


class CinderPip(Quad):
    """Kitten-sized, drake-shaped. Its wings are for warming its feet. Follows
    anything warmer than itself, which has never yet gone well."""
    name = "cinder_pip"
    H, Hh, L = .20, .19, .17
    wf, wh = .034, .032
    chest, belly, rump = (.040, .052), (.044, .050), (.036, .044)
    neck = ((0, .88, .03), (0, 1.06, .062), (0, 1.22, .086))
    neck_r = (.033, .027, .026)
    skull, muzzle, nose_down = .044, (.030, .020, .015), .16
    legs = (.021, .014, .011, .009, .015)
    thigh = .024
    tail = ((-.12, .05), .014)
    foot, claw, toe_tint = "paw", .4, (.22, .12, .10)
    walk_speed, run_speed, walk_s, run_s = .34, 2.6, .42, .24
    detail = (.0036, 7000)
    lift = .20
    code = SKIN
    fluff = .1
    lying = (.24, 8., -9.)
    lantern = FIRE

    def paint(o, P, N, on):
        c = mix((.56, .20, .11), (.76, .34, .15), sm(-.4, .6, fractal(P * 26, 3)))
        c = mix(c, (.20, .10, .10), sm(.45, .9, N[:, 1]) * .65)
        c = mix(c, (.95, .70, .38), sm(.1, -.6, N[:, 1]) * .9)
        return mix(c, (.18, .09, .09), on("ffoot_l", "ffoot_r", "hfoot_l", "hfoot_r", "tail3") * .8)

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.eye(tuple(c + f * s * .60 + up * s * .18 + (s * .60, 0, 0)), .0150, (.98, .68, .16), lid=(.34, .13, .09), slit=.3, shine=.35)
        for q in (1, -1):
            b.tube("head", [c + up * s * .7 + (q * s * .45, 0, -.004), c + up * s * 1.25 + (q * s * .62, 0, -.022), c + up * s * 1.5 + (q * s * .50, 0, -.045)], [.0065, .005, .001], 6, (.24, .16, .14), HORN, 0, knots=.05)
        e = o.rig.head[o.rig.at["ear_l"]]
        b.leaf("ear_l", e + (0, -.012, 0), e + T((.045, .010, -.030)), .015, .4, (.2, .3, 1), (.62, .24, .12), (.95, .62, .30), code=MEMBRANE)
        for i in range(9):
            z_ = .075 - i * .030
            bone = "chest" if z_ > .02 else "spine" if z_ > -.06 else "hips" if z_ > -.11 else "tail"
            y_ = o.H * (.99 if i < 6 else .93 - .05 * (i - 6))
            b.leaf(bone, (0, y_ - .004, z_), (0, y_ + .024, z_ - .016), .009, .1, (1, 0, 0), (.95, .55, .18), code=MEMBRANE, pair=False, glow=.35)
        # Wings: too small, and folded with great care.
        a = T((.030, o.H * .93, .035))
        for q, k in ((1, "l"), (-1, "r")):
            x = T([q, 1, 1])
            tip, el = T((.105, o.H * 1.12, -.10)), T((.085, o.H * 1.30, -.005))
            b.tube("chest", [a * x, el * x, tip * x], [.0055, .0045, .0015], 6, (.44, .16, .10), SKIN, 0, knots=0)
            V = [a * x, el * x, (el * .5 + tip * .5) * x, tip * x, T((.07, o.H * .98, -.115)) * x, T((.045, o.H * .92, -.085)) * x, T((.034, o.H * .88, -.040)) * x]
            b.add("chest", V, [(0, 1, 6), (1, 5, 6), (1, 2, 5), (2, 4, 5), (2, 3, 4)], (.90, .42, .16), MEMBRANE, .3, .12, soft=True)
        t = o.rig.head[o.rig.at["tail3"]] + T((0, -.012, -.05))
        b.leaf("tail3", t, t + T((0, .012, -.055)), .022, .1, (0, 1, 0), (1., .62, .22), code=MEMBRANE, pair=False, glow=.8)


class Slagjaw(Quad):
    """Lies in warm ash up to the eyes. What it swallows is mostly gravel; what it
    does with the gravel is the reason nobody camps near a vent."""
    name = "slagjaw"
    H, Hh, L = .82, .74, 1.35
    wf, wh = .30, .27
    chest, belly, rump = (.32, .27), (.36, .27), (.27, .23)
    neck = ((0, .72, .22), (0, .74, .42), (0, .80, .62))
    neck_r = (.25, .215, .19)
    skull, muzzle, nose_down = .175, (.36, .150, .110), .10
    legs = (.125, .092, .078, .068, .092)
    thigh = .15
    tail = ((-.55, .28), .12)
    foot, claw, toe_tint = "paw", .7, (.20, .17, .17)
    walk_speed, run_speed, walk_s, run_s = 1.0, 5.0, .95, .50
    run_style = "trot"
    detail = (.020, 10500)
    lift = .12
    code = SKIN
    fluff = .1
    soft = .04
    grazes = False
    lying = (.18, 4., -9.)
    lantern = FIRE

    def shape(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        b.ball("jaw", tuple(c + f * s * 1.35 - up * s * 1.05), (.185, .085, .30), (np.degrees(o.nose_down), 0, 0), k=.05)  # a scoop
        b.both("head", tuple(c + f * s * .35 + up * s * .75 + (s * .62, 0, 0)), s * .30, k=.05)

    def paint(o, P, N, on):
        y = P[:, 1] / o.H
        c = mix((.30, .27, .27), (.44, .39, .37), sm(-.4, .6, fractal(P * 5, 3)))
        c = mix(c, (.16, .14, .15), sm(.12, .02, np.abs(noise(P * 9))) * .8)
        c = mix(c, (.68, .58, .48), sm(.0, -.6, N[:, 1]) * .8)
        throat = on("neck", "neck2", "jaw") * sm(.2, -.5, N[:, 1])
        c = mix(c, (.86, .34, .12), throat * .8)
        return mix(c, (.52, .50, .48), sm(.6, 1., N[:, 1]) * sm(.0, .5, fractal(P * 3 + 4, 2)) * .7)  # ash that has settled

    def extra(o, b):
        c, f, up, s = o.c, o.face, o.up, o.skull
        R = b.R
        b.eye(tuple(c + f * s * .48 + up * s * .92 + (s * .66, 0, 0)), .030, (1., .70, .20), lid=(.20, .17, .17), slit=.3, shine=.6)
        for q in (1, -1):
            for i in range(7):
                a = c + f * (s * .55 + .06 * i) - up * (s * .52) + (q * (.150 - .010 * i), 0, 0)
                b.tube("head", [a, a - up * (.055 if i % 3 else .085) + (q * .008, 0, 0)], [.016, .003], 5, (.78, .70, .58), HORN, 0, knots=0)
                a = c + f * (s * .60 + .055 * i) - up * (s * .92) + (q * (.170 - .013 * i), 0, 0)
                b.tube("jaw", [a, a + up * (.05 if i % 2 else .08) + (q * .012, 0, 0)], [.017, .003], 5, (.78, .70, .58), HORN, 0, knots=0)
        b.rock("jaw", c + f * s * 1.3 - up * s * .92, (.125, .035, .20), (np.degrees(o.nose_down), 0, 0), (1., .5, .2), LIGHT, 0, n=2, cuts=6, rough=.2, glow=.95)
        for i in range(8):
            b.rock("jaw", c + f * (s * 1.0 + .045 * i) - up * s * .84 + (R.uniform(-.09, .09), 0, 0), R.uniform(.022, .045, 3), R.uniform(0, 90, 3), (.10, .09, .09), HORN, 0, n=1, cuts=5)
        plates = b.spots(90, lambda P, N: (N[:, 1] > .55) & (P[:, 1] > o.H * .55) & (P[:, 2] < o.L * .5 + .25))
        for a, n, bone in plates:
            if bone not in ("head", "jaw"):
                r = R.uniform(.05, .10)
                b.rock(bone, a, (r, .032, r * 1.3), (R.uniform(-14, 6), R.uniform(-20, 20), -np.degrees(np.arctan2(n[0], n[1]))), T((.19, .17, .18)) * R.uniform(.8, 1.5), HORN, 0, n=1, cuts=6)
        for q in (1, -1):
            for i in range(4):
                b.rock("neck" if i < 2 else "neck2", o.rig.head[o.rig.at["neck"]] + (q * (.225 - .012 * i), -.02 - .02 * i, .02 + .11 * i), (.012, .05, .018), (0, 0, q * 20), (1., .5, .2), LIGHT, 0, n=1, cuts=0, glow=1.)

    def attacks(o):
        o.strikes = {"bite": dict(time=1.05, start=.44, end=.60, next=.88), "spit": dict(time=2.2, start=1.05, end=1.2, next=1.9), "roll": dict(time=1.7, start=.70, end=1.15, next=1.45)}
        return {"bite": (1.05, lambda p, t, u: o.bite(p, t, u, 1.1, .55)), "spit": (2.2, o.spit), "roll": (1.7, o.roll)}

    def spit(o, p, t, u):
        """Chews, swallows upward, and gives it back as a line of burning gravel."""
        k = float(hit(t, (0, 0), (.80, -1), (.98, -1.1), (1.12, 1, "in"), (1.5, .8), (2.2, 0)))
        b, f = max(-k, 0), max(k, 0)
        chew = np.sin(t * 22) * b
        p.m("hips", y=-.10 * o.H * b, z=(-.12 * b + .10 * f)).r("chest", x=-9 * b + 5 * f).r("neck", x=-22 * b + 12 * f).r("neck2", x=-14 * b + 6 * f).r("head", x=8 * b - 18 * f).r("jaw", x=6 * b + 6 * chew + 46 * f)
        o.stance(p, {"ffoot_l": (.05 * f, 0, .06 * f), "ffoot_r": (-.05 * f, 0, -.05 * f)})

    def roll(o, p, t, u):
        """Lunges flat, head turned on its side, like a gate being shut."""
        k = float(hit(t, (0, 0), (.55, -1), (.68, -1.05), (.86, 1, "in"), (1.15, .95), (1.7, 0)))
        b, f = max(-k, 0), max(k, 0)
        p.m("hips", y=-.18 * o.H * (b + f), z=-.22 * b + .45 * f).r("neck", x=-6 * b + 8 * f, z=40 * f).r("neck2", z=34 * f, y=20 * b).r("head", x=6 * b - 4 * f, z=20 * f).r("jaw", x=40 * float(ramp(t, (.2, 0), (.6, 1), (.86, 1), (.95, 0))))
        p.r("tail", y=-34 * b + 40 * f).r("tail2", y=-26 * b + 34 * f)
        o.stance(p, {"ffoot_l": (.06, 0, .34 * f), "ffoot_r": (-.06, 0, .10 * f)})

    def threaten(o, p, t, u):
        k = float(ramp(t, (0, 0), (.4, 1), (1.6, 1), (2, 0)))
        p.m("hips", y=-.12 * o.H * k).r("neck", x=-10 * k).r("head", x=-6 * k).r("jaw", x=(40 + 3 * np.sin(t * 30)) * k).r("tail", y=24 * np.sin(t * 6) * k)
        o.stance(p)
