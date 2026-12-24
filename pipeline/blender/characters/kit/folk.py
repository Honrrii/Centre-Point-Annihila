"""Two peoples whose surface is neither fur nor hide: pangolin folk under lapped
scales, frog folk in bare wet skin. Heads are beasts.Head like any other; the
scales are real leaves of horn, laid row over row on head, limbs and tail.

One layer, "folk", paints what they are made of: a scale, the pad of a finger,
and the splayed foot of a frog.
"""
import numpy as np
from scipy.ndimage import gaussian_filter1d

import cloth
from cloth import noise
from heads import ss
from rast import tris

CELLS = {"scale": (0, 0), "pad": (1, 0), "foot": (0, 1)}


def cell(S, what):
    H = S // 2
    x, y = CELLS[what]
    return (x * H + 3, y * H + 3, H - 6)


# ---------------------------------------------------------------- one scale
ROWS = ((0.0, 0.66), (0.30, 0.98), (0.62, 0.84), (0.84, 0.46))  # along it, and how wide it is there


def leaf(at, lift, ridge):
    """One scale: a keeled leaf with a point. `at(u, s, h)` finds a place `u` along it
    from its root, `s` half widths aside and `h` off whatever it grows on."""
    P, uv = [], []
    for u, w in ROWS:
        for s in (-1, 0, 1):
            P.append(at(u, s * w, lift * u + (ridge if s == 0 else 0)))
            uv.append([0.5 + 0.5 * s * w, 0.02 + 0.96 * u])
    P.append(at(1.0, 0, lift * 0.94))
    uv.append([0.5, 0.98])
    P = np.array(P)
    F = [[i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3] for i in range(3) for j in range(2)] + [[9, 10, 12], [10, 11, 12]]
    up = at(0.5, 0, 0.02) - at(0.5, 0, 0)
    a, b, c = P[1], P[2], P[4]
    if np.cross(b - a, c - a) @ up < 0:
        F = [q[::-1] for q in F]
    return P, F, [[uv[k] for k in q] for q in F]


def gather(parts):
    P, F, uv, n = [], [], [], 0
    for p, f, u in parts:
        P.append(p)
        F += [[a + n for a in q] for q in f]
        uv += u
        n += len(p)
    return np.concatenate(P), F, uv


def paint(S):
    """(value, light, dark) of the layer, but for the foot, which is baked."""
    img = np.zeros((S, S, 3), "f4") + [0.5, 0, 0]
    H = S // 2
    v, u = np.mgrid[0:H, 0:H].astype("f4") / H
    v = 1 - v  # 0 at the root of a scale, 1 at its point
    ax = np.abs(u - 0.5) * 2
    wide = np.interp(v, [r[0] for r in ROWS] + [1.0], [r[1] for r in ROWS] + [0.0])
    side = np.clip(ax / np.maximum(wide, 0.02), 0, 1.2)
    n = lambda a, b, k: cloth.vn(np.stack([u * a, v * b, 0 * u], -1).astype("f4") + 9, k) - 0.5
    fan = n(5, 3, 2)
    fibre = n(70, 6, 3) + 0.6 * n(150, 14, 4)
    growth = np.sin((v * 1.0 - 0.22 * ax**2) * 2 * np.pi * 7 + 5 * fan)  # rings, bowed like the edge
    val = 0.40 + 0.20 * v + 0.10 * (0.5 - side) + 0.16 * fan + 0.10 * fibre + 0.022 * growth
    val += 0.16 * np.exp(-(((u - 0.5) / 0.030) ** 2)) * ss(1.0, 0.7, v)  # the keel catches the light
    val -= 0.10 * np.exp(-(((u - 0.535) / 0.035) ** 2)) * ss(1.0, 0.7, v)
    rim = np.maximum(ss(0.80, 0.93, side), ss(0.90, 0.96, v))
    val += 0.20 * rim * ss(0.10, 0.4, v)
    val -= 0.34 * ss(0.30, 0.0, v)  # in the shade of the row above
    chips = ss(0.10, 0.24, n(9, 7, 6) + 0.30 * side * v + 0.25 * v - 0.10)
    light = np.clip(0.55 * rim + 0.42 * chips * ss(0.35, 0.9, v), 0, 1)
    dark = 0.55 * ss(0.34, 0.05, v) + 0.25 * ss(0.16, 0.30, n(4, 5, 8))
    img[:H, :H] = np.stack([val, light, np.clip(dark, 0, 1)], -1)
    r = np.hypot(u - 0.5, v - 0.5) * 2
    img[:H, H:] = np.stack([0.62 + 0.16 * ss(0.9, 0.0, r) + 0.03 * n(20, 20, 5), 0 * u + ss(0.02, 0.30, v), 0 * u], -1)
    return np.clip(img, 0, 1)


# ------------------------------------------------------------------ heads
def mane(h, rows, wide, reach, lift, seed=5):
    """Scales over crown, nape and the sides of the neck. `rows` are (middle of the
    skull, which way the row faces, how far round it goes in degrees, its size, and how
    far it stands off the neck, to fall over what is worn there)."""
    rng = np.random.default_rng(seed)
    t = np.linspace(0, len(rows) - 1, 60)
    smooth = lambda v: gaussian_filter1d(np.interp(t, np.arange(len(rows)), v), 2.5, mode="nearest")
    C, A = (np.stack([smooth([r[i][k] for r in rows]) for k in range(3)], 1) for i in (0, 1))
    turn, big, stand = (smooth([r[i] for r in rows]) for i in (2, 3, 4))
    low = 5.35  # the neck ends there; below it the last of its shape goes on

    def hit(c, d):
        s = np.linspace(0.05, 1.9, 60)
        q = c + d * s[:, None]
        k = h.clay.at(np.c_[q[:, 0], np.maximum(q[:, 1], low), q[:, 2]])
        i = np.flatnonzero(k > 0)
        i = i[0] if len(i) else len(s) - 1
        return q[max(i - 1, 0)]

    def on(k, a):
        """Row k (0-59), a radians round it."""
        i = int(np.clip(k, 0, 59))
        up = A[i] / np.linalg.norm(A[i])
        return hit(C[i], up * np.cos(a) + np.array([1.0, 0, 0]) * np.sin(a))

    far = np.linalg.norm(np.diff(np.array([on(k, 0) for k in range(60)]), axis=0), axis=1)
    far = np.r_[0, np.cumsum(far)]
    parts, s, row = [], 0.0, 0
    while s < far[-1]:
        k = int(np.searchsorted(far, s))
        z = big[k]
        r = np.linalg.norm(on(k, 0.9) - C[k])
        step = wide * z * 1.62 / max(r, 0.3)
        m = int(np.radians(turn[k]) / step)
        for j in range(-m - 1, m + 1):
            a = (j + (0.5 if row % 2 else 0.0) + (0.0 if row % 2 else 0.0)) * step
            if abs(a) > np.radians(turn[k]) + 1e-6:
                continue
            jit = 0 if abs(a) < 1e-6 else 1  # the middle row lies true
            p = on(k, a)
            q = on(k + 6, a * 1.02)
            if np.linalg.norm(q - p) < 1e-3:
                q = p + [0, -1, 0]
            n = h.clay.normal(np.array([[p[0], max(p[1], low), p[2]]]))[0]
            d = (q - p) / np.linalg.norm(q - p) + np.array([0, -0.25, 0]) * ss(0.2, 1.2, abs(a)) + rng.normal(size=3) * 0.05 * jit
            d -= n * (d @ n)
            d /= np.linalg.norm(d)
            t = np.cross(d, n)
            L = reach * z * (1 + 0.12 * rng.uniform(-1, 1) * jit)
            w = wide * z * (1 + 0.08 * rng.uniform(-1, 1) * jit)
            up = lift * z * (1 + 0.35 * rng.uniform(-1, 1) * jit)

            def at(u, x, high, p=p, d=d, t=t, L=L, w=w, off=stand[k], more=stand[min(k + 8, 59)]):
                q = (p + d * (L * u) + t * (w * x))[None]
                drop = np.array([0, min(q[0, 1] - low, 0), 0])
                q = q - drop
                for _ in range(4):
                    q = q - h.clay.normal(q) * h.clay.at(q)[:, None]
                return (q + drop + h.clay.normal(q) * (high + off + (more - off) * u))[0]

            parts.append(leaf(at, up, 0.16 * w))
        s += reach * z * 0.50
        row += 1
    return gather(parts)


def pangolin(Head):
    """A long smooth wedge of a face under a hood of scales; no ears to be seen."""
    h = Head((0.385, 7.23, 0.755), 0.168, 0.50, "round", hinge=(6.90, 0.45), neck=6.2)
    c = h.clay
    c.ball((0, 7.30, 0.02), (0.74, 0.62, 0.90))
    c.ball((0.34, 7.02, 0.48), (0.36, 0.34, 0.48))
    c.limb((0, 7.20, 0.60), (0, 6.94, 1.88), 0.41, 0.135, 0.24)
    c.limb((0, 6.84, 0.55), (0, 6.855, 1.78), 0.30, 0.085, 0.12)
    c.ball((0, 6.945, 1.99), (0.120, 0.095, 0.080), 0.05)
    c.limb((0.20, 7.42, 0.90), (0.56, 7.44, 0.56), 0.07, 0.09, 0.14)
    c.limb((0, 7.00, -0.10), (0, 5.2, -0.14), 0.55, 0.62, 0.35)
    c.limb((0, 7.10, -0.45), (0, 5.4, -0.34), 0.50, 0.66, 0.35)  # what carries the hood
    h.sockets(1.02, 0.52, 0.48, 11)
    h.slit([(0, 6.815, 1.95), (0.09, 6.815, 1.80), (0.19, 6.82, 1.38), (0.29, 6.87, 1.05), (0.36, 6.95, 0.86)], 0.020)
    c.ball((0.056, 6.945, 2.06), (0.028, 0.024, 0.05), 0.02, cut=True)
    v = lambda y, z: np.array([0, y, z], float)
    h.mane = mane(h, [
        (v(7.12, 0.55), v(0.56, 0.83), 9, 0.66, 0), (v(7.15, 0.42), v(0.74, 0.67), 30, 0.74, 0), (v(7.20, 0.20), v(0.97, 0.24), 62, 0.86, 0), (v(7.18, 0.0), v(0.86, -0.50), 88, 0.98, 0), (v(7.00, -0.10), v(0.30, -0.95), 104, 1.08, 0),
        (v(6.60, -0.14), v(0.04, -1.0), 118, 1.15, 0.02), (v(6.12, -0.16), v(0.04, -1.0), 122, 1.24, 0.08), (v(5.70, -0.18), v(0.04, -1.0), 118, 1.32, 0.24), (v(5.30, -0.20), v(0.04, -1.0), 112, 1.36, 0.44)], 0.165, 0.50, 0.105)
    h.tail = (None, None, "shingles")
    h.limbs, h.feet = "shingle", "claw"

    def paint(b):
        from beasts import blob, scales

        P = b["pos"]
        ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
        val, _ = scales(b, 0.075)
        val = val + 0.07 * ss(0.0, 0.25, noise(P, 2.2, 5))
        hood = np.clip(ss(7.40, 7.55, y + 0.25 * ss(0.30, 0.0, ax) * ss(1.5, 0.7, z)) + ss(0.25, -0.1, z - 0.04 * (7.2 - y)), 0, 1)  # what lies under or beside the scales
        throat = ss(6.86, 6.66, y) * ss(-0.2, 0.2, z)
        light = np.clip((0.70 * ss(7.30, 6.95, y) + 0.9 * throat) * (1 - hood) + 0.30 * blob(P, (0.40, 7.44, 0.8), (0.25, 0.07, 0.3)), 0, 1)
        row = np.abs(np.sin((y - 0.55 * ax) * 13)) * ss(6.62, 6.50, y) * ss(0.55, 0.40, ax) * (z > 0)  # chevrons down the throat
        val = val - 0.16 * ss(0.30, 0.05, row) * ss(6.62, 6.50, y) * ss(0.55, 0.40, ax) * (z > 0)
        lid = 0.75 * blob(P, (0.39, 7.23, 0.85), (0.185, 0.115, 0.3))
        nose = blob(P, (0, 6.95, 2.05), (0.14, 0.11, 0.12))
        return val, light, np.clip(0.35 * hood + lid, 0, 1), np.clip(1.25 * nose, 0, 1)

    h.paint = paint
    return h


def frog(Head):
    """A flat broad skull that is mostly mouth, with the eyes riding on top."""
    h = Head((0.60, 7.44, 0.50), 0.290, 0.62, "level", hinge=(6.98, 0.10), neck=6.35)
    c = h.clay
    c.ball((0, 7.02, 0.05), (0.98, 0.52, 0.92))
    c.ball((0, 7.02, 0.70), (0.78, 0.34, 0.62), 0.16)
    c.ball((0, 6.76, 0.45), (0.84, 0.34, 0.80), 0.14)
    c.ball((0.60, 7.42, 0.40), (0.35, 0.36, 0.37), 0.13)
    c.ball((0.80, 6.92, 0.10), (0.20, 0.22, 0.30), 0.12)  # where the jaw is hung
    c.limb((0, 6.75, -0.10), (0, 5.2, -0.10), 0.74, 0.74, 0.35)
    c.ball((0, 6.50, 0.34), (0.60, 0.42, 0.52), 0.25)
    # the drum of the ear
    c.ball((0.850, 7.16, -0.16), (0.06, 0.150, 0.150), 0.05)
    c.ball((0.935, 7.16, -0.16), (0.045, 0.115, 0.115), 0.02, cut=True)
    h.sockets(1.05, 0.40, 0.72, 0)
    h.slit([(0, 6.90, 1.34), (0.26, 6.895, 1.27), (0.52, 6.90, 1.04), (0.74, 6.95, 0.68), (0.88, 7.02, 0.30), (0.91, 7.05, 0.14)], 0.030)
    c.ball((0.155, 7.16, 1.20), (0.034, 0.030, 0.06), 0.03, cut=True)
    h.limbs, h.feet = "wet", "splay"

    def paint(b):
        from beasts import blob

        P = b["pos"]
        ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
        val, dark = wet(P, b["nr"], b["open"])
        lip = np.interp(ax, [0, 0.52, 0.76, 0.90, 1.0], [6.90, 6.90, 6.95, 7.03, 7.05])
        light = ss(lip + 0.050, lip + 0.005, y) * ss(-0.45, -0.15, z)
        band = np.exp(-(((y - (7.24 - 0.75 * ss(0.05, -1.0, z))) / 0.085) ** 2)) * ss(0.40, 0.15, z) * ss(-1.1, -0.6, z)  # a pale line from the lip back over the shoulder
        light = np.clip(np.maximum(light, 0.9 * band * (ax > 0.4)), 0, 1)
        val = val + 0.10 * ss(0.05, 0.0, np.abs(y - lip - 0.035)) * (z > 0.05) + 0.06 * light
        drum = ss(0.17, 0.13, np.hypot(y - 7.16, z + 0.16)) * (ax > 0.80)
        dark = dark * (1 - light) * (1 - 0.7 * blob(P, (0, 7.05, 1.2), (0.5, 0.3, 0.3))) + 0.35 * drum + 0.75 * blob(P, (0.60, 7.44, 0.64), (0.30, 0.16, 0.26)) * 0.6
        hole = blob(P, (0.155, 7.17, 1.22), (0.040, 0.032, 0.07))
        return val, light, np.clip(dark, 0, 1), np.clip(hole, 0, 1) * 0.8

    h.paint = paint
    return h


def wet(P, nr, open_):
    """Bare wet skin: fine grain, a few warts, and blotches of the darker colour."""
    grain = noise(P, 22, 5)
    warts = ss(0.24, 0.34, noise(P, 8.5, 12))
    val = 0.50 + 0.11 * nr[..., 1] + 0.45 * (open_ - 0.80) + 0.05 * grain + 0.07 * warts + 0.05 * noise(P, 2.0, 3)
    blot = noise(P, 2.6, 31) + 0.45 * noise(P, 7.0, 32)
    dark = ss(0.12, 0.20, blot) * (0.75 + 0.25 * noise(P, 14, 33))
    return val, np.clip(dark, 0, 1)


# ------------------------------------------------------------------ limbs
def limbs(kind, b, fig, dist):
    """Arms, legs and trunk, painted: (value, light, dark). Positions in decimetres."""
    from coats import pelt
    from form import around

    P = b["pos"] / 10.0
    f = P.reshape(-1, 3)
    inner, best = np.zeros(len(f), "f4"), np.full(len(f), 9.0)
    for bone in ("upperarm", "lowerarm", "thigh", "calf"):
        for s in "lr":
            t, a, _, d = around(f, fig.J, bone, s)
            far = d + np.maximum(0, -t) + np.maximum(0, t - 1) * (0.3 if bone in ("lowerarm", "calf") else 1)
            hit = (far < best) & (f[:, 0] * (1 if s == "l" else -1) > 0)
            best[hit] = far[hit]
            mid = 150 if "arm" in bone else 165
            off = np.abs((a[hit] - mid + 180) % 360 - 180)
            inner[hit] = ss(80, 45, off)
    inner = inner.reshape(P.shape[:-1])
    trunk = ss(0.17, 0.13, np.abs(P[..., 0])) * ss(0.95, 1.05, P[..., 1])
    inner = inner * (1 - trunk) + trunk * ss(0.0, 0.04, P[..., 2] - fig.J["neck_01"][0][2]) * ss(0.115, 0.075, np.abs(P[..., 0]))
    hand = np.abs(P[..., 0]) - abs(fig.J["hand_l"][0][0])
    if kind == "shingle":
        on = pelt(P, fig, "shingle")
        from beasts import scales

        fine, _ = scales(b, 0.13)
        small = np.maximum(ss(-0.02, 0.05, hand), 0.85 * inner)
        val = on * (1 - small) + fine * small
        dark = 0.45 * ss(0.36, 0.22, on) * (1 - small)
        light = np.clip(0.75 * inner + 0.40 * ss(0.62, 0.74, on) * (1 - small), 0, 1)
        return val, light, dark
    val, dark = wet(b["pos"], b["nr"], b["open"])
    light = np.maximum(inner, 0.85 * ss(0.030, 0.012, dist / 10.0))
    return val + 0.05 * light, light, dark * (1 - light)


# ------------------------------------------------------------------- tail
# Points of a heavy tail, in units of a figure of size 1, from the base of the spine
# back and down until it lies on the ground, and how thick it is there.
LINE = np.array([[0, 0, 0], [0, -0.21, -0.20], [0, -0.47, -0.40], [0, -0.70, -0.64], [0, -0.835, -0.92], [0, -0.900, -1.20]])
THICK = [0.118, 0.116, 0.100, 0.078, 0.050, 0.010]


def tail():
    """The core of it as (points, faces, UVs), then its scales, then each point's share along the bones."""
    from beasts import tube

    t = np.linspace(0, 5, 61)
    line = np.stack([np.interp(t, np.arange(6), LINE[:, k]) for k in range(3)], 1)
    line = gaussian_filter1d(np.concatenate([line[:1] + [[0, 0.02 * i / 10, 0.10 * i / 10] for i in range(10, 0, -1)], line]), 4, axis=0, mode="nearest")
    t = np.r_[np.linspace(-0.4, 0, 10, endpoint=False), t]
    r = np.interp(t, np.arange(6), THICK)
    r[t < 0] *= np.linspace(0.70, 1, (t < 0).sum())
    core = tube(line[::4], r[::4] * 0.94, 18, 10, up=(1, 0, 0))
    T = np.gradient(line, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
    pick = lambda A, s: np.array([np.interp(s, far, A[:, k]) for k in range(3)])

    def place(s, a, h):
        d = pick(T, s)
        up = np.array([0, 1.0, 0]) - d * d[1]
        up /= np.linalg.norm(up)
        rr = np.interp(s, far, r) + h
        return pick(line, s) + (up * np.cos(a) + np.array([1.0, 0, 0]) * np.sin(a)) * rr

    parts, s, row = [], 0.02, 0
    while s < far[-1] - 0.05:
        rr = np.interp(s, far, r)
        n = 9 if rr > 0.085 else 8 if rr > 0.06 else 7 if rr > 0.04 else 5
        L = 0.050 + 1.05 * rr
        for j in range(n):
            a = (j + 0.5 * (row % 2)) / n * 2 * np.pi
            w = 1.28 * np.pi / n
            at = lambda u, x, h, s=s, a=a, w=w, L=L: place(min(s + L * u, far[-1] + 0.02), a + w * x, h)
            parts.append(leaf(at, 0.10 * rr + 0.006, 0.06 * rr))
        s += L * 0.50
        row += 1
    return core, gather(parts)


def along_tail(P):
    """Which piece of the tail each point belongs to, 0 to 5."""
    t = np.linspace(0, 5, 251)
    line = np.stack([np.interp(t, np.arange(6), LINE[:, k]) for k in range(3)], 1)
    from scipy.spatial import cKDTree

    d = LINE[1] / np.linalg.norm(LINE[1])
    return np.where(P @ d < 0, 0.0, t[cKDTree(line).query(P)[1]])


# -------------------------------------------------------------- on the body
def shingles(fig, bone, rows, n, spread, length, lift, seed):
    """Rows of scales pointing down a limb."""
    from coats import Limb

    out = []
    for s in "lr":
        rng = np.random.default_rng(seed)
        L = Limb(fig, bone, s)
        ln = np.linalg.norm(L.b - L.a) / fig.size
        parts = []
        for i, t in enumerate(rows):
            m = n - i % 2
            for j in range(m):
                a = spread[0] + (spread[1] - spread[0]) * (j + 0.5 + 0.5 * (i % 2)) / n + rng.uniform(-2, 2)
                e = 0.72 + 0.28 * np.sin(np.pi * (j + 0.5) / m)
                w = 0.80 * abs(spread[1] - spread[0]) / n
                q = length * e * rng.uniform(0.93, 1.07) / ln

                def at(u, x, h, t=t, a=a, w=w, q=q):
                    k = t + q * u
                    over = max(k - 1.0, 0) * ln * fig.size
                    return L.at(min(k, 1.0), a + w * x, h) + L.ax * over

                parts.append(leaf(at, lift, 0.0035))
        out.append((*gather(parts), f"{bone}_{s}"))
    return out


def pads(fig, r=0.0118):
    """Round pads at the ends of four fingers."""
    out = []
    for s in "lr":
        for q in ("index", "middle", "ring", "thumb"):
            a, b = fig.J[f"{q}_03_{s}"]
            d = (b - a) / np.linalg.norm(b - a)
            c = b - d * 0.004 * fig.size
            x = np.cross(d, [0.3, 1, 0.2])
            x /= np.linalg.norm(x)
            y = np.cross(d, x)
            P, F, uv, m = [], [], [], 7
            for i, (h, k) in enumerate(((-1.0, 0.45), (-0.45, 0.92), (0.25, 1.0), (0.80, 0.60))):
                for j in range(m):
                    g = j / m * 2 * np.pi
                    P.append(c + (d * h * 0.95 + (x * np.cos(g) + y * np.sin(g)) * k) * r * fig.size)
            P.append(c + d * r * 1.02 * fig.size)
            for i in range(3):
                for j in range(m):
                    k = (j + 1) % m
                    F.append([i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j])
                    uv.append([[0.35 + 0.3 * j / m, 0.10 + 0.2 * i], [0.35 + 0.3 * (j + 1) / m, 0.10 + 0.2 * i], [0.35 + 0.3 * (j + 1) / m, 0.3 + 0.2 * i], [0.35 + 0.3 * j / m, 0.3 + 0.2 * i]])
            for j in range(m):
                F.append([3 * m + j, 3 * m + (j + 1) % m, 4 * m])
                uv.append([[0.4, 0.7], [0.6, 0.7], [0.5, 0.8]])
            P = np.array(P)
            t = tris(F)
            if (np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]]) * (P[t].mean(1) - c)).sum() < 0:
                F, uv = [f[::-1] for f in F], [u[::-1] for u in uv]
            out.append((P, F, uv, f"{q}_03_{s}"))
    return out


def splay(c):
    """A frog's foot in beasts.foot_clay's space: five long toes, webbed, with pads."""
    B = lambda p, r, k=0.05, **q: c.ball(p, r, k, both=False, **q)
    L = lambda a, b, ra, rb, k=0.05, **q: c.limb(a, b, ra, rb, k, both=False, **q)
    heel = np.array([0, 0.12, 0.16])
    for i, (a, n) in enumerate(((-46, 0.62), (-24, 0.86), (-2, 1.00), (20, 0.90), (42, 0.66))):
        d = np.array([np.sin(np.radians(a)) * 0.95, 0, np.cos(np.radians(a))])
        t = heel * [1, 0, 1] + d * n
        L(heel + d * 0.10, heel * [1, 0.55, 1] + d * n * 0.55, 0.085, 0.052, 0.05)
        L(heel * [1, 0.55, 1] + d * n * 0.55, t + [0, 0.045, 0], 0.052, 0.034, 0.03)
        B(t + [0, 0.048, 0], (0.066, 0.052, 0.066), 0.02)
    B((0, 0.030, 0.52), (0.40, 0.030, 0.34), 0.03)  # the web
    L(heel + [0, 0.03, 0.02], (0, 0.70, 0.12), 0.115, 0.150, 0.12)


def foot_paint(b):
    P = b["pos"]
    val, dark = wet(P * 2.0, b["nr"], b["open"])
    d = P - [0, 0, 0.16]
    r = np.hypot(d[..., 0], d[..., 2])
    toe = np.min([np.hypot(P[..., 0] - np.sin(np.radians(a)) * 0.95 * n, P[..., 2] - 0.16 - np.cos(np.radians(a)) * n) for a, n in ((-46, 0.62), (-24, 0.86), (-2, 1.00), (20, 0.90), (42, 0.66))], 0)
    web = ss(0.075, 0.050, P[..., 1]) * ss(0.2, 0.35, r)
    light = np.clip(np.maximum(ss(0.10, 0.07, toe), 0.65 * web), 0, 1)
    return val + 0.10 * ss(0.10, 0.06, toe) - 0.05 * web, light, dark * (1 - light) * ss(0.02, 0.10, P[..., 1])
