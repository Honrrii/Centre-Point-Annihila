"""Hair and beards for the kit, laid as sculpted locks on the canonical head.

Same space as heads.canonical(): decimetres, y up, eyes at y 7.24, face +z.
Every style is a list of tapered tubes over a close cap. `fit` moves a style
onto another head by matching the skull's width, height and depth.
"""
import functools

import numpy as np
from scipy.interpolate import CubicSpline

from heads import BODY, canonical, ss

C0 = np.array([0, 7.55, 0.16])
R0 = np.array([0.93, 0.93, 1.13])
rng = np.random.default_rng(11)


def on(az, el, h=0.0):
    """A point over the skull: azimuth 0 = front, 90 = her left; elevation 90 = top."""
    a, e = np.radians(az), np.radians(el)
    return C0 + R0 * (1 + h) * np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])


@functools.lru_cache(None)
def scalp():
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree

    N = canonical()
    return BVHTree.FromPolygons([Vector(p) for p in N], [list(q) for q in BODY if N[q][:, 1].min() > 6.4])


def over(P, gap):
    """Lifts points out of the skin: temples and forehead bulge past the ellipsoid.
    Never by much, so that hair still lies behind an ear and not over it."""
    from mathutils import Vector

    out = np.array(P, float)
    for i, p in enumerate(out.reshape(-1, 3)):
        d = p - C0
        r = np.linalg.norm(d)
        d /= r
        q = scalp().ray_cast(Vector(C0 + d * 2.5), Vector(-d), 2.5)[0]
        if q is not None:
            low = np.linalg.norm(np.array(q) - C0) + gap - r
            if 0 < low < 0.22:
                p += d * min(low, 0.13)
    return out


def spline(p, n):
    p = np.array(p, float)
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1) ** 0.5)]
    return CubicSpline(t / t[-1], p, bc_type="natural")(np.linspace(0, 1, n))


class Hair:
    def __init__(o, on_scalp=False):
        o.on_scalp = on_scalp  # keep clear of a person's skin; fur has its own
        o.P, o.F, o.uv, o.hang, o.n = [], [], [], [], 0

    def lock(o, pts, w, th=None, n=8, seg=6, root=0.5, tip=0.08, peak=0.4, cen=C0, strip=None, hang=0.0):
        """A tapered tube flattened against the head. `hang` marks how loose it is."""
        C = spline(pts, n)
        if o.on_scalp and hang == 0.0:
            C = over(C, 0.25 * (w * 0.62 if th is None else th))
        s = np.linspace(0, 1, n)
        th = w * 0.62 if th is None else th
        prof = np.where(
            s < peak,
            root + (1 - root) * np.sin(s / peak * np.pi / 2),
            tip + (1 - tip) * np.cos((s - peak) / (1 - peak) * np.pi / 2).clip(0) ** 0.8,
        )
        T = np.gradient(C, axis=0)
        T /= np.linalg.norm(T, axis=1, keepdims=True)
        up = C - cen
        S = np.cross(T, up)
        S /= np.linalg.norm(S, axis=1, keepdims=True) + 1e-9
        up = np.cross(S, T)
        strip = rng.integers(0, 6) if strip is None else strip
        a = np.arange(seg) / seg * 2 * np.pi + np.pi / seg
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

    def ball(o, c, r, nu=12, nv=7, strip=6, line=None):
        """A closed mass; `line` gives the lowest elevation at an azimuth (for caps)."""
        P = np.zeros((nu, nv, 3))
        for i in range(nu):
            az = i / nu * 360 - 180
            lo = -90 if line is None else line(az)
            for j in range(nv):
                e = np.radians(90 + (lo - 90) * j / (nv - 1))
                a = np.radians(az)
                P[i, j] = c + r * np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])
        if o.on_scalp and line is not None:
            P = over(P, 0.045)
        for i in range(nu):
            for j in range(nv - 1):
                q = [(i, j), (i, j + 1), ((i + 1) % nu, j + 1), ((i + 1) % nu, j)]
                o.F.append([o.n + a * nv + b for a, b in q])
                o.uv.append([[(strip + 0.1 + 0.8 * abs(2 * a / nu - 1)) / 8, 0.05 + 0.9 * b / (nv - 1)] for a, b in q])
        o.P.append(P.reshape(-1, 3))
        o.hang.append(np.zeros(nu * nv))
        o.n += nu * nv

    def cap(o, line, h=0.0, nu=26, nv=8):
        o.ball(C0, R0 * (1.0 + h), nu, nv, 6, line)

    def done(o):
        return dict(P=np.concatenate(o.P), F=o.F, uv=o.uv, hang=np.concatenate(o.hang))


def hairline(front=40, temple=22, ear=4, nape=-46):
    """Elevation of the hairline by azimuth: forehead, temples, sideburns, over the ear, nape."""
    x = [0, 22, 40, 54, 64, 76, 86, 98, 114, 180]
    y = [front - 17, front - 18, front - 21, temple - 16, temple - 38, ear - 40, ear - 25, ear - 24, nape * 0.92, nape - 4]
    return lambda az: float(np.interp(abs(az), x, y))


STYLES = {}


def style(fn):
    STYLES[fn.__name__] = fn
    return fn


def swept(h, line, up=0.06, w=0.18, back=165, end=-30, tip=0.2, rows=9):
    """Locks from the hairline back over the skull, both sides of a parting."""
    for k in range(rows):
        t = (k + 0.5) / rows
        for s in (1, -1):
            az = s * (2 + 76 * t)
            e0 = line(az) + 1
            h.lock(
                [
                    on(az, e0, 0.0),
                    on(az + s * (2 + 14 * t), e0 + 14 - 2 * t, 0.07 + up * (1 - t)),
                    on(s * (24 + 88 * t), 80 - 78 * t, 0.09 + 0.02 * (k % 2)),
                    on(s * (168 - 30 * t), max(44 - 58 * t, end + 12), 0.09),
                    on(s * (back - 14 * t), end - 8 * (k % 2), 0.05),
                ],
                w * (0.9 + 0.2 * (k % 2)),
                n=9,
                root=0.32,
                tip=tip,
            )


@style
def cropped():
    """Short, with volume on top."""
    h = Hair(True)
    line = hairline(42, 24, 6, -40)
    h.cap(line, 0.035)
    for ring, (e, m, L) in enumerate(((76, 7, 34), (56, 12, 34), (38, 14, 30), (18, 13, 26), (-4, 10, 22), (-22, 8, 20))):
        for i in range(m):
            az = (i + 0.5 * (ring % 2)) / m * 360 - 180
            if e < line(az) + 4:
                continue
            fwd = 1 if abs(az) < 60 else 0
            e2 = max(e - L * (0.55 if fwd else 1), line(az) - 5)
            twist = 16 * np.sign(az + 0.01) * (1 - fwd) + 14 * fwd
            h.lock([on(az - twist * 0.4, e + 8, 0.05), on(az, (e + e2) / 2 + 5, 0.13 - 0.012 * ring), on(az + twist, e2, 0.055)], 0.19, n=5, seg=5, tip=0.12, root=0.6)
    return h.done()


@style
def side_part():
    h = Hair(True)
    line = hairline(44, 26, 6, -42)
    h.cap(line, 0.03)
    for k in range(8):  # the big sweep across, from the parting
        t = k / 7
        a = 26 + 34 * t * t
        h.lock([on(a, line(26) + 4 + 44 * t, 0.02), on(2 - 60 * t, 46 + 30 * t, 0.17 - 0.05 * t), on(-40 - 62 * t, 34 + 12 * t, 0.14 - 0.02 * t), on(-68 - 60 * t, 4 + 4 * t, 0.09), on(-86 - 56 * t, -16 - 14 * t, 0.04)], 0.20, n=9, root=0.4, tip=0.12)
    for k in range(6):
        t = k / 5
        a = 30 + 34 * t * t
        h.lock([on(a, line(30) + 4 + 40 * t, 0.02), on(54 + 40 * t, 24 + 18 * t, 0.09), on(74 + 46 * t, -2 + 6 * t, 0.07), on(92 + 48 * t, -20 - 12 * t, 0.03)], 0.18, n=7, root=0.4, tip=0.12)
    for s in (1, -1):  # temples and sideburns
        for k in range(3):
            az = s * (57 + 9 * k)
            h.lock([on(az, line(az) + 3, 0.0), on(az + s * 14, line(az) + 15, 0.05), on(s * 104, -8 - 3 * k, 0.05), on(s * 128, -30 - 4 * k, 0.03)], 0.15, 0.08, n=6, root=0.35, tip=0.1)
    for i in range(9):
        az = 180 + (i - 4) * 17
        h.lock([on(az, 66, 0.07), on(az, 14, 0.11), on(az, -26, 0.07), on(az, -46, 0.02)], 0.20, n=6, tip=0.1)
    return h.done()


@style
def swept_back():
    h = Hair(True)
    line = hairline(46, 30, 8, -44)
    h.cap(line, 0.03)
    swept(h, line, end=-34, tip=0.12)
    for i in range(5):
        az = 180 + (i - 2) * 22
        h.lock([on(az, 60, 0.08), on(az, 10, 0.11), on(az, -40, 0.06), on(az, -58, 0.12)], 0.2, n=7, tip=0.08)
    return h.done()


def falls(h, bottom, wave=0.03, spread=1.0, n=11, front=True):
    """Long locks from the parting down past the shoulders or to the jaw."""
    for s in (1, -1):
        for k in range(11):
            t = k / 10
            az = s * (34 + 146 * t)
            near = max(0.0, 1 - 3.3 * t)  # the first locks part at the hairline itself
            e0 = 60 - 10 * np.sin(t * np.pi) - 17 * near
            foot = on(az, 0, 0.10 * spread)
            back = ss(0.3, 0.8, t)
            y = bottom + 0.12 * (k % 2) + (0.10 if k == 0 else 0)
            pts = [on(s * 4 + az * 0.10, 66 - 8 * (1 - t) - 26 * near, 0.05), on(az * 0.85, e0, 0.12), foot + [0, 0.05, 0.02]]
            for j, u in enumerate((0.45, 0.75, 1.0)):
                yy = foot[1] + (y - foot[1]) * u
                r = 1 - 0.10 * u * back
                pts.append([foot[0] * r + wave * np.sin(j * 2.2 + k) * 1.5, yy, C0[2] + (foot[2] - C0[2]) * r + wave * np.cos(j * 2 + k)])
            h.lock(pts, 0.19, 0.11, n=n, tip=0.12, peak=0.5, hang=1.0)


@style
def long_loose():
    h = Hair(True)
    h.cap(hairline(44, 24, -4, -50), 0.055)
    falls(h, 5.55, 0.05)
    return h.done()


@style
def bob():
    h = Hair(True)
    h.cap(hairline(42, 22, -4, -50), 0.055)
    falls(h, 6.42, 0.015, 1.25, 9)
    for k in range(5):  # fringe
        t = k / 4
        h.lock([on(10 - 10 * t, 64, 0.06), on(20 - 40 * t, 50, 0.13), on(24 - 52 * t, 26 + 4 * abs(t - 0.5), 0.10), on(26 - 56 * t, 5 + 8 * abs(t - 0.5), 0.07)], 0.16, 0.08, n=6, tip=0.15)
    return h.done()


@style
def bun():
    h = Hair(True)
    line = hairline(46, 28, 4, -48)
    h.cap(line, 0.02)
    swept(h, line, up=0.03, w=0.17, back=172, end=14, tip=0.45)
    for i in range(7):
        az = 180 + (i - 3) * 20
        h.lock([on(az, -46, 0.02), on(az, -20, 0.08), on(180 + (i - 3) * 8, 14, 0.10)], 0.17, n=6, tip=0.5, root=0.5)
    c = np.array([0, 7.98, -1.02])
    h.ball(c, np.array([0.38, 0.36, 0.32]), 10, 6)
    for i in range(7):
        a0 = i / 7 * 2 * np.pi
        p = []
        for t in np.linspace(0, 1, 5):
            a, r = a0 + 2.4 * t, 0.38 * np.sin(np.pi * (0.16 + 0.62 * t))
            p.append(c + [r * np.cos(a), r * np.sin(a), -0.33 * np.cos(np.pi * (0.16 + 0.62 * t)) * -1 * (1 if t < 2 else 1) * -1])
        h.lock(p, 0.13, 0.08, n=6, cen=c, tip=0.3)
    for s in (1, -1):
        h.lock([on(s * 40, 34, 0.04), on(s * 52, 8, 0.10), [s * 0.88, 6.75, 0.72], [s * 0.80, 6.40, 0.80]], 0.055, 0.035, n=7, tip=0.05, hang=0.6)
    return h.done()


def plait(h, path, w, turns=6, n=None, hang=1.0):
    """Three strands crossing along a path."""
    C = spline(path, 40)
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


@style
def braid():
    """Drawn back into one braid over the shoulder."""
    h = Hair(True)
    line = hairline(46, 28, 2, -50)
    h.cap(line, 0.02)
    swept(h, line, up=0.05, back=176, end=-32, tip=0.4)
    plait(h, [on(170, -38, 0.05), [0.45, 6.35, -0.80], [0.95, 5.95, -0.25], [1.02, 5.55, 0.62], [0.88, 4.95, 1.18], [0.80, 4.45, 1.30]], 0.17, 7)
    return h.done()


@style
def twin_braids():
    h = Hair(True)
    line = hairline(44, 24, -2, -50)
    h.cap(line, 0.02)
    for s in (1, -1):
        for k in range(8):
            t = k / 7
            az = s * (10 + 160 * t)
            h.lock([on(s * 2 + az * 0.05, 32 + 50 * t, 0.03), on(s * (26 + 60 * t), 32 + 16 * t, 0.10), on(s * (70 + 40 * t), 8, 0.10), [s * 0.86, 6.78, -0.05]], 0.19, n=8, tip=0.45)
        for k in range(6):  # the back, drawn forward to the braids
            t = k / 5
            h.lock([on(s * 178, 72 - 110 * t, -0.03), on(s * 156, 64 - 102 * t, 0.075), on(s * (112 + 14 * t), 22 - 50 * t, 0.10), [s * 0.86, 6.78, -0.05]], 0.20, 0.075, n=7, root=0.45, tip=0.45)
        plait(h, [[s * 0.86, 6.82, -0.05], [s * 1.00, 6.40, 0.15], [s * 0.98, 5.85, 0.62], [s * 0.86, 5.10, 1.16], [s * 0.80, 4.60, 1.28]], 0.17, 6)
    return h.done()


@style
def curls():
    h = Hair(True)
    line = hairline(44, 22, -2, -46)
    h.cap(line, 0.06)
    for ring, (e, m) in enumerate(((80, 5), (58, 11), (36, 15), (14, 15), (-8, 13), (-30, 9))):
        for i in range(m):
            az = (i + 0.5 * (ring % 2)) / m * 360 - 180 + rng.uniform(-5, 5)
            if e < line(az) - 4:
                continue
            c = on(az, e, 0.17)
            n = (c - C0) / np.linalg.norm(c - C0)
            t1 = np.cross(n, [0.3, 1, 0.1])
            t1 /= np.linalg.norm(t1)
            t2 = np.cross(n, t1)
            r, d = 0.17, rng.choice([-1, 1])
            p = [c + (t1 * np.cos(a * d) + t2 * np.sin(a * d)) * r * (1 - a / 11) + n * 0.035 * a / 2 for a in np.linspace(0, 5.6, 6)]
            h.lock(p, 0.145, 0.12, n=7, seg=5, tip=0.25, root=0.4, cen=c - n * 0.4)
    return h.done()


@style
def thin():
    """An old crown of hair around a bald top."""
    h = Hair(True)
    for s in (1, -1):
        for k in range(9):
            t = k / 8
            az = s * (72 + 108 * t)
            h.lock([on(az - s * 8, 26 - 4 * t, 0.0), on(az, 10, 0.055), on(az + s * 8, -14 - 18 * t, 0.055), on(az + s * 12, -28 - 20 * t, 0.02)], 0.17, 0.08, n=6, tip=0.12)
    return h.done()


@style
def topknot():
    """Shaved sides, the top tied up."""
    h = Hair(True)
    top = lambda az: float(np.interp(abs(az), [0, 40, 70, 110, 180], [46, 44, 40, 36, 20]))
    h.cap(top, 0.02)
    for i in range(16):
        az = i / 16 * 360 - 180
        h.lock([on(az, top(az) - 1, 0.02), on(az, (top(az) + 80) / 2, 0.10), on(175, 72, 0.12)], 0.18, n=6, tip=0.5)
    b = on(175, 74, 0.10)
    for i in range(6):
        a = i / 6 * 2 * np.pi
        d = np.array([np.cos(a), 0, np.sin(a)])
        h.lock([b, b + [0, 0.22, -0.10] + d * 0.10, b + [0, 0.18, -0.42] + d * 0.17, b + [0, -0.30, -0.66] + d * 0.12], 0.12, n=7, tip=0.06, cen=b, hang=0.5)
    return h.done()


@style
def crest():
    """Swept up and back in one bold wave."""
    h = Hair(True)
    line = hairline(44, 34, 16, -20)
    h.cap(line, 0.02)
    for k in range(5):
        for s in (-1, 0, 1):
            t = k / 4
            h.lock([on(s * (10 + 8 * t), 48 + 30 * t, 0.04), on(s * (12 + 10 * t), 62 + 26 * t, 0.27 - 0.05 * abs(s)), on(180 - s * 26, 78 - 34 * t, 0.22), on(180 - s * 20, 52 - 40 * t, 0.14)], 0.21, n=8, tip=0.05)
    swept(h, line, w=0.15, end=-10, rows=6)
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
    h = Hair(True)
    for s in (1, -1):
        for k in range(7):
            t = k / 6
            x = s * (0.05 + 0.62 * t)
            y0 = 6.40 + 0.50 * t**1.4
            z = [chin(x, y0, 0.03), chin(x * 0.97, y0 - 0.16, 0.10)]
            z.append([x * 0.80, 6.12 + 0.24 * t, z[1][2] - 0.03 - 0.12 * t])
            h.lock(z, 0.14, 0.09, n=5, seg=5, tip=0.15, cen=np.array([0, 6.7, 0.3]))
        h.lock([chin(s * 0.03, 6.70, 0.04), chin(s * 0.18, 6.655, 0.06), chin(s * 0.31, 6.53, 0.05)], 0.06, 0.045, n=6, seg=5, root=0.7, tip=0.1, cen=np.array([0, 6.6, 0.3]))
    return h.done()


def big_beard(h, bottom, width=1.0, forks=0):
    for row in range(3):
        m = 5 - row
        for s in (1, -1):
            for k in range(m):
                t = (k + 0.4 * (row % 2)) / max(m - 1, 1)
                x = s * (0.04 + 0.66 * t)
                y0 = 6.42 + 0.60 * t**1.3 - 0.05 * row
                a = chin(x, y0, 0.03 + 0.05 * row)
                yb = bottom + 0.55 * t + 0.16 * row
                h.lock(
                    [a, chin(x * 1.04, y0 - 0.20, 0.16 + 0.05 * row), [x * 0.95 * width, (y0 + yb) / 2 - 0.05, 1.18 - 0.22 * t + 0.05 * row], [x * 0.40 * width, yb, 1.10 + 0.04 * row]],
                    0.19, 0.12, n=8, seg=6, tip=0.08, peak=0.5, cen=np.array([0, 6.5, 0.0]), hang=0.35,
                )
    for s in (1, -1):
        h.lock([chin(s * 0.03, 6.71, 0.05), chin(s * 0.20, 6.67, 0.09), chin(s * 0.38, 6.46, 0.12), [s * 0.50, 6.16, 1.18]], 0.085, 0.07, n=8, root=0.7, tip=0.06, cen=np.array([0, 6.6, 0.3]))


@style
def beard_full():
    h = Hair(True)
    big_beard(h, 5.55)
    return h.done()


@style
def beard_braided():
    h = Hair(True)
    big_beard(h, 5.75, 1.05)
    for x in (-0.24, 0.24):
        plait(h, [[x, 6.10, 1.30], [x * 1.05, 5.60, 1.42], [x, 5.10, 1.46]], 0.12, 5, hang=0.5)
    return h.done()


@style
def moustache():
    h = Hair(True)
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
    """Scale and offset that carry hair from the canonical head to another one."""
    a, b = skull(canonical()[ids], ids), skull(U[ids], ids)
    k = np.array([b[0] / a[0], b[1] / a[1], (b[2] - b[3]) / (a[2] - a[3])])
    return k, np.array([0, 7.24 * (1 - k[1]), b[3] - a[3] * k[2]])


def fit_beard(U, ids):
    """Beards follow the chin and the width of the jaw, not the skull."""
    a, b = canonical()[ids], U[ids]
    i = np.argmax(a[:, 2] - 9 * np.abs(a[:, 1] - 6.25) - 9 * np.abs(a[:, 0]))
    row = np.abs(a[:, 1] - 6.5) < 0.05
    k = np.array([np.ptp(b[row][:, 0]) / np.ptp(a[row][:, 0]), 1, 1])
    return k, (b[i] - a[i]) * [0, 1, 1]
