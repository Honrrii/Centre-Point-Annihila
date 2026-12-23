"""What every giant shares: limbs that plant themselves, a slow walk whose
weight arrives with each foot, and the clips the game asks for by name."""
import numpy as np

from rig import Pose, Rig, bake, ease, hit, ramp, step, turn, unit

T = np.array


class Giant:
    name = ""
    period = 4.4      # seconds a full stride takes
    stride = 3.0      # metres each foot travels
    duty = .70        # share of the stride a foot stands
    lift = .9
    limbs = ()        # (upper, lower, end, way the joint bends, when it steps)
    core = "hips"
    sink = .30        # how deep a fallen piece beds into the turf
    ember = (1., .55, .18)

    def __init__(o):
        o.rig = Rig(o.bones())
        o.home = {l[2]: o.rig.head[o.rig.at[l[2]]].copy() for l in o.limbs}
        o.strikes = {}   # clip -> when it lands: from, to, time (the game's table reads these)

    # --- posing
    def plant(o, p, moved=None, turned=None, only=None):
        """Every foot where it stood, except those named: end -> offset from there."""
        for up, low, end, bend, _ in o.limbs:
            if only and end not in only:
                continue
            at = o.home[end] + (np.asarray(moved[end], float) if moved and end in moved else 0)
            p.ik(up, low, end, at, bend, turned[end] if turned and end in turned else None)

    def breathe(o, p, t, much=1.):
        """Even stone settles: slow, out of step, never still."""
        s = np.sin(t * 2 * np.pi / 6)
        p.m(o.core, y=-.06 * much * (1 + s))
        p.r("chest", x=.9 * s * much, z=.4 * np.sin(t * 2 * np.pi / 6 + 1.) * much)

    def lie(o, p, depth):
        """Nothing sinks: a piece that would go deeper than `depth` rests there
        instead, and takes what hangs from it along."""
        for n in o.rig.names:
            V = o.rig.hulls.get(n)
            if V is not None:
                R, at = p.world(n)
                under = -depth - (V @ R[1] + at[1]).min()
                if under > 0:
                    p.put(n, at + (0, under, 0))

    # --- the clips most of them share
    def walk(o, p, t, u, turning=0.):
        n = len(o.limbs)
        moved, turned = {}, {}
        load = T([0., 0.])
        for up, low, end, bend, when in o.limbs:
            f, h, sw = step(u + when, o.duty, o.stride if not turning else 0., o.lift)
            r = o.home[end]
            if turning:  # feet travel round the middle instead of forward
                a, h, sw = step(u + when, o.duty, turning, o.lift * .7)
                q = turn(y=a) @ r - r
                moved[end] = (q[0], h, q[2])
                turned[end] = turn(y=a)
            else:
                moved[end] = (0, h, f)
                turned[end] = turn(x=0 if sw < 0 else 26 * np.sin(sw * np.pi * 2) * (1 - sw))
            if sw < 0:  # lean onto the feet that stand
                load += r[[0, 2]] * (.6 + .4 * np.sin(np.pi * ((u + when) % 1.) / o.duty))
        load /= n
        p.m(o.core, x=load[0] * .55, z=load[1] * .22)
        # The whole weight drops as each foot takes it, and the body shivers after.
        drop = 0.
        for l in o.limbs:
            s = ((u + l[4]) % 1.) * o.period  # seconds since this foot landed
            drop += np.exp(-s * 3.2) * np.cos(s * 9.) * (1 - np.exp(-s * 14))
        p.m(o.core, y=-.10 - .16 * drop)
        p.r(o.core, z=-load[0] * 2.4, x=1.8 * drop)
        o.sway(p, u, drop)
        o.plant(p, moved, turned)

    def sway(o, p, u, drop):
        p.r("chest", y=4 * np.sin(2 * np.pi * u), x=1.5 * drop)

    def clips(o):
        w = o.period
        turn_by = 24.
        rows = {
            "idle": (6., o.idle, True), "walk": (w, o.walk, True),
            "turn_l": (w * .8, lambda p, t, u: o.walk(p, t, u, -turn_by), True), "turn_r": (w * .8, lambda p, t, u: o.walk(p, t, u, turn_by), True),
            "look": (7., o.look, False), "sleep": (2., lambda p, t, u: o.asleep(p, 1.), True),
            "wake": (o.wake_s, o.wake, False), "settle": (o.wake_s * 1.1, lambda p, t, u: o.settle(p, t, u), False),
            "guard": (3., o.guard, True), "charge": (2.6, o.charge, False),
            "flinch": (1.1, o.flinch, False), "stagger": (3.0, o.stagger, False), "die": (o.fall_s, o.fall, False),
        }
        for clip, (seconds, fn) in o.attacks().items():
            rows[clip] = (seconds, fn, False)
        def lying(fn):
            def draw(p, t, u):
                fn(p, t, u)
                o.lie(p, o.sink)
            return draw
        for k in ("sleep", "wake", "settle", "stagger", "die"):
            s, fn, loop = rows[k]
            rows[k] = (s, lying(fn), loop)
        return {k: bake(o.rig, fn, s, 24, loop) for k, (s, fn, loop) in rows.items()}

    wake_s, fall_s = 5.5, 4.5
    turn_by = 24.  # degrees each foot swings, for the game's turning speed

    def settle(o, p, t, u):
        """Back to rest: the waking played backwards, slower to give way."""
        v = 1 - ease(u) * .6 - .4 * u
        o.wake(p, v * o.wake_s, v)

    def facts(o):
        return {"walk": {"speed": o.stride / (o.duty * o.period), "seconds": o.period}, "turn": {"degrees_a_second": o.turn_by / (o.duty * o.period * .8), "seconds": o.period * .8}, "strikes": o.strikes, "ember": o.ember,
                "legs": [[l[1], l[2]] for l in o.limbs], "falls": [round((1 - l[4]) % 1., 3) for l in o.limbs]}


def shiver(t, at, much=1., fall=5., beat=30.):
    """What runs through stone after a blow at time `at`."""
    s = t - at
    return 0. if s < 0 else much * np.exp(-s * fall) * np.sin(s * beat)
