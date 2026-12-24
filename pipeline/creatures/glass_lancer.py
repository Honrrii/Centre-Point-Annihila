"""What the legions left on guard: three legs of black glass and one idea.

A hub of bronze rings with a splinter of obsidian through it, on three blades.
It has no front until it needs one. Asleep it folds to a single black standing
stone; awake it runs on points, stabs with the splinter, and spins. Glass cuts
well and takes a hammer badly."""
from giants import *  # noqa: F403
from solid import *  # noqa: F403

GLASS, EDGE = (.105, .10, .135), (.21, .19, .25)


class GlassLancer(Giant):
    name = "glass_lancer"
    period, stride, lift, duty = .84, 1.55, .34, .55
    limbs = (("up_a", "low_a", "tip_a", (0, 1, .6), .0), ("up_b", "low_b", "tip_b", (.8, 1, -.4), .34), ("up_c", "low_c", "tip_c", (-.8, 1, -.4), .67))
    wake_s, fall_s = 2.2, 2.6
    turn_by = 40.
    sink = .15
    ember = (1., .30, .10)
    core = "hips"

    def bones(o):
        rows = [("root", None, (0, 0, 0)), ("hips", "root", (0, 1.75, 0)), ("chest", "hips", (0, 1.95, 0)), ("ring", "chest", (0, 1.95, 0)), ("ring2", "chest", (0, 1.95, 0)), ("lance", "chest", (0, 1.95, .0))]
        for k, a in (("a", 0), ("b", 125), ("c", -125)):
            d = turn(y=a) @ T([0, 0, 1.])
            rows += [("up_" + k, "hips", d * .34 + (0, 1.72, 0)), ("low_" + k, "up_" + k, d * 1.05 + (0, 2.35, 0)), ("tip_" + k, "low_" + k, d * 1.25 + (0, .02, 0))]
        return rows

    def shard(o, b, bone, a, c, w, d, tint=GLASS, glow=0.):
        """A flake struck off a core: long, keeled, thin at both edges."""
        a, c = T(a, float), T(c, float)
        n = unit(c - a)
        x = unit(np.cross(n, (0, 1, .02) if abs(n[1]) < .9 else (1, 0, .02)))
        y = np.cross(n, x)
        V = [a]
        for u, k in ((.10, .55), (.32, 1.), (.62, .82), (.86, .42)):
            m = a + (c - a) * u
            j = b.R.uniform(.86, 1.14, 4)
            V += [m + x * w * k * j[0], m + y * d * k * j[1], m - x * w * k * j[2], m - y * d * .6 * k * j[3]]
        V.append(c)
        F = [(0, 1 + (i + 1) % 4, 1 + i) for i in range(4)]
        for r in range(3):
            for i in range(4):
                p, q = 1 + r * 4 + i, 1 + r * 4 + (i + 1) % 4
                F += [(p, q, q + 4), (p, q + 4, p + 4)]
        F += [(13 + i, 13 + (i + 1) % 4, 17) for i in range(4)]
        V, F = np.array(V), np.array(F)
        fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
        mid = V[F].mean(1) - (a + n * ((V[F].mean(1) - a) @ n)[:, None])
        if (fn * mid).sum() < 0:
            F = F[:, ::-1]
        b.add(bone, V, F, np.asarray(tint) * b.R.uniform(.85, 1.2), CRYSTAL, 0., glow, crease=12)

    def body(o):
        b = Body(o.rig, 53)
        R = b.R
        bronze = (.52, .40, .28)
        h = o.rig.head
        hub = T([0, 1.95, 0])
        b.rock("chest", hub, (.27, .30, .27), (20, 30, 0), (1., .55, .3), moss=0, n=2, cuts=9, glow=.95)
        for i in range(7):  # splinters packed round the coal
            d = unit(R.normal(size=3) * (1, .8, 1))
            o.shard(b, "chest", hub + d * .14, hub + d * R.uniform(.42, .62), .12, .07)
        # Two rings, engraved with the name of somebody who is not coming back.
        for bone, r, w, rot in (("ring", .62, .085, (0, 0, 14)), ("ring2", .78, .060, (76, 0, 0))):
            b.lathe(bone, hub, [(r, -w), (r + .05, -w), (r + .065, 0), (r + .05, w), (r, w), (r - .02, 0), (r, -w)], 28, rot, bronze, METAL, .15)
            for i in range(6):
                a = i * np.pi / 3
                q = turn(*rot) @ T([(r + .07) * np.sin(a), 0, (r + .07) * np.cos(a)])
                b.box(bone, hub + q, (.10, w * 2.7, .07), (rot[0], np.degrees(a) + rot[1], rot[2]), T(bronze) * .8, METAL, 0)
        # The lance goes right through.
        o.shard(b, "lance", hub + (0, 0, -.75), hub + (0, .02, 2.35), .155, .12, EDGE)
        o.shard(b, "lance", hub + (.05, .05, -.9), hub + (.02, .08, .95), .11, .14)
        o.shard(b, "lance", hub + (-.06, -.05, -.65), hub + (-.02, -.05, 1.25), .10, .11)
        b.lathe("lance", hub + (0, 0, .40), [(.15, -.05), (.20, -.05), (.21, 0), (.20, .05), (.15, .05)], 12, (90, 0, 0), bronze, METAL, 0)
        for k in "abc":
            u, l, t = (h[o.rig.at[n + k]] for n in ("up_", "low_", "tip_"))
            o.shard(b, "up_" + k, u - (l - u) * .15, l + (l - u) * .22, .13, .10)
            o.shard(b, "up_" + k, u + (0, .06, 0), l + (0, .22, 0), .07, .07, EDGE)
            b.lathe("up_" + k, l, [(.07, -.07), (.13, -.07), (.14, 0), (.13, .07), (.07, .07)], 10, (90, np.degrees(np.arctan2(l[0], l[2])) + 90, 0), bronze, METAL, 0)
            o.shard(b, "low_" + k, l + (l - t) * .24, t, .150, .085)
            o.shard(b, "low_" + k, l + (l - t) * .10, l + (t - l) * .60, .09, .13, EDGE)
            for i in range(3):
                q = l + (t - l) * (.18 + .17 * i)
                out = unit(q * (1, 0, 1))
                o.shard(b, "low_" + k, q, q + out * (.30 - .05 * i) + (0, .20, 0), .05, .035)
        return b.mesh()

    def spin(o, p, a, b=None):
        p.r("ring", y=a).r("ring2", z=(a * .7 if b is None else b))

    def sway(o, p, u, drop):
        a = 2 * np.pi * u
        p.r("hips", x=9, z=5 * np.sin(a)).m("hips", y=.05 * np.sin(a * 3)).r("lance", x=-6 + 2 * np.sin(a * 3), z=u * 120.)
        o.spin(p, 360 * u, 360 * u)

    def idle(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=.05 * np.sin(a * 2)).r("hips", y=9 * np.sin(a)).r("lance", x=5 * np.sin(a), y=16 * np.sin(a - .4))
        o.spin(p, 360 * u, 360 * u)
        o.plant(p)

    def look(o, p, t, u):
        a = ramp(t, (0, 0), (.8, 50), (2.4, 50), (3.4, -60), (5.4, -60), (7, 0))
        p.r("hips", y=a * .4).r("lance", y=a * .6, x=4)
        o.spin(p, 360 * u, 360 * u)
        o.plant(p)

    def asleep(o, p, d):
        """All its edges together, standing on their points: a black stone."""
        p.m("hips", y=-.35 * d).r("lance", x=-88 * d).m("lance", y=-.55 * d)
        p.r("ring2", x=-76 * d).r("ring", z=-14 * d)
        for up, low, end, bend, _ in o.limbs:
            r = o.home[end]
            p.ik(up, low, end, r * (1 - .72 * d) + (0, 0, 0), T([r[0], 1.2 + 3 * d, r[2]]), None)

    def wake(o, p, t, u):
        d = float(ramp(u, (0, 1), (.25, .97), (.45, .55), (.55, .6), (.85, -.06), (1, 0)))
        o.asleep(p, d)
        o.spin(p, 720 * u * u, 720 * u * u)

    def attacks(o):
        o.strikes = {"thrust": dict(time=1.7, start=.78, end=1.12, next=1.45), "pin": dict(time=1.5, start=.72, end=.84, next=1.25), "pinwheel": dict(time=2.3, start=.80, end=1.65, next=2.0)}
        return {k: (v["time"], getattr(o, k)) for k, v in o.strikes.items()}

    def lean(o, p, z, spread=0.):
        o.plant(p, {"tip_a": (0, 0, z * .5), "tip_b": (.25 * spread, 0, -z * .4), "tip_c": (-.25 * spread, 0, -z * .4)})

    def thrust(o, p, t, u):
        """Sinks back on two legs, rings racing; then everything goes one way."""
        k = float(hit(t, (0, 0), (.55, -1), (.74, -1.1), (.90, 1, "in"), (1.15, .95), (1.7, 0)))
        b, f = max(-k, 0), max(k, 0)
        p.m("hips", y=-.42 * b - .25 * f, z=-.55 * b + .65 * f).r("hips", x=-10 * b + 12 * f).r("lance", x=6 * b - 11 * f, z=900 * ease((t - .5) / .7)).m("lance", z=-.45 * b + .75 * f)
        o.spin(p, 1080 * u, 1080 * u)
        o.lean(p, .9 * (b + f), b + f)

    def pin(o, p, t, u):
        """The front leg up over your head, and straight down."""
        k = float(hit(t, (0, 0), (.50, 1), (.66, 1.05), (.78, -.15, "in"), (1.5, 0)))
        up = max(k, 0)
        w = float(ease(min(t / .35, (1.5 - t) / .5, 1)))
        p.m("hips", y=.12 * up - .18 * (w - up), z=-.25 * up + .28 * w).r("hips", x=-15 * up + 7 * w).r("lance", x=-30 * w)
        o.spin(p, 360 * u, 360 * u)
        o.plant(p, {"tip_a": (0, 2.5 * up, .55 * w + .2 * up), "tip_b": (.2 * w, 0, -.2 * w), "tip_c": (-.2 * w, 0, -.2 * w)})

    def pinwheel(o, p, t, u):
        """Up on one point, the other two out, and round."""
        w = float(ramp(t, (0, 0), (.62, 1), (1.7, 1), (2.3, 0)))
        a = 1080 * float(ramp(t, (.55, 0), (1.9, 1)))
        p.r("root", y=a).m("hips", y=-.25 * w, x=0).r("lance", x=4 * w)
        o.spin(p, 1440 * u, 1440 * u)
        rest = {}
        for (up, low, end, bend, _), y in zip(o.limbs, (.55, .75, 0.)):
            r = o.home[end]
            q = r * (1 + .75 * w * (y > 0)) + (0, y * w, 0) if y else r * (1 - .92 * w)
            p.ik(up, low, end, turn(y=a) @ (q * (1, 0, 1)) + (0, q[1], 0), turn(y=a) @ T([r[0], 1.5, r[2]]), None)

    def guard(o, p, t, u):
        a = 2 * np.pi * u
        p.m("hips", y=-.22 + .03 * np.sin(a * 2), z=-.1).r("lance", x=2 * np.sin(a * 2), y=5 * np.sin(a))
        o.spin(p, 720 * u, 720 * u)
        o.lean(p, .3, .6)

    def charge(o, p, t, u):
        o.guard(p, t, u)

    def flinch(o, p, t, u):
        k = np.exp(-t * 6) * (1 - np.exp(-t * 40))
        p.m("hips", y=-.18 * k, z=-.45 * k).r("hips", x=-16 * k, z=12 * k).r("lance", y=30 * k)
        o.plant(p)

    def stagger(o, p, t, u):
        k = float(hit(t, (0, 0), (.30, 1, "in"), (1.6, .9), (3.0, 0)))
        p.m("hips", y=-.95 * k, x=.3 * k).r("hips", z=-24 * k + 3 * shiver(t, .3, 1, 3, 24), x=10 * k).r("lance", x=18 * k)
        o.spin(p, 60 * u)
        o.plant(p, {"tip_a": (-.3 * k, 0, .5 * k), "tip_b": (.5 * k, 0, 0), "tip_c": (-.5 * k, 0, -.2 * k)})

    def fall(o, p, t, u):
        """It rings. Then the legs are no longer attached to anything."""
        q = shiver(t, 0, 1, 4, 60)
        a = float(hit(t, (.35, 0), (.85, 1, "in"), (1.0, .95, "out"), (1.12, 1, "in"), (2.6, 1)))
        p.m("hips", y=-1.45 * a).r("hips", z=-30 * a + 2 * q, x=16 * a).r("lance", x=10 * a, y=40 * a).r("ring", x=60 * a).r("ring2", x=-50 * a)
        o.plant(p, {"tip_a": (-.3 * a, 0, .7 * a), "tip_b": (.8 * a, 0, .1 * a), "tip_c": (-.8 * a, 0, -.4 * a)})
        for k, z in (("a", 0), ("b", -50), ("c", 50)):
            p.r("low_" + k, z=z * a, x=40 * a * (k == "a"))
