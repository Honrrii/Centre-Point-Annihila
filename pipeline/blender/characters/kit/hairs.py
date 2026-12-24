"""Hair and beards for the kit, laid as sculpted locks on the canonical head.

Same space as heads.canonical(): decimetres, y up, eyes at y 7.24, face +z.
Every style is a list of tapered tubes over a close cap. `fit` moves a style
onto another head by matching the skull's width, height and depth.
"""
import functools

import numpy as np
from scipy.interpolate import CubicSpline

from heads import BODY, canonical, ss
from rast import tris, vnormals

C0 = np.array([0, 7.55, 0.16])
R0 = np.array([0.93, 0.93, 1.13])
rng = np.random.default_rng(11)
own = np.random.default_rng(7)
FINE = False  # locks as bundles, for people seen from very near


def around(az, el, h=0.0):
    """A point on a plain ellipsoid round the skull, wide enough to clear the ears."""
    a, e = np.radians(az), np.radians(el)
    return C0 + R0 * (1 + h) * np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])


@functools.lru_cache(None)
def scalp():
    """The canonical skin from the neck up, without its ears."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree

    N = canonical()
    ear = (np.abs(N[:, 0]) > 0.80) & (N[:, 1] < 7.45)
    return BVHTree.FromPolygons([Vector(p) for p in N], [list(q) for q in BODY if N[q][:, 1].min() > 5.9 and not ear[q].any()])


@functools.lru_cache(None)
def skin_grid():
    """How far the skin lies from the middle of the skull, as a share of the ellipsoid."""
    from mathutils import Vector
    from scipy.ndimage import gaussian_filter

    G = np.full((72, 37), np.nan)
    for i in range(72):
        for j in range(37):
            p = around(i * 5, j * 5 - 90) - C0
            r = np.linalg.norm(p)
            q = scalp().ray_cast(Vector(C0 + p / r * 2.5), Vector(-p / r), 2.5)[0]
            if q is not None and np.linalg.norm(np.array(q) - C0) < 1.25 * r:
                G[i, j] = np.linalg.norm(np.array(q) - C0) / r
    known = np.isfinite(G)  # holes, such as where an ear was, take after their neighbours
    a = gaussian_filter(np.where(known, G, 0), 2.0, mode=("wrap", "nearest"))
    b = gaussian_filter(known.astype(float), 2.0, mode=("wrap", "nearest"))
    G = np.where(known, G, a / np.maximum(b, 1e-6))
    return np.clip(gaussian_filter(G, 0.6, mode=("wrap", "nearest")), 0.6, 1.15)


def on(az, el, h=0.0):
    """A point over the skull: azimuth 0 = front, 90 = her left; elevation 90 = top.
    `h` 0 is the skin itself."""
    from scipy.ndimage import map_coordinates

    if el > 90:
        az, el = az + 180, 180 - el
    at = [[(az % 360) / 5], [(el + 90) / 5]]
    return C0 + (around(az, el) - C0) * (map_coordinates(skin_grid(), at, order=1, mode="grid-wrap")[0] + h)


# Where hair begins, on her left: forehead, temple, in front of the ear, over it, nape.
LINE = np.array([
    (0.00, 7.96, 1.3), (0.25, 7.98, 1.2), (0.42, 7.95, 1.12), (0.54, 7.86, 1.05), (0.63, 7.73, 0.98), (0.68, 7.58, 0.93),
    (0.73, 7.42, 0.88), (0.75, 7.26, 0.83), (0.76, 7.10, 0.77), (0.77, 6.98, 0.70), (0.78, 7.05, 0.64), (0.80, 7.26, 0.60),
    (0.79, 7.42, 0.50), (0.79, 7.47, 0.36), (0.78, 7.41, 0.20), (0.74, 7.24, 0.08), (0.66, 7.02, 0.00), (0.52, 6.82, -0.10),
    (0.32, 6.68, -0.20), (0.00, 6.64, -0.28),
])  # fmt: skip


@functools.lru_cache(None)
def contour():
    """LINE laid on the skin and drawn fine, from the forehead to the nape."""
    from mathutils import Vector

    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(LINE, axis=0), axis=1))]
    return np.array([scalp().find_nearest(Vector(p))[0] for p in CubicSpline(t, LINE)(np.linspace(0, t[-1], 400))])


def turned(P):
    """Azimuth and elevation of points."""
    d = (np.asarray(P) - C0) / R0
    d = d / np.linalg.norm(d, axis=-1, keepdims=True)
    return np.degrees(np.arctan2(d[..., 0], d[..., 2])), np.degrees(np.arcsin(np.clip(d[..., 1], -1, 1)))


def natural(az):
    """Elevation of the natural hairline at an azimuth."""
    a, e = turned(contour())
    return np.interp(np.abs((np.asarray(az) + 180) % 360 - 180), np.maximum.accumulate(a), e)


def inside(P, along=False):
    """Decimetres from the natural hairline, more than 0 where hair grows;
    and with `along`, where on the line the nearest point is, in decimetres too."""
    from scipy.spatial import cKDTree

    Q = np.array(P, float).reshape(-1, 3)
    Q[:, 0] = np.abs(Q[:, 0])
    d, i = cKDTree(contour()).query(Q)
    az, el = turned(Q)
    d = np.where(el > natural(az), d, -d).reshape(np.shape(P)[:-1])
    if not along:
        return d
    far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(contour(), axis=0), axis=1))]
    return d, far[i].reshape(d.shape)


def spline(p, n):
    p = np.array(p, float)
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1) ** 0.5)]
    return CubicSpline(t / t[-1], p, bc_type="natural")(np.linspace(0, 1, n))


class Hair:
    def __init__(o, unit=1.0, wild=True):
        """`unit` is a decimetre in the lengths used; without `wild` no hair lies loose,
        so the same locks on another body have the same points."""
        o.P, o.F, o.uv, o.hang, o.n = [], [], [], [], 0
        o.unit, o.wild = unit, wild
        o.parting = False
        o.plaits = []  # of each: its middle line, and which points are its own

    def lock(o, pts, w, th=None, n=8, seg=6, root=0.5, tip=0.08, peak=0.4, cen=C0, strip=None, hang=0.0, sharp=0.8):
        """A tapered tube flattened against the head. `hang` marks how loose it is; above 1,
        `sharp` draws the end out into a point."""
        if FINE and not o.parting:
            return o.bundle(pts, w, th, n, seg, root, tip, peak, cen, strip, hang, sharp)
        C = spline(pts, n)
        s = np.linspace(0, 1, n)
        th = w * 0.62 if th is None else th
        prof = np.where(
            s < peak,
            root + (1 - root) * np.sin(s / peak * np.pi / 2),
            tip + (1 - tip) * np.cos((s - peak) / (1 - peak) * np.pi / 2).clip(0) ** sharp,
        )
        T = np.gradient(C, axis=0)
        T /= np.linalg.norm(T, axis=1, keepdims=True)
        up = C - cen
        S = np.cross(T, up)
        S /= np.linalg.norm(S, axis=1, keepdims=True) + 1e-9
        up = np.cross(S, T)
        strip = rng.integers(0, 6) if strip is None else strip
        a = np.arange(seg) / seg * 2 * np.pi + (np.pi / 2 if seg == 3 else np.pi / seg)  # three sides: a ridge, flat below
        P = C[:, None] + S[:, None] * (np.cos(a)[None, :, None] * (w * prof)[:, None, None])
        P = P + up[:, None] * (np.sin(a)[None, :, None] * (th * (0.35 + 0.65 * prof))[:, None, None])
        for i in range(n - 1):
            for j in range(seg):
                q = [i * seg + j, (i + 1) * seg + j, (i + 1) * seg + (j + 1) % seg, i * seg + (j + 1) % seg]
                o.F.append([o.n + k for k in q])
                o.uv.append([[(strip + 0.06 + 0.88 * (0.5 + 0.5 * np.cos(a[k % seg]))) / 8, 0.03 + 0.94 * (k // seg) / (n - 1)] for k in q])
        for e, r in ((0, 1), (n - 1, -1)):
            q = [e * seg + j for j in range(seg)][::r]
            o.F.append([o.n + k for k in q])
            o.uv.append([[(strip + 0.5) / 8, 0.03 + 0.94 * e / (n - 1)]] * seg)
        o.P.append(P.reshape(-1, 3))
        o.hang.append(np.repeat(hang * s, seg))
        o.n += n * seg

    def bundle(o, pts, w, th, n, seg, root, tip, peak, cen, strip, hang, sharp):
        """One lock as a lock really is: smaller ones side by side that part toward
        their ends, and now and then a hair or two that lies as it likes."""
        n = int(round(n * 1.35)) + 1
        C = spline(pts, n)
        s = np.linspace(0, 1, n)
        th = w * 0.62 if th is None else th
        T = np.gradient(C, axis=0)
        T /= np.linalg.norm(T, axis=1, keepdims=True)
        S = np.cross(T, C - cen)
        S /= np.linalg.norm(S, axis=1, keepdims=True) + 1e-9
        up = np.cross(S, T)
        far = np.linalg.norm(np.diff(C, axis=0), axis=1).sum()
        m = 1 if w < 0.075 * o.unit else (3 if w < 0.15 * o.unit else 4)
        o.parting = True
        for j in range(m):
            at = (j - (m - 1) / 2) / max(m - 1, 1) * 2  # -1 to 1 across
            r = own.uniform(-1, 1, 5)
            across = at * w * 0.62 * (0.62 + 0.38 * np.sin(np.pi * np.clip(s / 0.9, 0, 1))) + w * 0.13 * r[0] * np.sin(s * 5.5 + 3 * r[1]) * s
            high = -abs(at) * th * 0.45 + th * (0.16 * r[2] + 0.20 * r[3] * s) * ss(0.0, 0.25, s)
            end = 1 - 0.13 * (0.5 + 0.5 * r[4]) * (tip < 0.3)  # not all are as long
            u = s * end
            P = np.stack([np.interp(u, s, (C + S * across[:, None] + up * high[:, None])[:, k]) for k in range(3)], 1)
            k = 1.0 if m == 1 else (0.60 if m == 3 else 0.50)
            o.lock(P, w * k, th * (0.72 if m > 1 else 1), n=n, seg=5 if o.unit == 1 else 3, root=root, tip=tip if tip >= 0.3 else 0.03, peak=peak, cen=cen, strip=strip, hang=hang, sharp=sharp)
        if o.wild and m > 1 and own.random() < 0.25 and far > 0.5:
            r = own.uniform(-1, 1, 3)
            lift = (0.35 + 0.35 * r[0]) * th * np.sin(np.pi * s) + 0.10 * s**2 * (1 + r[1])
            P = C + up * (th * 0.5 + lift)[:, None] + S * (r[2] * w * (0.4 + 0.7 * s))[:, None]
            o.lock(P[1:], 0.012, 0.010, n=n - 1, seg=3, root=0.6, tip=0.15, peak=0.4, cen=cen, hang=hang)
        o.parting = False

    def ball(o, c, r, nu=12, nv=7, strip=6):
        """A closed mass."""
        P = np.zeros((nu, nv, 3))
        for i in range(nu):
            for j in range(nv):
                a, e = np.radians(i / nu * 360 - 180), np.radians(90 - 180 * j / (nv - 1))
                P[i, j] = c + r * np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])
        o.shell(P, strip)

    def shell(o, P, strip=6):
        nu, nv = P.shape[:2]
        for i in range(nu):
            for j in range(nv - 1):
                q = [(i, j), (i, j + 1), ((i + 1) % nu, j + 1), ((i + 1) % nu, j)]
                o.F.append([o.n + a * nv + b for a, b in q])
                o.uv.append([[(strip + 0.1 + 0.8 * abs(2 * a / nu - 1)) / 8, 0.05 + 0.9 * b / (nv - 1)] for a, b in q])
        o.P.append(P.reshape(-1, 3))
        o.hang.append(np.zeros(nu * nv))
        o.n += nu * nv

    def cap(o, h=0.03, up=2.0, nape=-90, nv=7):
        """The mass under the locks: over the skin, and into it along the hairline."""
        half = [0, 14, 28, 38, 45, 50, 55, 61, 67, 78, 90, 100, 115, 140]
        az = [-180, *[-a for a in half[:0:-1]], *half]
        P = np.zeros((len(az), nv, 3))
        for i, a in enumerate(az):
            lo = max(float(natural(a)) + up, nape)
            for j in range(nv):
                t = j / (nv - 1)
                P[i, j] = on(a, 90 + (lo - 90) * t, h * (1 - t**6) - 0.012 * t**6)
        o.shell(P)

    def done(o, shade=True):
        P = np.concatenate(o.P)
        return dict(P=P, ao=openness(P, o.F, o.unit) if shade else None, F=o.F, uv=o.uv, hang=np.concatenate(o.hang), plaits=o.plaits)


def openness(P, F, unit=1.0):
    """How open each point lies: hair under hair is dark, which is what tells one
    lock from the next."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree

    T = tris(F)
    tree = BVHTree.FromPolygons([Vector(p) for p in P], T.tolist())
    n = vnormals(P, T)
    turn = np.random.default_rng(3).normal(size=(14, 3))
    turn /= np.linalg.norm(turn, axis=1, keepdims=True)
    out = np.ones(len(P))
    for i, p in enumerate(P):
        hits = sum(tree.ray_cast(Vector(p + n[i] * 0.012 * unit), Vector(k), 0.35 * unit)[0] is not None for k in n[i] * 1.1 + turn)
        out[i] = 1 - hits / len(turn)
    return 0.22 + 0.78 * out


STYLES = {}


def style(fn):
    STYLES[fn.__name__] = fn
    return fn


def fine(fn):
    """A style with its locks as bundles."""
    global FINE, own
    FINE, own = True, np.random.default_rng(7)
    try:
        return fn()
    finally:
        FINE = False


def twice(fn):
    """A style as one list of points with two surfaces, whole locks and bundles, the
    second as (faces, UVs) for add_piece."""
    d, f = fn(), fine(fn)
    n = len(d["P"])
    F = [[a + n for a in q] for q in f["F"]]
    both = {k: np.concatenate([d[k], f[k]]) for k in ("P", "hang", "ao")}
    return dict(d, **both, plaits=d["plaits"] + [(c, slice(o.start + n, o.stop + n)) for c, o in f["plaits"]], all=d["F"] + F), (F, f["uv"])


FRONT, EAR = 0.40, 0.56  # shares of the contour: sideburn's tip, top of the ear


def root(t, h=-0.01, into=1.0):
    """A point on the hairline, `t` 0 at the forehead's middle and 1 at the nape."""
    C = contour()
    az, el = turned(C[int(round(t * (len(C) - 1)))])
    if t > 0.97:
        az = 180.0
    return az, el + into, h


def drawn(h, ends, up=0.05, w=0.17, rows=12, tip=0.3, flat=0.55, n=9):
    """Hair drawn back from forehead, temples and sideburns. `ends(s, t)` gives the last points."""
    for k in range(rows):
        t = (k + 0.35) / (rows - 0.4)
        az, el, _ = root(FRONT * t)
        ww = w * (0.92 + 0.16 * (k % 2)) * (1 - 0.25 * t)
        for s in (1, -1):
            h.lock(
                [
                    on(s * az, el, -0.015),
                    on(s * (az + 3 + 8 * t), el + 12 + 5 * t, 0.045 + up * (1 - t)),
                    on(s * (26 + 68 * t), 78 - 66 * t, 0.075 + up * 0.8 * (1 - t) + 0.015 * (k % 2)),
                    *ends(s, t),
                ],
                ww, ww * flat, n=n, root=0.42, tip=tip, peak=0.35,
            )


def lifted(h, end, rows=7, w=0.16, tip=0.4):
    """Hair drawn up from behind the ears and the nape to one place."""
    for k in range(rows):
        t = k / (rows - 1)
        az, el, _ = root(EAR + 0.04 + (0.96 - EAR) * t)
        for s in (1, -1) if k < rows - 1 else (1,):
            h.lock([on(s * az, el, -0.015), on(s * (az + 5 * (1 - t)), el + 20, 0.05), on(s * (az * 0.6 + 72), (el + 20 + 40) / 2, 0.075), end], w, w * 0.55, n=8, root=0.45, tip=tip)


def behind(h, down=0.0, w=0.12):
    """Short hair over and behind the ear, combed back."""
    for k in range(5):
        az, el, _ = root(EAR - 0.08 + 0.055 * k)
        for s in (1, -1):
            h.lock([on(s * (az - 3), el + 1, -0.015), on(s * (az + 9), el + 7, 0.035), on(s * (az + 24), el + 2 - down, 0.05), on(s * (az + 40), el - 8 - 2 * down, 0.03)], w, w * 0.55, n=7, root=0.4, tip=0.2)


@style
def cropped():
    """Short, with volume on top."""
    h = Hair()
    h.cap(0.05)
    for ring, (e, m, L) in enumerate(((78, 7, 30), (60, 12, 30), (42, 15, 26), (26, 17, 22), (10, 15, 20), (-8, 11, 20), (-26, 9, 20), (-44, 7, 18))):
        for i in range(m):
            az = (i + 0.5 * (ring % 2)) / m * 360 - 180
            low = float(natural(az))
            if e < low + 3:
                continue
            fwd = 1 if abs(az) < 60 else 0
            e2 = max(e - L * (0.7 if fwd else 1), low - 3)
            twist = 10 * np.sign(az + 0.01) * (1 - fwd) + 12 * fwd
            tall = 0.13 - 0.013 * ring
            h.lock([on(az - twist * 0.5, e + 9, 0.03), on(az, (e + e2) / 2 + 4, max(tall, 0.05)), on(az + twist, e2, 0.02)], 0.17, 0.095, n=5, seg=5, tip=0.10, root=0.6)
    for s in (1, -1):  # sideburns
        for a, e, l in ((50, 6, 20), (55, -4, 20), (60, -12, 17)):
            h.lock([on(s * (a + 6), e + 14, 0.02), on(s * (a + 2), e, 0.035), on(s * (a + 1), e - l, -0.005)], 0.085, 0.05, n=5, seg=5, tip=0.10, root=0.5)
    return h.done()


@style
def side_part():
    h = Hair()
    h.cap(0.04)
    part = 24
    for k in range(9):  # the big sweep across, from the parting
        t = k / 8
        e0 = float(natural(part)) + 2 + 56 * t
        a, e, _ = root(FRONT * (0.36 + 0.60 * t))
        back = max(0.0, t - 0.25) / 0.75
        h.lock(
            [on(part - 2, e0, 0.0), on(-4 - 40 * t, e0 + 12 - 8 * t, 0.17 - 0.06 * t), on(-(a + 2 + 62 * back), 30 - 10 * back, 0.13 - 0.02 * t), on(-(a + 14 + 78 * back), 4 - 6 * back, 0.085), on(-(96 + 66 * back), -18 - 16 * back, 0.03)],
            0.19, 0.11, n=10, root=0.35, tip=0.12,
        )
    for k in range(6):
        t = k / 5
        e0 = float(natural(part)) + 2 + 56 * t
        h.lock([on(part + 2, e0, 0.0), on(part + 18 + 26 * t, e0 - 6 - 10 * t, 0.085), on(64 + 50 * t, 14 + 4 * t, 0.08), on(94 + 56 * t, -14 - 18 * t, 0.03)], 0.17, 0.10, n=8, root=0.35, tip=0.12)
    for s in (1, -1):  # temples and sideburns, combed back over the ear
        for k in range(5):
            a, e, _ = root(FRONT * (0.52 + 0.105 * k))
            h.lock([on(s * a, e, -0.015), on(s * (a + 7), e + 11, 0.04), on(s * (82 + 3 * k), 6 - 2 * k, 0.055), on(s * 112, -16 - 5 * k, 0.03)], 0.12, 0.07, n=7, root=0.4, tip=0.12)
    behind(h, 6)
    for i in range(9):
        az = 180 + (i - 4) * 17
        h.lock([on(az, 70, 0.05), on(az, 34, 0.14), on(az, 0, 0.10), on(az, -34, 0.06), on(az, max(float(natural(az)), -62) - 2, 0.0)], 0.20, 0.11, n=7, tip=0.12)
    return h.done()


@style
def swept_back():
    h = Hair()
    h.cap(0.04)
    drawn(h, lambda s, t: [on(s * (158 - 34 * t), 34 - 44 * t, 0.12), on(s * (168 - 40 * t), -34 - 10 * t, 0.05)], up=0.08, tip=0.12)
    behind(h, 8)
    for i in range(7):
        az = 180 + (i - 3) * 20
        h.lock([on(az, 74, 0.05), on(az, 40, 0.15), on(az, 4, 0.10), on(az, -40, 0.08), on(az, max(float(natural(az)), -64) - 3, 0.02)], 0.2, 0.11, n=7, tip=0.08)
    return h.done()


def falls(h, bottom, wave=0.03, spread=1.0, n=12):
    """Long locks from the middle parting, past temples and ears, to the jaw or the shoulders."""
    for s in (1, -1):
        for k in range(12):
            t = k / 11
            az = 50 + 130 * t
            near = max(0.0, 1 - 2.6 * t)  # the first ones run along the hairline
            part = float(natural(0)) + 1.5 + 88 * min(1.0, 1.25 * t)
            foot = around(s * az, -4, (0.05 - 0.27 * float(ss(100, 180, az))) * spread)
            back = float(ss(0.3, 0.8, t))
            y = bottom + 0.12 * (k % 2) + (0.10 if k == 0 else 0)
            pts = [
                on(s * 1.5, part, 0.0),
                on(s * (az * 0.52), 31 * near + (66 - 6 * t) * (1 - near), 0.09),
                on(s * (az * 0.93), 13 * near + (38 - 6 * t) * (1 - near), 0.13 + 0.07 * float(ss(110, 180, az))),
                foot,
            ]
            for m, u in enumerate((0.45, 0.75, 1.0)):
                yy = foot[1] + (y - foot[1]) * u
                r = 1 - 0.10 * u * back
                pts.append([foot[0] * r + wave * np.sin(m * 2.2 + k) * 1.5, yy, C0[2] + (foot[2] - C0[2]) * r + wave * np.cos(m * 2 + k)])
            h.lock(pts, 0.19, 0.10, n=n, root=0.35, tip=0.12, peak=0.5, hang=1.0)


@style
def long_loose():
    h = Hair()
    h.cap(0.06)
    falls(h, 5.55, 0.05)
    return h.done()


@style
def bob():
    h = Hair()
    h.cap(0.06)
    falls(h, 6.42, 0.015, 1.25, 9)
    for k in range(5):  # fringe
        t = k / 4
        h.lock([on(10 - 10 * t, 64, 0.06), on(20 - 40 * t, 50, 0.13), on(24 - 52 * t, 26 + 4 * abs(t - 0.5), 0.09), on(26 - 56 * t, 5 + 8 * abs(t - 0.5), 0.05)], 0.16, 0.08, n=6, tip=0.15)
    return h.done()


@style
def bun():
    h = Hair()
    h.cap(0.03)
    c = np.array([0, 7.88, -0.76])
    drawn(h, lambda s, t: [on(s * (166 - 10 * t), 40 - 18 * t, 0.10), c + [s * 0.16, 0.06 - 0.12 * t, 0.22]], up=0.04, tip=0.45)
    lifted(h, c + [0, -0.05, 0.22])
    h.ball(c, np.array([0.38, 0.36, 0.32]), 10, 6)
    for i in range(7):
        a0 = i / 7 * 2 * np.pi
        p = []
        for t in np.linspace(0, 1, 5):
            a, r = a0 + 2.4 * t, 0.38 * np.sin(np.pi * (0.16 + 0.62 * t))
            p.append(c + [r * np.cos(a), r * np.sin(a), -0.33 * np.cos(np.pi * (0.16 + 0.62 * t)) * -1 * (1 if t < 2 else 1) * -1])
        h.lock(p, 0.13, 0.08, n=6, cen=c, tip=0.3)
    for s in (1, -1):
        h.lock([on(s * 46, 14, 0.0), on(s * 52, -4, 0.06), [s * 0.82, 6.95, 0.80], [s * 0.76, 6.52, 0.86]], 0.055, 0.035, n=7, tip=0.05, hang=0.6)
    return h.done()


def plait(h, path, w, turns=6, n=None, hang=1.0):
    """Three strands crossing along a path."""
    C, first = spline(path, 40), h.n
    T = np.gradient(C, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    out = np.array([0, 0, 1.0]) if abs(C[-1, 2]) < 0 else C - C0
    S = np.cross(T, out)
    S /= np.linalg.norm(S, axis=1, keepdims=True)
    U = np.cross(S, T)
    s = np.linspace(0, 1, 40)
    k = 1 - 0.45 * s
    for j in range(3):
        a = s * turns * np.pi + j * 2 * np.pi / 3
        P = C + S * (np.sin(a) * w * 0.62 * k)[:, None] + U * (np.sin(2 * a) * w * 0.34 * k)[:, None]
        h.lock(P[:: 40 // (turns * 3)], w * 0.62, w * 0.45, n=turns * 3, seg=5, root=0.8, tip=0.45, peak=0.3, strip=j, hang=hang)
    e, d = C[-1], T[-1]
    for i in range(3):
        h.lock([e - d * 0.05, e + d * 0.16 + S[-1] * 0.05 * (i - 1), e + d * 0.34 + S[-1] * 0.03 * (i - 1)], w * 0.42, n=5, seg=5, tip=0.05, hang=hang)
    h.plaits.append((C, slice(first, h.n)))


def one_braid(path, turns):
    """Drawn back into one braid."""
    h = Hair()
    h.cap(0.03)
    drawn(h, lambda s, t: [on(s * (160 - 16 * t), 24 - 34 * t, 0.10), on(172, -40, 0.10)], up=0.06, tip=0.4)
    behind(h, 4)
    for i in range(5):
        az = 180 + (i - 2) * 24
        h.lock([on(az, 62, 0.06), on(az, 10, 0.11), on(172, -40, 0.10)], 0.2, 0.11, n=7, tip=0.4)
    plait(h, [on(172, -34, 0.12), *path], 0.17, turns)
    return h.done()


@style
def braid():
    """Over the shoulder and down the chest."""
    return one_braid([[0.40, 6.45, -0.62], [0.95, 5.95, -0.25], [1.02, 5.55, 0.62], [0.88, 4.95, 1.18], [0.80, 4.45, 1.30]], 7)


@style
def braid_tucked():
    """The same, its end inside a shawl or scarf."""
    return one_braid([[0.20, 6.40, -0.60], [0.24, 6.00, -0.40], [0.26, 5.60, -0.16]], 3)


def two_braids(path, turns):
    h = Hair()
    h.cap(0.03)
    for s in (1, -1):
        tie = np.array([s * 0.80, 6.82, 0.0])
        for k in range(8):
            t = k / 7
            a, e, _ = root(FRONT * (0.10 + 0.62 * t))
            z = max(0.0, 1 - 1.6 * t)
            h.lock([on(s * 1.5, float(natural(0)) + 1 + 60 * t, 0.0), on(s * (a * z + (30 + 50 * t) * (1 - z)), (e + 9) * z + (52 - 10 * t) * (1 - z), 0.085), on(s * (66 + 44 * t), 6 + 4 * t, 0.075), on(s * (96 + 12 * t), -14, 0.08), tie], 0.18, 0.10, n=9, root=0.4, tip=0.45)
        for k in range(4):  # sideburns
            a, e, _ = root(FRONT * (0.62 + 0.11 * k))
            h.lock([on(s * a, e, -0.015), on(s * (a + 8), e + 13, 0.035), on(s * 84, 4 - 2 * k, 0.05), on(s * 104, -20, 0.05), tie], 0.11, 0.065, n=8, root=0.4, tip=0.4)
        for k in range(6):  # the back, drawn forward to the braids
            t = k / 5
            h.lock([on(s * 178, 72 - 118 * t, 0.0), on(s * 156, 62 - 104 * t, 0.075), on(s * (116 + 10 * t), 14 - 50 * t, 0.09), tie], 0.20, 0.10, n=7, root=0.45, tip=0.45)
        plait(h, [tie, *([s * x, y, z] for x, y, z in path)], 0.17, turns)
    return h.done()


@style
def twin_braids():
    return two_braids([(0.98, 6.40, 0.15), (0.98, 5.85, 0.62), (0.86, 5.10, 1.16), (0.80, 4.60, 1.28)], 6)


@style
def twin_braids_tucked():
    return two_braids([(0.86, 6.42, 0.06), (0.76, 5.95, 0.14), (0.62, 5.50, 0.16)], 3)


@style
def curls():
    h = Hair()
    h.cap(0.07)
    rings = [(82, 4), (62, 10), (42, 14), (24, 17), (7, 15), (-12, 13), (-30, 10), (-48, 7)]
    spots = [((i + 0.5 * (k % 2)) / m * 360 - 180 + rng.uniform(-5, 5), e) for k, (e, m) in enumerate(rings) for i in range(m)]
    edge = [root(FRONT * t, into=5) for t in (0.0, 0.16, 0.32, 0.47, 0.62, 0.77, 0.92)]
    spots = [(a, e) for a, e in spots if e > natural(a) + (9 if abs(a) < 62 else 3)] + [(s * a, e) for a, e, _ in edge for s in ((1, -1) if a > 3 else (1,))]
    for az, e in spots:
        small = 1 - 0.35 * float(ss(30, 0, e - natural(az)))
        c = on(az, e, 0.13 * small)
        n = (c - C0) / np.linalg.norm(c - C0)
        t1 = np.cross(n, [0.3, 1, 0.1])
        t1 /= np.linalg.norm(t1)
        t2 = np.cross(n, t1)
        r, d = 0.17 * small, rng.choice([-1, 1])
        p = [c + (t1 * np.cos(a * d) + t2 * np.sin(a * d)) * r * (1 - a / 11) + n * 0.035 * a / 2 for a in np.linspace(0, 5.6, 6)]
        h.lock(p, 0.145 * small, 0.12 * small, n=7, seg=5, tip=0.25, root=0.4, cen=c - n * 0.4)
    return h.done()


@style
def thin():
    """An old crown of hair around a bald top."""
    h = Hair()
    for s in (1, -1):
        for k in range(4):  # sideburns
            a, e, _ = root(FRONT * (0.70 + 0.09 * k))
            h.lock([on(s * a, e, -0.015), on(s * (a + 7), e + 12, 0.03), on(s * 88, 2 - 2 * k, 0.045), on(s * 112, -16 - 6 * k, 0.02)], 0.11, 0.06, n=7, root=0.4, tip=0.12)
        for k in range(10):
            t = k / 9
            az = s * (68 + 112 * t)
            h.lock([on(az - s * 8, 20 - 4 * t, -0.02), on(az, 4, 0.02), on(az + s * 8, -14 - 18 * t, 0.03), on(az + s * 10, max(-28 - 26 * t, float(natural(az))), 0.01)], 0.17, 0.055, n=7, tip=0.12, root=0.12)
    return h.done()


@style
def topknot():
    """Swept up from the hairline all round and tied at the crown."""
    h = Hair()
    h.cap(0.03)
    b = on(180, 66, 0.12)
    drawn(h, lambda s, t: [b], up=0.03, tip=0.45, rows=11, n=8)
    lifted(h, b)
    for i in range(6):
        a = i / 6 * 2 * np.pi
        d = np.array([np.cos(a), 0, np.sin(a)])
        h.lock([b, b + [0, 0.16, -0.10] + d * 0.11, b + [0, 0.05, -0.36] + d * 0.17, b + [0, -0.42, -0.42] + d * 0.10], 0.12, n=7, tip=0.06, cen=b, hang=0.5)
    return h.done()


@style
def crest():
    """Swept up and back in one bold wave."""
    h = Hair()
    h.cap(0.03)
    for k in range(5):
        for s in (-1, 0, 1):
            t = k / 4
            h.lock([on(s * (10 + 8 * t), 48 + 30 * t, 0.04), on(s * (12 + 10 * t), 62 + 26 * t, 0.27 - 0.05 * abs(s)), on(180 - s * 26, 78 - 34 * t, 0.22), on(180 - s * 20, 52 - 40 * t, 0.14)], 0.21, n=8, tip=0.05)
    drawn(h, lambda s, t: [on(s * (150 - 26 * t), 26 - 38 * t, 0.07), on(s * (160 - 34 * t), -26 - 16 * t, 0.03)], up=0.03, w=0.15, tip=0.12, rows=10)
    behind(h, 8)
    for i in range(7):
        az = 180 + (i - 3) * 20
        h.lock([on(az, 30, 0.05), on(az, -14, 0.08), on(az, max(float(natural(az)), -60) - 2, 0.0)], 0.18, 0.09, n=6, tip=0.1)
    return h.done()


def feathered(h, long, hat=False):
    """Locks like feathers: they lift off the brow, sweep back over one another, and
    every one turns up at its end. Whole at every distance, so none is ever a bundle.
    Under a hat those it covers lie flat."""
    flat = 0.12 if hat else 1.0
    rng = np.random.default_rng(23)
    h.parting = True
    kw = dict(root=0.5, tip=0.04, peak=0.42, sharp=1.2, seg=5)

    def flick(az, e, turn, drop, high, w, up, out):
        s = np.sign(az) or 1
        b, c = on(az + s * turn * 0.45, e - drop * 0.35, high * 0.9), on(az + s * turn, e - drop, high)
        away = c - C0
        away[1] = 0
        away /= np.linalg.norm(away) + 1e-9
        h.lock([on(az, e, -0.01), b, c, c + away * out + [rng.uniform(-0.06, 0.06), up, 0]], w, w * 0.36, n=7, **kw)

    for ring, (e, m) in enumerate(((-50, 6), (-34, 8), (-17, 10), (1, 11), (20, 11), (40, 10), (60, 7))):  # the lowest first
        for i in range(m):
            az = 180 + ((i + 0.5 * (ring % 2)) / m - 0.5) * (150 if e < -5 else 200 if e < 30 else 280) + rng.uniform(-5, 5)
            az = (az + 180) % 360 - 180
            if e < float(natural(az)) + 4:
                continue
            flick(az, e + rng.uniform(-6, 6), (180 - abs(az)) * 0.30 + 4, rng.uniform(24, 40), (0.12 + 0.012 * ring + rng.uniform(-0.03, 0.04)) * (0.4 if hat and e > 10 else 1), rng.uniform(0.135, 0.185), rng.uniform(-0.04, 0.12) * (flat if e > 10 else 1), rng.uniform(0.10, 0.24) * (flat if e > 10 else 1))
    for row in range(2):  # off the brow and the temples
        for i in range(7):
            t = (i + 0.5 * row) / 6.5
            for s in (1, -1):
                az, el, _ = root(FRONT * 0.92 * t + 0.01)
                tall = ((0.30 - 0.14 * t) * (1 - 0.25 * row) + rng.uniform(-0.03, 0.05)) * flat
                far = 62 + 30 * t + 20 * row
                h.lock([on(s * az, el + 9 * row, -0.015), on(s * (az + 5 + 5 * t), el + 15 + 9 * row - 6 * t, 0.08 * (0.5 if hat else 1) + tall * 0.7), on(s * (az * 0.8 + far * 0.55), 66 - 46 * t, tall), on(s * (az * 0.7 + far), 58 - 52 * t, tall + (0.10 + rng.uniform(0, 0.08)) * flat) + [0, rng.uniform(0.02, 0.18) * flat, 0]], rng.uniform(0.14, 0.175), 0.058, n=8, **kw)
    for i, (x, e, k) in enumerate(((0, 62, 1.0), (-9, 74, 0.8), (10, 84, 0.9), (-3, 98, 0.8), (12, 108, 0.7), (-14, 112, 0.7), (0, 122, 0.6)) if not hat else ()):  # along the middle
        h.lock([on(x, e, 0.0), on(x * 1.3, e + 16, 0.24 * k), on(x * 1.8, e + 36, 0.27 * k), on(x * 2.0, e + 50, 0.30 * k + 0.05) + [0, rng.uniform(0.04, 0.12), -0.05]], 0.185, 0.065, n=8, **kw)
    if not long:
        return
    for k in range(10):  # and down over the shoulders, no two the same length
        t = k / 9
        az = 78 + 102 * t
        for s in (1, -1) if k < 9 else (1,):
            for low in range(3):
                y = (6.62, 6.12, 5.66)[low] + rng.uniform(-0.17, 0.17) + 0.20 * (1 - t)
                r = 0.09 + 0.06 * (2 - low)
                q = s * (az + (low - 1) * 3.5 + rng.uniform(-3, 3))
                a, f = on(q - s * 12, 22 - 6 * low, 0.12 + r * 0.4), around(q, -8, (0.02 - 0.22 * float(ss(100, 180, az))) + r)
                away = np.array([np.sin(np.radians(q)), 0, np.cos(np.radians(q))])
                side = np.array([away[2], 0, -away[0]]) * rng.uniform(-0.16, 0.16)
                e = np.array([f[0] * 0.98, y + 0.24, f[2] * 0.98 - 0.06])
                h.lock([a, f, (f + e) / 2 + away * 0.05 - side * 0.7, e + side * 0.5, e + side + away * rng.uniform(0.10, 0.26) + [0, -0.16, 0]], rng.uniform(0.155, 0.215), 0.056, n=9, hang=1.0, **dict(kw, peak=0.5))


@style
def windswept():
    """Short, swept back off the face, every end turned up."""
    h = Hair()
    h.cap(0.05)
    feathered(h, False)
    return h.done()


@style
def feathers():
    """The same, falling past the shoulders."""
    h = Hair()
    h.cap(0.05)
    feathered(h, True)
    return h.done()


@style
def windswept_hatted():
    h = Hair()
    h.cap(0.05)
    feathered(h, False, hat=True)
    return h.done()


@style
def feathers_hatted():
    h = Hair()
    h.cap(0.05)
    feathered(h, True, hat=True)
    return h.done()


# ------------------------------------------------------------------- beards
_face = None


def face_z(x, y):
    """Front surface of the canonical head."""
    global _face
    if _face is None:
        N = canonical()
        k = (N[:, 2] > 0.2) & (N[:, 1] > 5.6) & (N[:, 1] < 7.4) & (np.abs(N[:, 0]) < 1)
        _face = N[k]
    d = np.hypot(_face[:, 0] - x, _face[:, 1] - y)
    i = np.argsort(d)[:14]
    return _face[i][:, 2].max()


def chin(x, y, h=0.05):
    return np.array([x, y, face_z(x, y) + h])


@style
def beard_short():
    h = Hair()
    for s in (1, -1):
        for k in range(7):
            t = k / 6
            x = s * (0.05 + 0.62 * t)
            y0 = 6.40 + 0.50 * t**1.4
            z = [chin(x, y0, -0.02), chin(x, y0 - 0.09, 0.035), chin(x * 0.97, y0 - 0.20, 0.07)]
            z.append([x * 0.80, 6.12 + 0.24 * t, z[2][2] - 0.02 - 0.12 * t])
            h.lock(z, 0.14, 0.09, n=5, seg=5, root=0.14, tip=0.15, peak=0.5, cen=np.array([0, 6.7, 0.3]))
        h.lock([chin(s * 0.03, 6.70, 0.04), chin(s * 0.18, 6.655, 0.06), chin(s * 0.31, 6.53, 0.05)], 0.06, 0.045, n=6, seg=5, root=0.7, tip=0.1, cen=np.array([0, 6.6, 0.3]))
    return h.done()


def big_beard(h, bottom, width=1.0, forks=0):
    for row in range(3):
        m = 5 - row
        for s in (1, -1):
            for k in range(m):
                t = (k + 0.4 * (row % 2)) / max(m - 1, 1)
                x = s * (0.04 + 0.60 * t)
                y0 = 6.42 + 0.60 * t**1.3 - 0.05 * row
                a = chin(x, y0, -0.02 + 0.05 * row)
                yb = bottom + 0.55 * t + 0.16 * row
                h.lock(
                    [a, chin(x * 1.01, y0 - 0.12, 0.035 + 0.05 * row), chin(x * 1.01, y0 - 0.30, 0.09 + 0.05 * row), [x * 0.95 * width, (y0 + yb) / 2 - 0.05, 1.18 - 0.55 * t**2 + 0.05 * row], [x * 0.40 * width, yb, 1.10 + 0.04 * row]],
                    0.19, 0.12, n=8, seg=6, root=0.12, tip=0.08, peak=0.5, cen=np.array([0, 6.5, 0.0]), hang=0.35,
                )
    for s in (1, -1):
        h.lock([chin(s * 0.03, 6.71, 0.05), chin(s * 0.20, 6.67, 0.09), chin(s * 0.38, 6.46, 0.12), [s * 0.50, 6.16, 1.18]], 0.085, 0.07, n=8, root=0.7, tip=0.06, cen=np.array([0, 6.6, 0.3]))


@style
def beard_full():
    h = Hair()
    big_beard(h, 5.55)
    return h.done()


@style
def beard_braided():
    h = Hair()
    big_beard(h, 5.75, 1.05)
    for x in (-0.24, 0.24):
        plait(h, [[x, 6.10, 1.30], [x * 1.05, 5.60, 1.42], [x, 5.10, 1.46]], 0.12, 5, hang=0.5)
    return h.done()


@style
def moustache():
    h = Hair()
    for s in (1, -1):
        h.lock([chin(s * 0.02, 6.71, 0.05), chin(s * 0.20, 6.67, 0.10), chin(s * 0.40, 6.55, 0.12), [s * 0.58, 6.66, 1.02]], 0.09, 0.07, n=8, root=0.7, tip=0.05, cen=np.array([0, 6.6, 0.3]))
    return h.done()


def skull(U, ids):
    """Where a head's skull sits and how big it is (registered head)."""
    k = (U[:, 1] > 7.45) & (np.abs(canonical()[ids][:, 0]) < 0.80)  # not the ears
    a = U[k]
    top = U[:, 1].max()
    return np.array([np.abs(a[:, 0]).max(), top - 7.24, a[:, 2].max(), a[:, 2].min()])


def fit(U, ids):
    """Scale and offset that carry hair from the canonical head to another one:
    as close as they can lie with next to nothing of the scalp showing through."""
    from scipy.optimize import least_squares

    a, b = skull(canonical()[ids], ids), skull(U[ids], ids)
    k = np.array([b[0] / a[0], b[1] / a[1], (b[2] - b[3]) / (a[2] - a[3])])
    first = np.r_[k, 7.24 * (1 - k[1]), b[3] - a[3] * k[2]]
    A = canonical()[ids]
    d = (A - C0) / R0
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    low = natural(np.degrees(np.arctan2(d[:, 0], d[:, 2])))
    hairy = (np.degrees(np.arcsin(d[:, 1])) > low + 1) & ((np.abs(A[:, 0]) < 0.79) | (A[:, 1] > 7.76)) & (A[:, 1] > 6.9)  # not the ears
    A, B = A[hairy], U[ids][hairy]

    def gap(p):
        o = np.array([0, p[3], p[4]])
        c = C0 * p[:3] + o
        n = (B - c) / np.linalg.norm(B - c, axis=1, keepdims=True)
        g = ((A * p[:3] + o - B) * n).sum(1) - 0.012
        return np.where(g < 0, 7 * g, g)

    p = least_squares(gap, first).x
    return p[:3], np.array([0, p[3], p[4]])


def fit_beard(U, ids):
    """Beards follow the chin and the width of the jaw, not the skull."""
    a, b = canonical()[ids], U[ids]
    i = np.argmax(a[:, 2] - 9 * np.abs(a[:, 1] - 6.25) - 9 * np.abs(a[:, 0]))
    row = np.abs(a[:, 1] - 6.5) < 0.05
    k = np.array([np.ptp(b[row][:, 0]) / np.ptp(a[row][:, 0]), 1, 1])
    return k, (b[i] - a[i]) * [0, 1, 1]
