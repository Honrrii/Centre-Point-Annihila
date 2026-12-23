"""Small things that come in numbers: fish, insects, and the skyveils. No bones;
game/wildlife/swarm.gdshader bends them, by the amount stored with each corner."""
from flesh import *  # noqa: F403
from rig import *  # noqa: F403

T = np.array


class Small:
    size = .3
    lantern = (.5, 1., .85)

    def __init__(o):
        o.rig = Rig([("root", None, (0, 0, 0))])
        o.b = Beast(o.rig, 7)

    def facts(o):
        return {"size": o.size, "lantern": o.lantern}

    def fin(o, a, b, w, face, tint, tip=None, glow=0., code=MEMBRANE, rows=6, point=1.6, cup=.05, pair=False):
        o.b.leaf("root", a, b, w, cup, face, tint, tip, code=code, rows=rows, point=point, glow=glow, pair=pair)


class Trout(Small):
    size = .34
    L, tall, wide = .17, .040, .024
    back, side, belly, fins = (.12, .15, .11), (.42, .40, .26), (.86, .82, .70), (.46, .36, .22)
    triangles = 1500

    def bends(o, v):  # the tail swings, the head hardly
        return np.clip((o.L * .55 - v[:, 2]) / (o.L * 1.75), 0, 1) ** 1.5

    def body(o):
        b, L, h, w = o.b, o.L, o.tall, o.wide
        b.ball("root", (0, 0, L * .18), (w, h, L * .62), k=.02)
        b.limb("root", (0, 0, -L * .1), (0, 0, -L * .86), h * .62, h * .26, k=.03)
        b.ball("root", (0, -h * .08, L * .66), (w * .75, h * .62, L * .26), k=.02)

        def paint(P, N, on):
            y = P[:, 1] / h
            c = mix(o.belly, o.side, sm(-.75, -.1, y))
            c = mix(c, o.back, sm(.05, .6, y))
            spots = sm(.62, .72, noise(P * (150, 150, 110)))
            c = mix(c, (.12, .09, .07), spots * sm(-.2, .2, y) * .8)
            return mix(c, (.78, .30, .16), sm(.70, .78, noise(P * 120 + 40)) * sm(.45, .1, np.abs(y)) * .8)
        b.skin(L * .045, o.triangles, paint, .02, 0, SKIN)
        b.eye((w * .62, h * .16, L * .70), h * .15, (.05, .04, .03), "root", lid=o.back)
        z = -L * .84
        for s in (1, -1):
            o.fin((0, s * h * .1, z + L * .06), (0, s * h * 1.25, z - L * .34), h * .45, (1, 0, 0), o.fins)
        o.fin((0, h * .75, L * .12), (0, h * 1.75, -L * .16), L * .15, (1, 0, 0), o.fins)
        o.fin((0, -h * .5, -L * .42), (0, -h * 1.25, -L * .62), L * .08, (1, 0, 0), o.fins)
        for q in (1, -1):
            o.fin((q * w * .8, -h * .35, L * .42), (q * w * 2.4, -h * .75, L * .12), L * .06, (0, 1, 0), o.fins)
            o.fin((q * w * .4, -h * .85, -L * .05), (q * w * 1.4, -h * 1.4, -L * .25), L * .05, (0, 1, 0), o.fins)
        return b.finish()


class Carp(Trout):
    """Old and slow, with waterweed trailing from its scales. A working design."""
    size = .62
    L, tall, wide = .30, .095, .062
    back, side, belly, fins = (.15, .20, .13), (.44, .38, .20), (.74, .62, .36), (.36, .30, .16)
    triangles = 1900

    def body(o):
        super().body()
        o.b.tuft("root", [((q * .02, .075, z), (0, .5, -1)) for z in (.10, .02, -.06) for q in (-1, 0, 1)], .13, .007, (.18, .30, .10), (.36, .46, .16), droop=.2, count=2, spread=.4, code=MEMBRANE)
        return o.b.finish()


class Wings(Small):
    hinge = .01

    def bends(o, v):  # nothing in the body; the wings from the hinge outward
        return np.clip((np.abs(v[:, 0]) - o.hinge) / (o.span - o.hinge), 0, 1)


class Dragonfly(Wings):
    size, span, hinge = .09, .062, .006

    def body(o):
        b = o.b
        b.tube("root", [(0, 0, .018), (0, .002, .004), (0, 0, -.012), (0, .001, -.040), (0, -.002, -.066)], [.0050, .0078, .0040, .0026, .0018], 7, (.10, .46, .50), HORN, 0, knots=0)
        b.rock("root", (0, .001, .023), (.0065, .005, .005), (0, 0, 0), (.16, .40, .30), HORN, 0, n=2, cuts=0)
        b.eye((.0045, .002, .025), .0042, (.24, .10, .05), "root", lid=(.1, .3, .3))
        for z, back in ((.008, .012), (-.001, -.016)):
            o.fin((.003, .005, z), (.062, .006, z + back), .0085, (0, 1, 0), (.60, .76, .78), (.86, .94, .94), pair=True, cup=0, rows=5)
        return b.finish()


class Firefly(Wings):
    size, span, hinge = .03, .018, .003
    lantern = (1., .86, .35)

    def body(o):
        b = o.b
        b.rock("root", (0, 0, .004), (.0035, .003, .006), (0, 0, 0), (.16, .10, .07), HORN, 0, n=1, cuts=0)
        b.rock("root", (0, -.0005, -.006), (.0042, .0036, .0060), (0, 0, 0), (1., .86, .35), LIGHT, 0, n=1, cuts=0, glow=1.)
        o.fin((.002, .003, .002), (.018, .006, -.004), .005, (0, 1, 0), (.40, .30, .20), pair=True, rows=4)
        return b.finish()


class Moth(Wings):
    """Broad pale wings with a lit eye on each; gathers where there are glow caps."""
    size, span, hinge = .16, .105, .010
    lantern = (.45, .95, 1.)

    def body(o):
        b = o.b
        b.tube("root", [(0, .002, .030), (0, .003, .012), (0, 0, -.012), (0, -.002, -.042)], [.005, .0095, .0085, .003], 8, (.74, .68, .66), FUR, 1, knots=.1)
        b.eye((.005, .004, .031), .0036, (.05, .03, .05), "root", lid=(.6, .55, .55))
        for q in (1, -1):
            b.tuft("root", [((q * .002, .005, .033), (q * .7, .5, 1))], .034, .0022, (.66, .60, .56), count=2, spread=.15, droop=0)
        o.fin((.006, .003, .012), (.105, .006, .040), .038, (0, 1, 0), (.40, .46, .62), (.80, .84, .88), pair=True, cup=.1, rows=7, point=0, code=PLUME)
        o.fin((.006, .002, -.004), (.074, .003, -.058), .032, (0, 1, 0), (.34, .40, .58), (.76, .80, .86), pair=True, cup=.1, rows=7, point=0, code=PLUME)
        for x, z, r in ((.064, .029, .010), (.046, -.036, .008)):
            for q in (1, -1):
                b.rock("root", (q * x, .0055 if z > 0 else .003, z), (r, .0014, r), (0, 0, 0), (.6, .95, 1.), LIGHT, 0, n=2, cuts=0, glow=1.)
        return b.finish()


class Skyveil(Wings):
    """Not a bird. Broad, slow, paper-thin; rides the wind along the high ground in
    long strings and never seems to come down. A working design."""
    size, span, hinge = 2.6, 1.55, .16
    lantern = (.62, .82, 1.)

    def body(o):
        b = o.b
        b.ball("root", (0, 0, .10), (.17, .085, .46), k=.08)
        b.limb("root", (0, 0, -.2), (0, .02, -.85), .08, .025, k=.08)
        b.ball("root", (0, .0, .52), (.12, .055, .13), k=.08)

        def paint(P, N, on):
            c = mix((.86, .84, .80), (.44, .52, .64), sm(-.2, .5, N[:, 1]))
            return mix(c, (.24, .30, .44), sm(.05, .01, np.abs(P[:, 0])) * sm(0, .6, N[:, 1]) * .8)
        b.skin(.035, 1400, paint, .05, .3, SKIN)
        b.eye((.095, .012, .56), .018, (.03, .03, .06), "root", lid=(.4, .46, .56))
        o.fin((.08, .01, .16), (1.55, .05, -.10), .52, (0, 1, 0), (.50, .60, .74), (.80, .86, .90), pair=True, cup=.05, rows=10, point=0)
        for i in range(5):  # ribs that hold the veil open, faintly lit
            a = -.15 + i * .16
            for q in (1, -1):
                e = T((q * (1.42 - .05 * i), .055, .28 - i * .19))
                b.tube("root", [(q * .10, .03, .28 - i * .10), T((q * .10, .03, .28 - i * .10)) * .45 + e * .55 + (0, .012, 0), e], [.014, .010, .003], 5, (.74, .86, .95), LIGHT, 0, knots=0, glow=.35)
        for q in (1, -1):
            o.fin((q * .05, .01, -.55), (q * .34, .05, -1.75), .075, (0, 1, 0), (.46, .56, .72), (.82, .88, .92), rows=10, cup=.1)
        return b.finish()
