"""Fox folk, after Honri's pictures: a narrow wedge of a face, tall black-backed
ears, a white throat, black stockings and a brush with a white tip.

The wolf must never be taken for one of these, nor the other way round: the wolf
keeps the broad brow, the deep square muzzle and the short ears set wide.
"""
import numpy as np

from cloth import noise
import hairs
from heads import ss

SOCK = dict(lowerarm=0.18, calf=0.30)  # where on a limb the black begins


def fox(Head):
    from beasts import blob, ear, fur

    h = Head((0.312, 7.235, 0.79), 0.138, 0.34, "slit", hinge=(6.90, 0.38))
    c = h.clay
    c.ball((0, 7.32, 0.02), (0.72, 0.60, 0.80))
    c.ball((0.42, 7.04, 0.32), (0.31, 0.32, 0.44), 0.16)
    c.limb((0, 7.30, 0.62), (0, 7.03, 1.62), 0.32, 0.120, 0.24)
    c.limb((0.14, 6.98, 0.84), (0.070, 6.905, 1.60), 0.20, 0.105, 0.12)
    c.limb((0, 6.78, 0.55), (0, 6.75, 1.50), 0.22, 0.088, 0.10)
    c.ball((0, 7.035, 1.755), (0.098, 0.078, 0.080), 0.035)
    c.limb((0.12, 7.38, 0.90), (0.50, 7.50, 0.58), 0.085, 0.110, 0.13)
    c.limb((0, 6.95, -0.12), (0, 5.2, -0.12), 0.47, 0.62, 0.3)
    h.sockets(1.12, 0.44, 0.36, 19)
    c.limb((0, 6.97, 1.83), (0, 6.87, 1.75), 0.010, 0.010, 0.02, cut=True)
    h.slit([(0, 6.86, 1.74), (0.085, 6.815, 1.62), (0.20, 6.79, 1.22), (0.33, 6.83, 0.90)], 0.021)
    c.ball((0.052, 7.025, 1.815), (0.025, 0.019, 0.035), 0.012, cut=True)
    h.ears = [ear((0.43, 7.66, -0.02), (0.72, 8.72, -0.10), 0.335, (0.05, 0.03, 0.03), point=1.25)]
    h.cheeks((0.73, 7.30, 0.30), (0.36, 6.60, 0.62), 9, 0.50, 0.095, rows=5, lift=0.20, light=lambda t, row: t > (0.10, 0.18, 0.30, 0.45, 0.60)[row], flow=(0.62, -0.62, -0.50))
    h.crown(0.42, -0.62, 0.52, 6, 6, 0.42, 0.105, lift=0.05)
    h.ruff(6.55, 0.53, 0.66, 0.19, 15, lambda a: abs(a) < 0.90 or a > 5.40, out=0.13, z=-0.08, rows=3)
    h.tail = ([0.07, 0.17, 0.235, 0.24, 0.05], 6.2, "brush")
    h.limbs, h.feet = "sock", "sock"

    def paint(b):
        P = b["pos"]
        ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
        val, st = fur(b, (0, 6.98, 1.7), 1.2, depth=1.35)
        # white from the corner of the nose along the jaw, sweeping up over the cheek
        line = np.interp(z, [-0.2, 0.25, 0.60, 0.95, 1.30, 1.70], [6.75, 7.06, 7.06, 7.00, 6.985, 7.02]) + 0.10 * st
        front = ss(-0.25, 0.10, z)
        blaze = ss(1.15, 0.80, ax / np.interp(y, [7.0, 7.25, 7.62], [0.075, 0.060, 0.012]) + 0.5 * st) * ss(7.05, 7.12, y) * ss(7.66, 7.45, y) * (z > 0.4)
        brow = ss(1.2, 0.8, np.hypot((ax - 0.27) / 0.12, (y - 7.44 - 0.45 * (ax - 0.27)) / 0.036) + 0.4 * st) * (z > 0.3)
        light = np.clip(ss(line + 0.045, line - 0.045, y) * front + blaze + 0.75 * brow, 0, 1)
        eye = blob(P, (0.315, 7.225, 0.86), (0.21, 0.085, 0.3))
        tear = ss(1.2, 0.7, np.abs(ax - (0.20 - 0.085 * (z - 0.95))) / 0.040 + 0.5 * st) * ss(0.88, 0.96, z) * ss(1.50, 1.25, z) * ss(line - 0.01, line + 0.03, y)
        dark = 0.85 * eye + 0.42 * tear + 0.35 * blob(P, (0.10, 7.02, 1.60), (0.05, 0.05, 0.14)) * (1 - blaze)
        return val, light, np.clip(dark * (1 - 0.7 * brow), 0, 1), blob(P, (0, 7.035, 1.775), (0.105, 0.082, 0.085))

    h.paint = paint
    return h


def limbs(b, fig, to_hand, locks):
    """Arms, legs and trunk: (value, light, dark). Positions in decimetres."""
    from beasts import fur
    from form import around

    P = b["pos"] / 10.0
    f = P.reshape(-1, 3)
    sock, inner, best = np.zeros(len(f), "f4"), np.zeros(len(f), "f4"), np.full(len(f), 9.0)
    ragged = 0.10 * noise(b["pos"], 5.0, 31).reshape(-1) + 0.05 * noise(b["pos"], 14.0, 32).reshape(-1)
    for bone in ("upperarm", "lowerarm", "thigh", "calf"):
        for s in "lr":
            t, a, _, d = around(f, fig.J, bone, s)
            far = d + np.maximum(0, -t) + np.maximum(0, t - 1) * (0.3 if bone in SOCK else 1)
            hit = (far < best) & (f[:, 0] * (1 if s == "l" else -1) > 0)
            best[hit] = far[hit]
            inner[hit] = ss(70, 35, np.abs((a[hit] - (150 if "arm" in bone else 165) + 180) % 360 - 180)) * (0.75 if bone in ("upperarm", "thigh") else 0)
            sock[hit] = ss(-0.05, 0.07, t[hit] - SOCK[bone] + 2 * ragged[hit]) if bone in SOCK else 0
    sock, inner = sock.reshape(P.shape[:-1]), inner.reshape(P.shape[:-1])
    val, st = fur(b, (0, 40, 0), 1.6)
    hold = ss(0.9, -0.1, to_hand)
    val = val * (1 - 0.8 * hold) + 0.8 * hold * locks
    x, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
    trunk = ss(0.17, 0.13, x) * ss(0.95, 1.05, y)
    chest = ss(0.0, 0.04, z - fig.J["neck_01"][0][2]) * ss(0.100, 0.070, x + 0.02 * st)
    light = (inner * (1 - trunk) + trunk * chest) * (1 - sock)
    return val, light, sock


def brush(base, r_at, Hair, tip):
    """The tufts of the tail: those of the coat, or (tip) the white ones at its end.
    Seen from near there are half as many again, slimmer and three-sided. They stay whole:
    as bundles so many would cost twice as much, and thinned out they look chipped."""
    H = Hair(0.1)
    H.parting = near = hairs.FINE
    rng = np.random.default_rng(61)
    for row, t in enumerate(np.arange(0.35, 6.3, 0.32 if near else 0.40)):
        n = (11 if t < 5 else 8) + 3 * near
        for q in range(n):
            a = (q + 0.5 * (row % 2) + rng.uniform(-0.2, 0.2)) / n * 2 * np.pi
            white = t + rng.uniform(-0.35, 0.35) > 4.0
            o = np.array([np.cos(a), np.sin(a) * 0.92, np.sin(a) * -0.38])
            k, w = rng.uniform(0.85, 1.25), rng.uniform(0.85, 1.2)
            end = 0.62 if t > 5 else 0.95
            if white == tip:
                H.lock([base(t) + o * r_at(t) * 0.75, base(t + 0.55 * k) + o * r_at(t) * (1.25 * rng.uniform(0.96, 1.22) if near else 1.25), base(t + 1.30 * k) + o * r_at(t) * end], 0.047 * w * (0.80 if near else 1), n=4, seg=3 if near else 4, tip=0.04, cen=base(t) - o)
    return H.done()
